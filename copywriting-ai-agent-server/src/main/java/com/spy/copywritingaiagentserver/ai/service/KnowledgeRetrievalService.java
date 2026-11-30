package com.spy.copywritingaiagentserver.ai.service;

import com.spy.copywritingaiagentserver.ai.model.RecallCandidate;
import com.spy.copywritingaiagentserver.ai.model.RecallQuery;
import com.spy.copywritingaiagentserver.ai.model.RecallType;
import lombok.extern.slf4j.Slf4j;
import org.springframework.ai.document.Document;
import org.springframework.ai.vectorstore.SearchRequest;
import org.springframework.ai.vectorstore.VectorStore;
import org.springframework.ai.vectorstore.filter.FilterExpressionBuilder;
import org.springframework.stereotype.Service;

import java.util.*;
import java.util.stream.Collectors;

@Slf4j
@Service
public class KnowledgeRetrievalService {

    private final VectorStore vectorStore;

    public KnowledgeRetrievalService(VectorStore pgVectorStore) {
        this.vectorStore = pgVectorStore;
    }

    public List<Document> search(String query, int topK) {
        SearchRequest request = SearchRequest.builder()
                .query(query)
                .topK(topK)
                .similarityThreshold(0.4)
                .build();

        List<Document> results = vectorStore.similaritySearch(request);
//        log.info("检索 query={}, topK={}, 命中数量={}", query, topK, results == null ? 0 : results.size());
        return results;
    }

    public String searchAsText(String query, int topK) {
        List<Document> docs = search(query, topK);
        if (docs == null || docs.isEmpty()) {
            return "";
        }

        return docs.stream()
                .map(Document::getText)
                .collect(Collectors.joining("\n\n---\n\n"));
    }

    public List<Document> searchAsTextByPlatform(String query, int topK, String platform) {
        String normalizedPlatform = normalizePlatform(platform);

        FilterExpressionBuilder builder = new FilterExpressionBuilder();

        SearchRequest request = SearchRequest.builder()
                .query(query)
                .topK(topK)
                .similarityThreshold(0.4)
                .filterExpression(builder.eq("platform", normalizedPlatform).build())
                .build();
        List<Document> documents = vectorStore.similaritySearch(request);
        return documents;
//        if (documents == null || documents.isEmpty()) {
//            return "";
//        }
//        return documents.stream()
//                .map(Document::getText)
//                .collect(Collectors.joining("\n\n---\n\n"));
    }

    public String multiRecallAsText(List<RecallQuery> queries, String platform, int finalTopK) {
        List<RecallCandidate> candidates = new ArrayList<>();

        for (RecallQuery recallQuery : queries) {
            List<Document> docs = searchAsTextByPlatform(
                    recallQuery.getQuery(),
                    recallQuery.getTopK(),
                    platform
            );

            for (int i = 0; i < docs.size(); i++) {
                candidates.add(new RecallCandidate(
                        docs.get(i),
                        recallQuery.getType(),
                        i + 1,
                        0));
            }
        }

        List<Document> rerankDocs = rrfRerank(candidates, finalTopK);
        return rerankDocs.stream()
                .map(Document::getText)
                .collect(Collectors.joining("\n\n---\n\n"));
    }

    private List<Document> rrfRerank(List<RecallCandidate> candidates, int finalTopK) {

        int k = 60;
        HashMap<String, Document> docMap = new HashMap<>();
        HashMap<String, Double> scoreMap = new HashMap<>();

        for (RecallCandidate candidate : candidates) {
            Document doc = candidate.getDocument();

            String docKey = getDocumentKey(doc);

            docMap.putIfAbsent(docKey, doc);

            double rrfScore = 1.0 / (k + candidate.getRank());
            double boostScore = metadataBoost(doc, candidate.getType());

            scoreMap.merge(docKey, rrfScore + boostScore, Double::sum);
        }

        return scoreMap.entrySet().stream()
                .sorted(Map.Entry.<String, Double>comparingByValue().reversed())
                .limit(finalTopK)
                .map(entry -> docMap.get(entry.getKey()))
                .toList();
    }

    private double metadataBoost(Document doc, RecallType type) {
        Map<String, Object> metadata = doc.getMetadata();

        String knowledgeType = String.valueOf(metadata.getOrDefault("knowledgeType", ""));
        String headingPath = String.valueOf(metadata.getOrDefault("headingPath", ""));

        double boost = 0;

        if (type == RecallType.TITLE && knowledgeType.contains("title")) {
            boost += 0.1;
        }

        if (type == RecallType.CTA && knowledgeType.contains("cta")) {
            boost += 0.1;
        }

        if (type == RecallType.VISUAL && knowledgeType.contains("visual")) {
            boost += 0.1;
        }

        if (type == RecallType.PLANNING && knowledgeType.contains("body")) {
            boost += 0.1;
        }

        if (headingPath.contains("案例")) {
            boost += 0.05;
        }

        return boost;
    }

    private String getDocumentKey(Document doc) {
        if(doc.getId() != null && !doc.getId().isBlank()) {
            return doc.getId();
        }
        return String.valueOf(doc.getText().hashCode());
    }


    private String normalizePlatform(String platform) {
        if (platform == null) {
            return "unknown";
        }
        if (platform.contains("小红书")) {
            return "xiaohongshu";
        }
        if (platform.contains("抖音")) {
            return "douyin";
        }
        if (platform.contains("公众号") || platform.contains("微信")) {
            return "wechat";
        }
        return "unknown";
    }
}