Add-Type -AssemblyName System.Drawing

$projectRoot = Split-Path -Parent $PSScriptRoot
$size = 1024
$bitmap = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$graphics = [System.Drawing.Graphics]::FromImage($bitmap)
$graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
$graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$bounds = New-Object System.Drawing.Rectangle(0, 0, $size, $size)
$background = New-Object System.Drawing.Drawing2D.LinearGradientBrush($bounds, [System.Drawing.Color]::FromArgb(255, 53, 182, 161), [System.Drawing.Color]::FromArgb(255, 12, 101, 95), 45.0)
$graphics.FillRectangle($background, $bounds)

$glow = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(15, 255, 255, 255))
$graphics.FillEllipse($glow, 605, 25, 370, 370)
$shade = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(30, 7, 63, 74))
$graphics.FillEllipse($shade, -42, 705, 500, 500)

$routePen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(230, 165, 240, 221), 24)
$routePen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
$routePen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
$graphics.DrawBezier($routePen, 205, 729, 292, 729, 315, 654, 372, 606)
$routeDot = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
$graphics.FillEllipse($routeDot, 175, 703, 54, 54)

$pinPath = New-Object System.Drawing.Drawing2D.GraphicsPath
$pinPath.StartFigure()
$pinPath.AddBezier(512, 162, 365, 162, 254, 272, 254, 414)
$pinPath.AddBezier(254, 414, 254, 581, 398, 746, 512, 862)
$pinPath.AddBezier(512, 862, 626, 746, 770, 581, 770, 414)
$pinPath.AddBezier(770, 414, 770, 272, 659, 162, 512, 162)
$pinPath.CloseFigure()
$pinBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Rectangle(250, 160, 520, 710)), [System.Drawing.Color]::White, [System.Drawing.Color]::FromArgb(255, 217, 244, 237), 35.0)
$graphics.FillPath($pinBrush, $pinPath)

$wellBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 17, 124, 115))
$graphics.FillEllipse($wellBrush, 393, 292, 238, 238)
$haloBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(46, 255, 255, 255))
$graphics.FillEllipse($haloBrush, 446, 345, 132, 132)
$centerBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
$graphics.FillEllipse($centerBrush, 483, 382, 58, 58)

$logoPath = Join-Path $projectRoot 'assets\branding\app_logo.png'
$bitmap.Save($logoPath, [System.Drawing.Imaging.ImageFormat]::Png)

$androidSizes = @{ 'mipmap-mdpi' = 48; 'mipmap-hdpi' = 72; 'mipmap-xhdpi' = 96; 'mipmap-xxhdpi' = 144; 'mipmap-xxxhdpi' = 192 }
foreach ($entry in $androidSizes.GetEnumerator()) {
    $directory = Join-Path $projectRoot "android\app\src\main\res\$($entry.Key)"
    $target = New-Object System.Drawing.Bitmap($entry.Value, $entry.Value, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $targetGraphics = [System.Drawing.Graphics]::FromImage($target)
    $targetGraphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
    $targetGraphics.DrawImage($bitmap, 0, 0, $entry.Value, $entry.Value)
    $target.Save((Join-Path $directory 'ic_launcher.png'), [System.Drawing.Imaging.ImageFormat]::Png)
    $targetGraphics.Dispose()
    $target.Dispose()
}

$iosIcons = @{
  'Icon-App-20x20@1x.png' = 20; 'Icon-App-20x20@2x.png' = 40; 'Icon-App-20x20@3x.png' = 60;
  'Icon-App-29x29@1x.png' = 29; 'Icon-App-29x29@2x.png' = 58; 'Icon-App-29x29@3x.png' = 87;
  'Icon-App-40x40@1x.png' = 40; 'Icon-App-40x40@2x.png' = 80; 'Icon-App-40x40@3x.png' = 120;
  'Icon-App-60x60@2x.png' = 120; 'Icon-App-60x60@3x.png' = 180;
  'Icon-App-76x76@1x.png' = 76; 'Icon-App-76x76@2x.png' = 152; 'Icon-App-83.5x83.5@2x.png' = 167;
  'Icon-App-1024x1024@1x.png' = 1024
}
$iosDirectory = Join-Path $projectRoot 'ios\Runner\Assets.xcassets\AppIcon.appiconset'
foreach ($entry in $iosIcons.GetEnumerator()) {
    $target = New-Object System.Drawing.Bitmap($entry.Value, $entry.Value, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $targetGraphics = [System.Drawing.Graphics]::FromImage($target)
    $targetGraphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
    $targetGraphics.DrawImage($bitmap, 0, 0, $entry.Value, $entry.Value)
    $target.Save((Join-Path $iosDirectory $entry.Key), [System.Drawing.Imaging.ImageFormat]::Png)
    $targetGraphics.Dispose()
    $target.Dispose()
}

$launchClip = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$launchGraphics = [System.Drawing.Graphics]::FromImage($launchClip)
$launchGraphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
$rounded = New-Object System.Drawing.Drawing2D.GraphicsPath
$cornerDiameter = 360
$rounded.AddArc(0, 0, $cornerDiameter, $cornerDiameter, 180, 90)
$rounded.AddArc($size - $cornerDiameter, 0, $cornerDiameter, $cornerDiameter, 270, 90)
$rounded.AddArc($size - $cornerDiameter, $size - $cornerDiameter, $cornerDiameter, $cornerDiameter, 0, 90)
$rounded.AddArc(0, $size - $cornerDiameter, $cornerDiameter, $cornerDiameter, 90, 90)
$rounded.CloseFigure()
$launchGraphics.SetClip($rounded)
$launchGraphics.DrawImage($bitmap, 0, 0, $size, $size)
$launchDirectory = Join-Path $projectRoot 'ios\Runner\Assets.xcassets\LaunchImage.imageset'
foreach ($entry in @{ 'LaunchImage.png' = 128; 'LaunchImage@2x.png' = 256; 'LaunchImage@3x.png' = 384 }.GetEnumerator()) {
    $target = New-Object System.Drawing.Bitmap($entry.Value, $entry.Value, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $targetGraphics = [System.Drawing.Graphics]::FromImage($target)
    $targetGraphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
    $targetGraphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $targetGraphics.DrawImage($launchClip, 0, 0, $entry.Value, $entry.Value)
    $target.Save((Join-Path $launchDirectory $entry.Key), [System.Drawing.Imaging.ImageFormat]::Png)
    $targetGraphics.Dispose()
    $target.Dispose()
}

$launchGraphics.Dispose()
$launchClip.Dispose()
$graphics.Dispose()
$bitmap.Dispose()
