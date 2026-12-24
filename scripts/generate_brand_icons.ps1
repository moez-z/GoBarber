param([string]$SourceImage)

Add-Type -AssemblyName System.Drawing
$root = Split-Path -Parent $PSScriptRoot
$master = Join-Path $root 'assets/images/gobarber_logo.png'

function Save-BrandPng($image, $path) {
    $image.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
}

function New-BrandCanvas($image, [int]$size, [double]$scale, [bool]$white) {
    $format = if ($white) { [System.Drawing.Imaging.PixelFormat]::Format24bppRgb } else { [System.Drawing.Imaging.PixelFormat]::Format32bppArgb }
    $canvas = [System.Drawing.Bitmap]::new($size, $size, $format)
    $graphics = [System.Drawing.Graphics]::FromImage($canvas)
    try {
        if ($white) { $graphics.Clear([System.Drawing.Color]::White) }
        else { $graphics.Clear([System.Drawing.Color]::Transparent) }
        $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $side = [int][Math]::Round($size * $scale)
        $offset = [int][Math]::Floor(($size - $side) / 2)
        $graphics.DrawImage($image, $offset, $offset, $side, $side)
    } finally { $graphics.Dispose() }
    return $canvas
}

if ($SourceImage) {
    $source = [System.Drawing.Image]::FromFile((Resolve-Path -LiteralPath $SourceImage).Path)
    try {
        if ($source.Width -ne 1024 -or $source.Height -ne 1024) { throw 'Expected the supplied 1024px logo image.' }
        # Trace the pin silhouette at 4x resolution to retain its white details.
        $crop = [System.Drawing.Bitmap]::new(1456, 1800, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $path = [System.Drawing.Drawing2D.GraphicsPath]::new()
        function BrandPoint([int]$x, [int]$y) { [System.Drawing.PointF]::new(($x - 330) * 4, ($y - 290) * 4) }
        $path.AddBezier((BrandPoint 512 315), (BrandPoint 594 315), (BrandPoint 660 381), (BrandPoint 660 458))
        $path.AddBezier((BrandPoint 660 458), (BrandPoint 660 530), (BrandPoint 574 636), (BrandPoint 512 709))
        $path.AddBezier((BrandPoint 512 709), (BrandPoint 450 636), (BrandPoint 364 530), (BrandPoint 364 458))
        $path.AddBezier((BrandPoint 364 458), (BrandPoint 364 381), (BrandPoint 430 315), (BrandPoint 512 315))
        $path.CloseFigure()
        $g = [System.Drawing.Graphics]::FromImage($crop)
        try {
            $g.SetClip($path)
            $g.DrawImage($source, [System.Drawing.Rectangle]::new(0, 0, 1456, 1800), 330, 290, 364, 450, [System.Drawing.GraphicsUnit]::Pixel)
        } finally { $g.Dispose(); $path.Dispose() }
        $logo = [System.Drawing.Bitmap]::new(512, 512, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $g = [System.Drawing.Graphics]::FromImage($logo)
        try {
            $g.Clear([System.Drawing.Color]::Transparent)
            $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
            $g.DrawImage($crop, 85, 35, 342, 423)
        } finally { $g.Dispose() }
        try { Save-BrandPng $logo $master } finally { $logo.Dispose() }
    } finally { if ($crop) { $crop.Dispose() }; $source.Dispose() }
}

$image = [System.Drawing.Image]::FromFile($master)
try {
    function Write-BrandIcon($path, [int]$size, [double]$scale = 0.95) {
        $icon = New-BrandCanvas $image $size $scale $true
        try { Save-BrandPng $icon (Join-Path $root $path) } finally { $icon.Dispose() }
    }
    $android = @{ mdpi = 48; hdpi = 72; xhdpi = 96; xxhdpi = 144; xxxhdpi = 192 }
    foreach ($entry in $android.GetEnumerator()) {
        Write-BrandIcon "android/app/src/main/res/mipmap-$($entry.Key)/ic_launcher.png" $entry.Value
    }
    $foreground = New-BrandCanvas $image 432 0.72 $false
    $drawableDirectory = Join-Path $root 'android/app/src/main/res/drawable-nodpi'
    if (!(Test-Path $drawableDirectory)) { New-Item -ItemType Directory -Path $drawableDirectory | Out-Null }
    try { Save-BrandPng $foreground (Join-Path $root 'android/app/src/main/res/drawable-nodpi/brand_foreground.png') }
    finally { $foreground.Dispose() }
    foreach ($platform in @('ios', 'macos')) {
        $directory = if ($platform -eq 'ios') { 'ios/Runner/Assets.xcassets/AppIcon.appiconset' } else { 'macos/Runner/Assets.xcassets/AppIcon.appiconset' }
        $contents = Get-Content (Join-Path $root "$directory/Contents.json") -Raw | ConvertFrom-Json
        foreach ($entry in $contents.images) {
            if (!$entry.filename) { continue }
            $size = [int][Math]::Round(([double]($entry.size.Split('x')[0])) * ([double]($entry.scale.TrimEnd('x'))))
            Write-BrandIcon "$directory/$($entry.filename)" $size
        }
    }
    foreach ($size in @(192, 512)) {
        Write-BrandIcon "web/icons/Icon-$size.png" $size
        Write-BrandIcon "web/icons/Icon-maskable-$size.png" $size 0.82
    }
    Write-BrandIcon 'web/favicon.png' 32

    $pngs = @()
    foreach ($size in @(16, 32, 48, 256)) {
        $icon = New-BrandCanvas $image $size 0.95 $true
        $stream = [System.IO.MemoryStream]::new()
        try { $icon.Save($stream, [System.Drawing.Imaging.ImageFormat]::Png); $pngs += ,$stream.ToArray() }
        finally { $stream.Dispose(); $icon.Dispose() }
    }
    $file = [System.IO.File]::Create((Join-Path $root 'windows/runner/resources/app_icon.ico'))
    $writer = [System.IO.BinaryWriter]::new($file)
    try {
        $writer.Write([uint16]0); $writer.Write([uint16]1); $writer.Write([uint16]$pngs.Count)
        $offset = 6 + 16 * $pngs.Count
        $sizes = @(16, 32, 48, 256)
        for ($i = 0; $i -lt $pngs.Count; $i++) {
            $side = if ($sizes[$i] -eq 256) { 0 } else { $sizes[$i] }
            $writer.Write([byte]$side); $writer.Write([byte]$side)
            $writer.Write([byte]0); $writer.Write([byte]0)
            $writer.Write([uint16]1); $writer.Write([uint16]32)
            $writer.Write([uint32]$pngs[$i].Length); $writer.Write([uint32]$offset)
            $offset += $pngs[$i].Length
        }
        foreach ($bytes in $pngs) { $writer.Write([byte[]]$bytes) }
    } finally { $writer.Dispose(); $file.Dispose() }
} finally { $image.Dispose() }
