/**
 * Fire and Forget Integration Pattern Example - BULK PROCESSING
 * This class demonstrates sending data to an external system asynchronously
 * using a SINGLE callout for multiple records (best practice)
 */
public class OrderNotificationService {
    
    /**
     * Synchronous method that fires the async callout
     * This can be called from triggers, flows, or other classes
     */
    public static void notifyExternalSystem(List<Order> orders) {
        // Collect order IDs to pass to future method
        Set<Id> orderIds = new Set<Id>();
        for (Order ord : orders) {
            orderIds.add(ord.Id);
        }
        
        // Fire and forget - execute asynchronously
        if (!orderIds.isEmpty() && !System.isFuture()) {
            sendOrderNotificationAsync(orderIds);
        }
    }
    
    /**
     * Future method for async callout - BULK PROCESSING
     * Sends ALL orders in a SINGLE HTTP request
     */
    @future(callout=true)
    public static void sendOrderNotificationAsync(Set<Id> orderIds) {
        try {
            // Query order details
            List<Order> orders = [
                SELECT Id, OrderNumber, Status, TotalAmount, 
                       Account.Name, EffectiveDate
                FROM Order 
                WHERE Id IN :orderIds
            ];
            
            // Build SINGLE payload with ALL orders
            String payload = buildBulkOrderPayload(orders);
            
            // Make SINGLE HTTP callout for all orders
            HttpRequest req = new HttpRequest();
            req.setEndpoint('callout:External_Order_System/api/orders/bulk');
            req.setMethod('POST');
            req.setHeader('Content-Type', 'application/json');
            req.setTimeout(120000);
            req.setBody(payload);
            
            Http http = new Http();
            HttpResponse res = http.send(req);
            
            // Optional: Log the attempt (not waiting for success)
            System.debug('Bulk order notification sent for ' + orders.size() + 
                       ' orders, Status Code: ' + res.getStatusCode());
            
            // Note: We're not processing the response or throwing errors
            // This is the "forget" part of fire and forget
            
        } catch (Exception e) {
            // Log error but don't throw - fire and forget means we don't halt process
            System.debug('Error in fire and forget: ' + e.getMessage());
            
            // Optional: Create a log record for monitoring
            createErrorLog(e, orderIds);
        }
    }
    
    /**
     * Build JSON payload with ALL orders in a single array
     * BEST PRACTICE: Single callout for multiple records
     */
    private static String buildBulkOrderPayload(List<Order> orders) {
        List<Map<String, Object>> orderList = new List<Map<String, Object>>();
        
        for (Order ord : orders) {
            Map<String, Object> orderData = new Map<String, Object>{
                'orderId' => ord.Id,
                'orderNumber' => ord.OrderNumber,
                'status' => ord.Status,
                'amount' => ord.TotalAmount,
                'customerName' => ord.Account.Name,
                'orderDate' => ord.EffectiveDate
            };
            orderList.add(orderData);
        }
        
        Map<String, Object> payload = new Map<String, Object>{
            'orders' => orderList,
            'totalCount' => orders.size(),
            'timestamp' => System.now().format('yyyy-MM-dd\'T\'HH:mm:ss\'Z\''),
            'source' => 'Salesforce'
        };
        
        return JSON.serialize(payload);
    }
    
    /**
     * Create error log for monitoring (optional)
     */
    private static void createErrorLog(Exception e, Set<Id> orderIds) {
        // You could insert into a custom object for monitoring
        // Error_Log__c log = new Error_Log__c(
        //     Error_Message__c = e.getMessage(),
        //     Stack_Trace__c = e.getStackTraceString(),
        //     Order_Ids__c = String.join(new List<Id>(orderIds), ','),
        //     Record_Count__c = orderIds.size()
        // );
        // insert log;
    }
    
    /**
     * Alternative: Chunk large batches if API has size limits
     * Use this if external API can't handle 200 orders at once
     */
    @future(callout=true)
    public static void sendOrderNotificationChunked(Set<Id> orderIds) {
        try {
            List<Order> orders = [
                SELECT Id, OrderNumber, Status, TotalAmount, 
                       Account.Name, EffectiveDate
                FROM Order 
                WHERE Id IN :orderIds
            ];
            
            // Chunk into groups (e.g., 50 orders per callout)
            Integer chunkSize = 50;
            Integer totalCallouts = 0;
            
            for (Integer i = 0; i < orders.size(); i += chunkSize) {
                Integer endIndex = Math.min(i + chunkSize, orders.size());
                List<Order> chunk = orders.subList(i, endIndex);
                
                String payload = buildBulkOrderPayload(chunk);
                
                HttpRequest req = new HttpRequest();
                req.setEndpoint('callout:External_Order_System/api/orders/bulk');
                req.setMethod('POST');
                req.setHeader('Content-Type', 'application/json');
                req.setTimeout(120000);
                req.setBody(payload);
                
                Http http = new Http();
                HttpResponse res = http.send(req);
                totalCallouts++;
                
                System.debug('Chunk ' + totalCallouts + ' sent: ' + 
                           chunk.size() + ' orders, Status: ' + res.getStatusCode());
            }
            
            System.debug('Total callouts made: ' + totalCallouts);
            
        } catch (Exception e) {
            System.debug('Error in chunked fire and forget: ' + e.getMessage());
            createErrorLog(e, orderIds);
        }
    }
}