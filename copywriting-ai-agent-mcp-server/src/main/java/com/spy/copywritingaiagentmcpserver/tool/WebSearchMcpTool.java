package com.spy.copywritingaiagentmcpserver.tool;

import cn.hutool.http.HttpUtil;
import cn.hutool.json.JSONArray;
import cn.hutool.json.JSONObject;
import cn.hutool.json.JSONUtil;
import org.springframework.ai.tool.annotation.Tool;
import org.springframework.ai.tool.annotation.ToolParam;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import java.util.HashMap;
import java.util.Map;

@Component
public class WebSearchMcpTool {

    private static final String SEARCH_API_URL = "https://www.searchapi.io/api/v1/search";

    @Value("${search-api.api-key}")
    private String apiKey;

    @Tool(description = "Search the web and return top results with title, link, and snippet.")
    public String searchWeb(
            @ToolParam(description = "Search query keyword") String query,
            @ToolParam(description = "Search engine, e.g. baidu/google/bing") String engine,
            @ToolParam(description = "Maximum number of results to return") Integer topK
    ) {
        if (query == null || query.trim().isEmpty()) {
            return "Search query cannot be empty.";
        }

        if (apiKey == null || apiKey.isBlank()) {
            return "Search API key is missing.";
        }

        String finalEngine = (engine == null || engine.isBlank()) ? "baidu" : engine.trim();
        int finalTopK = (topK == null || topK <= 0) ? 5 : Math.min(topK, 10);

        Map<String, Object> params = new HashMap<>();
        params.put("q", query.trim());
        params.put("api_key", apiKey);
        params.put("engine", finalEngine);

        String response = HttpUtil.get(SEARCH_API_URL, params);
        JSONObject json = JSONUtil.parseObj(response);
        JSONArray organicResults = json.getJSONArray("organic_results");

        if (organicResults == null || organicResults.isEmpty()) {
            return "No search results found.";
        }

        StringBuilder sb = new StringBuilder();
        int limit = Math.min(finalTopK, organicResults.size());

        for (int i = 0; i < limit; i++) {
            JSONObject item = organicResults.getJSONObject(i);
            sb.append(i + 1).append(". ")
                    .append("Title: ").append(item.getStr("title", "N/A")).append("\n")
                    .append("Link: ").append(item.getStr("link", "N/A")).append("\n")
                    .append("Snippet: ").append(item.getStr("snippet", "")).append("\n\n");
        }

        return sb.toString();
    }
}