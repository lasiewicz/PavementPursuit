# Generates an original rear-view sports-car sprite for the player's car -
# a coupe silhouette with a blue/purple/red tri-stripe motorsport livery.
# Deliberately NOT a real manufacturer's likeness/badge/wordmark - just the
# general stripe-livery style, drawn from scratch with System.Drawing.
#
# Run manually: powershell -File scripts\make-car-art.ps1

Add-Type -AssemblyName System.Drawing

$imagesDir = Join-Path $PSScriptRoot "..\source\images"
if (-not (Test-Path $imagesDir)) { New-Item -ItemType Directory -Path $imagesDir -Force | Out-Null }

$W = 320
$H = 180

$bmp = New-Object System.Drawing.Bitmap($W, $H, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.Clear([System.Drawing.Color]::Transparent)

function New-RoundedRectPath {
    param([float]$X, [float]$Y, [float]$Width, [float]$Height, [float]$Radius)
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $Radius * 2
    $path.AddArc($X, $Y, $d, $d, 180, 90)
    $path.AddArc($X + $Width - $d, $Y, $d, $d, 270, 90)
    $path.AddArc($X + $Width - $d, $Y + $Height - $d, $d, $d, 0, 90)
    $path.AddArc($X, $Y + $Height - $d, $d, $d, 90, 90)
    $path.CloseFigure()
    return $path
}

function Fill-RoundedRect {
    param($Graphics, [float]$X, [float]$Y, [float]$Width, [float]$Height, [float]$Radius, $ColorHex)
    $brush = New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml($ColorHex))
    $path = New-RoundedRectPath -X $X -Y $Y -Width $Width -Height $Height -Radius $Radius
    $Graphics.FillPath($brush, $path)
    $brush.Dispose()
    $path.Dispose()
}

function Fill-Poly {
    param($Graphics, [System.Drawing.PointF[]]$Points, $ColorHex)
    $brush = New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml($ColorHex))
    $Graphics.FillPolygon($brush, $Points)
    $brush.Dispose()
}

# ---- body ----
Fill-RoundedRect $g 30 55 260 110 20 "#14224D"

# ---- roof (recedes toward the top, darker) ----
Fill-RoundedRect $g 92 18 136 55 14 "#0C1733"

# ---- rear spoiler (wing sits above the roofline, small struts down to it) ----
Fill-RoundedRect $g 100 4 120 11 4 "#0A0F22"
Fill-RoundedRect $g 108 13 8 10 2 "#0A0F22"
Fill-RoundedRect $g 204 13 8 10 2 "#0A0F22"
# integrated LED strip on the underside of the wing
Fill-RoundedRect $g 132 15 56 4 2 "#FF5A45"

# ---- shoulder highlights (a hint of light catching the bodywork) ----
Fill-RoundedRect $g 32 68 30 8 4 "#2C4A8F"
Fill-RoundedRect $g 258 68 30 8 4 "#2C4A8F"

# ---- rear windshield ----
$windshield = @(
    [System.Drawing.PointF]::new(104, 66)
    [System.Drawing.PointF]::new(216, 66)
    [System.Drawing.PointF]::new(206, 40)
    [System.Drawing.PointF]::new(114, 40)
)
Fill-Poly $g $windshield "#0A0A0F"

# ---- side mirrors ----
Fill-RoundedRect $g 20 78 18 14 4 "#0C1733"
Fill-RoundedRect $g 282 78 18 14 4 "#0C1733"

# ---- tri-stripe livery across the trunk (slight slant for motion) ----
$stripeWhite = @(
    [System.Drawing.PointF]::new(45, 96)
    [System.Drawing.PointF]::new(275, 90)
    [System.Drawing.PointF]::new(275, 104)
    [System.Drawing.PointF]::new(45, 110)
)
Fill-Poly $g $stripeWhite "#F2EFEA"

$stripePurple = @(
    [System.Drawing.PointF]::new(45, 110)
    [System.Drawing.PointF]::new(275, 104)
    [System.Drawing.PointF]::new(275, 114)
    [System.Drawing.PointF]::new(45, 120)
)
Fill-Poly $g $stripePurple "#5B3FA0"

$stripeRed = @(
    [System.Drawing.PointF]::new(45, 120)
    [System.Drawing.PointF]::new(275, 114)
    [System.Drawing.PointF]::new(275, 124)
    [System.Drawing.PointF]::new(45, 130)
)
Fill-Poly $g $stripeRed "#D9333F"

# ---- tail lights ----
Fill-RoundedRect $g 40 138 34 20 6 "#FF3B30"
Fill-RoundedRect $g 246 138 34 20 6 "#FF3B30"

# ---- license plate ----
Fill-RoundedRect $g 130 148 60 22 4 "#F2EFEA"

# ---- rear bumper ----
Fill-RoundedRect $g 30 155 260 20 10 "#1E1E24"

# ---- wheels peeking out below the body ----
Fill-RoundedRect $g 20 152 30 22 6 "#0A0A0F"
Fill-RoundedRect $g 270 152 30 22 6 "#0A0A0F"

$g.Flush()

$outPath = Join-Path $imagesDir "player_car.png"
$bmp.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose()
$bmp.Dispose()

Write-Host "Wrote $outPath ($W x $H)"
