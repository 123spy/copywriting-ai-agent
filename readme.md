# Copywriting AI Agent

面向内容平台的 AI 文案创作 Agent 系统。项目以 Spring Boot 3 和 Spring AI Alibaba 为后端核心，结合 StateGraph 工作流编排、PGVector 向量知识库、Markdown 结构化切块、多路召回与 RRF 融合排序，实现从用户需求解析到文案生成、视觉提示词生成、图片生成、审核返修和结果落库的完整链路。

## 项目定位

本项目不是简单的大模型接口封装，而是一个带有工程化编排能力的 AI 内容生成系统。用户输入平台、主题、人群、风格、产品信息和补充要求后，系统会自动解析需求、检索平台知识库、规划内容结构、生成文案与配图提示词，并通过审核节点决定是否进行局部重写。

适用平台包括：

- 小红书
- 抖音图文
- 公众号

## 核心能力

- 用户注册、登录、登出和登录态校验
- 内容项目创建、分页查询、详情查询、更新和删除
- 基于 StateGraph 的 AI 工作流编排
- 需求解析、内容策划、文案生成、视觉提示词生成、图片生成、审核评估和局部返修
- 基于 PGVector 的平台知识库检索增强
- Markdown 结构化切块，保留平台、知识类型、标题路径等 metadata
- 按平台过滤召回，减少跨平台语料干扰
- 多 query 向量召回，分别面向内容策划、标题、CTA 和视觉方向检索
- RRF 融合排序与 metadata 轻量加权，筛选高相关知识片段
- 生成结果、评分结果和图片结果持久化到 MySQL

## 技术栈

### 后端

- Spring Boot 3
- Spring AI Alibaba
- Spring AI Alibaba Graph / StateGraph
- Spring AI PGVector
- MyBatis-Plus
- MySQL
- PostgreSQL / PGVector
- Knife4j / OpenAPI
- 腾讯云 COS

### 前端

- React
- TypeScript
- Vite

## 工作流设计

主链路已经统一收敛到 StateGraph，不再使用旧的顺序式 `AgentFlow`。

```text
ContentProjectController
-> CopyWritingWorkflowService
-> StateGraph
-> ParseRequirementNode
-> PlanNode + RetrieveNode
-> GenerateDraftNode
-> GenerateVisualPromptNode
-> GenerateImageNode
-> ReviewNode
-> ReviseDispatchNode
-> ReviseTitleNode / ReviseBodyNode / ReviseCTANode / ReviseVisualPromptNode
-> MergeRevisionNode
-> ReviewNode
-> FinalizeNode
```

其中：

- `ParseRequirementNode`：将用户输入解析为结构化需求。
- `PlanNode`：生成内容策划方案。
- `RetrieveNode`：执行 RAG 检索增强，输出参考资料。
- `GenerateDraftNode`：结合策划结果和 RAG 资料生成文案。
- `GenerateVisualPromptNode`：生成配图提示词。
- `GenerateImageNode`：调用图片生成服务并上传结果。
- `ReviewNode`：评估标题、正文、CTA 和视觉提示词质量。
- `Revise*Node`：根据审核结果进行局部重写。
- `FinalizeNode`：聚合最终结果。

## RAG 优化设计

### 1. Markdown 结构化切块

原始知识库文档位于：

```text
copywriting-ai-agent-server/src/main/resources/documents
```

文档按平台和知识类型组织，例如：

```text
documents/xiaohongshu/rules/title-rules.md
documents/xiaohongshu/cta-templates/soft-conversion-cta.md
documents/douyin/visual-templates/high-contrast-scene.md
documents/wechat/copy-cases/course-case-1.md
```

系统通过 `MarkdownSplitter` 对 Markdown 文档进行结构化切块：

- 识别 `#` 到 `######` 的 Markdown 标题层级
- 使用标题栈构造 `headingPath`
- 将章节内容作为基础语义块
- 对过长章节再使用 `TokenTextSplitter` 二次切分
- 为每个 chunk 注入 metadata

主要 metadata：

```text
platform       平台，如 xiaohongshu / douyin / wechat
knowledgeType  知识类型，如 title_rule / cta_rule / visual_style
headingPath    标题路径，如 小红书标题规则 > 例子
heading        当前章节标题
level          当前标题级别
subChunkIndex  二次切分后的子块序号
subChunkCount  当前章节被切成的子块数量
```

这样做的目的，是让向量库中的 chunk 不只是孤立文本，而是带有平台、来源和章节语义的知识单元。

### 2. 按平台过滤召回

检索时使用 metadata filter 限制平台范围。例如用户要生成小红书内容时，只召回：

```text
platform = xiaohongshu
```

这样可以减少小红书任务召回到抖音、公众号语料的情况，降低跨平台风格污染。

### 3. 多 query 向量召回

`RetrieveNode` 不再只使用单一 query，而是按内容生成任务拆成多路召回：

- `PLANNING`：召回内容结构、平台规则、策划思路
- `TITLE`：召回标题规则、标题模板、标题案例
- `CTA`：召回互动引导、转化话术、结尾模板
- `VISUAL`：召回视觉风格、配图提示词和构图建议

每一路 query 都会走 PGVector 向量检索，并携带 platform filter。

### 4. RRF 融合排序

多路召回后，系统会将候选 chunk 合并去重，并使用 RRF 进行融合排序：

```text
score += 1 / (k + rank)
```

同时结合 metadata 做轻量加权，例如：

- 标题召回命中 `title_rule` 时加权
- CTA 召回命中 `cta_rule` 时加权
- 视觉召回命中 `visual_style` 时加权
- 命中案例类标题路径时适当加权

最终选择 TopN chunk 注入到后续 `GenerateDraftNode`，为文案生成提供平台规则、模板和案例参考。

## 数据落库

生成任务会落入三类核心表：

- `content_project`：保存用户输入、平台、主题、人群、风格、任务状态
- `content_result`：保存标题、开头钩子、正文、CTA、图片提示词、审核评分和反馈
- `project_image`：保存图片生成结果和关联关系

## 启动方式

### 后端

进入后端目录：

```powershell
cd copywriting-ai-agent-server
```

启动服务：

```powershell
.\mvnw.cmd spring-boot:run
```

默认访问地址：

```text
http://localhost:8135/api
```

Knife4j 文档：

```text
http://localhost:8135/api/doc.html
```

### 前端

进入前端目录：

```powershell
cd copywriting-ai-agent-app
```

启动开发服务：

```powershell
npm run dev
```

构建：

```powershell
npm run build
```

## 简历描述参考

可以根据篇幅选择下面几条放入简历。

- 基于 Spring Boot 3、Spring AI Alibaba、StateGraph、PGVector 和 React 实现 AI 文案创作 Agent 系统，支持需求解析、内容策划、RAG 检索增强、文案生成、视觉提示词生成、图片生成、审核评分和局部返修闭环。
- 设计基于 StateGraph 的多节点 AI 工作流，将需求解析、平台知识召回、内容策划、文案生成、视觉提示词生成、图片生成和审核返修拆分为独立节点，提升生成链路的可维护性和可扩展性。
- 基于 Spring AI + PGVector 构建平台内容知识库，将小红书、抖音图文、公众号的平台规则、标题模板、CTA 模板、视觉模板和案例语料向量化存储，为生成链路提供检索增强上下文。
- 优化 RAG 知识库切块策略，基于 Markdown 标题层级进行结构化切块，并为 chunk 注入 platform、knowledgeType、headingPath、heading 等 metadata，提高知识片段的语义完整性和可解释性。
- 实现按平台过滤的向量召回，在检索阶段通过 platform metadata filter 限制召回范围，减少跨平台语料干扰，提升生成内容的平台适配度。
- 实现多 query 向量召回，针对内容策划、标题、CTA、视觉风格等不同任务构造多路检索 query，并通过 RRF 融合排序和 metadata 轻量加权筛选高相关 chunk。
- 设计审核返修闭环，根据 ReviewNode 输出的标题、正文、CTA 和视觉提示词评分结果，按需触发局部重写节点，并在合并后再次进入审核流程。
- 设计内容项目、文案结果、图片结果等核心数据模型，实现生成任务状态流转、用户维度隔离、项目分页检索、结果详情查询和生成结果持久化。
