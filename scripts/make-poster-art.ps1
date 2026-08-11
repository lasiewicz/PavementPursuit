# Generates the 540x405 Channel Store poster: a simplified road-perspective
# scene (sky/grass/converging road) with the real player car sprite and the
# game's wordmark, built from the same shapes/colors as the in-game road.
#
# Run manually: powershell -File scripts\make-poster-art.ps1

Add-Type -AssemblyName System.Drawing

$imagesDir = Join-Path $PSScriptRoot "..\source\images"
if (-not (Test-Path $imagesDir)) { New-Item -ItemType Directory -Path $imagesDir -Force | Out-Null }

$W = 540
$H = 405

$bmp = New-Object System.Drawing.Bitmap($W, $H, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

function Fill-Rect {
    param($Graphics, [float]$X, [float]$Y, [float]$Width, [float]$Height, $ColorHex)
    $brush = New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml($ColorHex))
    $Graphics.FillRectangle($brush, $X, $Y, $Width, $Height)
    $brush.Dispose()
}

function Fill-Poly {
    param($Graphics, [System.Drawing.PointF[]]$Points, $ColorHex)
    $brush = New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml($ColorHex))
    $Graphics.FillPolygon($brush, $Points)
    $brush.Dispose()
}

# sky + grass
Fill-Rect $g 0 0 $W 150 "#1B1B3A"
Fill-Rect $g 0 150 $W ($H - 150) "#2E7D32"

# converging road (single perspective wedge, vanishing point at the horizon)
$horizonX = $W / 2
$horizonY = 150
$roadHalfWidthBottom = 260
$road = @(
    [System.Drawing.PointF]::new($horizonX - 14, $horizonY)
    [System.Drawing.PointF]::new($horizonX + 14, $horizonY)
    [System.Drawing.PointF]::new($horizonX + $roadHalfWidthBottom, $H)
    [System.Drawing.PointF]::new($horizonX - $roadHalfWidthBottom, $H)
)
Fill-Poly $g $road "#4A4A52"

# rumble edges
$rumbleL = @(
    [System.Drawing.PointF]::new($horizonX - 14, $horizonY)
    [System.Drawing.PointF]::new($horizonX - 8, $horizonY)
    [System.Drawing.PointF]::new($horizonX - ($roadHalfWidthBottom - 34), $H)
    [System.Drawing.PointF]::new($horizonX - $roadHalfWidthBottom, $H)
)
Fill-Poly $g $rumbleL "#E23D3D"
$rumbleR = @(
    [System.Drawing.PointF]::new($horizonX + 8, $horizonY)
    [System.Drawing.PointF]::new($horizonX + 14, $horizonY)
    [System.Drawing.PointF]::new($horizonX + $roadHalfWidthBottom, $H)
    [System.Drawing.PointF]::new($horizonX + ($roadHalfWidthBottom - 34), $H)
)
Fill-Poly $g $rumbleR "#E23D3D"

# center dashes, evenly spaced with perspective narrowing
for ($i = 0; $i -lt 6; $i++) {
    $t0 = $i / 6.0
    $t1 = $t0 + 0.06
    $y0 = $horizonY + ($H - $horizonY) * $t0 * $t0
    $y1 = $horizonY + ($H - $horizonY) * $t1 * $t1
    $w0 = 2 + 10 * $t0
    $w1 = 2 + 10 * $t1
    $dash = @(
        [System.Drawing.PointF]::new($horizonX - $w0, $y0)
        [System.Drawing.PointF]::new($horizonX + $w0, $y0)
        [System.Drawing.PointF]::new($horizonX + $w1, $y1)
        [System.Drawing.PointF]::new($horizonX - $w1, $y1)
    )
    Fill-Poly $g $dash "#F2EFEA"
}

# player car, real sprite, centered near the bottom
$carPath = Join-Path $imagesDir "player_car.png"
if (Test-Path $carPath) {
    $carImg = [System.Drawing.Image]::FromFile($carPath)
    $carW = 190
    $carH = 107
    $g.DrawImage($carImg, ($W / 2 - $carW / 2), ($H - $carH - 14), $carW, $carH)
    $carImg.Dispose()
}

# wordmark
$titleFont = New-Object System.Drawing.Font("Arial", 40, [System.Drawing.FontStyle]::Bold)
$titleBrush = New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml("#FFD966"))
$titleFormat = New-Object System.Drawing.StringFormat
$titleFormat.Alignment = [System.Drawing.StringAlignment]::Center
$g.DrawString("PAVEMENT", $titleFont, $titleBrush, (New-Object System.Drawing.RectangleF(0, 14, $W, 50)), $titleFormat)
$g.DrawString("PURSUIT", $titleFont, $titleBrush, (New-Object System.Drawing.RectangleF(0, 62, $W, 50)), $titleFormat)
$titleFont.Dispose()
$titleBrush.Dispose()

$g.Flush()

$outPath = Join-Path $imagesDir "poster.png"
$bmp.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose()
$bmp.Dispose()

Write-Host "Wrote $outPath ($W x $H)"
