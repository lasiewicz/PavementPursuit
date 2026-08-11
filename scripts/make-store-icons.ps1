# Generates the required Channel Store icon set (from the existing poster
# art) and splash screens (title card, matching the in-game palette), at
# all three sizes Roku's manifest requires.
#
# Run manually: powershell -File scripts\make-store-icons.ps1

Add-Type -AssemblyName System.Drawing

$imagesDir = Join-Path $PSScriptRoot "..\source\images"
if (-not (Test-Path $imagesDir)) { New-Item -ItemType Directory -Path $imagesDir -Force | Out-Null }

function Resize-Image {
    param([string]$SourcePath, [string]$OutPath, [int]$Width, [int]$Height, $Format)
    $src = [System.Drawing.Image]::FromFile($SourcePath)
    $bmp = New-Object System.Drawing.Bitmap($Width, $Height, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.DrawImage($src, 0, 0, $Width, $Height)
    $g.Flush()
    $bmp.Save($OutPath, $Format)
    $g.Dispose()
    $bmp.Dispose()
    $src.Dispose()
    Write-Host "Wrote $OutPath ($Width x $Height)"
}

# ---- icons: FHD is exactly the existing poster size, HD/SD resized from it ----
$posterPath = Join-Path $imagesDir "poster.png"
Copy-Item $posterPath (Join-Path $imagesDir "icon_fhd.png") -Force
Write-Host "Wrote $(Join-Path $imagesDir 'icon_fhd.png') (540 x 405, copy of poster.png)"
Resize-Image -SourcePath $posterPath -OutPath (Join-Path $imagesDir "icon_hd.png") -Width 290 -Height 218 -Format ([System.Drawing.Imaging.ImageFormat]::Png)
Resize-Image -SourcePath $posterPath -OutPath (Join-Path $imagesDir "icon_sd.png") -Width 214 -Height 144 -Format ([System.Drawing.Imaging.ImageFormat]::Png)

# ---- splash screens: title card matching the in-game palette ----
function New-SplashScreen {
    param([int]$Width, [int]$Height, [string]$OutPath)

    $bmp = New-Object System.Drawing.Bitmap($Width, $Height, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

    $bgBrush = New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml("#0B0B14"))
    $g.FillRectangle($bgBrush, 0, 0, $Width, $Height)
    $bgBrush.Dispose()

    $scale = $Width / 1920.0

    $titleFont = New-Object System.Drawing.Font("Arial", (72 * $scale), [System.Drawing.FontStyle]::Bold)
    $titleBrush = New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml("#FFD966"))
    $format = New-Object System.Drawing.StringFormat
    $format.Alignment = [System.Drawing.StringAlignment]::Center
    $format.LineAlignment = [System.Drawing.StringAlignment]::Center

    $titleRect = New-Object System.Drawing.RectangleF(0, ($Height * 0.38), $Width, ($Height * 0.22))
    $g.DrawString("PAVEMENT PURSUIT", $titleFont, $titleBrush, $titleRect, $format)

    $bylineFont = New-Object System.Drawing.Font("Arial", (28 * $scale), [System.Drawing.FontStyle]::Regular)
    $bylineBrush = New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml("#E23D3D"))
    $bylineRect = New-Object System.Drawing.RectangleF(0, ($Height * 0.58), $Width, ($Height * 0.1))
    $g.DrawString("by William Lasiewicz", $bylineFont, $bylineBrush, $bylineRect, $format)

    $g.Flush()
    $bmp.Save($OutPath, [System.Drawing.Imaging.ImageFormat]::Jpeg)

    $titleFont.Dispose(); $titleBrush.Dispose()
    $bylineFont.Dispose(); $bylineBrush.Dispose()
    $g.Dispose(); $bmp.Dispose()
    Write-Host "Wrote $OutPath ($Width x $Height)"
}

New-SplashScreen -Width 1920 -Height 1080 -OutPath (Join-Path $imagesDir "splash_fhd.jpg")
New-SplashScreen -Width 1280 -Height 720 -OutPath (Join-Path $imagesDir "splash_hd.jpg")
New-SplashScreen -Width 720 -Height 480 -OutPath (Join-Path $imagesDir "splash_sd.jpg")
