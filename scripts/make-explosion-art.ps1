# Generates a layered starburst explosion sprite (jagged outer burst,
# orange mid layer, bright core) for the crash effect. Drawn from scratch,
# animated at runtime via scale + opacity (see UpdateCrashExplosion in
# GameScene.brs), not a sprite sheet.
#
# Run manually: powershell -File scripts\make-explosion-art.ps1

Add-Type -AssemblyName System.Drawing

$imagesDir = Join-Path $PSScriptRoot "..\source\images"
if (-not (Test-Path $imagesDir)) { New-Item -ItemType Directory -Path $imagesDir -Force | Out-Null }

$W = 300
$H = 300
$cx = $W / 2
$cy = $H / 2

$bmp = New-Object System.Drawing.Bitmap($W, $H, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.Clear([System.Drawing.Color]::Transparent)

function New-StarPoints {
    param([double]$CenterX, [double]$CenterY, [int]$Spikes, [double]$OuterR, [double]$InnerR, [double]$RotationDeg = 0)
    $points = New-Object System.Collections.Generic.List[System.Drawing.PointF]
    $total = $Spikes * 2
    for ($i = 0; $i -lt $total; $i++) {
        $angle = (360.0 / $total) * $i + $RotationDeg
        $rad = $angle * [Math]::PI / 180.0
        if ($i % 2 -eq 0) { $r = $OuterR } else { $r = $InnerR }
        $x = $CenterX + [Math]::Cos($rad) * $r
        $y = $CenterY + [Math]::Sin($rad) * $r
        $points.Add([System.Drawing.PointF]::new($x, $y))
    }
    return $points.ToArray()
}

function Fill-Poly {
    param($Graphics, [System.Drawing.PointF[]]$Points, $ColorHex)
    $brush = New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml($ColorHex))
    $Graphics.FillPolygon($brush, $Points)
    $brush.Dispose()
}

function Fill-Circle {
    param($Graphics, [double]$CenterX, [double]$CenterY, [double]$Radius, $ColorHex)
    $brush = New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml($ColorHex))
    $Graphics.FillEllipse($brush, $CenterX - $Radius, $CenterY - $Radius, $Radius * 2, $Radius * 2)
    $brush.Dispose()
}

# outer jagged burst (deep red-orange)
$outerStar = New-StarPoints -CenterX $cx -CenterY $cy -Spikes 10 -OuterR 145 -InnerR 70 -RotationDeg 0
Fill-Poly $g $outerStar "#D9333F"

# secondary burst rotated for a denser jagged silhouette
$outerStar2 = New-StarPoints -CenterX $cx -CenterY $cy -Spikes 8 -OuterR 125 -InnerR 60 -RotationDeg 22
Fill-Poly $g $outerStar2 "#FF6B35"

# mid layer
Fill-Circle $g $cx $cy 78 "#FF9B3D"

# bright core
Fill-Circle $g $cx $cy 46 "#FFE873"
Fill-Circle $g $cx $cy 22 "#FFF7DE"

$g.Flush()

$outPath = Join-Path $imagesDir "explosion.png"
$bmp.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose()
$bmp.Dispose()

Write-Host "Wrote $outPath ($W x $H)"
