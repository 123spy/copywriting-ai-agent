package com.spy.copywritingaiagentserver.ai.workflow.node;

import com.alibaba.cloud.ai.graph.OverAllState;
import com.spy.copywritingaiagentserver.ai.agent.PlannerAgent;
import com.spy.copywritingaiagentserver.ai.model.ContentPlanResult;
import com.spy.copywritingaiagentserver.ai.model.RequirementParseResult;
import com.spy.copywritingaiagentserver.ai.workflow.state.WorkflowStateKeys;
import com.spy.copywritingaiagentserver.ai.workflow.state.WorkflowStateReader;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

import java.util.List;
import java.util.Map;

@Component
@RequiredArgsConstructor
public class PlanNode {

    private final PlannerAgent plannerAgent;
    private final WorkflowStateReader reader;

    public Map<String, Object> execute(OverAllState state) {
        RequirementParseResult requirementParseResult = reader.get(state, WorkflowStateKeys.REQUIREMENT_PARSE_RESULT, RequirementParseResult.class);


        ContentPlanResult contentPlanResult = plannerAgent.execute(requirementParseResult);

        return Map.of(
                WorkflowStateKeys.CONTENT_PLAN_RESULT, contentPlanResult,
                WorkflowStateKeys.TRACE_LOGS, List.of("planNode finished")
        );
    }

}
