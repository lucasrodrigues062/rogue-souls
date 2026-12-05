param(
  [Parameter(Mandatory = $true)][string]$Config
)
## Extrai props (colunas, braseiros, entulho...) do tileset pintado para
## assets/props/ com alfa. Config: sheet, out_dir, props[{name, box[x,y,w,h]}].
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

public static class PropExtractor {
    static Color bg;
    const double T0 = 14.0;
    const double T1 = 70.0;

    public static string Extract(string sheetPath, string outDir, string name,
                                 int x, int y, int w, int h) {
        using (Bitmap sheet = new Bitmap(sheetPath)) {
            bg = sheet.GetPixel(2, 2);
            Rectangle r = new Rectangle(x, y, w, h);
            r.Intersect(new Rectangle(0, 0, sheet.Width, sheet.Height));
            if (r.Width <= 0 || r.Height <= 0) return "EMPTY|" + name;
            using (Bitmap crop = sheet.Clone(r, PixelFormat.Format32bppArgb)) {
                Bitmap outBmp = new Bitmap(crop.Width, crop.Height, PixelFormat.Format32bppArgb);
                int minX = crop.Width, minY = crop.Height, maxX = -1, maxY = -1;
                for (int py = 0; py < crop.Height; py++) {
                    for (int px = 0; px < crop.Width; px++) {
                        Color p = crop.GetPixel(px, py);
                        double d = Math.Sqrt(
                            Math.Pow(p.R - bg.R, 2) + Math.Pow(p.G - bg.G, 2) + Math.Pow(p.B - bg.B, 2));
                        int a;
                        if (d >= T1) a = 255;
                        else if (d <= T0) a = 0;
                        else a = (int)((d - T0) / (T1 - T0) * 255.0);
                        outBmp.SetPixel(px, py, Color.FromArgb(a, p.R, p.G, p.B));
                        if (a > 16) {
                            if (px < minX) minX = px;
                            if (px > maxX) maxX = px;
                            if (py < minY) minY = py;
                            if (py > maxY) maxY = py;
                        }
                    }
                }
                if (maxX < minX) { outBmp.Dispose(); return "EMPTY|" + name; }
                Rectangle tr = new Rectangle(minX, minY, maxX - minX + 1, maxY - minY + 1);
                using (Bitmap trimmed = outBmp.Clone(tr, PixelFormat.Format32bppArgb)) {
                    string file = Path.Combine(outDir, name + ".png");
                    trimmed.Save(file, ImageFormat.Png);
                    return "PROP|" + name + "|" + trimmed.Width + "|" + trimmed.Height;
                }
            }
        }
    }
}
"@
Add-Type -TypeDefinition $csharp -ReferencedAssemblies System.Drawing

foreach ($prop in $cfg.props) {
  $b = $prop.box
  $line = [PropExtractor]::Extract($sheetPath, $outDir, $prop.name, [int]$b[0], [int]$b[1], [int]$b[2], [int]$b[3])
  Write-Output $line
}
