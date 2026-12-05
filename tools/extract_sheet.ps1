param(
  [Parameter(Mandatory = $true)][string]$Config
)
## Pipeline de extraÃ§Ã£o das folhas pintadas (estilo Hades) -> frames PNG com
## alfa + manifesto de animaÃ§Ãµes.
## Uso: powershell -File tools/extract_sheet.ps1 -Config tools/pipelines/barbaro.json
## A config define: class_id, sheet, out_dir, manifest, units_per_px, animations
## (name, fps, loop, boxes [[x,y,w,h], ...]).
Add-Type -AssemblyName System.Drawing

$root = Split-Path $PSScriptRoot -Parent
$cfg = Get-Content $Config -Raw | ConvertFrom-Json

$csharp = @"
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Collections.Generic;

public static class SheetPipeline {
    static Color bg;
    const double T0 = 14.0;
    const double T1 = 70.0;

    static Bitmap KeyAndTrim(Bitmap src) {
        Bitmap outBmp = new Bitmap(src.Width, src.Height, PixelFormat.Format32bppArgb);
        int minX = src.Width, minY = src.Height, maxX = -1, maxY = -1;
        for (int y = 0; y < src.Height; y++) {
            for (int x = 0; x < src.Width; x++) {
                Color p = src.GetPixel(x, y);
                double d = Math.Sqrt(
                    Math.Pow(p.R - bg.R, 2) + Math.Pow(p.G - bg.G, 2) + Math.Pow(p.B - bg.B, 2));
                int a;
                if (d >= T1) a = 255;
                else if (d <= T0) a = 0;
                else a = (int)((d - T0) / (T1 - T0) * 255.0);
                // remove linhas de grade/cinza neutro da folha (borda clara)
                int maxc = Math.Max(p.R, Math.Max(p.G, p.B));
                int minc = Math.Min(p.R, Math.Min(p.G, p.B));
                int lum = (p.R + p.G + p.B) / 3;
                if (maxc - minc < 10 && lum > 88 && lum < 145) a = 0;
                outBmp.SetPixel(x, y, Color.FromArgb(a, p.R, p.G, p.B));
                if (a > 16) {
                    if (x < minX) minX = x;
                    if (x > maxX) maxX = x;
                    if (y < minY) minY = y;
                    if (y > maxY) maxY = y;
                }
            }
        }
        // remove linhas/colunas de grade (muitos pixels cinza na linha toda)
        for (int y = 0; y < src.Height; y++) {
            int gray = 0;
            for (int x = 0; x < src.Width; x++) {
                Color p = outBmp.GetPixel(x, y);
                int mx = Math.Max(p.R, Math.Max(p.G, p.B));
                int mn = Math.Min(p.R, Math.Min(p.G, p.B));
                int lum = (p.R + p.G + p.B) / 3;
                if (p.A > 0 && (mx - mn) < 12 && lum > 70 && lum < 185) gray++;
            }
            if (gray > src.Width * 0.55) {
                for (int x = 0; x < src.Width; x++) {
                    Color p = outBmp.GetPixel(x, y);
                    int mx = Math.Max(p.R, Math.Max(p.G, p.B));
                    int mn = Math.Min(p.R, Math.Min(p.G, p.B));
                    if ((mx - mn) < 16) outBmp.SetPixel(x, y, Color.FromArgb(0, p.R, p.G, p.B));
                }
            }
        }
        for (int x = 0; x < src.Width; x++) {
            int gray = 0;
            for (int y = 0; y < src.Height; y++) {
                Color p = outBmp.GetPixel(x, y);
                int mx = Math.Max(p.R, Math.Max(p.G, p.B));
                int mn = Math.Min(p.R, Math.Min(p.G, p.B));
                int lum = (p.R + p.G + p.B) / 3;
                if (p.A > 0 && (mx - mn) < 12 && lum > 70 && lum < 185) gray++;
            }
            if (gray > src.Height * 0.55) {
                for (int y = 0; y < src.Height; y++) {
                    Color p = outBmp.GetPixel(x, y);
                    int mx = Math.Max(p.R, Math.Max(p.G, p.B));
                    int mn = Math.Min(p.R, Math.Min(p.G, p.B));
                    if ((mx - mn) < 16) outBmp.SetPixel(x, y, Color.FromArgb(0, p.R, p.G, p.B));
                }
            }
        }
        RemoveEdgeSlivers(outBmp);
        minX = src.Width; minY = src.Height; maxX = -1; maxY = -1;
        for (int y = 0; y < src.Height; y++) {
            for (int x = 0; x < src.Width; x++) {
                if (outBmp.GetPixel(x, y).A > 16) {
                    if (x < minX) minX = x;
                    if (x > maxX) maxX = x;
                    if (y < minY) minY = y;
                    if (y > maxY) maxY = y;
                }
            }
        }
        if (maxX < minX) { outBmp.Dispose(); return null; }
        Rectangle r = new Rectangle(minX, minY, maxX - minX + 1, maxY - minY + 1);
        Bitmap trimmed = outBmp.Clone(r, PixelFormat.Format32bppArgb);
        outBmp.Dispose();
        return trimmed;
    }

    // Detecta os frames de uma linha por colunas com conteudo + gaps.
    public static int[] DetectCenters(string sheetPath, int y0, int y1, int x0, int x1,
                                      int count, double thresh) {
        using (Bitmap sheet = new Bitmap(sheetPath)) {
            Color b = sheet.GetPixel(2, 2);
            int span = x1 - x0;
            double[] weight = new double[span];
            for (int x = 0; x < span; x++) {
                int c = 0;
                for (int y = y0; y <= y1; y++) {
                    Color p = sheet.GetPixel(x0 + x, y);
                    double d = Math.Sqrt(
                        Math.Pow(p.R - b.R, 2) + Math.Pow(p.G - b.G, 2) + Math.Pow(p.B - b.B, 2));
                    if (d > thresh) c++;
                }
                weight[x] = c;
            }
            int seg = (int)Math.Ceiling((double)span / Math.Max(count, 1));
            int[] centers = new int[count];
            for (int i = 0; i < count; i++) {
                int s = i * seg;
                int e = Math.Min(span, s + seg);
                double sum = 0.0, wsum = 0.0;
                for (int x = s; x < e; x++) { sum += x * weight[x]; wsum += weight[x]; }
                centers[i] = (wsum > 0.0) ? x0 + (int)(sum / wsum) : x0 + (s + e) / 2;
            }
            return centers;
        }
    }

    // Remove componentes pequenos encostados nas bordas esquerda/direita
    // (restos de frames vizinhos nas folhas com efeitos largos).
    static void RemoveEdgeSlivers(Bitmap bmp) {
        int w = bmp.Width;
        int h = bmp.Height;
        int total = 0;
        for (int y = 0; y < h; y++)
            for (int x = 0; x < w; x++)
                if (bmp.GetPixel(x, y).A > 16) total++;
        if (total == 0) return;
        bool[] visited = new bool[w * h];
        int[] stack = new int[w * h];
        for (int sy = 0; sy < h; sy++) {
            for (int sx = 0; sx < w; sx++) {
                int start = sy * w + sx;
                if (visited[start]) continue;
                visited[start] = true;
                if (bmp.GetPixel(sx, sy).A <= 16) continue;
                int sp = 0;
                stack[sp++] = start;
                int count = 0;
                bool touchL = false;
                bool touchR = false;
                int firstIdx = -1;
                while (sp > 0) {
                    int cur = stack[--sp];
                    if (firstIdx < 0) firstIdx = cur;
                    count++;
                    int x = cur % w;
                    int y = cur / w;
                    if (x == 0) touchL = true;
                    if (x == w - 1) touchR = true;
                    int[] nx = { x - 1, x + 1, x, x };
                    int[] ny = { y, y, y - 1, y + 1 };
                    for (int k = 0; k < 4; k++) {
                        int px = nx[k];
                        int py = ny[k];
                        if (px < 0 || py < 0 || px >= w || py >= h) continue;
                        int ni = py * w + px;
                        if (visited[ni]) continue;
                        visited[ni] = true;
                        if (bmp.GetPixel(px, py).A > 16) stack[sp++] = ni;
                    }
                }
                if ((touchL || touchR) && count < total * 0.2) {
                    // recolhe o componente para zerar (preserva o primeiro idx)
                    sp = 0;
                    stack[sp++] = firstIdx;
                    bool[] seen = new bool[w * h];
                    seen[firstIdx] = true;
                    while (sp > 0) {
                        int cur = stack[--sp];
                        int x = cur % w;
                        int y = cur / w;
                        Color p = bmp.GetPixel(x, y);
                        bmp.SetPixel(x, y, Color.FromArgb(0, p.R, p.G, p.B));
                        int[] nx = { x - 1, x + 1, x, x };
                        int[] ny = { y, y, y - 1, y + 1 };
                        for (int k = 0; k < 4; k++) {
                            int px = nx[k];
                            int py = ny[k];
                            if (px < 0 || py < 0 || px >= w || py >= h) continue;
                            int ni = py * w + px;
                            if (seen[ni]) continue;
                            seen[ni] = true;
                            if (bmp.GetPixel(px, py).A > 16) stack[sp++] = ni;
                        }
                    }
                }
            }
        }
    }
    public static string Extract(string sheetPath, string outDir, string anim,
                                 int[][] boxes, int[][] erases, int fps, bool loop) {
        using (Bitmap sheet = new Bitmap(sheetPath)) {
            bg = sheet.GetPixel(2, 2);
            List<Bitmap> frames = new List<Bitmap>();
            foreach (int[] b in boxes) {
                Rectangle r = new Rectangle(b[0], b[1], b[2], b[3]);
                r.Intersect(new Rectangle(0, 0, sheet.Width, sheet.Height));
                if (r.Width <= 0 || r.Height <= 0) continue;
                using (Bitmap crop = sheet.Clone(r, PixelFormat.Format32bppArgb)) {
                    // apaga restos de poses vizinhas que caem dentro da caixa
                    if (erases != null) {
                        foreach (int[] e in erases) {
                            Rectangle er = new Rectangle(e[0], e[1], e[2], e[3]);
                            er.Intersect(r);
                            if (er.Width <= 0 || er.Height <= 0) continue;
                            Rectangle local = new Rectangle(er.X - r.X, er.Y - r.Y, er.Width, er.Height);
                            using (Graphics g = Graphics.FromImage(crop)) {
                                using (SolidBrush br = new SolidBrush(bg)) {
                                    g.FillRectangle(br, local);
                                }
                            }
                        }
                    }
                    Bitmap f = KeyAndTrim(crop);
                    if (f != null) frames.Add(f);
                }
            }
            if (frames.Count == 0) return "EMPTY|" + anim;
            int maxW = 0, maxH = 0;
            foreach (Bitmap f in frames) {
                if (f.Width > maxW) maxW = f.Width;
                if (f.Height > maxH) maxH = f.Height;
            }
            int pad = 6;
            int cw = maxW + pad * 2;
            int ch = maxH + pad * 2;
            if (!Directory.Exists(outDir)) Directory.CreateDirectory(outDir);
            for (int i = 0; i < frames.Count; i++) {
                using (Bitmap canvas = new Bitmap(cw, ch, PixelFormat.Format32bppArgb)) {
                    using (Graphics g = Graphics.FromImage(canvas)) {
                        g.CompositingMode = System.Drawing.Drawing2D.CompositingMode.SourceOver;
                        int dx = (cw - frames[i].Width) / 2;
                        int dy = ch - pad - frames[i].Height;
                        g.DrawImage(frames[i], dx, dy);
                    }
                    canvas.Save(Path.Combine(outDir, anim + "_" + i.ToString("00") + ".png"), ImageFormat.Png);
                }
                frames[i].Dispose();
            }
            return "ANIM|" + anim + "|" + cw + "|" + ch + "|" + frames.Count + "|" + fps + "|" + (loop ? "loop" : "once");
        }
    }
}
"@
Add-Type -TypeDefinition $csharp -ReferencedAssemblies System.Drawing

$sheetPath = Join-Path $root $cfg.sheet
$outDir = Join-Path $root $cfg.out_dir
$manifestPath = Join-Path $root $cfg.manifest

$result = @{}
foreach ($anim in $cfg.animations) {
  $eraseArrays = New-Object 'System.Collections.Generic.List[int[]]'
  if ($anim.erase) {
    foreach ($e in $anim.erase) {
      $eraseArrays.Add([int[]]@([int]$e[0], [int]$e[1], [int]$e[2], [int]$e[3]))
    }
  }
  $boxArrays = New-Object 'System.Collections.Generic.List[int[]]'
  if ($anim.rows) {
    $r = $anim.rows
    $thresh = 110.0
    if ($r.thresh) { $thresh = [double]$r.thresh }
    $frameW = 140
    if ($r.frame_w) { $frameW = [int]$r.frame_w }
    $insetY = 4
    $boxesX = @()
    if ($r.step) {
      for ($i = 0; $i -lt [int]$r.count; $i++) {
        $boxesX += [int]([int]$r.x0 + $i * [int]$r.step)
      }
    } else {
      $centers = [SheetPipeline]::DetectCenters($sheetPath, [int]$r.y0, [int]$r.y1, [int]$r.x0, [int]$r.x1, [int]$r.count, $thresh)
      foreach ($cx in $centers) {
        $boxesX += [int]([int]$cx - [int]($frameW / 2))
      }
    }
    foreach ($bx in $boxesX) {
      if ($bx -lt [int]$r.x0) { $bx = [int]$r.x0 }
      if ($bx + $frameW -gt [int]$r.x1) { $bx = [int]$r.x1 - $frameW }
      $boxArrays.Add([int[]]@($bx, ([int]$r.y0 + $insetY), $frameW, ([int]($r.y1 - $r.y0) - 2 * $insetY)))
    }
  } else {
    foreach ($b in $anim.boxes) {
      $boxArrays.Add([int[]]@([int]$b[0], [int]$b[1], [int]$b[2], [int]$b[3]))
    }
  }
  $line = [SheetPipeline]::Extract($sheetPath, $outDir, $anim.name, $boxArrays.ToArray(), $eraseArrays.ToArray(), [int]$anim.fps, [bool]$anim.loop)
  Write-Output $line
  if ($line -like "ANIM|*") {
    $parts = $line.Split("|")
    $frames = @()
    for ($i = 0; $i -lt [int]$parts[4]; $i++) {
      $rel = $cfg.out_dir.Replace("\", "/") + "/" + ("{0}_{1:d2}.png" -f $parts[1], $i)
      $frames += ("res://" + $rel)
    }
    $result[$parts[1]] = @{
      fps    = [int]$parts[5]
      loop   = ($parts[6] -eq "loop")
      canvas = @([int]$parts[2], [int]$parts[3])
      frames = $frames
    }
  }
}

$manifestDir = Split-Path $manifestPath -Parent
if (-not (Test-Path $manifestDir)) { New-Item -ItemType Directory -Path $manifestDir | Out-Null }
$manifestData = @{
  class_id     = $cfg.class_id
  units_per_px = [double]$cfg.units_per_px
  animations   = $result
}
$manifestData | ConvertTo-Json -Depth 6 | Set-Content -Path $manifestPath -Encoding UTF8
"manifest -> $manifestPath"




