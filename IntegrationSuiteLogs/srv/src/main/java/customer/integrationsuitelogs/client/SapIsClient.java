package customer.integrationsuitelogs.client;

import java.util.List;
import java.util.Map;

import org.springframework.core.ParameterizedTypeReference;
import org.springframework.web.client.RestClient;

public record SapIsClient(RestClient rest) {
    /** Pour : GET /Entities?... — liste d'entités dans d.results */
    public static final ParameterizedTypeReference<Map<String, Map<String, List<Map<String, Object>>>>> ODATA_V2_LIST = new ParameterizedTypeReference<>() {
    };

    /** Pour : GET /Entities('key') — une entité dans d */
    public static final ParameterizedTypeReference<Map<String, Map<String, Object>>> ODATA_V2_SINGLE = new ParameterizedTypeReference<>() {
    };

}