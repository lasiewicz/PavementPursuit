# Generates rear-view traffic-car sprites for opponent cars - same
# silhouette family as the player's car (source/images/player_car.png) but
# solid-colored, no livery stripe, so they read as distinct at a glance.
#
# Run manually: powershell -File scripts\make-traffic-car-art.ps1

Add-Type -AssemblyName System.Drawing

$imagesDir = Join-Path $PSScriptRoot "..\source\images"
if (-not (Test-Path $imagesDir)) { New-Item -ItemType Directory -Path $imagesDir -Force | Out-Null }

$W = 320
$H = 180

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

function Get-DarkenedHex {
    param([string]$Hex, [double]$Factor)
    $c = [System.Drawing.ColorTranslator]::FromHtml($Hex)
    $r = [int]($c.R * $Factor)
    $gC = [int]($c.G * $Factor)
    $b = [int]($c.B * $Factor)
    return "#{0:X2}{1:X2}{2:X2}" -f $r, $gC, $b
}

function New-TrafficCar {
    param([string]$BodyColor, [string]$OutName)

    $roofColor = Get-DarkenedHex -Hex $BodyColor -Factor 0.45
    $shoulderColor = Get-DarkenedHex -Hex $BodyColor -Factor 0.8

    $bmp = New-Object System.Drawing.Bitmap($W, $H, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.Clear([System.Drawing.Color]::Transparent)

    # body
    Fill-RoundedRect $g 30 55 260 110 20 $BodyColor
    # roof
    Fill-RoundedRect $g 92 18 136 55 14 $roofColor
    # shoulder highlights
    Fill-RoundedRect $g 32 68 30 8 4 $shoulderColor
    Fill-RoundedRect $g 258 68 30 8 4 $shoulderColor
    # rear windshield
    $windshield = @(
        [System.Drawing.PointF]::new(104, 66)
        [System.Drawing.PointF]::new(216, 66)
        [System.Drawing.PointF]::new(206, 40)
        [System.Drawing.PointF]::new(114, 40)
    )
    Fill-Poly $g $windshield "#0A0A0F"
    # side mirrors
    Fill-RoundedRect $g 20 78 18 14 4 $roofColor
    Fill-RoundedRect $g 282 78 18 14 4 $roofColor
    # tail lights
    Fill-RoundedRect $g 40 138 34 20 6 "#FF3B30"
    Fill-RoundedRect $g 246 138 34 20 6 "#FF3B30"
    # license plate
    Fill-RoundedRect $g 130 148 60 22 4 "#F2EFEA"
    # rear bumper
    Fill-RoundedRect $g 30 155 260 20 10 "#1E1E24"
    # wheels peeking out below the body
    Fill-RoundedRect $g 20 152 30 22 6 "#0A0A0F"
    Fill-RoundedRect $g 270 152 30 22 6 "#0A0A0F"

    $g.Flush()

    $outPath = Join-Path $imagesDir $OutName
    $bmp.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose()
    $bmp.Dispose()
    Write-Host "Wrote $outPath"
}

# same order/hues as m.opponentColors in GameScene.brs
New-TrafficCar -BodyColor "#FFD966" -OutName "car_gold.png"
New-TrafficCar -BodyColor "#6FE28A" -OutName "car_green.png"
New-TrafficCar -BodyColor "#F98FA6" -OutName "car_pink.png"
New-TrafficCar -BodyColor "#8FB8F9" -OutName "car_blue.png"
