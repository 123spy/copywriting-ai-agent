package com.spy.copywritingaiagentserver.ai.model;

import lombok.Data;
import org.springframework.ai.document.Document;

@Data
public class RecallCandidate {
    Document document;
    RecallType type;
    int rank;
    double score;


    public RecallCandidate(Document document, RecallType type, int rank, double score) {
        this.document = document;
        this.type = type;
        this.rank = rank;
        this.score = score;
    }
}
