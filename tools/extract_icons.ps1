param(
  [Parameter(Mandatory = $true)][string]$Config
)
## Extrai ícones (crest/passiva/3 skills/ultimate) das folhas de ícones para
## assets/icons/classes e assets/icons/skills, com alfa. Config: sheets[] com
## path + classes (4 por folha, 6 colunas por linha).
Add-Type -AssemblyName System.Drawing

$root = Split-Path $PSScriptRoot -Parent
$cfg = Get-Content $Config -Raw | ConvertFrom-Json
$slots = @("crest", "passive", "s1", "s2", "s3", "ult")

$csharp = @"
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;

public static class IconExtractor {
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
                    if (!Directory.Exists(outDir)) Directory.CreateDirectory(outDir);
                    string file = Path.Combine(outDir, name + ".png");
                    trimmed.Save(file, ImageFormat.Png);
                    return "ICON|" + name + "|" + trimmed.Width + "|" + trimmed.Height;
                }
            }
        }
    }
}
"@
Add-Type -TypeDefinition $csharp -ReferencedAssemblies System.Drawing

$manifest = @{}
foreach ($sheet in $cfg.sheets) {
  $sheetPath = Join-Path $root $sheet.path
  $bmp = [System.Drawing.Bitmap]::new($sheetPath)
  $sheetW = $bmp.Width
  $sheetH = $bmp.Height
  $bmp.Dispose()
  $cols = [int]$cfg.columns
  $rows = [int]$sheet.rows
  $cellW = [int]($sheetW / $cols)
  $cellH = [int]($sheetH / $rows)
  for ($ri = 0; $ri -lt $sheet.classes.Count; $ri++) {
    $classId = [string]$sheet.classes[$ri]
    $entry = @{}
    for ($ci = 0; $ci -lt $cols; $ci++) {
      $slot = $slots[$ci]
      $x = $ci * $cellW
      $y = $ri * $cellH
      if ($slot -eq "crest") {
        $outDir = Join-Path $root "$($cfg.out_dir)/classes"
      } else {
        $outDir = Join-Path $root "$($cfg.out_dir)/skills"
      }
      $name = "${classId}_${slot}"
      $line = [IconExtractor]::Extract($sheetPath, $outDir, $name, $x, $y, $cellW, $cellH)
      Write-Output $line
      if ($line -like "ICON|*") {
        $rel = if ($slot -eq "crest") { "$($cfg.out_dir)/classes/${name}.png" } else { "$($cfg.out_dir)/skills/${name}.png" }
        $entry[$slot] = "res://" + $rel
      }
    }
    $manifest[$classId] = $entry
  }
}

$manifestPath = Join-Path $root $cfg.manifest
$manifestDir = Split-Path $manifestPath -Parent
if (-not (Test-Path $manifestDir)) { New-Item -ItemType Directory -Path $manifestDir | Out-Null }
@{ classes = $manifest } | ConvertTo-Json -Depth 6 | Set-Content $manifestPath -Encoding UTF8
"manifest -> $manifestPath"
