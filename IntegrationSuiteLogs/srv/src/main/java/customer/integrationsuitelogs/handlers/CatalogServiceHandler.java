package customer.integrationsuitelogs.handlers;

import customer.integrationsuitelogs.client.SapIsClient;
import java.util.List;
import java.util.Map;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;
import cds.gen.catalogservices.CatalogServices_;
import cds.gen.MessageProcessingLogs;
import cds.gen.catalogservices.GetMessageProcessingLogsContext;

import com.sap.cds.services.handler.EventHandler;
import com.sap.cds.services.handler.annotations.On;
import com.sap.cds.services.handler.annotations.ServiceName;

@Component
@ServiceName(CatalogServices_.CDS_NAME)
public class CatalogServiceHandler implements EventHandler {


    @Autowired
    private SapIsClient sapIsClient;

    @On(event = GetMessageProcessingLogsContext.CDS_NAME)
    public void onGetMessageProcessingLogsContext(GetMessageProcessingLogsContext ctx) {

        Map<String, Map<String, List<Map<String, Object>>>> response = sapIsClient.rest().get()
                .uri("/MessageProcessingLogs")
                .retrieve()
                .body(SapIsClient.ODATA_V2_LIST);

        List<Map<String, Object>> results = response.get("d").get("results");

        List<MessageProcessingLogs> logs = results.stream()
                .map(MessageProcessingLogs::of)
                .toList();

        ctx.setResult(logs);
        ctx.setCompleted();
    }
}
