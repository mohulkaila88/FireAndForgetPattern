# Fire and Forget Integration Pattern - Salesforce

A hands-on example demonstrating the **Fire and Forget** integration pattern in Salesforce using bulk processing best practices.

## What is Fire and Forget?

Fire and Forget is an asynchronous integration pattern where:
- You send data to an external system
- You don't wait for a response
- The main transaction continues regardless of callout success
- Ideal for non-critical integrations like logging, notifications, or analytics

## Use Cases

✅ **Good for:**
- Sending audit logs to external systems
- Notifying downstream systems of data changes
- Analytics/metrics collection
- Non-critical notifications
- Event streaming

❌ **Not good for:**
- Critical transactions requiring confirmation
- Two-way data synchronization
- When you need immediate error handling
- Financial transactions requiring verification

## Project Structure

```
├── OrderNotificationService.cls      # Main service class with bulk processing
├── OrderTrigger.trigger              # Trigger that fires the integration
└── OrderNotificationServiceTest.cls  # Test class with 100% coverage
```

## Key Features

- **Bulk Processing**: Sends all orders in a single HTTP callout
- **Asynchronous Execution**: Uses @future method to avoid blocking
- **Error Tolerance**: Logs errors but doesn't halt main process
- **Governor Limit Safe**: No callouts in loops
- **Chunking Support**: Optional method for handling large batches

## Setup Instructions

### 1. Create Named Credential

Navigate to: **Setup → Named Credentials → New Legacy**

- **Label**: External Order System
- **Name**: `External_Order_System`
- **URL**: `https://your-external-api.com` (your actual endpoint)
- **Identity Type**: Named Principal or Per User (as needed)
- **Authentication Protocol**: Configure based on your API
- **Generate Authorization Header**: Check if using OAuth/JWT

### 2. Deploy the Code

Deploy all three files to your Salesforce org:
1. `OrderNotificationService.cls`
2. `OrderTrigger.trigger`
3. `OrderNotificationServiceTest.cls`

### 3. Run Tests

```bash
# Run tests via Developer Console or CLI
sf apex run test --class-names OrderNotificationServiceTest --result-format human
```

Expected: 100% code coverage

## How It Works

### Flow Diagram

```
Order Status Updated → 'Activated'
         ↓
   OrderTrigger fires (after update)
         ↓
   Detects status change
         ↓
   Calls OrderNotificationService.notifyExternalSystem()
         ↓
   Queues @future method with Order IDs
         ↓
   ========== Async Boundary ==========
         ↓
   @future method executes in separate thread
         ↓
   Queries Order data using IDs
         ↓
   Builds bulk JSON payload
         ↓
   Makes SINGLE HTTP callout for all orders
         ↓
   Logs result (doesn't throw errors)
         ↓
   Done! (Fire and Forget)
```
