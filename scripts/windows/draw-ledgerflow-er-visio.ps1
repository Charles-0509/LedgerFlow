$ErrorActionPreference = "Stop"

$desktop = [Environment]::GetFolderPath("Desktop")
$vsdxPath = Join-Path $desktop "LedgerFlow_ER.vsdx"
$pngPath = Join-Path $desktop "LedgerFlow_ER.png"

$visio = New-Object -ComObject Visio.Application
$visio.Visible = $false

$doc = $visio.Documents.Add("")
$page = $visio.ActivePage
$page.Name = "LedgerFlow ER"
$page.PageSheet.CellsU("PageWidth").FormulaU = "26 in"
$page.PageSheet.CellsU("PageHeight").FormulaU = "16 in"
$page.PageSheet.CellsU("DrawingScale").FormulaU = "1 in"
$page.PageSheet.CellsU("PageScale").FormulaU = "1 in"

function Set-ShapeStyle {
  param(
    [object]$Shape,
    [double]$LineWeight = 2.25,
    [double]$FontSize = 14,
    [bool]$NoFill = $false,
    [bool]$NoLine = $false
  )

  if ($NoLine) {
    $Shape.CellsU("LinePattern").FormulaU = "0"
  } else {
    $Shape.CellsU("LinePattern").FormulaU = "1"
    $Shape.CellsU("LineWeight").FormulaU = "$LineWeight pt"
    $Shape.CellsU("LineColor").FormulaU = "RGB(0,0,0)"
  }

  if ($NoFill) {
    $Shape.CellsU("FillPattern").FormulaU = "0"
  } else {
    $Shape.CellsU("FillPattern").FormulaU = "1"
    $Shape.CellsU("FillForegnd").FormulaU = "RGB(255,255,255)"
  }

  $Shape.CellsU("Char.Size").FormulaU = "$FontSize pt"
  $Shape.CellsU("Para.HorzAlign").FormulaU = "1"
  $Shape.CellsU("VerticalAlign").FormulaU = "1"
}

function Add-TextBox {
  param(
    [string]$Text,
    [double]$Cx,
    [double]$Cy,
    [double]$W,
    [double]$H,
    [double]$FontSize = 14
  )

  $shape = $page.DrawRectangle($Cx - $W / 2, $Cy - $H / 2, $Cx + $W / 2, $Cy + $H / 2)
  $shape.Text = $Text
  Set-ShapeStyle -Shape $shape -FontSize $FontSize -NoFill $true -NoLine $true
  return $shape
}

function Add-Entity {
  param(
    [string]$Name,
    [double]$Cx,
    [double]$Cy
  )

  $w = 2.8
  $h = 0.95
  $shape = $page.DrawRectangle($Cx - $w / 2, $Cy - $h / 2, $Cx + $w / 2, $Cy + $h / 2)
  $shape.Text = $Name
  Set-ShapeStyle -Shape $shape -LineWeight 2.5 -FontSize 16
  return @{
    Shape = $shape
    X = $Cx
    Y = $Cy
    W = $w
    H = $h
  }
}

function Add-Oval {
  param(
    [string]$Text,
    [double]$Cx,
    [double]$Cy,
    [double]$W = 1.55,
    [double]$H = 0.7
  )

  $shape = $page.DrawOval($Cx - $W / 2, $Cy - $H / 2, $Cx + $W / 2, $Cy + $H / 2)
  $shape.Text = $Text
  Set-ShapeStyle -Shape $shape -LineWeight 2.25 -FontSize 12.5
  return @{
    Shape = $shape
    X = $Cx
    Y = $Cy
    W = $W
    H = $H
  }
}

function Get-RectBoundary {
  param(
    [double]$Cx,
    [double]$Cy,
    [double]$W,
    [double]$H,
    [double]$Tx,
    [double]$Ty
  )

  $dx = $Tx - $Cx
  $dy = $Ty - $Cy
  if ([Math]::Abs($dx) -lt 0.0001 -and [Math]::Abs($dy) -lt 0.0001) {
    return @($Cx, $Cy)
  }
  $scale = [Math]::Max([Math]::Abs($dx) / ($W / 2), [Math]::Abs($dy) / ($H / 2))
  return @(($Cx + ($dx / $scale)), ($Cy + ($dy / $scale)))
}

function Get-OvalBoundary {
  param(
    [double]$Cx,
    [double]$Cy,
    [double]$W,
    [double]$H,
    [double]$Tx,
    [double]$Ty
  )

  $dx = $Tx - $Cx
  $dy = $Ty - $Cy
  if ([Math]::Abs($dx) -lt 0.0001 -and [Math]::Abs($dy) -lt 0.0001) {
    return @($Cx, $Cy)
  }
  $a = $W / 2
  $b = $H / 2
  $scale = 1 / [Math]::Sqrt(($dx * $dx) / ($a * $a) + ($dy * $dy) / ($b * $b))
  return @(($Cx + ($dx * $scale)), ($Cy + ($dy * $scale)))
}

function Add-Line {
  param(
    [double]$X1,
    [double]$Y1,
    [double]$X2,
    [double]$Y2,
    [double]$Weight = 2.25
  )

  $line = $page.DrawLine($X1, $Y1, $X2, $Y2)
  Set-ShapeStyle -Shape $line -LineWeight $Weight -FontSize 10 -NoFill $true
  $line.SendToBack()
  return $line
}

function Add-Attribute {
  param(
    [hashtable]$Entity,
    [string]$Text,
    [double]$Cx,
    [double]$Cy
  )

  $oval = Add-Oval -Text $Text -Cx $Cx -Cy $Cy
  $ovalX = [double]$oval["X"]
  $ovalY = [double]$oval["Y"]
  $ovalW = [double]$oval["W"]
  $ovalH = [double]$oval["H"]
  $entityX = [double]$Entity["X"]
  $entityY = [double]$Entity["Y"]
  $entityW = [double]$Entity["W"]
  $entityH = [double]$Entity["H"]

  $from = Get-OvalBoundary -Cx $ovalX -Cy $ovalY -W $ovalW -H $ovalH -Tx $entityX -Ty $entityY
  $to = Get-RectBoundary -Cx $entityX -Cy $entityY -W $entityW -H $entityH -Tx $ovalX -Ty $ovalY
  Add-Line -X1 $($from[0]) -Y1 $($from[1]) -X2 $($to[0]) -Y2 $($to[1]) | Out-Null
  $oval["Shape"].BringToFront()
}

function Add-Diamond {
  param(
    [string]$Text,
    [double]$Cx,
    [double]$Cy
  )

  $w = 2.35
  $h = 1.15
  $top = @($Cx, ($Cy + ($h / 2)))
  $right = @(($Cx + ($w / 2)), $Cy)
  $bottom = @($Cx, ($Cy - ($h / 2)))
  $left = @(($Cx - ($w / 2)), $Cy)

  Add-Line -X1 $($top[0]) -Y1 $($top[1]) -X2 $($right[0]) -Y2 $($right[1]) -Weight 2.5 | Out-Null
  Add-Line -X1 $($right[0]) -Y1 $($right[1]) -X2 $($bottom[0]) -Y2 $($bottom[1]) -Weight 2.5 | Out-Null
  Add-Line -X1 $($bottom[0]) -Y1 $($bottom[1]) -X2 $($left[0]) -Y2 $($left[1]) -Weight 2.5 | Out-Null
  Add-Line -X1 $($left[0]) -Y1 $($left[1]) -X2 $($top[0]) -Y2 $($top[1]) -Weight 2.5 | Out-Null
  Add-TextBox -Text $Text -Cx $Cx -Cy $Cy -W 1.3 -H 0.45 -FontSize 15 | Out-Null

  return @{
    X = $Cx
    Y = $Cy
    W = $w
    H = $h
    Left = $left
    Right = $right
    Top = $top
    Bottom = $bottom
  }
}

function Add-Cardinality {
  param(
    [string]$Text,
    [double]$Cx,
    [double]$Cy
  )

  Add-TextBox -Text $Text -Cx $Cx -Cy $Cy -W 0.35 -H 0.28 -FontSize 14 | Out-Null
}

function Connect-Entity-Diamond {
  param(
    [hashtable]$Entity,
    [hashtable]$Diamond,
    [string]$Cardinality,
    [double]$LabelX,
    [double]$LabelY
  )

  $entityX = [double]$Entity["X"]
  $entityY = [double]$Entity["Y"]
  $entityW = [double]$Entity["W"]
  $entityH = [double]$Entity["H"]
  $diamondX = [double]$Diamond["X"]
  $diamondY = [double]$Diamond["Y"]
  $diamondW = [double]$Diamond["W"]
  $diamondH = [double]$Diamond["H"]

  $entityPoint = Get-RectBoundary -Cx $entityX -Cy $entityY -W $entityW -H $entityH -Tx $diamondX -Ty $diamondY
  $diamondPoint = Get-RectBoundary -Cx $diamondX -Cy $diamondY -W $diamondW -H $diamondH -Tx $entityX -Ty $entityY
  Add-Line -X1 $($entityPoint[0]) -Y1 $($entityPoint[1]) -X2 $($diamondPoint[0]) -Y2 $($diamondPoint[1]) | Out-Null
  Add-Cardinality -Text $Cardinality -Cx $LabelX -Cy $LabelY
}

# Title and legend
Add-TextBox -Text "LedgerFlow 记账系统 E-R 图" -Cx 13 -Cy 15.55 -W 6 -H 0.45 -FontSize 18 | Out-Null

# Entities
$user = Add-Entity -Name "用户" -Cx 13 -Cy 10.55
$profile = Add-Entity -Name "用户财务设置" -Cx 13 -Cy 14.0
$account = Add-Entity -Name "账户" -Cx 4.5 -Cy 6.75
$category = Add-Entity -Name "收支分类" -Cx 21.5 -Cy 6.75
$budget = Add-Entity -Name "月度预算" -Cx 4.5 -Cy 11.45
$record = Add-Entity -Name "记账记录" -Cx 13 -Cy 2.85

# Attributes
Add-Attribute -Entity $user -Text "用户ID(PK)" -Cx 10.3 -Cy 12.05
Add-Attribute -Entity $user -Text "用户名" -Cx 10.35 -Cy 9.3
Add-Attribute -Entity $user -Text "密码哈希" -Cx 15.7 -Cy 12.05
Add-Attribute -Entity $user -Text "昵称" -Cx 15.65 -Cy 9.3
Add-Attribute -Entity $user -Text "状态" -Cx 13 -Cy 9.05

Add-Attribute -Entity $profile -Text "设置ID(PK)" -Cx 9.9 -Cy 14.9
Add-Attribute -Entity $profile -Text "默认预算" -Cx 12.05 -Cy 15.15
Add-Attribute -Entity $profile -Text "默认货币" -Cx 14.25 -Cy 15.15
Add-Attribute -Entity $profile -Text "默认账户" -Cx 16.45 -Cy 14.9

Add-Attribute -Entity $account -Text "账户ID(PK)" -Cx 1.25 -Cy 8.55
Add-Attribute -Entity $account -Text "账户名称" -Cx 4.5 -Cy 8.65
Add-Attribute -Entity $account -Text "账户类型" -Cx 1.25 -Cy 6.75
Add-Attribute -Entity $account -Text "余额" -Cx 1.55 -Cy 4.95
Add-Attribute -Entity $account -Text "是否默认" -Cx 4.5 -Cy 4.85

Add-Attribute -Entity $category -Text "分类ID(PK)" -Cx 18.25 -Cy 9.75
Add-Attribute -Entity $category -Text "分类名称" -Cx 21.5 -Cy 9.85
Add-Attribute -Entity $category -Text "收支类型" -Cx 24.75 -Cy 9.75
Add-Attribute -Entity $category -Text "图标" -Cx 24.45 -Cy 6.75
Add-Attribute -Entity $category -Text "颜色" -Cx 24.45 -Cy 4.95

Add-Attribute -Entity $budget -Text "预算ID(PK)" -Cx 1.3 -Cy 12.95
Add-Attribute -Entity $budget -Text "预算月份" -Cx 4.5 -Cy 13.15
Add-Attribute -Entity $budget -Text "预算金额" -Cx 7.55 -Cy 12.95

Add-Attribute -Entity $record -Text "记录ID(PK)" -Cx 9.55 -Cy 1.95
Add-Attribute -Entity $record -Text "收支类型" -Cx 11.65 -Cy 1.2
Add-Attribute -Entity $record -Text "金额" -Cx 13.6 -Cy 1.2
Add-Attribute -Entity $record -Text "记账日期" -Cx 15.8 -Cy 1.95
Add-Attribute -Entity $record -Text "备注" -Cx 16.6 -Cy 3.55

# Relationships
$rProfile = Add-Diamond -Text "配置" -Cx 13 -Cy 12.25
$rOwn = Add-Diamond -Text "拥有" -Cx 8.6 -Cy 8.45
$rDefine = Add-Diamond -Text "定义" -Cx 17.4 -Cy 8.45
$rBudget = Add-Diamond -Text "设置" -Cx 8.6 -Cy 11.45
$rCreate = Add-Diamond -Text "创建" -Cx 13 -Cy 6.7
$rAccountRecord = Add-Diamond -Text "产生" -Cx 8.6 -Cy 4.55
$rCategoryRecord = Add-Diamond -Text "归类" -Cx 17.4 -Cy 4.55

Connect-Entity-Diamond -Entity $user -Diamond $rProfile -Cardinality "1" -LabelX 13.3 -LabelY 11.25
Connect-Entity-Diamond -Entity $profile -Diamond $rProfile -Cardinality "1" -LabelX 13.3 -LabelY 13.25

Connect-Entity-Diamond -Entity $user -Diamond $rOwn -Cardinality "1" -LabelX 11.15 -LabelY 9.5
Connect-Entity-Diamond -Entity $account -Diamond $rOwn -Cardinality "n" -LabelX 6.45 -LabelY 7.45

Connect-Entity-Diamond -Entity $user -Diamond $rDefine -Cardinality "1" -LabelX 14.85 -LabelY 9.5
Connect-Entity-Diamond -Entity $category -Diamond $rDefine -Cardinality "n" -LabelX 19.55 -LabelY 7.45

Connect-Entity-Diamond -Entity $user -Diamond $rBudget -Cardinality "1" -LabelX 11.15 -LabelY 11.8
Connect-Entity-Diamond -Entity $budget -Diamond $rBudget -Cardinality "n" -LabelX 6.45 -LabelY 11.8

Connect-Entity-Diamond -Entity $user -Diamond $rCreate -Cardinality "1" -LabelX 13.35 -LabelY 8.6
Connect-Entity-Diamond -Entity $record -Diamond $rCreate -Cardinality "n" -LabelX 13.35 -LabelY 4.3

Connect-Entity-Diamond -Entity $account -Diamond $rAccountRecord -Cardinality "1" -LabelX 6.5 -LabelY 5.85
Connect-Entity-Diamond -Entity $record -Diamond $rAccountRecord -Cardinality "n" -LabelX 10.95 -LabelY 3.85

Connect-Entity-Diamond -Entity $category -Diamond $rCategoryRecord -Cardinality "1" -LabelX 19.5 -LabelY 5.85
Connect-Entity-Diamond -Entity $record -Diamond $rCategoryRecord -Cardinality "n" -LabelX 15.05 -LabelY 3.85

# Explanation box
$legend = "说明：矩形=实体，椭圆=属性，菱形=联系；用户-财务设置为1:1，其余联系均为1:n；当前系统不存在m:n联系。"
Add-TextBox -Text $legend -Cx 13 -Cy 0.35 -W 15.8 -H 0.35 -FontSize 10.5 | Out-Null

$doc.SaveAs($vsdxPath)
$page.Export($pngPath)
$doc.Close()
$visio.Quit()

Write-Host "Created: $vsdxPath"
Write-Host "Created: $pngPath"
