package com.spy.copywritingaiagentserver.ai.rag; // 当前类所在的 RAG 包，专门放知识库加载、切块、入库相关代码。

import org.springframework.ai.document.Document; // Spring AI 的文档对象，包含 text 和 metadata。
import org.springframework.ai.document.DocumentTransformer; // Spring AI 的文档转换接口，用于把原始文档转换成切块后的文档。
import org.springframework.ai.transformer.splitter.TokenTextSplitter; // Spring AI 内置 token 切分器，用来对过长章节做二次切分。
import org.springframework.stereotype.Component; // Spring 组件注解，让 MarkdownSplitter 可以被自动注入。

import java.util.ArrayList; // 可变列表实现，用来收集切块结果。
import java.util.Arrays; // 用于把标题栈数组转换成 stream。
import java.util.HashMap; // 可变 Map 实现，用来复制和补充 metadata。
import java.util.List; // 列表接口，用来表示文档集合和切块集合。
import java.util.Map; // Map 接口，用来表示 Document 的 metadata。
import java.util.Objects; // 提供 Objects::nonNull，用来过滤空标题。
import java.util.regex.Matcher; // 正则匹配结果对象，用来读取标题级别和标题文本。
import java.util.regex.Pattern; // 正则表达式对象，用来识别 Markdown 标题行。

@Component // 声明为 Spring Bean，方便 KnowledgeVectorStoreInitializer 注入使用。
public class MarkdownSplitter implements DocumentTransformer { // 实现 DocumentTransformer，表示这是一个文档转换器。

    private static final Pattern HEADING_PATTERN = Pattern.compile("^(#{1,6})\\s+(.+)$"); // 匹配 Markdown 的 1 到 6 级标题，例如 "# 标题" 或 "## 标题"。

    private final TokenTextSplitter tokenTextSplitter = TokenTextSplitter.builder() // 创建 token 切分器，用于章节过长时的兜底切分。
            .withChunkSize(500) // 每个二次切分 chunk 的目标大小，避免单个章节过长。
            .withMinChunkSizeChars(100) // 小于该长度的碎片会尽量合并，减少低价值小块。
            .build(); // 构建 TokenTextSplitter 实例。

    @Override // 标记这是对 DocumentTransformer 接口方法的实现。
    public List<Document> apply(List<Document> documents) { // 接收原始文档列表，返回切块后的文档列表。
        List<Document> result = new ArrayList<>(); // 创建结果列表，用于收集所有文档拆出来的 chunks。

        for (Document document : documents) { // 遍历每一篇原始 Markdown 文档。
            result.addAll(splitOneDocument(document)); // 对单篇文档执行结构化切块，并把结果追加到总列表。
        }

        return result; // 返回所有文档的切块结果。
    }

    private List<Document> splitOneDocument(Document document) { // 对单篇 Document 执行 Markdown 结构化切块。
        String text = document.getText(); // 取出文档正文内容。

        if (text == null || text.isBlank()) { // 如果正文为空，说明没有可入库的知识内容。
            return List.of(); // 返回空列表，避免空文本写入向量库。
        }

        Map<String, Object> baseMetadata = new HashMap<>(document.getMetadata()); // 复制原始 metadata，后续每个 chunk 都继承这些信息。

        String resourcePath = String.valueOf(baseMetadata.getOrDefault("resourcePath", "")); // 读取资源路径，用于推断平台和知识类型。
        baseMetadata.putIfAbsent("platform", inferPlatform(resourcePath)); // 如果 metadata 中没有平台，则从路径推断 platform。
        baseMetadata.putIfAbsent("knowledgeType", inferKnowledgeType(resourcePath)); // 如果 metadata 中没有知识类型，则从路径推断 knowledgeType。

        List<SectionBlock> sections = parseMarkdownSections(text); // 先按 Markdown 标题层级切成语义章节。

        List<Document> chunks = new ArrayList<>(); // 创建最终 chunk 列表，用于保存章节切块和二次切块结果。

        for (SectionBlock section : sections) { // 遍历每一个 Markdown 章节块。
            Map<String, Object> metadata = new HashMap<>(baseMetadata); // 为当前章节复制一份 metadata，避免不同 chunk 互相污染。
            metadata.put("headingPath", section.headingPath()); // 保存完整标题路径，例如 "小红书标题规则 > 例子"。
            metadata.put("heading", section.heading()); // 保存当前章节标题，方便后续追踪命中来源。
            metadata.put("level", section.level()); // 保存当前标题级别，例如 1、2、3。

            String chunkText = """ 
                    标题路径：%s

                    %s
                    """.formatted(section.headingPath(), section.content()); // 把标题路径拼进正文，让 embedding 能理解该 chunk 的语义背景。

            Document sectionDocument = Document.builder() // 使用 builder 创建当前章节对应的 Document。
                    .text(chunkText) // 设置向量化文本，包含标题路径和章节内容。
                    .metadata(metadata) // 设置章节级 metadata。
                    .build(); // 构建章节 Document。

            List<Document> splitDocuments = tokenTextSplitter.apply(List.of(sectionDocument)); // 对当前章节做二次 token 切分，防止章节过长。

            for (int i = 0; i < splitDocuments.size(); i++) { // 遍历二次切分后的子 chunk。
                Document splitDoc = splitDocuments.get(i); // 取出当前子 chunk。

                Map<String, Object> splitMetadata = new HashMap<>(splitDoc.getMetadata()); // 复制子 chunk 的 metadata，准备补充子块序号。
                splitMetadata.put("subChunkIndex", i); // 记录当前子 chunk 在该章节中的序号。
                splitMetadata.put("subChunkCount", splitDocuments.size()); // 记录该章节一共被切成多少个子 chunk。

                chunks.add(Document.builder() // 构建最终要写入向量库的 Document。
                        .text(splitDoc.getText()) // 使用二次切分后的文本。
                        .metadata(splitMetadata) // 使用补充了子块序号的 metadata。
                        .build()); // 构建完成并加入 chunks。
            }
        }

        return chunks; // 返回当前文档拆出来的全部 chunks。
    }

    private record SectionBlock(String heading, String headingPath, int level, String content) { // 用 record 表示一个 Markdown 章节块。
    } // SectionBlock 保存当前标题、完整标题路径、标题级别和章节内容。

    private List<SectionBlock> parseMarkdownSections(String markdown) { // 根据 Markdown 标题结构解析章节。
        List<SectionBlock> sections = new ArrayList<>(); // 创建章节列表，用来收集解析出的 SectionBlock。
        String[] lines = markdown.split("\\R"); // 按任意平台换行符切分文本，兼容 Windows 和 Unix 换行。

        String[] headingStack = new String[6]; // 标题栈，最多保存 1 到 6 级标题。

        String currentHeading = "文档开头"; // 当前章节标题，文档开头没有标题时使用默认值。
        int currentLevel = 0; // 当前章节标题级别，0 表示还没有进入任何标题。
        StringBuilder currentContent = new StringBuilder(); // 当前章节正文缓冲区。

        for (String line : lines) { // 逐行扫描 Markdown 文本。
            Matcher matcher = HEADING_PATTERN.matcher(line); // 判断当前行是否是 Markdown 标题。

            if (matcher.matches()) { // 如果当前行是标题，说明一个新章节开始了。
                if (!currentContent.toString().isBlank()) { // 如果上一个章节已经积累了内容，就先把它落成 SectionBlock。
                    sections.add(new SectionBlock( // 创建并加入上一个章节块。
                            currentHeading, // 上一个章节的标题。
                            buildHeadingPath(headingStack), // 根据标题栈生成上一个章节的完整标题路径。
                            currentLevel, // 上一个章节的标题级别。
                            currentContent.toString().trim() // 上一个章节的正文内容，去掉首尾空白。
                    ));
                }

                int level = matcher.group(1).length(); // 根据 # 的数量计算标题级别。
                String heading = matcher.group(2).trim(); // 取出标题文本，并去掉首尾空白。

                headingStack[level - 1] = heading; // 把当前标题写入对应级别的位置。
                for (int i = level; i < headingStack.length; i++) { // 清空当前级别以下的旧子标题。
                    headingStack[i] = null; // 避免从上一个章节残留错误的子标题路径。
                }

                currentHeading = heading; // 更新当前章节标题。
                currentLevel = level; // 更新当前章节级别。
                currentContent = new StringBuilder(); // 开启一个新的章节正文缓冲区。
                currentContent.append(line).append("\n"); // 把标题行也放入章节内容，保留原始上下文。
            } else { // 如果当前行不是标题，就属于当前章节正文。
                currentContent.append(line).append("\n"); // 把普通正文行追加到当前章节。
            }
        }

        if (!currentContent.toString().isBlank()) { // 文档扫描结束后，如果最后一个章节有内容，需要补充入列表。
            sections.add(new SectionBlock( // 创建最后一个章节块。
                    currentHeading, // 最后一个章节标题。
                    buildHeadingPath(headingStack), // 最后一个章节的完整标题路径。
                    currentLevel, // 最后一个章节的标题级别。
                    currentContent.toString().trim() // 最后一个章节正文内容。
            ));
        }

        return sections; // 返回解析出的全部章节块。
    }

    private String buildHeadingPath(String[] headingStack) { // 根据标题栈拼出完整标题路径。
        return Arrays.stream(headingStack) // 把标题数组转换成 stream。
                .filter(Objects::nonNull) // 过滤掉没有值的标题层级。
                .reduce((a, b) -> a + " > " + b) // 按层级用 " > " 拼接成路径。
                .orElse("未命名章节"); // 如果标题栈为空，则使用默认章节名。
    }

    private String inferKnowledgeType(String resourcePath) { // 根据资源路径推断知识类型。
        if (resourcePath.contains("title")) { // 如果路径包含 title，认为是标题规则或标题模板。
            return "title_rule"; // 返回标题类知识类型。
        }
        if (resourcePath.contains("body") || resourcePath.contains("structure")) { // 如果路径包含 body 或 structure，认为是正文结构知识。
            return "body_structure"; // 返回正文结构类知识类型。
        }
        if (resourcePath.contains("forbidden")) { // 如果路径包含 forbidden，认为是禁用词或禁用表达知识。
            return "forbidden_words"; // 返回禁用词类知识类型。
        }
        if (resourcePath.contains("visual")) { // 如果路径包含 visual，认为是视觉风格或图片提示词知识。
            return "visual_style"; // 返回视觉类知识类型。
        }
        if (resourcePath.contains("cta")) { // 如果路径包含 cta，认为是转化或互动引导知识。
            return "cta_rule"; // 返回 CTA 类知识类型。
        }
        return "general"; // 如果无法识别，则归为通用知识。
    }

    private String inferPlatform(String resourcePath) { // 根据资源路径推断平台。
        if (resourcePath.contains("xiaohongshu")) { // 如果路径包含 xiaohongshu，说明是小红书语料。
            return "xiaohongshu"; // 返回小红书平台标识。
        }
        if (resourcePath.contains("douyin")) { // 如果路径包含 douyin，说明是抖音语料。
            return "douyin"; // 返回抖音平台标识。
        }
        if (resourcePath.contains("wechat")) { // 如果路径包含 wechat，说明是微信/公众号语料。
            return "wechat"; // 返回微信平台标识。
        }
        return "unknown"; // 如果路径无法识别平台，则返回 unknown。
    }
}

































