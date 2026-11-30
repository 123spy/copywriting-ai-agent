$ErrorActionPreference = "Stop"

$scriptRoot = $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($scriptRoot)) {
    $scriptRoot = Join-Path (Get-Location) "tools"
}
$root = Split-Path -Parent $scriptRoot
$outDir = Join-Path $root "docs\presentation"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

$pptPath = Join-Path $outDir "Copywriting-AI-Agent-项目讲解_PIGUIQA参考风格.pptx"
$notesPath = Join-Path $outDir "Copywriting-AI-Agent-20分钟讲稿_PIGUIQA参考风格.md"

$slides = @(
    @{
        Title = "Copywriting AI Agent"
        Subtitle = "基于 StateGraph 与 RAG 的内容平台文案创作系统"
        Body = @(
            "面向小红书、抖音图文、公众号等内容平台",
            "从用户 brief 自动生成文案、视觉提示词、图片和审核反馈",
            "Spring Boot 3 / Spring AI Alibaba / PGVector / React"
        )
        Notes = "第 1 页开场。用 1 分钟说明项目定位：它不是简单调用大模型，而是面向内容平台的端到端文案创作系统。强调核心链路包括需求解析、RAG 召回、文案生成、图片生成、审核返修与结果落库。"
    },
    @{
        Title = "问题提出：内容生成不是一次模型调用"
        Body = @(
            "用户输入通常不结构化：平台、受众、语气、卖点和额外约束混在一起",
            "不同内容平台有明显风格差异，直接生成容易出现平台风格错配",
            "可发布内容通常需要策划、文案、视觉、审核多个环节协作",
            "生成结果需要可保存、可追踪、可复用，而不是只在页面展示一次"
        )
        Bottom = @("输入散", "平台差异", "多环节", "可追踪")
        Notes = "第 2 页讲问题背景。重点说：这个系统解决的是内容生产流程工程化，而不是把输入塞给模型。这里可以举例：小红书需要真实分享感，公众号更强调结构和论证，抖音图文需要强开头和转化节奏。"
    },
    @{
        Title = "方法框架：系统整体流程"
        Body = @(
            "前端提交内容 brief，主后端创建项目并启动 StateGraph 工作流",
            "工作流并行执行内容策划和知识召回，再进入文案生成与视觉生成",
            "图片生成结果上传 COS，文案、评分和图片 URL 持久化到 MySQL",
            "前端展示文案、图片、审核评分和策略信息"
        )
        Diagram = "overall"
        Notes = "第 3 页是整体框架重点页，建议讲 3 分钟。按图从左到右讲：React 前端、Spring Boot 主服务、StateGraph 工作流、PGVector、MySQL/COS、前端结果展示。"
    },
    @{
        Title = "工作流模型：StateGraph 多节点编排"
        Body = @(
            "ParseRequirementNode：把用户输入解析为结构化需求",
            "PlanNode 与 RetrieveNode 并行：一边规划内容，一边召回知识",
            "GenerateDraftNode、GenerateVisualPromptNode、GenerateImageNode 负责生成主体结果",
            "ReviewNode 根据评分决定结束或触发 Revise 节点局部返修"
        )
        Diagram = "workflow"
        Bottom = @("解析", "策划+召回", "生成", "审核", "返修/完成")
        Notes = "第 4 页讲 StateGraph。重点强调节点拆分的价值：职责清晰、可以并行、可以观察每一步，也方便后续替换某个 Agent 或增加节点。"
    },
    @{
        Title = "RAG 设计：平台知识库如何进入生成链路"
        Body = @(
            "知识文档按平台组织：xiaohongshu / douyin / wechat",
            "文档类型包括 rules、title-templates、cta-templates、visual-templates、copy-cases",
            "MarkdownSplitter 按标题层级切块，保留 headingPath 与 knowledgeType",
            "检索时按 platform 过滤，减少跨平台语料污染"
        )
        Diagram = "rag"
        Notes = "第 5 页讲 RAG。强调不是把文档简单塞进去，而是按平台和知识类型结构化。metadata 对召回质量很重要。"
    },
    @{
        Title = "Agent 分工：从需求到内容的角色拆解"
        Body = @(
            "RequirementAgent：抽取平台、主题、受众、语气、卖点、目标和约束",
            "PlannerAgent：制定内容角度、开头策略、结构建议和 CTA 策略",
            "CopywriterAgent：生成标题、开头钩子、正文和 CTA，并支持局部重写",
            "VisualPromptAgent：生成图像模型可用的场景、构图、风格和 prompt",
            "ReviewerAgent：对标题、正文、视觉提示词和整体质量评分"
        )
        Diagram = "agents"
        Notes = "第 6 页讲 Agent 分工。这里可以说明为什么拆这么多 Agent：每一步 prompt 更聚焦，输出结构更稳定，也便于调试。"
    },
    @{
        Title = "实验展示：一次生成结果包含哪些内容"
        Body = @(
            "输入：平台、主题、目标人群、语气风格、产品信息、补充要求",
            "输出：标题、开头钩子、正文、CTA",
            "视觉：图片提示词与生成图片 URL",
            "审核：标题分、正文分、视觉分、整体分和反馈意见",
            "落库：content_project、content_result、project_image"
        )
        Diagram = "result"
        Notes = "第 7 页讲演示内容。建议现场打开前端页面，展示生成表单和结果区，特别是图片预览和审核评分。也可以打开数据库表说明结果确实被保存。"
    },
    @{
        Title = "总结与改进：从项目原型到稳定系统"
        Body = @(
            "已实现：多 Agent 工作流、RAG 知识召回、图片生成、审核返修、结果持久化",
            "已修复：StateGraph 最终结果 Map 转模型失败、返修等待过久、前端未展示图片",
            "后续优化 1：生成任务异步化，前端使用轮询或 SSE 查看进度",
            "后续优化 2：记录每个节点耗时、输入摘要、输出摘要和异常",
            "后续优化 3：Prompt 版本管理与 MCP 工具按 Agent 精细启用"
        )
        Bottom = @("工作流", "RAG", "持久化", "可观测", "异步化")
        Notes = "第 8 页总结。前半部分讲项目亮点，后半部分讲真实调试中发现的问题和下一步。建议最后强调：这个项目的核心价值是把 AI 内容生成变成可编排、可追踪、可落库的工程系统。"
    }
)

function Set-TextStyle($shape, $fontSize, $bold = $false, $color = 0x111111) {
    $range = $shape.TextFrame.TextRange
    $range.Font.NameFarEast = "Microsoft YaHei"
    $range.Font.Name = "Aptos"
    $range.Font.Size = $fontSize
    $range.Font.Bold = [int]$bold
    $range.Font.Color.RGB = $color
}

function Add-TextBox($slide, $text, $left, $top, $width, $height, $fontSize, $bold = $false, $color = 0x111111, $align = 1) {
    $shape = $slide.Shapes.AddTextbox(1, $left, $top, $width, $height)
    $shape.TextFrame.TextRange.Text = [string]$text
    $shape.TextFrame.MarginLeft = 0
    $shape.TextFrame.MarginRight = 0
    $shape.TextFrame.MarginTop = 0
    $shape.TextFrame.MarginBottom = 0
    Set-TextStyle $shape $fontSize $bold $color
    $shape.TextFrame.TextRange.ParagraphFormat.Alignment = $align
    return $shape
}

function Add-Title($slide, $title) {
    Add-TextBox $slide $title 39 31 850 48 23 $true 0x000000 | Out-Null
    $line = $slide.Shapes.AddLine(39, 88, 922, 88)
    $line.Line.ForeColor.RGB = 0xD6DADE
    $line.Line.Weight = 1
}

function Add-Bullets($slide, $items, $left = 60, $top = 116, $width = 820, $height = 170) {
    $text = ($items | ForEach-Object { "• " + $_ }) -join "`r"
    $shape = Add-TextBox $slide $text $left $top $width $height 17 $false 0x404A55
    $shape.TextFrame.TextRange.ParagraphFormat.SpaceAfter = 8
    return $shape
}

function Add-BottomTags($slide, $tags) {
    $count = $tags.Count
    if ($count -eq 0) { return }
    $gap = 36
    $boxW = [Math]::Min(190, (820 - ($count - 1) * $gap) / $count)
    $x = (960 - ($count * $boxW + ($count - 1) * $gap)) / 2
    for ($i = 0; $i -lt $count; $i++) {
        $box = $slide.Shapes.AddShape(1, $x + $i * ($boxW + $gap), 454, $boxW, 36)
        $box.Fill.ForeColor.RGB = @(0xE8F4F7, 0xEEF7E9, 0xFFF4D8, 0x007C89, 0xEAF0FF)[$i % 5]
        $box.Line.Visible = 0
        $box.TextFrame.TextRange.Text = $tags[$i]
        Set-TextStyle $box 13 $true @(0x007C89, 0x4B9A35, 0xA56A00, 0xFFFFFF, 0x264E86)[$i % 5]
        $box.TextFrame.TextRange.ParagraphFormat.Alignment = 2
    }
}

function Add-Node($slide, $text, $x, $y, $w, $h, $fill, $color = 0x111111) {
    $box = $slide.Shapes.AddShape(5, $x, $y, $w, $h)
    $box.Fill.ForeColor.RGB = $fill
    $box.Line.ForeColor.RGB = 0x9AA7B2
    $box.TextFrame.TextRange.Text = $text
    Set-TextStyle $box 13 $true $color
    $box.TextFrame.TextRange.ParagraphFormat.Alignment = 2
    return $box
}

function Add-Arrow($slide, $x1, $y1, $x2, $y2) {
    $line = $slide.Shapes.AddLine($x1, $y1, $x2, $y2)
    $line.Line.ForeColor.RGB = 0x000000
    $line.Line.Weight = 1.5
    $line.Line.EndArrowheadStyle = 3
}

function Add-OverallDiagram($slide) {
    $y = 330
    Add-Node $slide "React 前端`r填写 brief" 62 $y 125 55 0xE8F4F7 | Out-Null
    Add-Arrow $slide 187 ($y+28) 230 ($y+28)
    Add-Node $slide "Spring Boot`r项目接口" 230 $y 125 55 0xFFFFFF | Out-Null
    Add-Arrow $slide 355 ($y+28) 398 ($y+28)
    Add-Node $slide "StateGraph`rAI 工作流" 398 $y 125 55 0xFFF4D8 | Out-Null
    Add-Arrow $slide 523 ($y+28) 566 ($y+28)
    Add-Node $slide "PGVector`r平台知识库" 566 $y 125 55 0xEEF7E9 | Out-Null
    Add-Arrow $slide 691 ($y+28) 734 ($y+28)
    Add-Node $slide "MySQL + COS`r结果保存" 734 $y 140 55 0xEAF0FF | Out-Null
}

function Add-WorkflowDiagram($slide) {
    $labels = @("Parse`r需求解析", "Plan`r内容策划", "Retrieve`r知识召回", "Draft`r文案生成", "Visual/Image`r视觉与图片", "Review`r审核返修")
    $x = 60
    $y = 330
    for ($i = 0; $i -lt $labels.Count; $i++) {
        $fill = @(0xE8F4F7, 0xFFF4D8, 0xEEF7E9, 0xFFFFFF, 0xEAF0FF, 0xFFEDE8)[$i]
        Add-Node $slide $labels[$i] $x $y 115 58 $fill | Out-Null
        if ($i -lt $labels.Count - 1) {
            Add-Arrow $slide ($x + 115) ($y + 29) ($x + 138) ($y + 29)
        }
        $x += 138
    }
}

function Add-RagDiagram($slide) {
    Add-Node $slide "Markdown 文档`rrules / cases / templates" 90 320 170 64 0xFFFFFF | Out-Null
    Add-Arrow $slide 260 352 320 352
    Add-Node $slide "结构化切块`rheadingPath + metadata" 320 320 170 64 0xFFF4D8 | Out-Null
    Add-Arrow $slide 490 352 550 352
    Add-Node $slide "PGVector`r向量检索" 550 320 150 64 0xEEF7E9 | Out-Null
    Add-Arrow $slide 700 352 760 352
    Add-Node $slide "TopN 参考资料`r注入生成节点" 760 320 150 64 0xE8F4F7 | Out-Null

    Add-TextBox $slide "platform = xiaohongshu / douyin / wechat" 330 410 300 24 14 $true 0x007C89 2 | Out-Null
}

function Add-AgentDiagram($slide) {
    $center = Add-Node $slide "UserRequirement`r结构化需求" 390 310 170 60 0xFFFFFF
    $agents = @(
        @("RequirementAgent", 110, 260, 0xE8F4F7),
        @("PlannerAgent", 110, 390, 0xFFF4D8),
        @("CopywriterAgent", 640, 260, 0xEEF7E9),
        @("VisualPromptAgent", 640, 390, 0xEAF0FF),
        @("ReviewerAgent", 390, 430, 0xFFEDE8)
    )
    foreach ($a in $agents) {
        Add-Node $slide $a[0] $a[1] $a[2] 170 46 $a[3] | Out-Null
    }
    Add-Arrow $slide 280 283 390 330
    Add-Arrow $slide 280 413 390 350
    Add-Arrow $slide 560 330 640 283
    Add-Arrow $slide 560 350 640 413
    Add-Arrow $slide 475 370 475 430
}

function Add-ResultDiagram($slide) {
    Add-Node $slide "用户 brief" 100 330 130 55 0xE8F4F7 | Out-Null
    Add-Arrow $slide 230 358 300 358
    Add-Node $slide "文案结果`r标题 / 正文 / CTA" 300 330 170 55 0xFFFFFF | Out-Null
    Add-Arrow $slide 470 358 540 358
    Add-Node $slide "生成图片`rimageUrl" 540 330 150 55 0xEEF7E9 | Out-Null
    Add-Arrow $slide 690 358 760 358
    Add-Node $slide "审核评分`r反馈 / 分数" 760 330 140 55 0xFFF4D8 | Out-Null
}

$ppt = New-Object -ComObject PowerPoint.Application
$ppt.Visible = -1
$presentation = $ppt.Presentations.Add()
$presentation.PageSetup.SlideWidth = 959.95
$presentation.PageSetup.SlideHeight = 540

$notes = New-Object System.Collections.Generic.List[string]
$notes.Add("# Copywriting AI Agent 20分钟讲稿（PIGUIQA参考风格）`n")
$notes.Add("建议总时长：20 分钟；共 8 页，平均每页 2 到 3 分钟。`n")

for ($i = 0; $i -lt $slides.Count; $i++) {
    $item = $slides[$i]
    $slide = $presentation.Slides.Add($i + 1, 12)
    $slide.FollowMasterBackground = $false
    $slide.Background.Fill.ForeColor.RGB = 0xFFFFFF

    if ($i -eq 0) {
        Add-TextBox $slide $item.Title 48 134 780 72 42 $true 0x111111 | Out-Null
        Add-TextBox $slide $item.Subtitle 48 212 800 66 24 $false 0x4A5562 | Out-Null
        $line = $slide.Shapes.AddLine(48, 306, 680, 306)
        $line.Line.ForeColor.RGB = 0x111111
        $line.Line.Weight = 1
        Add-Bullets $slide $item.Body 50 340 820 110 | Out-Null
        Add-TextBox $slide "项目汇报 · 20 分钟" 48 474 400 24 15 $false 0x4A5562 | Out-Null
    } else {
        Add-Title $slide $item.Title
        Add-Bullets $slide $item.Body
        if ($item.ContainsKey("Diagram")) {
            switch ($item.Diagram) {
                "overall" { Add-OverallDiagram $slide }
                "workflow" { Add-WorkflowDiagram $slide }
                "rag" { Add-RagDiagram $slide }
                "agents" { Add-AgentDiagram $slide }
                "result" { Add-ResultDiagram $slide }
            }
        }
        if ($item.ContainsKey("Bottom")) {
            Add-BottomTags $slide $item.Bottom
        }
    }

    Add-TextBox $slide ("{0}/{1}" -f ($i + 1), $slides.Count) 870 505 50 18 9 $false 0x9AA1AA 2 | Out-Null

    try {
        $noteShape = $slide.NotesPage.Shapes.Placeholders(2)
        $noteShape.TextFrame.TextRange.Text = $item.Notes
        $noteShape.TextFrame.TextRange.Font.NameFarEast = "Microsoft YaHei"
        $noteShape.TextFrame.TextRange.Font.Size = 11
    } catch {}

    $notes.Add("## 第 $($i + 1) 页：$($item.Title)")
    $notes.Add($item.Notes)
    $notes.Add("")
}

if (Test-Path $pptPath) {
    Remove-Item -LiteralPath $pptPath -Force
}
$presentation.SaveAs($pptPath)
$presentation.Close()
$ppt.Quit()

Set-Content -LiteralPath $notesPath -Value ($notes -join "`r`n") -Encoding UTF8
Write-Host "PPT saved: $pptPath"
Write-Host "Notes saved: $notesPath"
