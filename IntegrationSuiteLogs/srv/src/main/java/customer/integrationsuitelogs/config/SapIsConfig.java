package customer.integrationsuitelogs.config;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.MediaType;
import org.springframework.web.client.RestClient;

import customer.integrationsuitelogs.client.SapIsClient;

@Configuration
public class SapIsConfig {

    @Bean
    public SapIsClient sapIsClient(
            @Value("${SAP_IS_API_URL}") String apiUrl,
            @Value("${SAP_IS_API_URL_SUFFIX}") String apiUrlSuffix,
            @Value("${SAP_IS_API_KEY}") String apiKey) {
        RestClient rest = RestClient.builder()
                .baseUrl(apiUrl + apiUrlSuffix)
                .defaultHeader("APIKey", apiKey)
                .defaultHeader("Accept", MediaType.APPLICATION_JSON_VALUE)
                .build();
        return new SapIsClient(rest);
    }
}