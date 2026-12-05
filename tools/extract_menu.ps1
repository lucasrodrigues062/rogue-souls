param(
  [Parameter(Mandatory = $true)][string]$Config
)
## Extrai elementos de UI (logo, frames de botão) de uma folha pintada para PNG
## com alfa. Diferente de extract_props: o fundo é removido por flood fill a
## partir das bordas (preserva o interior escuro dos botões) e o recorte pode
## manter a caixa original (sem trim) para servir de 9-slice.
## Config: sheet, out_dir, props[{name, box[x,y,w,h], trim?, desaturate?, darken?}]
Add-Type -AssemblyName System.Drawing

$root = Split-Path $PSScriptRoot -Parent
$cfg = Get-Content $Config -Raw | ConvertFrom-Json
$sheetPath = Join-Path $root $cfg.sheet
$outDir = Join-Path $root $cfg.out_dir
if (-not (Test-Path $outDir)) { New-Item -ItemType Directory -Path $outDir | Out-Null }

$csharp = @"
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;

public static class MenuExtractor {
    static Color bg;
    static double T = 55.0;

    static double Dist(Color a, Color b) {
        return Math.Sqrt(Math.Pow(a.R - b.R, 2) + Math.Pow(a.G - b.G, 2) + Math.Pow(a.B - b.B, 2));
    }

    public static string Extract(string sheetPath, string outDir, string name,
                                 int x, int y, int w, int h, bool trim,
                                 double desat, double darken, int holeX, int holeY) {
        using (Bitmap sheet = new Bitmap(sheetPath)) {
            bg = sheet.GetPixel(2, 2);
            Rectangle r = new Rectangle(x, y, w, h);
            r.Intersect(new Rectangle(0, 0, sheet.Width, sheet.Height));
            if (r.Width <= 0 || r.Height <= 0) return "EMPTY|" + name;
            using (Bitmap crop = sheet.Clone(r, PixelFormat.Format32bppArgb)) {
                Bitmap outBmp = new Bitmap(crop.Width, crop.Height, PixelFormat.Format32bppArgb);
                // 1) marca o fundo conectado às bordas (flood fill) para virar alfa 0
                bool[] bgMask = new bool[crop.Width * crop.Height];
                bool[] visited = new bool[crop.Width * crop.Height];
                int[] stack = new int[crop.Width * crop.Height];
                int sp = 0;
                for (int px = 0; px < crop.Width; px++) {
                    stack[sp++] = px;
                    stack[sp++] = (crop.Height - 1) * crop.Width + px;
                    visited[px] = true;
                    visited[(crop.Height - 1) * crop.Width + px] = true;
                }
                for (int py = 0; py < crop.Height; py++) {
                    int a = py * crop.Width;
                    int b = py * crop.Width + crop.Width - 1;
                    if (!visited[a]) { stack[sp++] = a; visited[a] = true; }
                    if (!visited[b]) { stack[sp++] = b; visited[b] = true; }
                }
                while (sp > 0) {
                    int cur = stack[--sp];
                    int cx = cur % crop.Width;
                    int cy = cur / crop.Width;
                    Color p = crop.GetPixel(cx, cy);
                    if (Dist(p, bg) >= T) continue; // não é fundo: barreira
                    bgMask[cur] = true;
                    int[] nx = { cx - 1, cx + 1, cx, cx };
                    int[] ny = { cy, cy, cy - 1, cy + 1 };
                    for (int k = 0; k < 4; k++) {
                        int px2 = nx[k];
                        int py2 = ny[k];
                        if (px2 < 0 || py2 < 0 || px2 >= crop.Width || py2 >= crop.Height) continue;
                        int ni = py2 * crop.Width + px2;
                        if (visited[ni]) continue;
                        visited[ni] = true;
                        stack[sp++] = ni;
                    }
                }
                // 1b) furo interno (ex.: centro do retrato), se pedido
                if (holeX >= 0 && holeY >= 0 && holeX < crop.Width && holeY < crop.Height) {
                    int start = holeY * crop.Width + holeX;
                    if (Dist(crop.GetPixel(holeX, holeY), bg) < T) {
                        bool[] seen = new bool[crop.Width * crop.Height];
                        sp = 0;
                        stack[sp++] = start;
                        seen[start] = true;
                        while (sp > 0) {
                            int cur = stack[--sp];
                            int cx = cur % crop.Width;
                            int cy = cur / crop.Width;
                            if (Dist(crop.GetPixel(cx, cy), bg) >= T) continue;
                            bgMask[cur] = true;
                            int[] nx = { cx - 1, cx + 1, cx, cx };
                            int[] ny = { cy, cy, cy - 1, cy + 1 };
                            for (int k = 0; k < 4; k++) {
                                int px2 = nx[k];
                                int py2 = ny[k];
                                if (px2 < 0 || py2 < 0 || px2 >= crop.Width || py2 >= crop.Height) continue;
                                int ni = py2 * crop.Width + px2;
                                if (seen[ni]) continue;
                                seen[ni] = true;
                                stack[sp++] = ni;
                            }
                        }
                    }
                }
                // 2) aplica alfa + variante (disabled = dessatura/escurece)
                int minX = crop.Width, minY = crop.Height, maxX = -1, maxY = -1;
                for (int py = 0; py < crop.Height; py++) {
                    for (int px = 0; px < crop.Width; px++) {
                        Color p = crop.GetPixel(px, py);
                        int a = bgMask[py * crop.Width + px] ? 0 : 255;
                        int rr = p.R, gg = p.G, bb = p.B;
                        if (a > 0 && (desat > 0.0 || darken > 0.0)) {
                            double lum = (rr * 0.299 + gg * 0.587 + bb * 0.114);
                            rr = (int)(rr + (lum - rr) * desat);
                            gg = (int)(gg + (lum - gg) * desat);
                            bb = (int)(bb + (lum - bb) * desat);
                            double f = 1.0 - darken;
                            rr = (int)(rr * f);
                            gg = (int)(gg * f);
                            bb = (int)(bb * f);
                            rr = Math.Max(0, Math.Min(255, rr));
                            gg = Math.Max(0, Math.Min(255, gg));
                            bb = Math.Max(0, Math.Min(255, bb));
                        }
                        outBmp.SetPixel(px, py, Color.FromArgb(a, rr, gg, bb));
                        if (a > 0) {
                            if (px < minX) minX = px;
                            if (px > maxX) maxX = px;
                            if (py < minY) minY = py;
                            if (py > maxY) maxY = py;
                        }
                    }
                }
                if (maxX < minX) { outBmp.Dispose(); return "EMPTY|" + name; }
                Rectangle tr = trim
                    ? new Rectangle(minX, minY, maxX - minX + 1, maxY - minY + 1)
                    : new Rectangle(0, 0, crop.Width, crop.Height);
                using (Bitmap outTrim = outBmp.Clone(tr, PixelFormat.Format32bppArgb)) {
                    string file = Path.Combine(outDir, name + ".png");
                    outTrim.Save(file, ImageFormat.Png);
                    return "UI|" + name + "|" + outTrim.Width + "|" + outTrim.Height;
                }
            }
        }
    }
}
"@
Add-Type -TypeDefinition $csharp -ReferencedAssemblies System.Drawing

foreach ($prop in $cfg.props) {
  $b = $prop.box
  $trim = $true
  if ($null -ne $prop.trim) { $trim = [bool]$prop.trim }
  $desat = 0.0
  if ($null -ne $prop.desaturate) { $desat = [double]$prop.desaturate }
  $darken = 0.0
  if ($null -ne $prop.darken) { $darken = [double]$prop.darken }
  $holeX = -1
  $holeY = -1
  if ($null -ne $prop.hole_from) {
    $holeX = [int]$prop.hole_from[0]
    $holeY = [int]$prop.hole_from[1]
  }
  $line = [MenuExtractor]::Extract($sheetPath, $outDir, $prop.name,
    [int]$b[0], [int]$b[1], [int]$b[2], [int]$b[3], $trim, $desat, $darken, $holeX, $holeY)
  Write-Output $line
}
