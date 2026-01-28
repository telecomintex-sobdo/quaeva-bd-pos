Add-Type -AssemblyName System.Drawing

function Create-Icon([int]$size) {
    $bmp = New-Object System.Drawing.Bitmap($size, $size)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'
    
    # Green background
    $brush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 34, 197, 94))
    $g.FillRectangle($brush, 0, 0, $size, $size)
    
    # White cart rectangle
    $whiteBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
    $cartX = [math]::Floor($size * 0.25)
    $cartY = [math]::Floor($size * 0.3)
    $cartW = [math]::Floor($size * 0.5)
    $cartH = [math]::Floor($size * 0.3)
    $g.FillRectangle($whiteBrush, $cartX, $cartY, $cartW, $cartH)
    
    # Cart handle
    $handleW = [math]::Floor($size * 0.15)
    $g.FillRectangle($whiteBrush, $cartX - $handleW, $cartY, $handleW, [math]::Floor($cartH * 0.6))
    
    # Wheels
    $wheelR = [math]::Max(2, [math]::Floor($size * 0.04))
    $g.FillEllipse($whiteBrush, $cartX + [math]::Floor($cartW * 0.2) - $wheelR, $cartY + $cartH - $wheelR, 2*$wheelR, 2*$wheelR)
    $g.FillEllipse($whiteBrush, $cartX + [math]::Floor($cartW * 0.8) - $wheelR, $cartY + $cartH - $wheelR, 2*$wheelR, 2*$wheelR)
    
    # POS text
    $font = New-Object System.Drawing.Font('Arial', [math]::Max(8, [math]::Floor($size * 0.15)), [System.Drawing.FontStyle]::Bold)
    $textSize = $g.MeasureString('POS', $font)
    $textX = [math]::Floor(($size - $textSize.Width) / 2)
    $textY = $cartY + $cartH + [math]::Floor($size * 0.05)
    $g.DrawString('POS', $font, $whiteBrush, $textX, $textY)
    
    return $bmp
}

# Android icons
$androidPath = "c:\Users\islam\OneDrive\Sobdo's POS\android\app\src\main\res"
$sizes = @{'mipmap-mdpi'=48; 'mipmap-hdpi'=72; 'mipmap-xhdpi'=96; 'mipmap-xxhdpi'=144; 'mipmap-xxxhdpi'=192}
foreach ($folder in $sizes.Keys) {
    $size = $sizes[$folder]
    $icon = Create-Icon $size
    $folderPath = Join-Path $androidPath $folder
    New-Item -ItemType Directory -Path $folderPath -Force | Out-Null
    $icon.Save((Join-Path $folderPath 'ic_launcher.png'), [System.Drawing.Imaging.ImageFormat]::Png)
    $sizeStr = "$size`x$size"
    Write-Host "Created Android icon: $folder ($sizeStr)"
}

# iOS icons
$iosPath = "c:\Users\islam\OneDrive\Sobdo's POS\ios\Runner\Assets.xcassets\AppIcon.appiconset"
$iosSizes = @(
    @('Icon-App-20x20@1x.png', 20), @('Icon-App-20x20@2x.png', 40), @('Icon-App-20x20@3x.png', 60),
    @('Icon-App-29x29@1x.png', 29), @('Icon-App-29x29@2x.png', 58), @('Icon-App-29x29@3x.png', 87),
    @('Icon-App-40x40@1x.png', 40), @('Icon-App-40x40@2x.png', 80), @('Icon-App-40x40@3x.png', 120),
    @('Icon-App-60x60@2x.png', 120), @('Icon-App-60x60@3x.png', 180),
    @('Icon-App-76x76@1x.png', 76), @('Icon-App-76x76@2x.png', 152),
    @('Icon-App-83.5x83.5@2x.png', 167), @('Icon-App-1024x1024@1x.png', 1024)
)
foreach ($item in $iosSizes) {
    $filename = $item[0]
    $size = $item[1]
    $icon = Create-Icon $size
    $icon.Save((Join-Path $iosPath $filename), [System.Drawing.Imaging.ImageFormat]::Png)
    $sizeStr = "$size`x$size"
    Write-Host "Created iOS icon: $filename ($sizeStr)"
}

Write-Host "All icons created successfully!"
