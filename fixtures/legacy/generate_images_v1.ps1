param(
    [string]$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path,
    [switch]$ForceLegacyOverwrite
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

if (-not $ForceLegacyOverwrite -and (Test-Path (Join-Path $RepoRoot 'fixtures\images\products\101-1.png'))) {
    throw 'Legacy generator would overwrite optimized assets. Use the new fixtures/generate_images.ps1 or pass -ForceLegacyOverwrite explicitly.'
}

$imagesRoot = Join-Path $RepoRoot 'fixtures\images'
$productsDir = Join-Path $imagesRoot 'products'
$categoriesDir = Join-Path $imagesRoot 'categories'
$bannersDir = Join-Path $imagesRoot 'banners'
New-Item -ItemType Directory -Path $productsDir, $categoriesDir, $bannersDir -Force | Out-Null

function New-Color([string]$hex) {
    return [System.Drawing.ColorTranslator]::FromHtml($hex)
}

function New-Brush([string]$hex) {
    return New-Object System.Drawing.SolidBrush((New-Color $hex))
}

function New-Font([float]$size, [bool]$bold = $false) {
    $style = if ($bold) { [System.Drawing.FontStyle]::Bold } else { [System.Drawing.FontStyle]::Regular }
    return New-Object System.Drawing.Font('Microsoft YaHei', $size, $style, [System.Drawing.GraphicsUnit]::Pixel)
}

function Draw-RoundedRect($graphics, $brush, [float]$x, [float]$y, [float]$w, [float]$h, [float]$r) {
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $r * 2
    $path.AddArc($x, $y, $d, $d, 180, 90)
    $path.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $path.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $path.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $path.CloseFigure()
    $graphics.FillPath($brush, $path)
    $path.Dispose()
}

function Draw-ProductIllustration($graphics, [int]$categoryId, [float]$cx, [float]$cy) {
    $dark = New-Brush '#3B3B3B'
    $light = New-Brush '#FFFFFF'
    $accent = New-Brush '#F6C453'
    switch ($categoryId) {
        6 {
            Draw-RoundedRect $graphics $light ($cx - 120) ($cy - 150) 240 300 18
            $graphics.FillRectangle($dark, $cx - 90, $cy - 100, 180, 8)
            $graphics.FillRectangle($dark, $cx - 90, $cy - 70, 180, 8)
            $graphics.FillRectangle($dark, $cx - 90, $cy - 40, 150, 8)
            $graphics.FillRectangle($dark, $cx - 90, $cy - 10, 180, 8)
            $graphics.FillRectangle($dark, $cx - 90, $cy + 20, 130, 8)
            $graphics.FillRectangle($accent, $cx - 90, $cy - 150, 26, 300)
        }
        1 {
            Draw-RoundedRect $graphics $light ($cx - 110) ($cy - 150) 220 300 34
            $graphics.FillEllipse($dark, $cx - 45, $cy - 100, 90, 90)
            $graphics.FillEllipse($light, $cx - 25, $cy - 80, 50, 50)
            Draw-RoundedRect $graphics $accent ($cx - 60) ($cy + 30) 120 34 14
            $graphics.FillEllipse($dark, $cx - 10, $cy + 85, 20, 20)
        }
        2 {
            $pts = @(
                [System.Drawing.PointF]::new($cx - 130, $cy - 100),
                [System.Drawing.PointF]::new($cx - 50, $cy - 145),
                [System.Drawing.PointF]::new($cx + 50, $cy - 145),
                [System.Drawing.PointF]::new($cx + 130, $cy - 100),
                [System.Drawing.PointF]::new($cx + 70, $cy - 60),
                [System.Drawing.PointF]::new($cx + 70, $cy + 145),
                [System.Drawing.PointF]::new($cx - 70, $cy + 145),
                [System.Drawing.PointF]::new($cx - 70, $cy - 60)
            )
            $graphics.FillPolygon($light, $pts)
            $graphics.FillRectangle($accent, $cx - 70, $cy + 90, 140, 18)
        }
        3 {
            Draw-RoundedRect $graphics $light ($cx - 120) ($cy - 120) 240 240 28
            $graphics.FillEllipse($light, $cx + 40, $cy - 80, 130, 130)
            $graphics.FillEllipse($accent, $cx + 75, $cy - 45, 60, 60)
            Draw-RoundedRect $graphics $dark ($cx - 70) ($cy - 160) 140 50 18
            Draw-RoundedRect $graphics $accent ($cx - 105) ($cy + 135) 210 18 9
        }
        4 {
            Draw-RoundedRect $graphics $light ($cx - 100) ($cy - 110) 200 250 26
            $graphics.FillEllipse($dark, $cx - 65, $cy - 70, 130, 130)
            $graphics.FillEllipse($accent, $cx - 35, $cy - 40, 70, 70)
            Draw-RoundedRect $graphics $dark ($cx - 85) ($cy - 165) 170 46 16
        }
        5 {
            Draw-RoundedRect $graphics $light ($cx - 85) ($cy - 155) 170 250 24
            Draw-RoundedRect $graphics $accent ($cx - 65) ($cy - 195) 130 55 14
            $graphics.FillRectangle($dark, $cx - 55, $cy - 40, 110, 10)
            $graphics.FillRectangle($dark, $cx - 55, $cy - 15, 80, 10)
            Draw-RoundedRect $graphics $dark ($cx - 55) ($cy + 115) 110 26 10
        }
    }
    $dark.Dispose(); $light.Dispose(); $accent.Dispose()
}

$categories = @(
    @{ id = 1; slug = 'digital'; name = '数码电子'; start = 107; colorA = '#4A90D9'; colorB = '#D6EAF8' },
    @{ id = 2; slug = 'apparel'; name = '服饰鞋包'; start = 113; colorA = '#E58E8E'; colorB = '#FCE8E8' },
    @{ id = 3; slug = 'home'; name = '家居生活'; start = 119; colorA = '#4F9D8A'; colorB = '#E2F2ED' },
    @{ id = 4; slug = 'food'; name = '食品饮料'; start = 125; colorA = '#D99A3D'; colorB = '#FFF1D6' },
    @{ id = 5; slug = 'beauty'; name = '美妆个护'; start = 131; colorA = '#C66A9E'; colorB = '#F8E3F0' },
    @{ id = 6; slug = 'stationery'; name = '文具办公'; start = 101; colorA = '#7A6FC2'; colorB = '#ECE9FA' }
)

$productNames = @{
    101 = '横线笔记本'; 102 = '按动中性笔'; 103 = '活页文件夹'; 104 = '帆布笔袋'; 105 = '桌面收纳盒'; 106 = '复古手账本'
    107 = '真无线蓝牙耳机'; 108 = '20000mAh 移动电源'; 109 = '机械键盘'; 110 = '无线静音鼠标'; 111 = 'USB-C 快充数据线'; 112 = '桌面蓝牙音箱'
    113 = '纯棉圆领 T 恤'; 114 = '轻便帆布鞋'; 115 = '休闲双肩包'; 116 = '针织开衫'; 117 = '棒球帽'; 118 = '纯棉中筒袜'
    119 = '陶瓷马克杯'; 120 = '香薰蜡烛'; 121 = '抱枕套'; 122 = '桌面台灯'; 123 = '棉麻收纳篮'; 124 = '玻璃冷水壶'
    125 = '挂耳咖啡'; 126 = '冻干草莓'; 127 = '山核桃仁'; 128 = '茉莉花茶'; 129 = '燕麦曲奇'; 130 = '鲜炖银耳羹'
    131 = '氨基酸洗面奶'; 132 = '保湿面霜'; 133 = '丝绒哑光口红'; 134 = '护手霜'; 135 = '化妆棉'; 136 = '便携化妆镜'
}

$productCategory = @{}
foreach ($c in $categories) {
    for ($i = 0; $i -lt 6; $i++) {
        $productCategory[$c.start + $i] = $c
    }
}

function New-GradientBitmap([int]$width, [int]$height, [string]$colorA, [string]$colorB) {
    $bmp = New-Object System.Drawing.Bitmap($width, $height)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    $rect = New-Object System.Drawing.Rectangle(0, 0, $width, $height)
    $brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush($rect, (New-Color $colorA), (New-Color $colorB), 45)
    $g.FillRectangle($brush, $rect)
    $brush.Dispose()
    return @{ Bitmap = $bmp; Graphics = $g }
}

$titleFont = New-Font 34 $true
$subFont = New-Font 20 $false
$smallFont = New-Font 16 $false
$whiteBrush = New-Brush '#FFFFFF'
$darkBrush = New-Brush '#242424'
$mutedBrush = New-Brush '#555555'

foreach ($c in $categories) {
    $item = New-GradientBitmap 240 240 $c.colorA $c.colorB
    $g = $item.Graphics
    $bmp = $item.Bitmap
    $g.FillEllipse($whiteBrush, 48, 34, 144, 144)
    Draw-ProductIllustration $g ([int]$c.id) 120 112
    $g.FillRectangle((New-Brush $c.colorA), 0, 186, 240, 54)
    $fmt = New-Object System.Drawing.StringFormat
    $fmt.Alignment = [System.Drawing.StringAlignment]::Center
    $fmt.LineAlignment = [System.Drawing.StringAlignment]::Center
    $g.DrawString($c.name, $subFont, $whiteBrush, (New-Object System.Drawing.RectangleF(0, 186, 240, 54)), $fmt)
    $bmp.Save((Join-Path $categoriesDir ($c.slug + '.png')), [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bmp.Dispose(); $fmt.Dispose()
}

foreach ($id in 101..136) {
    $name = $productNames[$id]
    $cat = $productCategory[$id]
    for ($variant = 1; $variant -le 2; $variant++) {
        $item = New-GradientBitmap 640 640 $cat.colorB $cat.colorA
        $g = $item.Graphics
        $bmp = $item.Bitmap
        $g.FillEllipse($whiteBrush, 110, 70, 420, 420)
        Draw-ProductIllustration $g ([int]$cat.id) 320 270
        $bandColor = if ($variant -eq 1) { '#FFFFFF' } else { '#F7F3EC' }
        $band = New-Brush $bandColor
        $g.FillRectangle($band, 0, 500, 640, 140)
        $band.Dispose()
        $nameBrush = if ($variant -eq 1) { $darkBrush } else { $darkBrush }
        $g.DrawString($name, $titleFont, $nameBrush, 40, 520)
        $label = if ($variant -eq 1) { $cat.name + ' · 商品封面' } else { $cat.name + ' · 细节展示' }
        $g.DrawString($label, $smallFont, $mutedBrush, 42, 576)
        $g.DrawString(('#' + $id), $smallFont, (New-Brush $cat.colorA), 548, 540)
        $suffix = if ($variant -eq 1) { '-1' } else { '-2' }
        $bmp.Save((Join-Path $productsDir ($id.ToString() + $suffix + '.png')), [System.Drawing.Imaging.ImageFormat]::Png)
        $g.Dispose(); $bmp.Dispose()
    }
}

$banners = @(
    @{ file = 'banner-1.png'; title = '拾光优选 · 新客特惠'; sub = '横线笔记本 A5 单本 ¥3.50 起'; colorA = '#3E5C76'; colorB = '#A7C7E7' },
    @{ file = 'banner-2.png'; title = '特惠推荐'; sub = '精选好物，限时好价'; colorA = '#B34A3C'; colorB = '#F2C6A0' },
    @{ file = 'banner-3.png'; title = '一站买全'; sub = '文具与日用，一次备齐'; colorA = '#3D7A68'; colorB = '#C7E8DA' }
)
foreach ($b in $banners) {
    $item = New-GradientBitmap 1200 420 $b.colorB $b.colorA
    $g = $item.Graphics
    $bmp = $item.Bitmap
    $g.FillEllipse($whiteBrush, 760, -80, 520, 520)
    $cat = @{ id = 6; colorA = $b.colorA; colorB = $b.colorB } | ForEach-Object { $_ }
    Draw-ProductIllustration $g 6 940 210
    $whiteBrush2 = New-Brush '#FFFFFF'
    $g.DrawString($b.title, (New-Font 58 $true), $whiteBrush2, 70, 110)
    $g.DrawString($b.sub, (New-Font 28 $false), $whiteBrush2, 74, 210)
    $g.DrawString('SHIGUANG SELECT', (New-Font 18 $false), $whiteBrush2, 76, 290)
    $whiteBrush2.Dispose()
    $bmp.Save((Join-Path $bannersDir $b.file), [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bmp.Dispose()
}

$titleFont.Dispose(); $subFont.Dispose(); $smallFont.Dispose()
$whiteBrush.Dispose(); $darkBrush.Dispose(); $mutedBrush.Dispose()

$manifestRows = @()
foreach ($c in $categories) {
    $manifestRows += [pscustomobject][ordered]@{
        path = "/images/categories/$($c.slug).png"
        type = 'category'
        related_id = $c.id
        description = "$($c.name)分类图标"
        source = '原创生成脚本 fixtures/generate_images.ps1'
        license = '项目原创，仅用于 Amall 课程演示'
    }
}
foreach ($id in 101..136) {
    $name = $productNames[$id]
    $cat = $productCategory[$id]
    $manifestRows += [pscustomobject][ordered]@{
        path = "/images/products/$id-1.png"
        type = 'product'
        related_id = $id
        description = "$name 封面"
        source = '原创生成脚本 fixtures/generate_images.ps1'
        license = '项目原创，仅用于 Amall 课程演示'
    }
    $manifestRows += [pscustomobject][ordered]@{
        path = "/images/products/$id-2.png"
        type = 'product'
        related_id = $id
        description = "$name 细节图"
        source = '原创生成脚本 fixtures/generate_images.ps1'
        license = '项目原创，仅用于 Amall 课程演示'
    }
}
for ($i = 0; $i -lt $banners.Count; $i++) {
    $b = $banners[$i]
    $relatedId = if ($i -eq 0) { 101 } elseif ($i -eq 1) { 1 } else { 3 }
    $manifestRows += [pscustomobject][ordered]@{
        path = "/images/banners/$($b.file)"
        type = 'banner'
        related_id = $relatedId
        description = "$($b.title) 轮播图"
        source = '原创生成脚本 fixtures/generate_images.ps1'
        license = '项目原创，仅用于 Amall 课程演示'
    }
}
$manifestPath = Join-Path $imagesRoot 'manifest.csv'
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
Write-Output "MANIFEST=$manifestPath ROWS=$($manifestRows.Count)"

$productCount = (Get-ChildItem -LiteralPath $productsDir -Filter '*.png').Count
$categoryCount = (Get-ChildItem -LiteralPath $categoriesDir -Filter '*.png').Count
$bannerCount = (Get-ChildItem -LiteralPath $bannersDir -Filter '*.png').Count
Write-Output "PRODUCT_IMAGES=$productCount CATEGORY_IMAGES=$categoryCount BANNER_IMAGES=$bannerCount"
