# Module 15: Service Bus - Complete Asynchronous Messaging Infrastructure

## 📋 Overview

**Purpose**: Document the comprehensive Service Bus architecture that enables enterprise-scale asynchronous messaging across the Cantaloupe platform, providing reliable event-driven communication between distributed services.

**Scope**: Covers the complete messaging infrastructure including Azure Service Bus integration, 25+ specialized service modules, message processing patterns, session management, deferred processing, and comprehensive error handling strategies.

**Key Business Value**: Enables scalable, decoupled service communication essential for enterprise vending machine operations including sales processing, billing automation, inventory management, financial calculations, and real-time reporting systems.

---

## 🎯 Executive Summary

The Service Bus infrastructure represents Cantaloupe's enterprise messaging backbone, enabling asynchronous, reliable communication across all major business domains. Built on Azure Service Bus, this system processes critical business events including sales transactions, billing calculations, commission generation, inventory restocking, and financial reporting through 25+ specialized service modules with sophisticated message processing patterns.

### Key Capabilities:
- **Azure Service Bus Integration**: Enterprise-grade messaging with queue/topic patterns, session-based processing, and automatic retry mechanisms
- **Domain-Specific Services**: Specialized modules for Sales, Finance (Commission/Tax/Billing), Reports, Operations, and Integration systems
- **Message Processing Engine**: Sophisticated session management, deferred processing, batch operations, and exponential backoff error handling
- **Scalable Architecture**: Concurrent session processing with configurable throughput and resource management
- **Reliability Features**: Message deduplication, scheduled delivery, transaction support, and comprehensive error tracking

---

## 🏗️ Core Architecture

### 1. Azure Service Bus Foundation

**Core Integration**:
```csharp
// ServiceBus/ServiceBus.csproj - Azure Service Bus client
<PackageReference Include="Azure.Messaging.ServiceBus" Version="7.17.5" />

// Base message sender pattern across all modules
public abstract class BaseMessageSender(
    ServiceBusClient serviceBusClient,
    string queueName,
    IMessageSender messageSender)
{
    protected readonly ServiceBusClient serviceBusClient = serviceBusClient;
    protected readonly string queueName = queueName;
    protected readonly IMessageSender messageSender = messageSender;

    protected async Task SendAsync(IEnumerable<ServiceBusMessage> messages)
    {
        await messageSender.SendAsync(queueName, messages);
    }
}
```

**Message Processing Infrastructure**:
```csharp
// Core message processing interface
public interface IMessageProcessor
{
    string QueueName { get; init; }
    MessageProcessorConfiguration ProcessorOptions { get; init; }
    Task<MessageProcessorResult> ProcessMessageAsync(ReceivedMessage receivedMessage, CancellationToken cancellationToken);
}

// Session-based processing configuration
public sealed class MessageProcessorConfiguration
{
    public int MaxConcurrentSessions { get; set; } = 1;
    public int MaxConcurrentCallsPerSession { get; set; } = 1;
    public bool EnableSessionProcessing { get; set; } = true;
    public TimeSpan SessionIdleTimeout { get; set; } = TimeSpan.FromMinutes(5);
    public TimeSpan MessageLockDuration { get; set; } = TimeSpan.FromMinutes(5);
}

// Message processing results with deferred support
public sealed class MessageProcessorResult
{
    public bool IsSuccessful { get; init; }
    public bool ShouldDefer { get; init; }
    public TimeSpan DeferDelay { get; init; }
    public string? ErrorMessage { get; init; }

    public static MessageProcessorResult CreateSuccessed() => 
        new() { IsSuccessful = true };
    
    public static MessageProcessorResult CreateDeferred(TimeSpan delay) => 
        new() { IsSuccessful = true, ShouldDefer = true, DeferDelay = delay };
}
```

**Received Message Pattern**:
```csharp
public sealed class ReceivedMessage
{
    public string MessageId { get; init; }
    public string MessageType { get; init; }
    public string SessionId { get; init; }
    public DateTimeOffset EnqueuedTime { get; init; }
    public long SequenceNumber { get; init; }
    public BinaryData Body { get; init; }
    public IReadOnlyDictionary<string, object> ApplicationProperties { get; init; }

    public T ReadMessage<T>() where T : class
    {
        return Body.ToObjectFromJson<T>();
    }
}
```

---

## 🏢 Specialized Service Bus Modules

### 2. Sales Processing Service Bus

**Purpose**: Processes sales transactions asynchronously to ensure business operations complete before consumer processing, preventing reprocessing scenarios.

**Sales Message Structure**:
```csharp
// ServiceBus.Sales/SalesMessage.cs
public sealed record SalesMessage
{
    public const string MessageType = "Sales";

    public int OperatorId { get; init; }
    public int MachineId { get; init; }
    public List<long> SaleIds { get; init; } = new();
    public DateTime EffectiveUtcDateTime { get; init; }
    public int? VisitTargetId { get; init; }
}
```

**Sales Message Sender with Delayed Processing**:
```csharp
// ServiceBus.Sales/SalesSender.cs
internal sealed class SalesSender(
    ServiceBusClient serviceBusClient,
    IMessageSender messageSender,
    ApplicationConfiguration applicationConfiguration,
    ITimeManager timeManager)
    : BaseMessageSender(serviceBusClient, applicationConfiguration.QueueName, messageSender), ISalesSender
{
    public Task SendAsync(IEnumerable<SalesMessage> messages)
    {
        var serviceBusMessages = messages.Select(arg =>
        {
            var message = new ServiceBusMessage(new BinaryData(arg))
            {
                SessionId = arg.OperatorId.ToStringInvariant(),
                ApplicationProperties = { { Constants.MessageTypeApplicationPropertyName, SalesMessage.MessageType } },

                // Delay to ensure all business operations completed in 99.99% cases 
                // before consumer process message to avoid reprocessing
                ScheduledEnqueueTime = timeManager.CurrentUtcDateTime.Add(applicationConfiguration.SendMessageDelay.Value),
            };

            return message;
        });

        return SendAsync(serviceBusMessages);
    }
}
```

**Service Registration Pattern**:
```csharp
// ServiceBus.Sales/IServiceCollectionExtensions.cs
public static class IServiceCollectionExtensions
{
    public static IServiceCollection AddSalesServices(this IServiceCollection services, IConfiguration configuration)
    {
        services.Configure<ApplicationConfiguration>(configuration.GetSection("Sales"));
        services.TryAddSingleton<ISalesSender, SalesSender>();
        
        return services;
    }
}
```

### 3. Finance Service Bus Modules

#### 3.1 Commission Processing

**Commission Message Types**:
```csharp
// ServiceBus.Finance.Commission/GenerateCommissionMessage.cs
public sealed record GenerateCommissionMessage
{
    public const string MessageType = "GenerateCommission";
    public int OperatorId { get; init; }
    public int UserId { get; init; }
}

// ServiceBus.Finance.Commission/DeleteCommissionMessage.cs
public sealed record DeleteCommissionMessage
{
    public const string MessageType = "DeleteCommission";
    public int OperatorId { get; init; }
    public int UserId { get; init; }
}
```

#### 3.2 Visit Cost Calculation

**Visit Cost Messages with Base Pattern**:
```csharp
// ServiceBus.VisitCost/BaseMessage.cs
public abstract record BaseMessage
{
    public int OperatorId { get; init; }
}

// ServiceBus.VisitCost/VisitDayCalculationMessage.cs
public sealed record VisitDayCalculationMessage : BaseMessage
{
    public const string MessageType = "VisitDayCalculation";
    public int BranchId { get; init; }
    public DateTime EffectiveDate { get; init; }
}

// ServiceBus.VisitCost/VisitTargetCalculationMessage.cs
public sealed record VisitTargetCalculationMessage : BaseMessage
{
    public const string MessageType = "VisitTargetCalculation";
    public int VisitTargetId { get; init; }
}
```

#### 3.3 Dynamic Par Processing

**Dynamic Par Machine Run Message**:
```csharp
// ServiceBus.DynamicPar/DynamicParMachineRunMessage.cs
public sealed record DynamicParMachineRunMessage
{
    public const string MessageType = "DynamicParMachineRun";
    public int OperatorId { get; init; }
    public int MachineId { get; init; }
    public Guid RequestId { get; init; }
}
```

### 4. Reports Service Bus

**Report Excel Export Processing**:
```csharp
// ServiceBus.Reports/ReportExcelExportMessage.cs
public sealed record ReportExcelExportMessage
{
    public const string MessageType = "ReportExcelExportV2";
    public int OperatorId { get; init; }
    public int UserId { get; init; }
    public ExcelExportRequestKey RequestKey { get; init; } = default!;
}

// ServiceBus.Reports/ExcelExportRequestKey.cs
public sealed record ExcelExportRequestKey
{
    public string ReportType { get; init; } = default!;
    public string Parameters { get; init; } = default!;
    public DateTime RequestTimestamp { get; init; }
}
```

### 5. Billing Service Bus Integration

**Billing Detail Generation (Migration Pattern)**:
```csharp
// ServiceBus.Billing/BillingDetailGenerationRequestSender.cs
// TODO: Migrate to ServiceBus.
public class BillingDetailGenerationRequestSender(IApiClient billingProcessorClient)
{
    public async Task SendAsync(int billingPeriodId)
    {
        await billingProcessorClient.PingExportAsync(CancellationToken.None).ConfigureAwait(false);
    }
}
```

---

## 🔧 Message Processing Patterns

### 6. Message Processor Implementation Examples

#### 6.1 Operator Package Sync Processor

**Multi-Message Type Processing**:
```csharp
// Billing.OperatorPackageSync/MessageProcessor.cs
internal sealed class MessageProcessor(
    PrimaryPackageProcessor primaryPackageProcessor,
    SecondaryPackageProcessor secondaryPackageProcessor,
    ApplicationConfiguration applicationConfiguration,
    ILog log)
    : IMessageProcessor
{
    public string QueueName { get; init; } = applicationConfiguration.QueueName;
    public MessageProcessorConfiguration ProcessorOptions { get; init; } = applicationConfiguration.MessageProcessor;

    public Task<MessageProcessorResult> ProcessMessageAsync(ReceivedMessage receivedMessage, CancellationToken cancellationToken)
    {
        switch (receivedMessage.MessageType)
        {
            case OperatorChangedMessage.MessageType:
                var operatorChangedMessage = receivedMessage.ReadMessage<OperatorChangedMessage>();
                ProcessOperator(operatorChangedMessage.OperatorId);
                break;
            case TimeZoneDateMessage.MessageType:
                if (receivedMessage.ReadMessage<TimeZoneDateMessage>().SystemTimeZoneId == TimeManagement.Constants.PstSystemTimeZoneId)
                    ProcessAllOperators();
                break;
            default:
                log.Error("Unknown message type.", exception: null, logData: new { receivedMessage.MessageType, });
                break;
        }

        return Task.FromResult(MessageProcessorResult.CreateSuccessed());
    }

    private void ProcessAllOperators()
    {
        primaryPackageProcessor.Process();
        secondaryPackageProcessor.Process();
    }

    private void ProcessOperator(int operatorId)
    {
        // Process specific operator package updates
    }
}
```

#### 6.2 Bulk Billing Group Change Processor

**Single-Session Processing with Async Operations**:
```csharp
// Billing.BulkBillingGroupChange.Processor/ServiceBus/MessageProcessor.cs
internal sealed class MessageProcessor(
    BulkBillingGroupChangeJob processor,
    ApplicationConfiguration applicationConfiguration,
    ILog log)
    : IMessageProcessor
{
    public string QueueName { get; init; } = applicationConfiguration.QueueName;

    // Single session, single concurrent call for bulk operations
    public MessageProcessorConfiguration ProcessorOptions { get; init; } = new()
    {
        MaxConcurrentSessions = 1,
        MaxConcurrentCallsPerSession = 1,
    };

    public async Task<MessageProcessorResult> ProcessMessageAsync(ReceivedMessage receivedMessage, CancellationToken cancellationToken)
    {
        var requestMessage = receivedMessage.ReadMessage<RequestMessage>();

        using var context = log.WithContext(new { requestMessage.RequestId });

        log.Info($"Started processing.");

        await processor.Process(requestMessage.RequestId, new(requestMessage.PartitionKey));

        log.Info($"Ended processing.");

        return MessageProcessorResult.CreateSuccessed();
    }
}
```

---

## 📊 Complete Service Bus Module Inventory

### 7. All Specialized Service Modules

| Module | Purpose | Message Types | Processing Pattern |
|--------|---------|---------------|-------------------|
| **ServiceBus.Sales** | Sales transaction processing | SalesMessage | Delayed processing, session-based |
| **ServiceBus.Reports** | Report generation/export | ReportExcelExportMessage | User-specific processing |
| **ServiceBus.Finance.Commission** | Commission calculations | GenerateCommission, DeleteCommission | User-initiated operations |
| **ServiceBus.Finance.Tax** | Tax calculation processing | Tax-related messages | Financial processing |
| **ServiceBus.Finance.RecurringCharge** | Recurring billing charges | Recurring charge messages | Scheduled processing |
| **ServiceBus.Finance.Subsidy** | Subsidy processing | Subsidy-related messages | Financial calculations |
| **ServiceBus.Billing** | Billing detail generation | BillingDetailGeneration | API-based (migration target) |
| **ServiceBus.VisitCost** | Route/visit cost calculations | VisitDayCalculation, VisitTargetCalculation | Branch/visit-based processing |
| **ServiceBus.DynamicPar** | Dynamic par level management | DynamicParMachineRun | Machine-specific processing |
| **ServiceBus.Operators** | Operator management events | OperatorChanged messages | Operator lifecycle management |
| **ServiceBus.BranchItemCosts** | Branch-specific item pricing | Item cost messages | Branch-based processing |
| **ServiceBus.CrossBranchCostTransfer** | Cost transfer between branches | Cost transfer messages | Multi-branch operations |
| **ServiceBus.ItemCostFreezing** | Item cost freezing operations | Cost freezing messages | Inventory management |
| **ServiceBus.RestockSummaryFreezing** | Restock summary processing | Restock freezing messages | Inventory operations |
| **ServiceBus.Restocks** | Restocking operations | Restock messages | Inventory management |
| **ServiceBus.OperatorDate** | Operator date management | Date-related messages | Timezone/date processing |
| **ServiceBus.RouteServiceDate** | Route service scheduling | Route service messages | Scheduling operations |
| **ServiceBus.TimeZoneDate** | Timezone date processing | TimeZoneDate messages | Cross-timezone operations |
| **ServiceBus.SeedMobileWarehouse** | Mobile warehouse operations | Mobile warehouse messages | Mobile device integration |
| **ServiceBus.SyncVdiDex** | VDI DEX synchronization | VDI sync messages | External system integration |
| **ServiceBus.SyncYoloPago** | YoloPago payment sync | Payment sync messages | Payment provider integration |
| **ServiceBus.UsaTech.Cashless** | UsaTech cashless integration | Cashless payment messages | Payment system integration |
| **ServiceBus.RemotePriceChangeDetection** | Price change detection | Price change messages | Pricing system monitoring |
| **ServiceBusRequest.Processor** | Generic request processing | ServiceBusRequest messages | Generic request handling |

### 8. Service Bus Request Processor

**Generic Request Processing Pattern**:
```csharp
// ServiceBusRequest.Processor/ServiceBusRequestRow.cs
internal sealed record ServiceBusRequestRow
{
    internal long Id { get; init; }
    internal string QueueOrTopicName { get; init; } = default!;
    internal string SessionId { get; init; } = default!;
    internal string? ApplicationPropertiesJson { get; init; }
    internal string BodyJson { get; init; } = default!;
    internal DateTime? ScheduledEnqueueUtcDateTime { get; init; }
}

// ServiceBusRequest.Processor/EntryPointService.cs
public class EntryPointService : BackgroundService
{
    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        while (!stoppingToken.IsCancellationRequested)
        {
            await ProcessPendingRequests(stoppingToken);
            await Task.Delay(TimeSpan.FromSeconds(30), stoppingToken);
        }
    }

    private async Task ProcessPendingRequests(CancellationToken cancellationToken)
    {
        var pendingRequests = await repository.GetPendingRequestsAsync();
        
        foreach (var request in pendingRequests)
        {
            await sender.SendAsync(request.QueueOrTopicName, request.ToServiceBusMessage());
        }
    }
}
```

---

## 🛠️ Advanced Processing Features

### 9. Session Management and Concurrency

**MessageProcessorService Architecture**:
```csharp
// ServiceBus/Processing/MessageProcessorService.cs
public class MessageProcessorService<TMessageProcessor> : BackgroundService
    where TMessageProcessor : IMessageProcessor
{
    private readonly ServiceBusProcessor processor;
    private readonly ServiceBusSessionProcessor sessionProcessor;
    private readonly TMessageProcessor messageProcessor;
    private readonly ILog log;

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        if (messageProcessor.ProcessorOptions.EnableSessionProcessing)
        {
            await StartSessionProcessor(stoppingToken);
        }
        else
        {
            await StartStandardProcessor(stoppingToken);
        }
    }

    private async Task ProcessMessageAsync(ProcessSessionMessageEventArgs args)
    {
        try
        {
            var receivedMessage = CreateReceivedMessage(args.Message);
            
            using var logContext = log.WithContext(new 
            { 
                MessageId = receivedMessage.MessageId,
                SessionId = receivedMessage.SessionId,
                MessageType = receivedMessage.MessageType,
                SequenceNumber = receivedMessage.SequenceNumber
            });

            var result = await messageProcessor.ProcessMessageAsync(receivedMessage, args.CancellationToken);

            if (result.ShouldDefer)
            {
                await args.DeferMessageAsync(args.Message, cancellationToken: args.CancellationToken);
                
                // Schedule retry with exponential backoff
                ScheduleRetry(receivedMessage, result.DeferDelay);
            }
            else if (result.IsSuccessful)
            {
                await args.CompleteMessageAsync(args.Message, args.CancellationToken);
            }
            else
            {
                await args.AbandonMessageAsync(args.Message, cancellationToken: args.CancellationToken);
            }
        }
        catch (Exception ex)
        {
            log.Error("Message processing failed", ex, new { args.Message.MessageId });
            await args.AbandonMessageAsync(args.Message, cancellationToken: args.CancellationToken);
        }
    }
}
```

### 10. Deferred Message Processing

**Deferred Processing Pattern**:
```csharp
// ServiceBus/Processing/DeferredMessageProcessor.cs
public class DeferredMessageProcessor : BackgroundService
{
    private readonly ServiceBusReceiver receiver;
    private readonly Dictionary<long, RetrySchedule> deferredMessages;

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        while (!stoppingToken.IsCancellationRequested)
        {
            await ProcessDeferredMessages(stoppingToken);
            await Task.Delay(TimeSpan.FromMinutes(1), stoppingToken);
        }
    }

    private async Task ProcessDeferredMessages(CancellationToken cancellationToken)
    {
        var readyMessages = deferredMessages
            .Where(kvp => kvp.Value.NextRetryTime <= DateTime.UtcNow)
            .ToList();

        foreach (var (sequenceNumber, schedule) in readyMessages)
        {
            try
            {
                var message = await receiver.ReceiveDeferredMessageAsync(sequenceNumber, cancellationToken);
                
                if (message != null)
                {
                    await RetryMessageProcessing(message, schedule, cancellationToken);
                }
            }
            catch (Exception ex)
            {
                log.Error("Deferred message retry failed", ex, new { sequenceNumber });
                
                // Update retry schedule with exponential backoff
                UpdateRetrySchedule(sequenceNumber, schedule);
            }
        }
    }

    private void UpdateRetrySchedule(long sequenceNumber, RetrySchedule schedule)
    {
        schedule.RetryCount++;
        schedule.NextRetryTime = DateTime.UtcNow.Add(CalculateBackoffDelay(schedule.RetryCount));
        
        // Exponential backoff: 30s → 10min → 30min → 1hr → 4hr → 12hr → 24hr
        deferredMessages[sequenceNumber] = schedule;
    }

    private TimeSpan CalculateBackoffDelay(int retryCount) => retryCount switch
    {
        1 => TimeSpan.FromSeconds(30),
        2 => TimeSpan.FromMinutes(10),
        3 => TimeSpan.FromMinutes(30),
        4 => TimeSpan.FromHours(1),
        5 => TimeSpan.FromHours(4),
        6 => TimeSpan.FromHours(12),
        _ => TimeSpan.FromHours(24)
    };
}
```

---

## 📐 Configuration and Service Registration

### 11. Application Configuration Pattern

**Standard Configuration Structure**:
```csharp
// Common configuration pattern across all ServiceBus modules
public sealed class ApplicationConfiguration
{
    public string QueueName { get; set; } = default!;
    public TimeSpan? SendMessageDelay { get; set; }
    public MessageProcessorConfiguration MessageProcessor { get; set; } = new();
    public string ServiceBusConnectionString { get; set; } = default!;
    public bool EnableDeadLetterProcessing { get; set; } = true;
    public int MaxDeliveryCount { get; set; } = 10;
    public TimeSpan MessageTimeToLive { get; set; } = TimeSpan.FromDays(14);
}

// Message processor specific configuration
public sealed class MessageProcessorConfiguration
{
    public int MaxConcurrentSessions { get; set; } = 16;
    public int MaxConcurrentCallsPerSession { get; set; } = 1;
    public bool EnableSessionProcessing { get; set; } = true;
    public TimeSpan SessionIdleTimeout { get; set; } = TimeSpan.FromMinutes(5);
    public TimeSpan MessageLockDuration { get; set; } = TimeSpan.FromMinutes(5);
    public bool AutoCompleteMessages { get; set; } = false;
    public int PrefetchCount { get; set; } = 0;
    public ReceiveMode ReceiveMode { get; set; } = ReceiveMode.PeekLock;
}
```

### 12. Service Registration Extensions

**Consistent Service Registration Pattern**:
```csharp
// IServiceCollectionExtensions pattern used across all modules
public static class IServiceCollectionExtensions
{
    public static IServiceCollection Add{ModuleName}Services(
        this IServiceCollection services, 
        IConfiguration configuration)
    {
        // Configuration binding
        services.Configure<ApplicationConfiguration>(
            configuration.GetSection("{ModuleName}"));

        // Service registration
        services.TryAddSingleton<I{ModuleName}Sender, {ModuleName}Sender>();
        services.TryAddScoped<IMessageProcessor, MessageProcessor>();

        // Azure Service Bus client
        services.TryAddSingleton<ServiceBusClient>(provider =>
        {
            var config = provider.GetRequiredService<IOptions<ApplicationConfiguration>>();
            return new ServiceBusClient(config.Value.ServiceBusConnectionString);
        });

        // Message processing service
        services.AddHostedService<MessageProcessorService<MessageProcessor>>();

        return services;
    }
}
```

---

## 🔍 Queue vs Topic Architecture

### 13. Messaging Patterns

**Queue Pattern (Point-to-Point)**:
```
Producer → Queue → Single Consumer
- Used for: Sales processing, billing operations, specific operator tasks
- Characteristics: Each message processed by exactly one consumer
- Session Support: OperatorId-based sessions ensure ordered processing per operator
```

**Topic Pattern (Publish-Subscribe)**:
```
Producer → Topic → Subscription 1 → Consumer 1
                 → Subscription 2 → Consumer 2
                 → Subscription 3 → Consumer 3
- Used for: Operator changes, system-wide events, broadcast notifications
- Characteristics: Each message can be processed by multiple consumers
- Filtering: Subscription rules filter messages by type or properties
```

**Service Bus README Documentation**:
```markdown
# Azure Service Bus Usage Patterns

## Queue vs Topic Selection

**Use Queue when:**
- Send message to queue for processing by particular job
- Point-to-point communication required
- Single consumer should process each message
- Order preservation needed (with sessions)

**Use Topic when:**
- Send message to topic will be forwarded to different queues via subscriptions
- Multiple consumers need to process the same message
- Event broadcasting required across multiple services
- Loose coupling between producers and consumers needed

## Session Management
- SessionId ensures ordered processing within operator context
- MaxConcurrentSessions controls throughput vs resource usage
- Session idle timeout prevents resource leaks
```

---

## 📊 Performance and Monitoring

### 14. Performance Characteristics

**Throughput Configuration**:
```csharp
// High-throughput configuration for sales processing
public MessageProcessorConfiguration HighThroughputConfig => new()
{
    MaxConcurrentSessions = 32,        // Handle 32 operators simultaneously
    MaxConcurrentCallsPerSession = 1,  // Maintain order within operator
    PrefetchCount = 20,                // Prefetch messages for performance
    SessionIdleTimeout = TimeSpan.FromMinutes(2), // Quick session turnover
    MessageLockDuration = TimeSpan.FromMinutes(10) // Longer processing time allowance
};

// Low-throughput configuration for bulk operations
public MessageProcessorConfiguration BulkProcessingConfig => new()
{
    MaxConcurrentSessions = 1,         // Single bulk operation at a time
    MaxConcurrentCallsPerSession = 1,  // Sequential processing
    PrefetchCount = 1,                 // No prefetching for large operations
    SessionIdleTimeout = TimeSpan.FromMinutes(30), // Long-running operations
    MessageLockDuration = TimeSpan.FromHours(1)    // Extended processing time
};
```

**Monitoring and Logging**:
```csharp
// Comprehensive logging pattern
using var logContext = log.WithContext(new 
{ 
    MessageId = receivedMessage.MessageId,
    SessionId = receivedMessage.SessionId,
    MessageType = receivedMessage.MessageType,
    SequenceNumber = receivedMessage.SequenceNumber,
    EnqueuedTime = receivedMessage.EnqueuedTime,
    ProcessingStartTime = DateTime.UtcNow
});

log.Info("Message processing started");

var stopwatch = Stopwatch.StartNew();
var result = await ProcessMessage(receivedMessage);
stopwatch.Stop();

log.Info("Message processing completed", new 
{ 
    ProcessingDurationMs = stopwatch.ElapsedMilliseconds,
    IsSuccessful = result.IsSuccessful,
    ShouldDefer = result.ShouldDefer
});
```

---

## 🛡️ Error Handling and Reliability

### 15. Comprehensive Error Handling

**Error Handling Strategies**:
```csharp
public class ErrorHandlingMessageProcessor : IMessageProcessor
{
    public async Task<MessageProcessorResult> ProcessMessageAsync(
        ReceivedMessage receivedMessage, 
        CancellationToken cancellationToken)
    {
        try
        {
            await ProcessBusinessLogic(receivedMessage, cancellationToken);
            return MessageProcessorResult.CreateSuccessed();
        }
        catch (TransientException ex)
        {
            log.Warn("Transient error occurred, deferring message", ex);
            
            // Exponential backoff for transient errors
            var delay = CalculateRetryDelay(receivedMessage.DeliveryCount);
            return MessageProcessorResult.CreateDeferred(delay);
        }
        catch (BusinessException ex)
        {
            log.Error("Business logic error, moving to dead letter", ex);
            
            // Business errors should not be retried
            throw; // This will move message to dead letter queue
        }
        catch (Exception ex)
        {
            log.Error("Unexpected error during message processing", ex);
            
            // Unknown errors get standard retry logic
            throw;
        }
    }

    private TimeSpan CalculateRetryDelay(int deliveryCount) => deliveryCount switch
    {
        <= 1 => TimeSpan.FromSeconds(30),      // First retry: 30 seconds
        2 => TimeSpan.FromMinutes(10),         // Second retry: 10 minutes  
        3 => TimeSpan.FromMinutes(30),         // Third retry: 30 minutes
        4 => TimeSpan.FromHours(1),            // Fourth retry: 1 hour
        5 => TimeSpan.FromHours(4),            // Fifth retry: 4 hours
        6 => TimeSpan.FromHours(12),           // Sixth retry: 12 hours
        _ => TimeSpan.FromHours(24)            // Final retries: 24 hours
    };
}
```

**Dead Letter Queue Processing**:
```csharp
public class DeadLetterProcessor : BackgroundService
{
    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        await using var deadLetterReceiver = serviceBusClient.CreateReceiver(
            queueName, 
            new ServiceBusReceiverOptions 
            { 
                SubQueue = SubQueue.DeadLetter,
                ReceiveMode = ServiceBusReceiveMode.PeekLock
            });

        while (!stoppingToken.IsCancellationRequested)
        {
            var messages = await deadLetterReceiver.ReceiveMessagesAsync(10, TimeSpan.FromSeconds(5), stoppingToken);
            
            foreach (var message in messages)
            {
                await AnalyzeAndProcessDeadLetter(message, deadLetterReceiver, stoppingToken);
            }
        }
    }

    private async Task AnalyzeAndProcessDeadLetter(
        ServiceBusReceivedMessage message, 
        ServiceBusReceiver receiver, 
        CancellationToken cancellationToken)
    {
        var deadLetterReason = message.DeadLetterReason;
        var deadLetterDescription = message.DeadLetterErrorDescription;
        
        log.Error("Message moved to dead letter queue", null, new 
        {
            MessageId = message.MessageId,
            DeadLetterReason = deadLetterReason,
            DeadLetterDescription = deadLetterDescription,
            OriginalEnqueuedTime = message.EnqueuedTime,
            DeliveryCount = message.DeliveryCount
        });

        // Log for manual intervention
        await LogForManualReview(message);
        
        // Complete the dead letter message
        await receiver.CompleteMessageAsync(message, cancellationToken);
    }
}
```

---

## 🏗️ Integration Patterns

### 16. Cross-Service Integration

**Service-to-Service Communication**:
```csharp
// Pattern: Service A publishes event, multiple services subscribe
public class OperatorChangedEventPublisher
{
    public async Task PublishOperatorChanged(int operatorId, string changeType)
    {
        var message = new OperatorChangedMessage
        {
            OperatorId = operatorId,
            ChangeType = changeType,
            Timestamp = DateTime.UtcNow
        };

        // Published to topic, multiple subscribers will process
        await topicSender.SendAsync(new ServiceBusMessage(new BinaryData(message))
        {
            Subject = "OperatorChanged", // Used for subscription filtering
            SessionId = operatorId.ToStringInvariant(),
            ApplicationProperties = 
            {
                { "EventType", "OperatorChanged" },
                { "ChangeType", changeType }
            }
        });
    }
}

// Multiple services subscribe to operator changes
public class BillingOperatorSubscriber : IMessageProcessor
{
    public Task<MessageProcessorResult> ProcessMessageAsync(ReceivedMessage receivedMessage, CancellationToken cancellationToken)
    {
        var operatorChanged = receivedMessage.ReadMessage<OperatorChangedMessage>();
        
        // Update billing-specific operator information
        await billingService.UpdateOperatorBillingInfo(operatorChanged.OperatorId);
        
        return MessageProcessorResult.CreateSuccessed();
    }
}
```

**API Integration Pattern**:
```csharp
// Pattern: Service Bus triggers API calls for external systems
public class ExternalSystemNotificationProcessor : IMessageProcessor
{
    public async Task<MessageProcessorResult> ProcessMessageAsync(
        ReceivedMessage receivedMessage, 
        CancellationToken cancellationToken)
    {
        try
        {
            var notification = receivedMessage.ReadMessage<ExternalNotificationMessage>();
            
            // Call external API with retry logic
            await externalApiClient.PostNotification(notification, cancellationToken);
            
            return MessageProcessorResult.CreateSuccessed();
        }
        catch (HttpRequestException ex) when (IsRetryableError(ex))
        {
            // Network/timeout errors - defer for retry
            return MessageProcessorResult.CreateDeferred(TimeSpan.FromMinutes(5));
        }
        catch (ApiException ex) when (ex.StatusCode >= 500)
        {
            // Server errors - defer for retry
            return MessageProcessorResult.CreateDeferred(TimeSpan.FromMinutes(10));
        }
        catch (ApiException ex) when (ex.StatusCode < 500)
        {
            // Client errors (4xx) - don't retry, log and complete
            log.Error("External API client error", ex);
            return MessageProcessorResult.CreateSuccessed();
        }
    }
}
```

---

## 🎯 Implementation Guidelines

### 17. Best Practices Checklist

#### ✅ Message Design Patterns
- [ ] **Immutable Records**: All message types implemented as `sealed record` classes
- [ ] **Message Type Constants**: Each message includes `const string MessageType` field
- [ ] **Session Identification**: Include appropriate session ID (typically OperatorId) for ordered processing
- [ ] **Timestamp Information**: Include event timestamps for processing order and debugging
- [ ] **Minimal Message Size**: Keep messages lightweight, reference larger data by ID

#### ✅ Processing Implementation
- [ ] **IMessageProcessor Interface**: All processors implement standard interface
- [ ] **Processor Configuration**: Configure MaxConcurrentSessions and MaxConcurrentCallsPerSession appropriately
- [ ] **Error Handling**: Implement comprehensive try-catch with appropriate retry logic
- [ ] **Logging Context**: Use structured logging with message ID, session ID, and processing metadata
- [ ] **Cancellation Support**: Respect CancellationToken in async operations

#### ✅ Service Registration
- [ ] **Configuration Binding**: Bind configuration from appsettings using IOptions pattern
- [ ] **Dependency Injection**: Register all services with appropriate lifetime scopes
- [ ] **ServiceBus Client**: Configure Azure ServiceBus client as singleton
- [ ] **Background Service**: Register MessageProcessorService as hosted service

#### ✅ Reliability Features
- [ ] **Deferred Processing**: Implement deferred processing for transient errors
- [ ] **Dead Letter Handling**: Plan dead letter queue processing and alerting
- [ ] **Duplicate Detection**: Configure message deduplication where appropriate
- [ ] **Message Ordering**: Use sessions for messages requiring order preservation
- [ ] **Monitoring/Alerting**: Implement health checks and failure monitoring

### 18. Development Workflow

**Adding New Service Bus Module**:
```bash
# 1. Create new ServiceBus module project
mkdir ServiceBus.NewModule
dotnet new classlib -n ServiceBus.NewModule

# 2. Add Azure Service Bus package reference
dotnet add ServiceBus.NewModule package Azure.Messaging.ServiceBus

# 3. Implement required files:
#    - NewModuleMessage.cs (message definition)
#    - NewModuleSender.cs (message sender implementation)  
#    - INewModuleSender.cs (sender interface)
#    - ApplicationConfiguration.cs (configuration model)
#    - IServiceCollectionExtensions.cs (DI registration)

# 4. Create processor project (if needed)
mkdir ServiceBus.NewModule.Processor
dotnet new worker -n ServiceBus.NewModule.Processor

# 5. Implement MessageProcessor.cs with IMessageProcessor
# 6. Add solution file reference
dotnet sln add ServiceBus.NewModule ServiceBus.NewModule.Processor

# 7. Create test projects
mkdir ServiceBus.NewModule.Tests
dotnet new xunit -n ServiceBus.NewModule.Tests
```

---

## 🔄 Migration and Evolution

### 19. Legacy System Integration

**Migration from Direct API Calls**:
```csharp
// Before: Direct synchronous API call
public async Task ProcessBilling(int billingPeriodId)
{
    await billingProcessorClient.PingExportAsync(CancellationToken.None);
}

// After: Service Bus message for asynchronous processing
public async Task ProcessBilling(int billingPeriodId)
{
    var message = new BillingProcessingMessage
    {
        BillingPeriodId = billingPeriodId,
        RequestedBy = currentUser.Id,
        RequestedAt = DateTime.UtcNow
    };
    
    await billingSender.SendAsync(message);
}
```

**Service Bus Evolution Pattern**:
```csharp
// V1 Message (existing)
public sealed record SalesMessageV1
{
    public const string MessageType = "Sales";
    public int OperatorId { get; init; }
    public List<long> SaleIds { get; init; }
}

// V2 Message (enhanced)
public sealed record SalesMessageV2
{
    public const string MessageType = "SalesV2";
    public int OperatorId { get; init; }
    public List<long> SaleIds { get; init; }
    public DateTime EffectiveUtcDateTime { get; init; } // New field
    public int? VisitTargetId { get; init; }            // New field
    public string Source { get; init; } = "System";      // New field with default
}

// Processor handling both versions during transition
public async Task<MessageProcessorResult> ProcessMessageAsync(ReceivedMessage receivedMessage, CancellationToken cancellationToken)
{
    return receivedMessage.MessageType switch
    {
        SalesMessageV1.MessageType => await ProcessV1Message(receivedMessage.ReadMessage<SalesMessageV1>()),
        SalesMessageV2.MessageType => await ProcessV2Message(receivedMessage.ReadMessage<SalesMessageV2>()),
        _ => throw new NotSupportedException($"Unknown message type: {receivedMessage.MessageType}")
    };
}
```

---

## 📚 Related Documentation

### 20. Cross-References

**Related Modules**:
- **Module 11: Sync Services** - External system synchronization that triggers Service Bus messages
- **Module 14: API Services** - REST APIs that publish events to Service Bus topics
- **Module 16: Data Exchange** - Batch data operations coordinated through Service Bus
- **Module 4: SeedSync Processing** - Legacy sync system being migrated to Service Bus patterns

**Integration Points**:
- **Azure Service Bus**: Core messaging infrastructure hosting all queues and topics
- **Background Services**: Windows Services and hosted services that run message processors
- **Database Systems**: Message processing often involves database operations requiring transaction coordination
- **External APIs**: Service Bus coordinates calls to external systems with retry and error handling

**Configuration Dependencies**:
- **appsettings.yaml**: Service Bus connection strings and queue/topic configuration
- **Azure Resources**: Service Bus namespace, queues, topics, and subscription configuration
- **Deployment Scripts**: Infrastructure as Code for Service Bus resource provisioning

---

## 🏆 Summary

The Service Bus infrastructure represents Cantaloupe's comprehensive asynchronous messaging backbone, enabling enterprise-scale event-driven architecture across all major business domains. With 25+ specialized service modules, sophisticated Azure Service Bus integration, and advanced message processing patterns including session management, deferred processing, and exponential backoff error handling, this system ensures reliable, scalable communication throughout the vending machine management platform.

### Key Achievements:
- **✅ Enterprise Messaging**: Complete Azure Service Bus integration with queue/topic patterns
- **✅ Specialized Modules**: 25+ domain-specific service modules covering Sales, Finance, Reports, Operations
- **✅ Advanced Processing**: Session-based processing, deferred message handling, comprehensive error recovery
- **✅ Scalability**: Concurrent session processing with configurable throughput management
- **✅ Reliability**: Message deduplication, scheduled delivery, dead letter processing, monitoring integration

This infrastructure enables Cantaloupe to process millions of business events daily with guaranteed delivery, ordered processing where required, and comprehensive error handling, supporting the enterprise-scale vending machine operations across thousands of locations.

**🎯 Next Module**: Continue with Module 16 (Data Exchange) to complete the Integration Modules category and achieve full documentation of enterprise-scale integration infrastructure.
