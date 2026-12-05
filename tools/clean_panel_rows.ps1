param(
  [string]$In = "assets/ui/plan/panel.png",
  [string]$Out = "assets/ui/plan/panel_clean.png"
)
## Remove as linhas pintadas do painel de atributos (ícones + slots) preenchendo
## o interior com a própria pedra do painel (cor amostrada + leve gradiente,
## ruído e rachaduras). A moldura/ornamentos são preservados. As linhas
## dinâmicas (7 atributos) ficam sobre essa pedra, sem duplicar ícones.
Add-Type -AssemblyName System.Drawing

$root = Split-Path $PSScriptRoot -Parent

$csharp = @"
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;

public static class PanelCleaner {
    static Random rng = new Random(20261205);

    public static void Clean(string inPath, string outPath, int x, int y, int w, int h) {
        Bitmap bmp;
        using (FileStream fs = new FileStream(inPath, FileMode.Open, FileAccess.Read)) {
            using (Image tmp = Image.FromStream(fs)) {
                bmp = new Bitmap(tmp);
            }
        }
        using (bmp) {
            // cor média de uma área limpa de pedra (abaixo do ornamento do topo)
            long sr = 0, sg = 0, sb = 0; int n = 0;
            for (int py = 240; py < 290; py++)
                for (int px = 320; px < 800; px++) {
                    Color c = bmp.GetPixel(px, py);
                    sr += c.R; sg += c.G; sb += c.B; n++;
                }
            int br = (int)(sr / n), bg = (int)(sg / n), bb = (int)(sb / n);

            for (int py = y; py < y + h; py++) {
                double t = (double)(py - y) / Math.Max(1, h - 1);
                double light = 1.06 - 0.16 * t;
                for (int px = x; px < x + w; px++) {
                    int noise = rng.Next(-4, 5);
                    int r = (int)(br * light) + noise;
                    int g = (int)(bg * light) + noise;
                    int b = (int)(bb * light) + noise;
                    r = Math.Max(0, Math.Min(255, r));
                    g = Math.Max(0, Math.Min(255, g));
                    b = Math.Max(0, Math.Min(255, b));
                    // suaviza a emenda com a pedra original nas bordas
                    int edge = Math.Min(Math.Min(px - x, x + w - 1 - px),
                                        Math.Min(py - y, y + h - 1 - py));
                    double a = Math.Min(1.0, edge / 26.0);
                    if (a >= 0.999) {
                        bmp.SetPixel(px, py, Color.FromArgb(255, r, g, b));
                    } else {
                        Color o = bmp.GetPixel(px, py);
                        int rr = (int)(o.R * (1.0 - a) + r * a);
                        int gg = (int)(o.G * (1.0 - a) + g * a);
                        int bb2 = (int)(o.B * (1.0 - a) + b * a);
                        bmp.SetPixel(px, py, Color.FromArgb(255, rr, gg, bb2));
                    }
                }
            }

            // rachaduras sutis
            using (Graphics gr = Graphics.FromImage(bmp)) {
                gr.SmoothingMode = System.Drawing.Drawing2D.SmoothingMode.AntiAlias;
                for (int c = 0; c < 14; c++) {
                    int sx = x + rng.Next(0, w);
                    int sy = y + rng.Next(0, h);
                    double ang = rng.NextDouble() * Math.PI;
                    int len = rng.Next(60, 180);
                    int width = rng.Next(1, 4);
                    using (Pen pen = new Pen(Color.FromArgb(26, 18, 23, 30), width)) {
                        PointF p = new PointF(sx, sy);
                        PointF prev = p;
                        for (int seg = 0; seg < 4; seg++) {
                            ang += (rng.NextDouble() - 0.5) * 0.9;
                            p = new PointF(p.X + (float)Math.Cos(ang) * len / 4, p.Y + (float)Math.Sin(ang) * len / 4);
                            gr.DrawLine(pen, prev, p);
                            prev = p;
                        }
                    }
                }
                // vinheta suave nas bordas internas
                using (var path = new System.Drawing.Drawing2D.GraphicsPath()) {
                    path.AddRectangle(new Rectangle(x, y, w, h));
                    using (var brush = new System.Drawing.Drawing2D.PathGradientBrush(path)) {
                        brush.CenterColor = Color.FromArgb(0, 0, 0, 0);
                        brush.SurroundColors = new Color[] { Color.FromArgb(28, 5, 7, 10) };
                        gr.FillRectangle(brush, x, y, w, h);
                    }
                }
            }
            bmp.Save(outPath, ImageFormat.Png);
        }
    }
}
"@
Add-Type -TypeDefinition $csharp -ReferencedAssemblies System.Drawing

$inPath = Join-Path $root $In
$outPath = Join-Path $root $Out
if (-not (Test-Path $inPath)) { throw "missing $inPath" }
# interior: preserva moldura (x<40 / x>1075), topo (y<300) e base (y>1280)
[PanelCleaner]::Clean($inPath, $outPath, 40, 300, 1035, 1000)
"clean panel -> $Out"
