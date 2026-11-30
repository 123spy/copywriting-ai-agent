package com.spy.copywritingaiagentmcpserver.config;


import com.spy.copywritingaiagentmcpserver.tool.KeywordExpandMcpTool;
import com.spy.copywritingaiagentmcpserver.tool.WebScrapingMcpTool;
import com.spy.copywritingaiagentmcpserver.tool.WebSearchMcpTool;
import org.springframework.ai.tool.ToolCallbackProvider;
import org.springframework.ai.tool.ToolCallbacks;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration
public class McpToolConfig {

    @Bean
    public ToolCallbackProvider toolCallbackProvider(
            WebSearchMcpTool webSearchMcpTool,
            WebScrapingMcpTool webScrapingMcpTool,
            KeywordExpandMcpTool keywordExpandMcpTool
    ) {
        return ToolCallbackProvider.from(
                ToolCallbacks.from(
                        webSearchMcpTool,
                        webScrapingMcpTool,
                        keywordExpandMcpTool
                )
        );
    }
}