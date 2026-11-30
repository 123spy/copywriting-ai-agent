package com.spy.copywritingaiagentserver.ai.workflow.service;

import com.alibaba.cloud.ai.graph.CompiledGraph;
import com.alibaba.cloud.ai.graph.RunnableConfig;
import com.spy.copywritingaiagentserver.ai.model.ContentPlanResult;
import com.spy.copywritingaiagentserver.ai.model.CopywritingResult;
import com.spy.copywritingaiagentserver.ai.model.FinalPostResult;
import com.spy.copywritingaiagentserver.ai.model.RequirementParseResult;
import com.spy.copywritingaiagentserver.ai.model.ReviewResult;
import com.spy.copywritingaiagentserver.ai.model.UserRequirement;
import com.spy.copywritingaiagentserver.ai.model.VisualPromptResult;
import com.spy.copywritingaiagentserver.ai.workflow.state.WorkflowStateKeys;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.stereotype.Service;

import java.util.HashMap;
import java.util.Map;

@Service
public class CopyWritingWorkflowService {

    private final CompiledGraph copywritingGraph;

    private final RunnableConfig runnableConfig;

    public CopyWritingWorkflowService(
            @Qualifier("copywritingGraph") CompiledGraph copywritingGraph,
            @Qualifier("mainGraphRunnableConfig") RunnableConfig runnableConfig
    ) {
        this.copywritingGraph = copywritingGraph;
        this.runnableConfig = runnableConfig;
    }

    public Map<String, Object> run(Map<String, Object> inputState) {

        inputState.put(WorkflowStateKeys.CURRENT_RETRY_COUNT, 0);

        copywritingGraph.invoke(inputState, runnableConfig);
        Map<String, Object> result = (Map<String, Object>) copywritingGraph
                .getState(runnableConfig)
                .state()
                .data()
                .get(WorkflowStateKeys.FINAL_RESULT);
        return result;

    }

    public FinalPostResult generate(UserRequirement userRequirement) {
        Map<String, Object> inputState = new HashMap<>();
        inputState.put(WorkflowStateKeys.USER_REQUIREMENT, userRequirement);

        Map<String, Object> result = this.run(inputState);
        return this.toFinalPostResult(result);
    }

    private FinalPostResult toFinalPostResult(Map<String, Object> result) {
        if (result == null) {
            return null;
        }

        FinalPostResult finalPostResult = new FinalPostResult();
        finalPostResult.setRequirementParseResult(
                (RequirementParseResult) result.get(WorkflowStateKeys.REQUIREMENT_PARSE_RESULT)
        );
        finalPostResult.setContentPlanResult(
                (ContentPlanResult) result.get(WorkflowStateKeys.CONTENT_PLAN_RESULT)
        );
        finalPostResult.setCopywritingResult(
                (CopywritingResult) result.get(WorkflowStateKeys.COPYWRITING_RESULT)
        );
        finalPostResult.setVisualPromptResult(
                (VisualPromptResult) result.get(WorkflowStateKeys.VISUAL_PROMPT_RESULT)
        );
        finalPostResult.setImageUrl(
                (String) result.get(WorkflowStateKeys.IMAGE_URL)
        );
        finalPostResult.setReviewResult(
                (ReviewResult) result.get(WorkflowStateKeys.REVIEW_RESULT)
        );
        return finalPostResult;
    }
}
