package com.spy.copywritingaiagentserver.ai.workflow.node;

import com.alibaba.cloud.ai.graph.OverAllState;
import com.spy.copywritingaiagentserver.ai.model.RecallQuery;
import com.spy.copywritingaiagentserver.ai.model.RecallType;
import com.spy.copywritingaiagentserver.ai.model.RequirementParseResult;
import com.spy.copywritingaiagentserver.ai.service.KnowledgeRetrievalService;
import com.spy.copywritingaiagentserver.ai.workflow.state.WorkflowStateKeys;
import com.spy.copywritingaiagentserver.ai.workflow.state.WorkflowStateReader;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

import java.util.List;
import java.util.Map;

@Component
@RequiredArgsConstructor
public class RetrieveNode {

    private final KnowledgeRetrievalService knowledgeRetrievalService;
    private final WorkflowStateReader reader;

    public Map<String, Object> execute(OverAllState state) {
        RequirementParseResult requirementParseResult = reader.get(state, WorkflowStateKeys.REQUIREMENT_PARSE_RESULT, RequirementParseResult.class);

        List<RecallQuery> queries = List.of(
                new RecallQuery(
                        RecallType.PLANNING,
                        """
                        平台：%s
                        主题：%s
                        人群：%s
                        风格：%s
                        内容结构
                        平台规则
                        文案策划
                        """.formatted(
                                requirementParseResult.getPlatform(),
                                requirementParseResult.getTopic(),
                                requirementParseResult.getTargetAudience(),
                                requirementParseResult.getTone()
                        ),
                        4
                ),
                new RecallQuery(
                        RecallType.TITLE,
                        """
                        平台：%s
                        主题：%s
                        标题规则
                        标题模板
                        爆款标题
                        """.formatted(
                                requirementParseResult.getPlatform(),
                                requirementParseResult.getTopic()
                        ),
                        4
                ),
                new RecallQuery(
                        RecallType.CTA,
                        """
                        平台：%s
                        内容目标：%s
                        CTA
                        互动引导
                        转化话术
                        """.formatted(
                                requirementParseResult.getPlatform(),
                                requirementParseResult.getContentGoal()
                        ),
                        4
                ),
                new RecallQuery(
                        RecallType.VISUAL,
                        """
                        平台：%s
                        主题：%s
                        风格：%s
                        视觉风格
                        配图提示词
                        """.formatted(
                                requirementParseResult.getPlatform(),
                                requirementParseResult.getTopic(),
                                requirementParseResult.getTone()
                        ),
                        4
                )
        );
        String references = knowledgeRetrievalService.multiRecallAsText(queries, requirementParseResult.getPlatform(), 6);
//        String references = knowledgeRetrievalService.searchAsTextByPlatform(ragQuery, 6, requirementParseResult.getPlatform());

        return Map.of(
                WorkflowStateKeys.RAG_REFERENCE, references,
                WorkflowStateKeys.TRACE_LOGS, List.of("retrieveNode finished")
        );
    }

}
