package com.spy.copywritingaiagentserver.ai.model;

import lombok.Data;

@Data
public class RecallQuery {
    RecallType type;
    String query;
    int topK;


    public RecallQuery(RecallType type, String query, int topK) {
        this.type = type;
        this.query = query;
        this.topK = topK;
    }
}
