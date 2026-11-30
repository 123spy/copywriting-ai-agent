$ErrorActionPreference = "Stop"

$scriptRoot = $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($scriptRoot)) {
    $scriptRoot = Join-Path (Get-Location) "tools"
}
$root = Split-Path -Parent $scriptRoot
$outDir = Join-Path $root "docs\presentation"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

$pptPath = Join-Path $outDir "Copywriting-AI-Agent-项目讲解.pptx"
$notesPath = Join-Path $outDir "Copywriting-AI-Agent-20分钟讲稿.md"

$slides = @(
    @{
        Title = "Copywriting AI Agent"
        Subtitle = "面向内容平台的 AI 文案创作系统"
        Tag = "项目讲解 / 20 分钟"
        Bullets = @(
            "从用户 brief 到文案、视觉提示词、图片与审核反馈",
            "Spring Boot 3 + Spring AI Alibaba + StateGraph + PGVector + React",
            "重点展示工程化编排、RAG 增强和结果落库能力"
        )
        Notes = "开场说明：这是一个面向小红书、抖音图文、公众号等内容平台的 AI 文案创作 Agent。强调它不是简单封装大模型接口，而是把需求解析、知识召回、内容生成、图片生成、审核返修和数据落库串成完整链路。"
    },
    @{
        Title = "讲解路线"
        Subtitle = "建议用时：20 分钟"
        Tag = "Agenda"
        Bullets = @(
            "1. 项目定位与业务场景",
            "2. 系统架构与模块划分",
            "3. AI 工作流与 Agent 分工",
            "4. RAG 知识库设计与召回策略",
            "5. 数据落库、前端演示与优化总结"
        )
        Notes = "这一页告诉听众后面怎么讲。不要展开细节，只给路线。建议 30 秒左右。"
    },
    @{
        Title = "项目要解决什么问题？"
        Subtitle = "内容生产不只是调用一次模型"
        Tag = "Problem"
        Bullets = @(
            "不同平台的表达风格差异明显：小红书、抖音图文、公众号不能共用一套写法",
            "用户输入通常很散：产品卖点、受众、语气、补充要求需要被结构化",
            "高质量内容需要多环节协作：策划、文案、视觉、审核、返修",
            "生成结果需要可追踪、可保存、可复用，而不是只显示一次"
        )
        Notes = "这一页讲业务动机。核心观点：如果只是把用户输入塞给模型，结果很不稳定；项目要做的是把内容生产流程工程化。"
    },
    @{
        Title = "核心用户流程"
        Subtitle = "从 brief 到可发布内容"
        Tag = "User Flow"
        Bullets = @(
            "用户登录后填写平台、主题、目标人群、语气、产品信息和补充要求",
            "系统解析需求并召回对应平台知识库内容",
            "自动生成标题、开头钩子、正文、CTA 和视觉提示词",
            "调用图片生成服务，保存图片 URL",
            "审核节点评分，并按需触发局部返修"
        )
        Notes = "这一页可以配合前端页面讲。强调用户只需要填写一份 brief，后面复杂链路由系统自动完成。"
    },
    @{
        Title = "系统整体架构"
        Subtitle = "前端、主后端、MCP 工具服务、数据库与对象存储"
        Tag = "Architecture"
        Bullets = @(
            "前端：React + TypeScript + Vite，负责登录、生成表单、结果展示",
            "主后端：Spring Boot 3，承载用户、项目、工作流、RAG 和结果持久化",
            "AI 编排：Spring AI Alibaba Graph / StateGraph",
            "知识库：PostgreSQL + PGVector，存储平台规则、模板和案例向量",
            "业务数据：MySQL；图片结果：腾讯云 COS"
        )
        Diagram = "architecture"
        Notes = "这一页是架构总览。讲清楚每块职责：前端只负责交互，主后端是核心，PGVector 负责 RAG，MySQL 保存项目和结果，COS 保存图片。"
    },
    @{
        Title = "后端核心模块"
        Subtitle = "按职责拆分，降低生成链路复杂度"
        Tag = "Backend"
        Bullets = @(
            "Controller：用户接口、内容项目接口、健康检查接口",
            "Service：用户、内容项目、生成结果、项目图片的业务处理",
            "AI Agent：需求解析、内容策划、文案、视觉提示词、审核",
            "Workflow Node：把 Agent 能力挂到 StateGraph 节点中",
            "RAG：Markdown 文档加载、切块、向量写入和检索服务"
        )
        Notes = "这一页讲后端不是一个大类堆到底，而是按 Controller、Service、AI、Workflow、RAG 拆。可以点名 ContentProjectController 和 CopyWritingWorkflowService。"
    },
    @{
        Title = "AI 工作流编排"
        Subtitle = "使用 StateGraph 管理多节点生成链路"
        Tag = "Workflow"
        Bullets = @(
            "ParseRequirementNode：把用户输入解析为结构化需求",
            "PlanNode + RetrieveNode：并行生成策划方案与召回知识库",
            "GenerateDraftNode：结合策划和 RAG 资料生成文案",
            "GenerateVisualPromptNode + GenerateImageNode：生成视觉提示词和图片",
            "ReviewNode + Revise*Node：评分并按字段局部返修",
            "FinalizeNode：汇总最终结果返回前端并落库"
        )
        Diagram = "workflow"
        Notes = "这是重点页。讲 StateGraph 的好处：每个节点职责单一，链路清晰，可插拔，可观察；并行节点提升效率，返修节点只重写低分部分。"
    },
    @{
        Title = "Agent 分工"
        Subtitle = "让不同模型调用承担不同角色"
        Tag = "Agents"
        Bullets = @(
            "RequirementAgent：抽取平台、主题、受众、风格、卖点、内容目标和约束",
            "PlannerAgent：制定内容角度、开头策略、核心表达点、结构和 CTA 策略",
            "CopywriterAgent：生成标题、开头钩子、正文和 CTA，并支持局部重写",
            "VisualPromptAgent：生成适合图像模型的场景、构图、风格和 prompt",
            "ReviewerAgent：对标题、正文、视觉提示词和整体质量打分"
        )
        Notes = "这一页讲为什么要拆 Agent。拆分后每一步 prompt 更聚焦，输出结构更稳定，也便于后续维护和替换模型。"
    },
    @{
        Title = "RAG 知识库设计"
        Subtitle = "平台规则、模板、案例全部结构化召回"
        Tag = "RAG"
        Bullets = @(
            "原始知识以 Markdown 组织：rules、title-templates、cta-templates、visual-templates、copy-cases",
            "按平台分目录：xiaohongshu、douyin、wechat",
            "MarkdownSplitter 按标题层级切块，保留 headingPath",
            "为每个 chunk 注入 platform、knowledgeType、heading、level 等 metadata",
            "写入 PGVector 后，生成链路可按平台定向召回"
        )
        Notes = "这一页讲 RAG 数据准备。重点说不是把整篇 Markdown 粗暴切碎，而是按标题结构切块，并保留 metadata，方便过滤和解释来源。"
    },
    @{
        Title = "召回策略优化"
        Subtitle = "多 query + 平台过滤 + 融合排序"
        Tag = "Retrieval"
        Bullets = @(
            "平台过滤：生成小红书内容时，只召回小红书语料，减少风格污染",
            "多 query 召回：PLANNING、TITLE、CTA、VISUAL 分别构造检索 query",
            "RRF 融合排序：合并多路召回候选，平衡不同检索方向",
            "metadata 轻量加权：标题任务优先 title_rule，视觉任务优先 visual_style",
            "最终 TopN 注入生成节点，提升平台适配度"
        )
        Diagram = "retrieval"
        Notes = "这一页讲 RAG 的亮点。可以强调多 query 不是为了炫技，而是内容生成有不同任务，标题、CTA、视觉需要不同知识。"
    },
    @{
        Title = "数据模型与持久化"
        Subtitle = "生成结果不是一次性输出"
        Tag = "Persistence"
        Bullets = @(
            "content_project：保存用户输入、平台、主题、受众、语气和任务状态",
            "content_result：保存标题、正文、CTA、图片提示词、审核分数和反馈",
            "project_image：保存图片 URL 与项目、结果的关联关系",
            "用户维度隔离：项目查询、详情、更新、删除都校验当前登录用户",
            "状态流转：RUNNING / SUCCESS / FAILED"
        )
        Notes = "这一页讲落库。说明项目支持用户维度查询历史结果，而不是生成完就丢。可以顺便讲之前修过失败状态与结果返回问题。"
    },
    @{
        Title = "前端体验"
        Subtitle = "用户填写 brief，页面展示文案、图片和评分"
        Tag = "Frontend"
        Bullets = @(
            "独立登录 / 注册页面，首页保留生成器和结果展示",
            "生成表单覆盖平台、主题、受众、语气、产品信息和补充要求",
            "结果区展示标题、开头钩子、正文、CTA",
            "右侧展示生成图片、审核评分和反馈",
            "策略区展示卖点、内容角度、结构建议和视觉提示词"
        )
        Notes = "这一页可以打开浏览器演示。如果时间紧，就讲页面结构；如果有后端服务运行，可以现场登录、生成并查看图片。"
    },
    @{
        Title = "MCP 工具服务"
        Subtitle = "可选扩展：搜索、网页抓取、关键词扩展"
        Tag = "MCP"
        Bullets = @(
            "独立 MCP Server 暴露工具能力：WebSearch、WebScraping、KeywordExpand",
            "主服务通过 Spring AI MCP Client 接入工具回调",
            "工具适合补充实时资料和外部信息",
            "当前主生成链路优先使用本地 RAG，避免工具链路影响生成稳定性",
            "后续可按 Agent 精确启用工具，而不是全局默认挂载"
        )
        Notes = "这一页讲 MCP。可以诚实说明：工具链路是扩展能力，主流程为了稳定性不强依赖 MCP；后续会按需启用，例如只给 PlannerAgent 使用搜索。"
    },
    @{
        Title = "调试中发现的问题与修复"
        Subtitle = "从能跑到稳定可用"
        Tag = "Debug"
        Bullets = @(
            "问题 1：StateGraph 最终结果被转为 LinkedHashMap，直接强转模型导致 content generation failed",
            "修复：使用 ObjectMapper.convertValue 安全转换最终结果",
            "问题 2：审核返修轮次过多，图片生成和模型调用导致前端等待过久",
            "修复：限制返修轮次，并在无重写项时直接结束",
            "问题 3：前端拿到 imageUrl 但没有渲染图片",
            "修复：结果区新增生成图片预览卡片"
        )
        Notes = "这一页讲工程调试价值。强调这些不是失败，而是系统从 demo 走向可用必须解决的问题。"
    },
    @{
        Title = "演示流程"
        Subtitle = "建议现场演示 3-4 分钟"
        Tag = "Demo"
        Bullets = @(
            "1. 登录账号，进入首页生成器",
            "2. 选择平台并填写产品 brief",
            "3. 点击生成，观察后端日志中的 Agent 节点执行",
            "4. 页面展示文案、图片、评分和策略信息",
            "5. 数据库中查看 content_project、content_result、project_image"
        )
        Notes = "这一页是演示脚本。建议先准备好服务和数据库，现场只跑一次生成；如果时间紧，也可以展示已生成结果和日志。"
    },
    @{
        Title = "项目亮点总结"
        Subtitle = "可以放在答辩/简历里的核心表达"
        Tag = "Highlights"
        Bullets = @(
            "基于 StateGraph 设计多节点 AI 工作流，而不是单次模型调用",
            "基于 PGVector 构建平台知识库，支持按平台过滤和多 query 召回",
            "文案、视觉提示词、图片生成、审核返修形成完整闭环",
            "结果持久化到 MySQL 和 COS，支持项目维度管理",
            "前后端联调完整，具备真实可演示的业务流程"
        )
        Notes = "这一页是总结卖点。可以用作最后陈述，也可以提炼到简历项目描述中。"
    },
    @{
        Title = "后续优化方向"
        Subtitle = "从项目原型到生产级系统"
        Tag = "Next"
        Bullets = @(
            "异步任务化：生成过程改为任务队列 + 轮询 / SSE，避免 HTTP 长时间等待",
            "可观测性：为每个节点记录耗时、输入摘要、输出摘要和错误信息",
            "Prompt 版本管理：不同平台、不同 Agent 的 prompt 可配置化",
            "工具精细化启用：按 Agent 和场景选择 MCP 工具",
            "知识库增量更新：支持后台上传 Markdown 并重新向量化"
        )
        Notes = "最后一页讲下一步。重点说异步化和可观测性，这是生成系统生产化最重要的两项。"
    },
    @{
        Title = "Q&A"
        Subtitle = "谢谢"
        Tag = "End"
        Bullets = @(
            "项目名称：Copywriting AI Agent",
            "关键词：Spring AI Alibaba / StateGraph / PGVector / RAG / React",
            "核心目标：让内容生成流程可编排、可追踪、可落库"
        )
        Notes = "结束页。可以停在这里回答问题。"
    }
)

function Set-TextStyle($shape, $fontSize, $bold = $false, $color = 0x17201B) {
    $range = $shape.TextFrame.TextRange
    $range.Font.NameFarEast = "Microsoft YaHei"
    $range.Font.Name = "Aptos"
    $range.Font.Size = $fontSize
    $range.Font.Bold = [int]$bold
    $range.Font.Color.RGB = $color
}

function Add-TextBox($slide, $text, $left, $top, $width, $height, $fontSize, $bold = $false, $color = 0x17201B) {
    $shape = $slide.Shapes.AddTextbox(1, $left, $top, $width, $height)
    $shape.TextFrame.TextRange.Text = $text
    $shape.TextFrame.MarginLeft = 0
    $shape.TextFrame.MarginRight = 0
    $shape.TextFrame.MarginTop = 0
    $shape.TextFrame.MarginBottom = 0
    Set-TextStyle $shape $fontSize $bold $color
    return $shape
}

function Add-BulletList($slide, $items, $left, $top, $width, $height) {
    $text = ($items | ForEach-Object { "• " + $_ }) -join "`r"
    $shape = Add-TextBox $slide $text $left $top $width $height 20 $false 0x344054
    $shape.TextFrame.TextRange.ParagraphFormat.SpaceAfter = 9
    return $shape
}

function Add-Tag($slide, $tag) {
    $shape = $slide.Shapes.AddShape(5, 620, 36, 250, 34)
    $shape.Fill.ForeColor.RGB = 0xE8F1EC
    $shape.Line.ForeColor.RGB = 0xC8D9D0
    $shape.TextFrame.TextRange.Text = $tag
    Set-TextStyle $shape 13 $true 0x1F513F
    $shape.TextFrame.TextRange.ParagraphFormat.Alignment = 2
}

function Add-ArchitectureDiagram($slide) {
    $labels = @("React 前端", "Spring Boot 主服务", "StateGraph 工作流", "PGVector 知识库", "MySQL / COS")
    $x = 80
    for ($i = 0; $i -lt $labels.Count; $i++) {
        $box = $slide.Shapes.AddShape(5, $x, 380, 135, 58)
        $box.Fill.ForeColor.RGB = 0xFFFFFF
        $box.Line.ForeColor.RGB = 0xD7D0C2
        $box.TextFrame.TextRange.Text = $labels[$i]
        Set-TextStyle $box 14 $true 0x17201B
        $box.TextFrame.TextRange.ParagraphFormat.Alignment = 2
        if ($i -lt $labels.Count - 1) {
            $arrow = $slide.Shapes.AddLine($x + 135, 409, $x + 165, 409)
            $arrow.Line.ForeColor.RGB = 0x1F513F
            $arrow.Line.Weight = 2
            $arrow.Line.EndArrowheadStyle = 3
        }
        $x += 165
    }
}

function Add-WorkflowDiagram($slide) {
    $labels = @("需求解析", "策划 + 召回", "文案生成", "视觉 + 图片", "审核", "返修/完成")
    $x = 58
    for ($i = 0; $i -lt $labels.Count; $i++) {
        $box = $slide.Shapes.AddShape(5, $x, 372, 120, 56)
        $box.Fill.ForeColor.RGB = if ($i -eq 4) { 0xFFF3D8 } else { 0xFFFFFF }
        $box.Line.ForeColor.RGB = 0xD7D0C2
        $box.TextFrame.TextRange.Text = $labels[$i]
        Set-TextStyle $box 14 $true 0x17201B
        $box.TextFrame.TextRange.ParagraphFormat.Alignment = 2
        if ($i -lt $labels.Count - 1) {
            $arrow = $slide.Shapes.AddLine($x + 120, 400, $x + 145, 400)
            $arrow.Line.ForeColor.RGB = 0x1F513F
            $arrow.Line.Weight = 2
            $arrow.Line.EndArrowheadStyle = 3
        }
        $x += 145
    }
}

function Add-RetrievalDiagram($slide) {
    $queries = @("PLANNING", "TITLE", "CTA", "VISUAL")
    $y = 350
    foreach ($q in $queries) {
        $box = $slide.Shapes.AddShape(5, 90, $y, 130, 34)
        $box.Fill.ForeColor.RGB = 0xFFFFFF
        $box.Line.ForeColor.RGB = 0xD7D0C2
        $box.TextFrame.TextRange.Text = $q
        Set-TextStyle $box 12 $true 0x1F513F
        $arrow = $slide.Shapes.AddLine(220, $y + 17, 330, 402)
        $arrow.Line.ForeColor.RGB = 0xD49A3F
        $arrow.Line.EndArrowheadStyle = 3
        $y += 42
    }
    $mid = $slide.Shapes.AddShape(5, 335, 372, 150, 60)
    $mid.Fill.ForeColor.RGB = 0xE8F1EC
    $mid.Line.ForeColor.RGB = 0xC8D9D0
    $mid.TextFrame.TextRange.Text = "PGVector`r平台过滤"
    Set-TextStyle $mid 14 $true 0x17201B
    $mid.TextFrame.TextRange.ParagraphFormat.Alignment = 2
    $arrow2 = $slide.Shapes.AddLine(485, 402, 600, 402)
    $arrow2.Line.ForeColor.RGB = 0x1F513F
    $arrow2.Line.Weight = 2
    $arrow2.Line.EndArrowheadStyle = 3
    $out = $slide.Shapes.AddShape(5, 610, 372, 180, 60)
    $out.Fill.ForeColor.RGB = 0xFFFFFF
    $out.Line.ForeColor.RGB = 0xD7D0C2
    $out.TextFrame.TextRange.Text = "RRF 融合排序`rTopN 注入生成"
    Set-TextStyle $out 14 $true 0x17201B
    $out.TextFrame.TextRange.ParagraphFormat.Alignment = 2
}

$ppt = New-Object -ComObject PowerPoint.Application
$ppt.Visible = -1
$presentation = $ppt.Presentations.Add()
$presentation.PageSetup.SlideWidth = 960
$presentation.PageSetup.SlideHeight = 540

$notes = New-Object System.Collections.Generic.List[string]
$notes.Add("# Copywriting AI Agent 20分钟讲稿`n")
$notes.Add("建议总时长：20 分钟；共 $($slides.Count) 页。`n")

for ($i = 0; $i -lt $slides.Count; $i++) {
    $item = $slides[$i]
    $slide = $presentation.Slides.Add($i + 1, 12)
    $slide.FollowMasterBackground = $false
    $slide.Background.Fill.ForeColor.RGB = 0xFBFAF6

    $bar = $slide.Shapes.AddShape(1, 0, 0, 18, 540)
    $bar.Fill.ForeColor.RGB = 0x1F513F
    $bar.Line.Visible = 0

    Add-Tag $slide $item.Tag
    $slideNo = "{0:D2}" -f ($i + 1)
    Add-TextBox $slide $slideNo 48 34 60 30 14 $true 0xD49A3F | Out-Null
    Add-TextBox $slide $item.Title 48 76 790 70 34 $true 0x17201B | Out-Null
    Add-TextBox $slide $item.Subtitle 50 148 780 34 17 $false 0x69746D | Out-Null
    Add-BulletList $slide $item.Bullets 62 208 780 250 | Out-Null

    if ($item.ContainsKey("Diagram")) {
        switch ($item.Diagram) {
            "architecture" { Add-ArchitectureDiagram $slide }
            "workflow" { Add-WorkflowDiagram $slide }
            "retrieval" { Add-RetrievalDiagram $slide }
        }
    }

    $footer = Add-TextBox $slide "Copywriting AI Agent · Spring AI Alibaba / StateGraph / PGVector" 48 506 720 18 9 $false 0x8A948C
    $footer.TextFrame.TextRange.ParagraphFormat.Alignment = 1
    $pageText = "{0}/{1}" -f ($i + 1), $slides.Count
    Add-TextBox $slide $pageText 850 506 60 18 9 $false 0x8A948C | Out-Null

    try {
        $noteShape = $slide.NotesPage.Shapes.Placeholders(2)
        $noteShape.TextFrame.TextRange.Text = $item.Notes
        $noteShape.TextFrame.TextRange.Font.NameFarEast = "Microsoft YaHei"
        $noteShape.TextFrame.TextRange.Font.Size = 11
    } catch {
        # Some PowerPoint versions expose notes placeholders differently.
    }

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
