# Module 12: Communication Services - Complete Architecture Documentation

## 1. Architecture Overview

The **Communication Services Module** forms Cantaloupe's comprehensive messaging infrastructure, orchestrating email delivery, SMS communications, alert notifications, and multi-channel communication workflows across the entire vending ecosystem. This module integrates sophisticated third-party providers (SendGrid, Twilio), database-driven messaging queues, and enterprise-grade notification management to ensure reliable communication with operators, customers, and system administrators.

### 1.1 Core Communication Infrastructure

```
┌─────────────────────────────────────────────────────────────────────┐
│                   CANTALOUPE COMMUNICATION SERVICES                │
├─────────────────────────────────────────────────────────────────────┤
│                                                                     │
│  ┌─────────────────┐    ┌──────────────────┐    ┌─────────────────┐  │
│  │   Email         │    │   SMS/Text       │    │   Alert         │  │
│  │   Services      │    │   Messaging      │    │   Management    │  │
│  │                 │    │                 │    │                 │  │
│  │ • SendGrid      │    │ • Twilio        │    │ • Notifications │  │
│  │ • SMTP Relay    │    │ • Carrier Integ │    │ • Escalations   │  │
│  │ • Templates     │    │ • Phone Numbers │    │ • Preferences   │  │
│  └─────────────────┘    └──────────────────┘    └─────────────────┘  │
│           │                       │                       │          │
│           ▼                       ▼                       ▼          │
│  ┌─────────────────────────────────────────────────────────────────┐  │
│  │              MESSAGE PROCESSING INFRASTRUCTURE                  │  │
│  ├─────────────────────────────────────────────────────────────────┤  │
│  │                                                                 │  │
│  │  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐  ┌─────────┐  │
│  │  │ Mail        │  │ SMS         │  │ Notification│  │ Alert   │  │
│  │  │ Processor   │  │ Processor   │  │ Manager     │  │ Mailer  │  │
│  │  │             │  │             │  │             │  │         │  │
│  │  │ • Queue Mgmt│  │ • Twilio API│  │ • Settings  │  │ • Smart │  │
│  │  │ • SendGrid  │  │ • Carrier   │  │ • User Prefs│  │ Cooler  │  │
│  │  │ • Templates │  │ • Delivery  │  │ • Scheduling│  │ • Service│
│  │  │ • Attachmts │  │ • Validation│  │ • Templates │  │ Tickets │  │
│  │  └─────────────┘  └─────────────┘  └─────────────┘  └─────────┘  │
│  │                                                                 │  │
│  └─────────────────────────────────────────────────────────────────┘  │
│           │                       │                       │          │
│           ▼                       ▼                       ▼          │
│  ┌─────────────────┐    ┌──────────────────┐    ┌─────────────────┐  │
│  │   Database      │    │   External APIs  │    │   Monitoring &  │  │
│  │   Storage       │    │   & Providers    │    │   Analytics     │  │
│  │                 │    │                  │    │                 │  │
│  │ • Mail Requests │    │ • SendGrid API   │    │ • Delivery Rate │  │
│  │ • SMS Queue     │    │ • Twilio API     │    │ • Error Tracking│  │
│  │ • Attachments   │    │ • Carrier APIs   │    │ • Performance   │  │
│  │ • Templates     │    │ • SMTP Services  │    │ • Reporting     │  │
│  └─────────────────┘    └──────────────────┘    └─────────────────┘  │
│                                                                     │
└─────────────────────────────────────────────────────────────────────┘
```

### 1.2 Service Communication Flow

```
Request Flow:
┌─────────────┐    ┌──────────────┐    ┌─────────────┐    ┌─────────────┐
│ Application │───▶│ IMailManager │───▶│ Repository  │───▶│ NoLogBackup │
│ Components  │    │ / SmsManager │    │ Storage     │    │ Database    │
└─────────────┘    └──────────────┘    └─────────────┘    └─────────────┘
                            │
                            ▼
                   ┌──────────────┐
                   │ Processing   │
                   │ Services     │
                   └──────────────┘
                            │
                   ┌────────┴────────┐
                   ▼                 ▼
          ┌──────────────┐    ┌──────────────┐
          │ Mail         │    │ SMS          │
          │ Processor    │    │ Processor    │
          │ (SendGrid)   │    │ (Twilio)     │
          └──────────────┘    └──────────────┘
                   │                 │
                   ▼                 ▼
          ┌──────────────┐    ┌──────────────┐
          │ Email        │    │ SMS          │
          │ Delivery     │    │ Delivery     │
          └──────────────┘    └──────────────┘
```

### 1.3 Technology Stack

- **.NET Framework 4.8**: Core messaging services and repositories
- **.NET 8**: Modern alert management and API endpoints
- **SendGrid API**: Enterprise email delivery service
- **Twilio API**: SMS/MMS messaging platform
- **SQL Server**: Message queuing and template storage (NoLogBackup, SeedMaster)
- **Entity Framework**: Database access and ORM
- **Dependency Injection**: Service composition and management
- **Background Services**: Message processing and queue management

---

## 2. Email Communication Services

### 2.1 Core Email Infrastructure

```csharp
// Common/Seed/Messaging/IMailManager.cs
public interface IMailManager
{
    /// <summary>
    /// Submit email message to processing queue
    /// </summary>
    void Submit(MailMessage mailMessage);

    /// <summary>
    /// Submit email with operator replication
    /// </summary>
    int Submit(MailMessage mailMessage, ConnectionInfo replicateToOperatorConnectionInfo, int operatorId);
}

// Common/Seed/Messaging/MailManager.cs  
internal sealed class MailManager(
    Repository repository, 
    IApplicationIdResolver applicationIdResolver, 
    ITimeManager timeManager) : IMailManager
{
    public void Submit(MailMessage mailMessage) => 
        SubmitInternal(mailMessage, replicateToOperatorConnectionInfo: null, operatorId: null);

    public int Submit(MailMessage mailMessage, ConnectionInfo replicateToOperatorConnectionInfo, int operatorId) => 
        SubmitInternal(mailMessage, replicateToOperatorConnectionInfo, operatorId);

    private int SubmitInternal(MailMessage mailMessage, ConnectionInfo? replicateToOperatorConnectionInfo, int? operatorId)
    {
        AssertUtilities.State(mailMessage.To.Any(), $"At least one To recipient required.");

        // Group recipients by email address, prioritizing To over CC over BCC
        var recipients = mailMessage.To
            .Select(arg => new MailRequestRecipientRow { MailAddress = arg, AddressType = MailRequestRecipientAddressType.To })
            .Concat(mailMessage.CC.Select(arg => new MailRequestRecipientRow { MailAddress = arg, AddressType = MailRequestRecipientAddressType.CC }))
            .Concat(mailMessage.Bcc.Select(arg => new MailRequestRecipientRow { MailAddress = arg, AddressType = MailRequestRecipientAddressType.Bcc }))
            .GroupBy(arg => arg.MailAddress.Address, StringComparer.OrdinalIgnoreCase)
            .Select(group => group.OrderBy(arg => arg.AddressType).First())
            .ToList();

        var currentUtcDateTime = timeManager.CurrentUtcDateTime;

        // Insert mail request into NoLogBackup database queue
        var mailRequestId = repository.InsertMailRequest(
            mailMessage, 
            currentUtcDateTime, 
            recipients, 
            applicationIdResolver.CurrentApplicationId, 
            operatorId);

        // Replicate to operator database if specified
        if (replicateToOperatorConnectionInfo != null)
            repository.InsertOperatorMailRequest(replicateToOperatorConnectionInfo, currentUtcDateTime, mailRequestId, recipients);

        return mailRequestId;
    }
}
```

### 2.2 Email Message Model

```csharp
// Common/Seed/Messaging/MailMessage.cs
public sealed class MailMessage
{
    public MailMessage()
    {
        To = new List<MailAddress>();
        CC = new List<MailAddress>();
        Bcc = new List<MailAddress>();
        Attachments = new List<Attachment>();
    }

    public string Subject { get; set; } = null!;
    public string Body { get; set; } = null!;
    public bool HasHtmlBody { get; set; }
    public MailPriority Priority { get; set; } = MailPriority.Normal;
    
    // Sender information
    public string FromName { get; set; } = null!;
    public MailAddress? ReplyTo { get; set; }
    public string? FailureNotificationEmail { get; set; }
    
    // Recipients
    public List<MailAddress> To { get; set; }
    public List<MailAddress> CC { get; set; }
    public List<MailAddress> Bcc { get; set; }
    
    // Attachments
    public List<Attachment> Attachments { get; set; }

    /// <summary>
    /// Create mail message with single recipient
    /// </summary>
    public static MailMessage CreateSingleRecipient(string toAddress, string subject, string body, bool isHtml = false)
    {
        return new MailMessage
        {
            To = { new MailAddress(toAddress) },
            Subject = subject,
            Body = body,
            HasHtmlBody = isHtml
        };
    }

    /// <summary>
    /// Create mail message with multiple recipients
    /// </summary>
    public static MailMessage CreateMultipleRecipients(IEnumerable<string> toAddresses, string subject, string body, bool isHtml = false)
    {
        var message = new MailMessage
        {
            Subject = subject,
            Body = body,
            HasHtmlBody = isHtml
        };

        foreach (var address in toAddresses)
            message.To.Add(new MailAddress(address));

        return message;
    }
}

// Mail address with optional display name
public sealed class MailAddress
{
    public MailAddress(string address) => Address = address;
    
    public MailAddress(string address, string name) 
    {
        Address = address;
        Name = name;
    }

    public string Address { get; set; }
    public string? Name { get; set; }

    public override string ToString() => 
        string.IsNullOrEmpty(Name) ? Address : $"{Name} <{Address}>";
}
```

### 2.3 Mail Processing Service

```csharp
// Messaging.MailProcessor/MailRequestJob.cs
internal sealed class MailRequestJob(
    IMailSender mailSender,
    MailRequestManager mailRequestManager,
    Repository repository,
    ILog log,
    ApplicationConfiguration applicationConfiguration,
    IMonitoringManager monitoringManager,
    IHostEnvironment environment) : IDisposable
{
    private readonly SemaphoreSlim semaphore = new(applicationConfiguration.MaxTasksCount);

    public void Run()
    {
        var requests = repository.LoadMailRequests(applicationConfiguration.MaxProcessingRequestsCount);

        log.Info($"Requests to process: {requests.Count}");

        // Process requests in parallel with semaphore-controlled concurrency
        var tasks = requests
            .Select(ProcessRequest)
            .ToArray();

        Task.WaitAll(tasks);

        var failedRequestCount = tasks.Count(arg => !arg.Result);
        var eventType = failedRequestCount == 0 
            ? ApplicationEventType.Success 
            : ApplicationEventType.Warning;

        monitoringManager.RegisterApplicationEvent(eventType, requests.Count, failedRequestCount);

        log.Info($"Successfully processed requests: {requests.Count - failedRequestCount}. Failed requests: {failedRequestCount}.");
    }

    private async Task<bool> ProcessRequest(MailRequestRow request)
    {
        await semaphore.WaitAsync();

        try
        {
            log.Info($"Processing request ID {request.Id}.");
            await ProcessRequestInternal(request);
            log.Info($"Request ID {request.Id} processed successfully.");
            return true;
        }
        catch (Exception exception)
        {
            log.Error($"Failed to process request ID {request.Id}. {exception}");
            return false;
        }
        finally
        {
            semaphore.Release();
        }
    }

    private async Task ProcessRequestInternal(MailRequestRow request)
    {
        // Load recipients and attachments in parallel
        var loadRecipientsTask = repository.LoadMailRequestRecipients(request.Id);
        var loadAttachmentsTask = repository.LoadMailRequestAttachments(request.Id);

        await Task.WhenAll(loadRecipientsTask, loadAttachmentsTask);

        // Create SendGrid mail message
        var sendGridMailer = new SendGridMailer(applicationConfiguration);
        var mail = sendGridMailer.CreateMail(
            request, 
            loadRecipientsTask.Result, 
            loadAttachmentsTask.Result, 
            environment.IsProduction());

        // Send via SendGrid API
        var response = await mailSender.Send(mail);

        // Extract message tracking ID
        var externalMessageId = response.Headers.TryGetValues("X-Message-Id", out var messageIds) 
            ? messageIds.Single() 
            : null;

        // Check for delivery failure
        var failed = response.StatusCode < HttpStatusCode.OK || response.StatusCode >= HttpStatusCode.Ambiguous;
        var errorMessage = failed ? await response.Body.ReadAsStringAsync() : null;
        var recipientStatus = failed ? MailRequestRecipientStatus.Failed : MailRequestRecipientStatus.Sent;

        // Update request status in database
        repository.CompleteMailRequest(request.Id, externalMessageId, (short)response.StatusCode, errorMessage);
        repository.UpdateMailRequestRecipientNewStatuses(request.Id, recipientStatus);

        // Send failure notification if delivery failed
        if (failed)
        {
            mailRequestManager.SendNotificationEmail(
                request.Id, 
                originalRecipientEmails: loadRecipientsTask.Result.Select(arg => arg.Address));
        }

        AssertUtilities.State(!failed, $"Status: {response.StatusCode}, Message: {errorMessage}");
    }

    public void Dispose() => semaphore.Dispose();
}
```

---

## 3. SMS Communication Services

### 3.1 SMS Manager and Infrastructure

```csharp
// Common/Seed/Messaging/SmsManager.cs
public static class SmsManager
{
    /// <summary>
    /// Submit SMS message using current user context
    /// </summary>
    public static void Submit(int carrierId, string recipientPhoneNumber, string body)
    {
        var operatorId = UserPrincipal.CheckUserPrincipalAvailable() && UserPrincipal.CurrentIdentity.OperatorIsAvailable
            ? UserPrincipal.CurrentIdentity.Operator.OperatorId
            : (int?)null;

        SubmitInternal(carrierId, recipientPhoneNumber, body, operatorId);
    }

    /// <summary>
    /// Submit SMS message with explicit operator ID
    /// </summary>
    public static void Submit(int carrierId, string recipientPhoneNumber, string body, int operatorId)
    {
        SubmitInternal(carrierId, recipientPhoneNumber, body, operatorId);
    }

    private static void SubmitInternal(int carrierId, string recipientPhoneNumber, string body, int? operatorId)
    {
        AssertUtilities.ArgumentNotNull(recipientPhoneNumber, nameof(recipientPhoneNumber));
        AssertUtilities.ArgumentNotNull(body, nameof(body));

        // Enforce SMS body length limits
        const int MaxBodyLength = 480;
        if (body.Length > MaxBodyLength)
        {
            body = body.Truncate(MaxBodyLength)!;
            Container.Log.Warn($"SMS body length {body.Length} exceeded {MaxBodyLength} characters and was truncated.");
        }

        // Insert SMS request into processing queue
        var repository = new Repository(Container.DataAccessCreator);
        repository.InsertSmsRequest(
            Container.ApplicationIdResolver.CurrentApplicationId, 
            operatorId, 
            carrierId, 
            recipientPhoneNumber, 
            body);
    }
}
```

### 3.2 SMS Processing Service

```csharp
// Messaging.SmsProcessor/EntryPointService.cs
internal sealed class EntryPointService(
    ISmsSender smsSender,
    ILog log,
    ITimeManager timeManager,
    Repository repository,
    IMonitoringManager monitoringManager,
    ApplicationConfiguration applicationConfiguration) : IConsoleEntryPoint
{
    public Task ExecuteAsync(CancellationToken stoppingToken)
    {
        var requests = repository.LoadSmsRequests();

        log.Info("Processing requests", new { requests.Count });

        // Group requests by recipient to avoid rapid-fire messaging to same number
        var requestsByRecipientGroups = requests.GroupBy(arg => arg.RecipientPhoneNumber);

        foreach (var recipientRequests in requestsByRecipientGroups)
        {
            using var context = log.WithContext(new { RecipientPhoneNumber = recipientRequests.Key });

            foreach (var request in recipientRequests)
            {
                using var requestContext = log.WithContext(new 
                { 
                    request.SmsRequestId, 
                    request.OperatorId, 
                    Body = request.Message 
                });

                MessageResource? message;

                try
                {
                    // Send SMS via Twilio API
                    message = smsSender.SendMessage(
                        applicationConfiguration.TwilioFromPhoneNumber,
                        request.RecipientPhoneNumber,
                        request.Message);
                }
                catch (Twilio.Exceptions.ApiException apiException) when (apiException.Code is 21211 or 21610)
                {
                    // Handle known Twilio error codes:
                    // 21211: "Invalid 'To' Phone Number"
                    // 21610: "Attempt to send to unsubscribed recipient"
                    log.Error("Twilio API handled exception.", apiException, new { TwilioErrorCode = apiException.Code });
                    repository.MarkSmsRequestAsProcessed(request.SmsRequestId, timeManager.CurrentUtcDateTime);
                    break; // Stop processing messages to this recipient
                }
                catch (Twilio.Exceptions.ApiException apiException)
                {
                    // Handle unexpected Twilio API errors
                    log.Error("Twilio API unhandled exception.", apiException, new { TwilioErrorCode = apiException.Code });
                    break; // Stop processing messages to this recipient
                }
                catch (Exception exception)
                {
                    log.Error(exception);
                    break; // Stop processing messages to this recipient
                }

                if (message == null)
                {
                    log.Warn($"SMS not sent. Server error.");
                    continue;
                }

                // Mark request as processed successfully
                repository.MarkSmsRequestAsProcessed(request.SmsRequestId, timeManager.CurrentUtcDateTime);
                log.Info("SMS sent.", new { message.Status });
            }
        }

        monitoringManager.RegisterApplicationEvent(ApplicationEventType.Success, requests.Count);

        return Task.CompletedTask;
    }
}
```

### 3.3 Twilio SMS Sender Implementation

```csharp
// Messaging.SmsProcessor/TwilioSmsSender.cs
internal sealed class TwilioSmsSender(ApplicationConfiguration applicationConfiguration) : ISmsSender
{
    public MessageResource SendMessage(string from, string to, string body)
    {
        // Initialize Twilio client with configuration credentials
        TwilioClient.Init(
            applicationConfiguration.TwilioAccountSid,
            applicationConfiguration.TwilioAuthToken);

        // Create and send SMS message
        return MessageResource.Create(
            body: body,
            from: new PhoneNumber(from),
            to: new PhoneNumber(to));
    }
}
```

---

## 4. Alert and Notification Management

### 4.1 Smart Cooler Alert System

```csharp
// Alerts/SmartCoolerAlert.Website/ServiceFeature/AlertManager.cs
public class AlertManager(
    IOperatorConnectionInfoLoader operatorConnectionInfoLoader, 
    Repository repository, 
    ApplicationConfiguration applicationConfiguration)
{
    public Result<AlertPostResponse, string> CreateAlert(AlertPostRequest request)
    {
        // Validate operator authentication
        var operatorIdResult = ResolveOperatorIdByCode(request.OperatorId);
        if (!operatorIdResult.IsSuccess)
            return operatorIdResult.Error;

        // Validate machine association
        var machineIdResult = ResolveMachineId(request.MarketId, request.DeviceId, operatorIdResult.Value);
        if (!machineIdResult.IsSuccess)
            return machineIdResult.Error;

        var connectionInfo = operatorConnectionInfoLoader.Load(operatorIdResult.Value);

        // Create alert in database
        var alertId = repository.CreateAlert(
            connectionInfo,
            operatorIdResult.Value,
            request.PartnerUid,
            request.MarketId,
            request.DeviceId,
            machineIdResult.Value,
            request.Alert);

        return new AlertPostResponse { AlertId = alertId };
    }

    public async Task<Result<AlertGetResponse, string>> ResolveAlert(Guid alertId, CancellationToken cancellationToken)
    {
        var alertResult = await repository.ResolveAlertAsync(alertId, cancellationToken);
        if (!alertResult.IsSuccess)
            return alertResult.Error;

        var alert = alertResult.Value;
        var connectionInfo = operatorConnectionInfoLoader.Load(alert.OperatorId);

        return new AlertGetResponse
        {
            OperatorId = alert.OperatorId,
            PartnerUid = alert.PartnerUid,
            MarketId = alert.MarketId,
            DeviceId = alert.DeviceId,
            MachineId = alert.MachineId,
            Alert = new AlertResponse
            {
                Id = alert.Alert.Id,
                Type = alert.Alert.Type,
                Severity = alert.Alert.Severity,
                Status = alert.Alert.Status,
                Data = CreateJsonElement(alert.Alert.Data),
                TriggeredOn = alert.Alert.TriggeredOn,
                ValidatedOn = alert.Alert.ValidatedOn,
                SentOn = alert.Alert.SentOn,
                ClosedOn = alert.Alert.ClosedOn
            }
        };
    }

    internal void UpdateAlert(
        ConnectionInfo connectionInfo, 
        Guid alertId, 
        SmartCoolerAlertSeverityType? severity, 
        SmartCoolerAlertStatusType? status, 
        string? data, 
        DateTime? closedOn)
    {
        repository.UpdateAlert(connectionInfo, alertId, severity, status, data, closedOn);
    }

    public Result<int, string> ResolveMachineId(string marketIdString, string deviceId, int operatorId)
    {
        if (!int.TryParse(marketIdString, out var marketId))
            return $"Invalid market ID format: {marketIdString}";

        var connectionInfo = operatorConnectionInfoLoader.Load(operatorId);
        var machineId = repository.ResolveMachineId(connectionInfo, marketId, deviceId);
        
        return machineId.HasValue 
            ? machineId.Value
            : $"Machine not found for MarketId: {marketId}, DeviceId: {deviceId}";
    }

    public List<string> ResolveMailAddressesBySmartCoolerAlertType(
        int operatorId, 
        SmartCoolerAlertType alertType, 
        SmartCoolerAlertRequestStatusType alertStatus)
    {
        var connectionInfo = operatorConnectionInfoLoader.Load(operatorId);
        return repository.ResolveMailAddressesBySmartCoolerAlertType(connectionInfo, operatorId, alertType, alertStatus);
    }
}
```

### 4.2 Alert Email Notification System

```csharp
// Alerts/SmartCoolerAlert.Website/ServiceFeature/AlertMailer.cs
public sealed class AlertMailer(AlertManager alertManager, IMailManager mailManager)
{
    /// <summary>
    /// Send email notification for new alert
    /// </summary>
    internal void SendEmail(AlertPostRequest request)
    {
        var operatorIdResult = alertManager.ResolveOperatorIdByCode(request.OperatorId);
        var alertType = request.Alert.Type.MapTo<SmartCoolerAlertType>();
        var alertRequestStatusType = request.Alert.Status.MapTo<SmartCoolerAlertRequestStatusType>();

        var mailAddresses = alertManager.ResolveMailAddressesBySmartCoolerAlertType(
            operatorIdResult.Value, 
            alertType, 
            alertRequestStatusType);

        if (!mailAddresses.Any())
            return;

        var mailMessage = BuildMailMessage(request, mailAddresses);
        mailManager.Submit(mailMessage);
    }

    /// <summary>
    /// Send email notification for alert update
    /// </summary>
    public void SendEmail(OperatorAlert operatorAlert)
    {
        var alertType = operatorAlert.Alert.Alert.Type.MapTo<SmartCoolerAlertType>();
        var alertRequestStatusType = operatorAlert.Alert.Alert.Status.MapTo<SmartCoolerAlertRequestStatusType>();

        var mailAddresses = alertManager.ResolveMailAddressesBySmartCoolerAlertType(
            operatorAlert.OperatorId, 
            alertType, 
            alertRequestStatusType);

        if (!mailAddresses.Any())
            return;

        var mailMessage = BuildMailMessage(operatorAlert.Alert, mailAddresses);
        mailManager.Submit(mailMessage);
    }

    private static MailMessage BuildMailMessage(AlertPostRequest request, List<string> mailAddresses)
    {
        var messageBodyStringBuilder = new StringBuilder();
        messageBodyStringBuilder.AppendLineFormattable($"OperatorId: {request.OperatorId}");
        messageBodyStringBuilder.AppendLineFormattable($"PartnerUid: {request.PartnerUid}");
        messageBodyStringBuilder.AppendLineFormattable($"MarketId: {request.MarketId}");
        messageBodyStringBuilder.AppendLineFormattable($"DeviceId: {request.DeviceId}");
        messageBodyStringBuilder.AppendLine("Alert:");
        messageBodyStringBuilder.AppendLineFormattable($"  Id: {request.Alert.Id}");
        messageBodyStringBuilder.AppendLineFormattable($"  Type: {request.Alert.Type}");
        messageBodyStringBuilder.AppendLineFormattable($"  Severity: {request.Alert.Severity}");
        messageBodyStringBuilder.AppendLineFormattable($"  Status: {request.Alert.Status}");
        messageBodyStringBuilder.AppendLineFormattable($"  Data: {request.Alert.Data}");
        messageBodyStringBuilder.AppendLineFormattable($"  TriggeredOn: {request.Alert.TriggeredOn}");
        messageBodyStringBuilder.AppendLineFormattable($"  ValidatedOn: {request.Alert.ValidatedOn}");
        messageBodyStringBuilder.AppendLineFormattable($"  SentOn: {request.Alert.SentOn}");
        messageBodyStringBuilder.AppendLineFormattable($"  ClosedOn: {request.Alert.ClosedOn}");

        return BuildMailMessage(request.Alert.Type, messageBodyStringBuilder.ToString(), mailAddresses);
    }

    private static MailMessage BuildMailMessage(AlertGetResponse alertResponse, List<string> mailAddresses)
    {
        var messageBodyStringBuilder = new StringBuilder();
        messageBodyStringBuilder.AppendLineFormattable($"OperatorId: {alertResponse.OperatorId}");
        messageBodyStringBuilder.AppendLineFormattable($"PartnerUid: {alertResponse.PartnerUid}");
        messageBodyStringBuilder.AppendLineFormattable($"MarketId: {alertResponse.MarketId}");
        messageBodyStringBuilder.AppendLineFormattable($"DeviceId: {alertResponse.DeviceId}");
        messageBodyStringBuilder.AppendLine("Alert:");
        messageBodyStringBuilder.AppendLineFormattable($"  Id: {alertResponse.Alert.Id}");
        messageBodyStringBuilder.AppendLineFormattable($"  Type: {alertResponse.Alert.Type}");
        messageBodyStringBuilder.AppendLineFormattable($"  Severity: {alertResponse.Alert.Severity}");
        messageBodyStringBuilder.AppendLineFormattable($"  Status: {alertResponse.Alert.Status}");
        messageBodyStringBuilder.AppendLineFormattable($"  Data: {alertResponse.Alert.Data}");
        messageBodyStringBuilder.AppendLineFormattable($"  TriggeredOn: {alertResponse.Alert.TriggeredOn}");
        messageBodyStringBuilder.AppendLineFormattable($"  ValidatedOn: {alertResponse.Alert.ValidatedOn}");
        messageBodyStringBuilder.AppendLineFormattable($"  SentOn: {alertResponse.Alert.SentOn}");
        messageBodyStringBuilder.AppendLineFormattable($"  ClosedOn: {alertResponse.Alert.ClosedOn}");

        return BuildMailMessage(alertResponse.Alert.Type, messageBodyStringBuilder.ToString(), mailAddresses);
    }

    private static MailMessage BuildMailMessage(string alertType, string body, List<string> mailAddresses)
    {
        var mailMessage = new MailMessage
        {
            Subject = $"Smart Cooler Alert: {alertType}",
            Body = body,
            HasHtmlBody = false,
            FromName = "Cantaloupe Smart Cooler Alerts"
        };

        foreach (var address in mailAddresses)
            mailMessage.To.Add(new MailAddress(address));

        return mailMessage;
    }
}
```

### 4.3 Service Ticket Notification System

```csharp
// Aeon/Seed.Aeon.Website/AlertsFeatures/ServiceTicketCommon/ServiceTicketNotificationManager.cs
public class ServiceTicketNotificationManager(
    DatabaseDrivenDataTranslator databaseDrivenDataTranslator,
    ServiceTicketCommon.Repository serviceTicketRepository,
    IMailManager mailManager)
{
    public void SendNotificationsToAssignedUser(int serviceTicketId, int? previouslyAssignedToUserId)
    {
        var serviceTicket = serviceTicketRepository.LoadServiceTicket(serviceTicketId);
        AssertUtilities.NotNull(serviceTicket, "serviceTicket");

        // Send notification to previously assigned user (if any) about assignment change
        if (previouslyAssignedToUserId.HasValue)
        {
            var previouslyAssignedToUserDetail = DependencyResolver.Current
                .GetService<IUserDetailManager>()
                .GetUserDetail(previouslyAssignedToUserId.Value);
            SendEmail(previouslyAssignedToUserDetail.Email, serviceTicket, false);
        }

        if (!serviceTicket.AssignedToUserId.HasValue)
            return;

        // Send notification to newly assigned user
        var assignedToUserDetail = DependencyResolver.Current
            .GetService<IUserDetailManager>()
            .GetUserDetail(serviceTicket.AssignedToUserId.Value);
        SendEmail(assignedToUserDetail.Email, serviceTicket, true);

        // Send SMS notifications to assigned user
        var assignedToSmsRecipients = serviceTicketRepository.LoadSmsRecipients(serviceTicket.AssignedToUserId.Value);
        foreach (var smsRecipient in assignedToSmsRecipients)
            SendSms(smsRecipient, serviceTicket);
    }

    private void SendEmail(string email, ServiceTicketModel serviceTicket, bool isAssigned)
    {
        // Render email template using MVC partial view
        var emailHtmlBody = DependencyResolver.Current.GetService<IMvcHelper>().RenderPartialView(
            Global.Html,
            isAssigned ? "~/Views/Shared/ServiceTicket/AssignedUserChangedEmail.cshtml" 
                      : "~/Views/Shared/ServiceTicket/UnassignedUserChangedEmail.cshtml",
            serviceTicket);

        // Build email subject with service ticket details
        var subjectStringBuilder = new StringBuilder();
        subjectStringBuilder.AppendFormatInvariant(
            "{0}: {1}", 
            DependencyResolver.Current.GetService<ICommonManager>().FormatServiceTicketId(serviceTicket.Id), 
            serviceTicket.Location.Name);

        if (serviceTicket.Machine != null)
        {
            if (!string.IsNullOrWhiteSpace(serviceTicket.Machine.Place))
                subjectStringBuilder.AppendFormatInvariant(" / {0}", serviceTicket.Machine.Place);
            
            if (!string.IsNullOrWhiteSpace(serviceTicket.Machine.AssetNumber))
                subjectStringBuilder.AppendFormatInvariant(" / {0}", serviceTicket.Machine.AssetNumber);
        }

        // Create and submit email message
        var mailMessage = new MailMessage
        {
            To = { new MailAddress(email) },
            Subject = subjectStringBuilder.ToString(),
            Body = emailHtmlBody,
            HasHtmlBody = true,
            FromName = "Cantaloupe Service Ticket System"
        };

        mailManager.Submit(mailMessage);
    }

    private void SendSms(SmsRecipientModel smsRecipient, ServiceTicketModel serviceTicket)
    {
        // Build SMS message body
        var smsBodyStringBuilder = new StringBuilder();
        
        if (serviceTicket.AssignedToUserId.HasValue)
        {
            smsBodyStringBuilder.AppendFormatInvariant(
                "Service ticket {0} assigned to you. Location: {1}",
                DependencyResolver.Current.GetService<ICommonManager>().FormatServiceTicketId(serviceTicket.Id),
                serviceTicket.Location.Name);
        }
        else
        {
            smsBodyStringBuilder.AppendFormatInvariant(
                "Service ticket {0} unassigned. Location: {1}",
                DependencyResolver.Current.GetService<ICommonManager>().FormatServiceTicketId(serviceTicket.Id),
                serviceTicket.Location.Name);
        }

        if (serviceTicket.Machine != null && !string.IsNullOrWhiteSpace(serviceTicket.Machine.Place))
            smsBodyStringBuilder.AppendFormatInvariant(" / {0}", serviceTicket.Machine.Place);

        // Submit SMS message
        SmsManager.Submit(smsRecipient.CarrierId, smsRecipient.PhoneNumber, smsBodyStringBuilder.ToString());
    }
}
```

---

## 5. Notification Settings and User Preferences

### 5.1 Notification Settings Repository

```csharp
// Aeon/Seed.Aeon.Website/SetupFeatures/SetupFeature/Data/NotificationSettingsRepository.cs
public class NotificationSettingsRepository(IDataAccessCreator dataAccessCreator)
{
    public void AddOperatorSubscriber(int userId, int operatorId, string email, int? carrierId, int? verificationCode)
    {
        using var dataAccess = dataAccessCreator.CreateSeedMasterEntityDataAccess();

        dataAccess.OperatorNotificationsSubscriberTable
            .Set(arg => arg.OperatorId, operatorId)
            .Set(arg => arg.UserId, userId)
            .Set(arg => arg.Email, email)
            .Set(arg => arg.Active, false)
            .Set(arg => arg.Verified, false)
            .Set(arg => arg.CarrierId, carrierId)
            .Set(arg => arg.SmsVerificationCode, verificationCode)
            .Insert();
    }

    public List<EmailSettingsSubscriberRow> LoadSubscribers(int? userId, int operatorId)
    {
        using var dataAccess = dataAccessCreator.CreateSeedMasterEntityDataAccess();
        using var transaction = dataAccess.BeginReadUncommittedTransaction();

        var subscribersQuery = dataAccess.OperatorNotificationsSubscriberTable.Query
            .Where(arg => arg.OperatorId == operatorId);

        if (userId.HasValue)
            subscribersQuery = subscribersQuery.Where(arg => arg.UserId == userId.Value);

        return subscribersQuery
            .SelectToList(arg => new EmailSettingsSubscriberRow
            {
                OperatorNotificationSubscriberId = arg.Id,
                Email = arg.Email,
                Active = arg.Active,
                Verified = arg.Verified,
                CarrierId = arg.CarrierId,
            });
    }

    public List<Carrier> LoadCellularCarriers()
    {
        using var dataAccess = dataAccessCreator.CreateSeedMasterEntityDataAccess();
        using var transaction = dataAccess.BeginReadUncommittedTransaction();

        return dataAccess.CarrierTable.Query
            .OrderBy(arg => arg.Id)
            .SelectToList(arg => new Carrier 
            { 
                Id = arg.Id, 
                Name = arg.Name, 
                EmailDomainName = arg.EmailDomainName 
            });
    }

    public bool CheckOperatorNotificationSubscriberExists(int userId, int operatorId, string email, bool isEmail)
    {
        using var dataAccess = dataAccessCreator.CreateSeedMasterEntityDataAccess();
        using var transaction = dataAccess.BeginReadUncommittedTransaction();

        return dataAccess.OperatorNotificationsSubscriberTable.Query
            .Any(arg => 
                arg.OperatorId == operatorId &&
                arg.UserId == userId &&
                arg.Email == email);
    }

    public void SaveOperatorSubscriberActiveStatus(IEnumerable<EmailSettingsSubscriberSaveRow> rows)
    {
        using var dataAccess = dataAccessCreator.CreateSeedMasterEntityDataAccess();
        using var transaction = dataAccess.BeginTransaction();

        foreach (var row in rows)
        {
            dataAccess.OperatorNotificationsSubscriberTable
                .Set(arg => arg.Active, row.Active)
                .Update(arg => arg.Id == row.OperatorNotificationSubscriberId);
        }

        transaction.Commit();
    }

    public void SetOperatorCellPhoneVerificationCode(int operatorNotificationsSubscriberId, int operatorId, int? verificationCode)
    {
        using var dataAccess = dataAccessCreator.CreateSeedMasterEntityDataAccess();

        dataAccess.OperatorNotificationsSubscriberTable
            .Set(arg => arg.SmsVerificationCode, verificationCode)
            .Update(arg =>
                arg.Id == operatorNotificationsSubscriberId &&
                arg.OperatorId == operatorId);
    }

    public bool ConfirmCellPhoneVerification(int operatorNotificationsSubscriberId, int operatorId, int verificationCode)
    {
        using var dataAccess = dataAccessCreator.CreateSeedMasterEntityDataAccess();

        var matchingCount = dataAccess.OperatorNotificationsSubscriberTable
            .Set(arg => arg.Verified, true)
            .Set(arg => arg.SmsVerificationCode, null)
            .Update(arg =>
                arg.Id == operatorNotificationsSubscriberId &&
                arg.OperatorId == operatorId &&
                arg.SmsVerificationCode == verificationCode);

        return matchingCount > 0;
    }

    public void ConfirmMailerVerification(string email, int operatorId, string? catalogName)
    {
        using var dataAccess = dataAccessCreator.CreateSeedMasterEntityDataAccess();

        dataAccess.OperatorNotificationsSubscriberTable
            .Set(arg => arg.Verified, true)
            .Set(arg => arg.Active, true)
            .Update(arg =>
                arg.OperatorId == operatorId &&
                arg.Email == email);
    }

    public void DeleteOperatorSubscriber(int operatorNotificationSubscriberId, int operatorId)
    {
        using var dataAccess = dataAccessCreator.CreateSeedMasterEntityDataAccess();

        dataAccess.OperatorNotificationsSubscriberTable
            .Delete(arg =>
                arg.Id == operatorNotificationSubscriberId &&
                arg.OperatorId == operatorId);
    }
}
```

### 5.2 SMS Recipient Management

```csharp
// Aeon/Seed.Aeon.Website/AlertsFeatures/ServiceTicketCommon/Repository.cs (SMS Recipients)
internal List<SmsRecipientModel> LoadSmsRecipients(int userId)
{
    using var dataAccess = seedMasterDataAccessFactory.Create();
    using var dataAccessTransaction = dataAccess.BeginReadUncommittedTransaction();
    
    return (
        from userPhone in dataAccess.UserPhoneTable.Query
        join carrier in dataAccess.CarrierTable.Query on
            userPhone.CarrierId equals carrier.Id
        where
            userPhone.UserId == userId &&
            !userPhone.Deleted
        select
            new SmsRecipientModel
            {
                CarrierId = carrier.Id,
                PhoneNumber = userPhone.PhoneNumber,
            })
        .ToList();
}

// Model for SMS recipient data
public class SmsRecipientModel
{
    public int CarrierId { get; set; }
    public string PhoneNumber { get; set; } = null!;
}

// Model for cellular carrier information
public class Carrier
{
    public int Id { get; set; }
    public string Name { get; set; } = null!;
    public string EmailDomainName { get; set; } = null!;
}
```

---

## 6. Message Templates and Formatting

### 6.1 Email Template System

```csharp
// Common/Seed/Messaging/Repository.cs (Template Management)
internal void InsertMailRequest(
    MailMessage mailMessage, 
    DateTime currentUtcDateTime, 
    IEnumerable<MailRequestRecipientRow> recipients, 
    int? applicationId, 
    int? operatorId)
{
    // Resolve MIME types for attachments
    var mimeMediaTypeIdByMimeMediaTypeNameMap = mailMessage.Attachments
        .Select(arg => arg.MimeMediaTypeName)
        .Distinct(StringComparer.OrdinalIgnoreCase)
        .ToDictionary(arg => arg, ResolveMimeMediaTypeId, StringComparer.OrdinalIgnoreCase);

    // Compress attachments for storage efficiency
    var compressedContentByAttachmentMap = mailMessage.Attachments
        .ToDictionary(arg => arg, arg => CompressionUtilities.GZipCompress(arg.Content));

    // Compress email body
    var compressedBody = CompressionUtilities.GZipCompress(mailMessage.Body);

    using var dataAccess = dataAccessCreator.CreateNoLogBackupEntityDataAccess();
    using var transaction = dataAccess.BeginTransaction();

    // Insert mail request
    var mailRequestId = dataAccess.MailRequestTable
        .Set(arg => arg.CreatedUtcDateTime, currentUtcDateTime)
        .Set(arg => arg.ApplicationId, applicationId)
        .Set(arg => arg.OperatorId, operatorId)
        .Set(arg => arg.Subject, mailMessage.Subject)
        .Set(arg => arg.CompressedBody, compressedBody)
        .Set(arg => arg.HasHtmlBody, mailMessage.HasHtmlBody)
        .Set(arg => arg.Priority, mailMessage.Priority.MapToString())
        .Set(arg => arg.FromName, mailMessage.FromName)
        .Set(arg => arg.ReplyToAddress, mailMessage.ReplyTo?.Address)
        .Set(arg => arg.ReplyToName, mailMessage.ReplyTo?.Name)
        .Set(arg => arg.FailureNotificationEmail, mailMessage.FailureNotificationEmail)
        .InsertAndGetId();

    // Insert recipients
    foreach (var recipient in recipients)
    {
        recipient.MailRequestRecipientId = dataAccess.MailRequestRecipientTable
            .Set(arg => arg.MailRequestId, mailRequestId)
            .Set(arg => arg.Address, recipient.MailAddress.Address)
            .Set(arg => arg.Name, recipient.MailAddress.Name)
            .Set(arg => arg.AddressType, recipient.AddressType.MapToString())
            .InsertAndGetId();
    }

    // Insert attachments
    foreach (var attachment in mailMessage.Attachments)
    {
        dataAccess.MailRequestAttachmentTable
            .Set(arg => arg.MailRequestId, mailRequestId)
            .Set(arg => arg.CompressedContent, compressedContentByAttachmentMap[attachment])
            .Set(arg => arg.Name, attachment.Name)
            .Set(arg => arg.MimeMediaTypeId, mimeMediaTypeIdByMimeMediaTypeNameMap[attachment.MimeMediaTypeName])
            .Insert();
    }

    transaction.Commit();
}

private int ResolveMimeMediaTypeId(string mimeMediaTypeName)
{
    var mimeMediaTypeId = LoadMimeMediaTypeId(mimeMediaTypeName);
    if (mimeMediaTypeId.HasValue)
        return mimeMediaTypeId.Value;

    try
    {
        using var dataAccess = dataAccessCreator.CreateNoLogBackupEntityDataAccess();

        return dataAccess.MimeMediaTypeTable
            .Set(arg => arg.Name, mimeMediaTypeName)
            .InsertAndGetId();
    }
    catch (Exception exception) when (exception.IsConstraintViolation(MimeMediaType.NameUniqueConstraintName))
    {
        return LoadMimeMediaTypeId(mimeMediaTypeName)!.Value;
    }
}
```

### 6.2 SendGrid Email Template Integration

```csharp
// Messaging.MailProcessor/SendGridMailer.cs
internal sealed class SendGridMailer
{
    private readonly ApplicationConfiguration applicationConfiguration;

    internal SendGridMailer(ApplicationConfiguration applicationConfiguration)
    {
        this.applicationConfiguration = applicationConfiguration;
    }

    internal SendGridMail CreateMail(
        MailRequestRow request,
        List<MailRequestRecipientRow> recipients,
        List<MailRequestAttachmentRow> attachments,
        bool isProduction)
    {
        var mail = new SendGridMail();

        // Set sender information
        mail.SetFrom(new EmailAddress(
            applicationConfiguration.SendGridFromEmail,
            request.FromName));

        // Set reply-to if specified
        if (!string.IsNullOrEmpty(request.ReplyToAddress))
        {
            mail.SetReplyTo(new EmailAddress(
                request.ReplyToAddress,
                request.ReplyToName));
        }

        // Add recipients by type
        foreach (var recipient in recipients)
        {
            var emailAddress = new EmailAddress(recipient.Address, recipient.Name);
            
            switch (recipient.AddressType)
            {
                case MailRequestRecipientAddressType.To:
                    mail.AddTo(emailAddress);
                    break;
                case MailRequestRecipientAddressType.CC:
                    mail.AddCc(emailAddress);
                    break;
                case MailRequestRecipientAddressType.Bcc:
                    mail.AddBcc(emailAddress);
                    break;
            }
        }

        // Set subject and body
        mail.SetSubject(request.Subject);
        
        var decompressedBody = CompressionUtilities.GZipDecompress(request.CompressedBody);
        if (request.HasHtmlBody)
        {
            mail.AddContent(MimeType.Html, decompressedBody);
        }
        else
        {
            mail.AddContent(MimeType.Text, decompressedBody);
        }

        // Add attachments
        foreach (var attachment in attachments)
        {
            var decompressedContent = CompressionUtilities.GZipDecompress(attachment.CompressedContent);
            var base64Content = Convert.ToBase64String(decompressedContent);
            
            mail.AddAttachment(new Attachment
            {
                Content = base64Content,
                Filename = attachment.Name,
                Type = attachment.MimeMediaTypeName,
                Disposition = "attachment"
            });
        }

        // Set priority
        if (Enum.TryParse<Priority>(request.Priority, out var priority))
        {
            mail.SetPriority(priority);
        }

        // Add tracking and analytics (production only)
        if (isProduction)
        {
            mail.SetClickTracking(true);
            mail.SetOpenTracking(true);
            mail.SetSubscriptionTracking(false);
        }

        return mail;
    }
}
```

---

## 7. Database Storage Architecture

### 7.1 Mail Request Storage Model

```sql
-- NoLogBackup Database Schema for Mail Requests
CREATE TABLE [dbo].[MailRequest] (
    [Id] INT IDENTITY(1,1) NOT NULL,
    [CreatedUtcDateTime] DATETIME2(7) NOT NULL,
    [ApplicationId] INT NULL,
    [OperatorId] INT NULL,
    [Subject] NVARCHAR(255) NOT NULL,
    [CompressedBody] VARBINARY(MAX) NOT NULL,
    [HasHtmlBody] BIT NOT NULL,
    [Priority] VARCHAR(10) NOT NULL,
    [FromName] NVARCHAR(255) NOT NULL,
    [ReplyToAddress] NVARCHAR(255) NULL,
    [ReplyToName] NVARCHAR(255) NULL,
    [FailureNotificationEmail] NVARCHAR(255) NULL,
    [ExternalMessageId] VARCHAR(255) NULL,
    [StatusCode] SMALLINT NULL,
    [ErrorMessage] NVARCHAR(MAX) NULL,
    [CompletedUtcDateTime] DATETIME2(7) NULL,
    CONSTRAINT [PK_MailRequest] PRIMARY KEY ([Id])
);

CREATE TABLE [dbo].[MailRequestRecipient] (
    [Id] INT IDENTITY(1,1) NOT NULL,
    [MailRequestId] INT NOT NULL,
    [Address] NVARCHAR(255) NOT NULL,
    [Name] NVARCHAR(255) NULL,
    [AddressType] VARCHAR(10) NOT NULL, -- 'To', 'CC', 'Bcc'
    CONSTRAINT [PK_MailRequestRecipient] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_MailRequestRecipient_MailRequest] FOREIGN KEY ([MailRequestId]) REFERENCES [MailRequest]([Id])
);

CREATE TABLE [dbo].[MailRequestAttachment] (
    [Id] INT IDENTITY(1,1) NOT NULL,
    [MailRequestId] INT NOT NULL,
    [CompressedContent] VARBINARY(MAX) NOT NULL,
    [Name] NVARCHAR(255) NOT NULL,
    [MimeMediaTypeId] INT NOT NULL,
    CONSTRAINT [PK_MailRequestAttachment] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_MailRequestAttachment_MailRequest] FOREIGN KEY ([MailRequestId]) REFERENCES [MailRequest]([Id]),
    CONSTRAINT [FK_MailRequestAttachment_MimeMediaType] FOREIGN KEY ([MimeMediaTypeId]) REFERENCES [MimeMediaType]([Id])
);

CREATE TABLE [dbo].[MimeMediaType] (
    [Id] INT IDENTITY(1,1) NOT NULL,
    [Name] VARCHAR(255) NOT NULL,
    CONSTRAINT [PK_MimeMediaType] PRIMARY KEY ([Id]),
    CONSTRAINT [UQ_MimeMediaType_Name] UNIQUE ([Name])
);
```

### 7.2 SMS Request Storage Model

```sql
-- NoLogBackup Database Schema for SMS Requests
CREATE TABLE [dbo].[SmsRequest] (
    [Id] INT IDENTITY(1,1) NOT NULL,
    [ApplicationId] INT NULL,
    [OperatorId] INT NULL,
    [CarrierId] INT NULL,
    [RecipientPhoneNumber] VARCHAR(20) NOT NULL,
    [Body] NVARCHAR(480) NOT NULL,
    [CreatedUtcDateTime] DATETIME2(7) NOT NULL DEFAULT GETUTCDATE(),
    [ProcessedUtcDateTime] DATETIME2(7) NULL,
    CONSTRAINT [PK_SmsRequest] PRIMARY KEY ([Id])
);

CREATE INDEX [IX_SmsRequest_ProcessedUtcDateTime] ON [dbo].[SmsRequest]([ProcessedUtcDateTime]) 
WHERE [ProcessedUtcDateTime] IS NULL;
```

### 7.3 Notification Settings Storage Model

```sql
-- SeedMaster Database Schema for Notification Settings
CREATE TABLE [dbo].[OperatorNotificationsSubscriber] (
    [Id] INT IDENTITY(1,1) NOT NULL,
    [OperatorId] INT NOT NULL,
    [UserId] INT NOT NULL,
    [Email] NVARCHAR(255) NOT NULL,
    [Active] BIT NOT NULL DEFAULT 0,
    [Verified] BIT NOT NULL DEFAULT 0,
    [CarrierId] INT NULL,
    [SmsVerificationCode] INT NULL,
    [CreatedUtcDateTime] DATETIME2(7) NOT NULL DEFAULT GETUTCDATE(),
    CONSTRAINT [PK_OperatorNotificationsSubscriber] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_OperatorNotificationsSubscriber_Operator] FOREIGN KEY ([OperatorId]) REFERENCES [Operator]([Id]),
    CONSTRAINT [FK_OperatorNotificationsSubscriber_User] FOREIGN KEY ([UserId]) REFERENCES [User]([Id]),
    CONSTRAINT [FK_OperatorNotificationsSubscriber_Carrier] FOREIGN KEY ([CarrierId]) REFERENCES [Carrier]([Id])
);

CREATE TABLE [dbo].[Carrier] (
    [Id] INT IDENTITY(1,1) NOT NULL,
    [Name] NVARCHAR(100) NOT NULL,
    [EmailDomainName] NVARCHAR(100) NOT NULL,
    CONSTRAINT [PK_Carrier] PRIMARY KEY ([Id])
);

CREATE TABLE [dbo].[UserPhone] (
    [Id] INT IDENTITY(1,1) NOT NULL,
    [UserId] INT NOT NULL,
    [PhoneNumber] VARCHAR(20) NOT NULL,
    [CarrierId] INT NOT NULL,
    [Deleted] BIT NOT NULL DEFAULT 0,
    [CreatedUtcDateTime] DATETIME2(7) NOT NULL DEFAULT GETUTCDATE(),
    CONSTRAINT [PK_UserPhone] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_UserPhone_User] FOREIGN KEY ([UserId]) REFERENCES [User]([Id]),
    CONSTRAINT [FK_UserPhone_Carrier] FOREIGN KEY ([CarrierId]) REFERENCES [Carrier]([Id])
);
```

---

## 8. Configuration and Environment Management

### 8.1 Mail Processor Configuration

```xml
<!-- Messaging.MailProcessor/App.config -->
<configuration>
  <appSettings>
    <!-- SendGrid Configuration -->
    <add key="SendGridApiKey" value="[SECURE_API_KEY]" />
    <add key="SendGridFromEmail" value="noreply@cantaloupe.com" />
    <add key="SendGridFromName" value="Cantaloupe Systems" />
    
    <!-- Processing Configuration -->
    <add key="MaxProcessingRequestsCount" value="100" />
    <add key="MaxTasksCount" value="10" />
    <add key="ProcessingIntervalSeconds" value="30" />
    
    <!-- Failure Notification -->
    <add key="FailureNotificationEnabled" value="true" />
    <add key="FailureNotificationEmail" value="alerts@cantaloupe.com" />
    
    <!-- Monitoring -->
    <add key="EnablePerformanceCounters" value="true" />
    <add key="LogLevel" value="Info" />
  </appSettings>

  <connectionStrings>
    <add name="NoLogBackup" 
         connectionString="Data Source=server;Initial Catalog=NoLogBackup;Integrated Security=true;" />
  </connectionStrings>
  
  <startup>
    <supportedRuntime version="v4.0" sku=".NETFramework,Version=v4.8" />
  </startup>
</configuration>
```

### 8.2 SMS Processor Configuration

```xml
<!-- Messaging.SmsProcessor/App.config -->
<configuration>
  <appSettings>
    <!-- Twilio Configuration -->
    <add key="TwilioAccountSid" value="[SECURE_ACCOUNT_SID]" />
    <add key="TwilioAuthToken" value="[SECURE_AUTH_TOKEN]" />
    <add key="TwilioFromPhoneNumber" value="+1234567890" />
    
    <!-- Processing Configuration -->
    <add key="ProcessingIntervalSeconds" value="60" />
    <add key="MaxRetryAttempts" value="3" />
    <add key="RetryDelaySeconds" value="300" />
    
    <!-- Message Limits -->
    <add key="MaxMessageLength" value="480" />
    <add key="MaxMessagesPerRecipientPerHour" value="10" />
    
    <!-- Error Handling -->
    <add key="HandleKnownTwilioErrors" value="true" />
    <add key="LogTwilioErrorCodes" value="true" />
  </appSettings>

  <connectionStrings>
    <add name="NoLogBackup" 
         connectionString="Data Source=server;Initial Catalog=NoLogBackup;Integrated Security=true;" />
  </connectionStrings>
</configuration>
```

### 8.3 Application Configuration Service

```csharp
// Messaging.MailProcessor/ApplicationConfiguration.cs
internal sealed class ApplicationConfiguration
{
    public string SendGridApiKey { get; init; } = ConfigurationManager.AppSettings["SendGridApiKey"]!;
    public string SendGridFromEmail { get; init; } = ConfigurationManager.AppSettings["SendGridFromEmail"]!;
    public string SendGridFromName { get; init; } = ConfigurationManager.AppSettings["SendGridFromName"]!;
    
    public int MaxProcessingRequestsCount { get; init; } = 
        int.Parse(ConfigurationManager.AppSettings["MaxProcessingRequestsCount"] ?? "100");
    
    public int MaxTasksCount { get; init; } = 
        int.Parse(ConfigurationManager.AppSettings["MaxTasksCount"] ?? "10");
    
    public int ProcessingIntervalSeconds { get; init; } = 
        int.Parse(ConfigurationManager.AppSettings["ProcessingIntervalSeconds"] ?? "30");
    
    public bool FailureNotificationEnabled { get; init; } = 
        bool.Parse(ConfigurationManager.AppSettings["FailureNotificationEnabled"] ?? "true");
    
    public string FailureNotificationEmail { get; init; } = 
        ConfigurationManager.AppSettings["FailureNotificationEmail"] ?? "alerts@cantaloupe.com";
    
    public bool EnablePerformanceCounters { get; init; } = 
        bool.Parse(ConfigurationManager.AppSettings["EnablePerformanceCounters"] ?? "true");
}

// Messaging.SmsProcessor/ApplicationConfiguration.cs
internal sealed class ApplicationConfiguration
{
    public string TwilioAccountSid { get; init; } = ConfigurationManager.AppSettings["TwilioAccountSid"]!;
    public string TwilioAuthToken { get; init; } = ConfigurationManager.AppSettings["TwilioAuthToken"]!;
    public string TwilioFromPhoneNumber { get; init; } = ConfigurationManager.AppSettings["TwilioFromPhoneNumber"]!;
    
    public int ProcessingIntervalSeconds { get; init; } = 
        int.Parse(ConfigurationManager.AppSettings["ProcessingIntervalSeconds"] ?? "60");
    
    public int MaxRetryAttempts { get; init; } = 
        int.Parse(ConfigurationManager.AppSettings["MaxRetryAttempts"] ?? "3");
    
    public int RetryDelaySeconds { get; init; } = 
        int.Parse(ConfigurationManager.AppSettings["RetryDelaySeconds"] ?? "300");
    
    public int MaxMessageLength { get; init; } = 
        int.Parse(ConfigurationManager.AppSettings["MaxMessageLength"] ?? "480");
    
    public int MaxMessagesPerRecipientPerHour { get; init; } = 
        int.Parse(ConfigurationManager.AppSettings["MaxMessagesPerRecipientPerHour"] ?? "10");
    
    public bool HandleKnownTwilioErrors { get; init; } = 
        bool.Parse(ConfigurationManager.AppSettings["HandleKnownTwilioErrors"] ?? "true");
    
    public bool LogTwilioErrorCodes { get; init; } = 
        bool.Parse(ConfigurationManager.AppSettings["LogTwilioErrorCodes"] ?? "true");
}
```

---

## 9. Implementation Guidelines and Best Practices

### 9.1 Development Environment Setup

```yaml
# Communication Services Development Environment
communication_services_development:
  required_tools:
    - Visual Studio 2019/2022 with .NET Framework 4.8 and .NET 8 support
    - SQL Server Management Studio
    - SendGrid API account and API key
    - Twilio API account and credentials
    - Postman for API testing
    - SMTP testing tool (e.g., PaperTrail, MailHog)
  
  required_dependencies:
    - .NET Framework 4.8 (Mail/SMS processors)
    - .NET 8 (Alert management APIs)
    - Entity Framework 6.x / Entity Framework Core
    - SendGrid.NET SDK
    - Twilio.NET SDK
    - log4net / Microsoft.Extensions.Logging
    - Newtonsoft.Json
  
  database_setup:
    - NoLogBackup database (mail/SMS queues)
    - SeedMaster database (notification settings)
    - OperatorSchema databases (alert configurations)
  
  external_service_accounts:
    - SendGrid: Email delivery service account
    - Twilio: SMS/MMS messaging service account
    - SMTP server: Backup email delivery option
```

### 9.2 Email Service Integration Guidelines

```csharp
// Best practices for email integration
public static class EmailServiceBestPractices
{
    /// <summary>
    /// Create standardized system notification email
    /// </summary>
    public static MailMessage CreateSystemNotification(
        string recipientEmail, 
        string subject, 
        string bodyTemplate, 
        object templateData,
        bool isHtml = true)
    {
        // Use template engine for consistent formatting
        var body = TemplateEngine.ProcessTemplate(bodyTemplate, templateData);
        
        var message = new MailMessage
        {
            To = { new MailAddress(recipientEmail) },
            Subject = $"[Cantaloupe] {subject}",
            Body = body,
            HasHtmlBody = isHtml,
            FromName = "Cantaloupe System",
            FailureNotificationEmail = "system-alerts@cantaloupe.com"
        };

        // Add standard footer for system emails
        if (isHtml)
        {
            message.Body += GetSystemEmailHtmlFooter();
        }
        else
        {
            message.Body += GetSystemEmailTextFooter();
        }

        return message;
    }

    /// <summary>
    /// Create bulk notification email with proper recipient management
    /// </summary>
    public static MailMessage CreateBulkNotification(
        IEnumerable<string> recipientEmails,
        string subject,
        string body,
        bool isHtml = true)
    {
        var message = new MailMessage
        {
            Subject = subject,
            Body = body,
            HasHtmlBody = isHtml,
            FromName = "Cantaloupe Notifications"
        };

        // Use BCC for bulk emails to protect recipient privacy
        foreach (var email in recipientEmails)
        {
            message.Bcc.Add(new MailAddress(email));
        }

        // Add single To recipient to satisfy email standards
        message.To.Add(new MailAddress("noreply@cantaloupe.com", "Cantaloupe Systems"));

        return message;
    }

    /// <summary>
    /// Add attachment with proper MIME type detection
    /// </summary>
    public static void AddAttachmentSafely(MailMessage message, byte[] content, string fileName)
    {
        var mimeType = MimeTypeDetector.GetMimeType(fileName, content);
        
        var attachment = new Attachment
        {
            Content = content,
            Name = fileName,
            MimeMediaTypeName = mimeType
        };

        message.Attachments.Add(attachment);
    }

    private static string GetSystemEmailHtmlFooter()
    {
        return @"
            <hr style='border: 1px solid #ccc; margin: 20px 0;' />
            <p style='font-size: 12px; color: #666;'>
                This is an automated message from Cantaloupe Systems.<br/>
                If you have questions, please contact support at <a href='mailto:support@cantaloupe.com'>support@cantaloupe.com</a>
            </p>";
    }

    private static string GetSystemEmailTextFooter()
    {
        return @"
---
This is an automated message from Cantaloupe Systems.
If you have questions, please contact support at support@cantaloupe.com";
    }
}
```

### 9.3 SMS Service Integration Guidelines

```csharp
// Best practices for SMS integration
public static class SmsServiceBestPractices
{
    /// <summary>
    /// Send alert SMS with proper formatting and length management
    /// </summary>
    public static void SendAlertSms(int carrierId, string phoneNumber, string alertType, string details)
    {
        var message = FormatAlertMessage(alertType, details);
        
        // Validate phone number format
        if (!IsValidPhoneNumber(phoneNumber))
        {
            throw new ArgumentException($"Invalid phone number format: {phoneNumber}");
        }

        SmsManager.Submit(carrierId, phoneNumber, message);
    }

    /// <summary>
    /// Send service ticket notification SMS
    /// </summary>
    public static void SendServiceTicketSms(
        int carrierId, 
        string phoneNumber, 
        string ticketId, 
        string location, 
        string action)
    {
        var message = $"Service Ticket {ticketId}: {action} - {location}";
        
        // Truncate location if message would be too long
        var maxLocationLength = 480 - $"Service Ticket {ticketId}: {action} - ".Length;
        if (location.Length > maxLocationLength)
        {
            location = location.Truncate(maxLocationLength - 3) + "...";
            message = $"Service Ticket {ticketId}: {action} - {location}";
        }

        SmsManager.Submit(carrierId, phoneNumber, message);
    }

    /// <summary>
    /// Send delivery notification SMS with route information
    /// </summary>
    public static void SendDeliveryNotificationSms(
        int carrierId,
        string phoneNumber,
        string routeName,
        int stopCount,
        DateTime estimatedCompletion)
    {
        var completionTime = estimatedCompletion.ToString("h:mm tt");
        var message = $"Route {routeName}: {stopCount} stops, ETA {completionTime}";

        SmsManager.Submit(carrierId, phoneNumber, message);
    }

    private static string FormatAlertMessage(string alertType, string details)
    {
        var prefix = GetAlertPrefix(alertType);
        var maxDetailsLength = 480 - prefix.Length - 3; // Reserve space for ": " and potential truncation

        if (details.Length > maxDetailsLength)
        {
            details = details.Truncate(maxDetailsLength);
        }

        return $"{prefix}: {details}";
    }

    private static string GetAlertPrefix(string alertType)
    {
        return alertType.ToUpperInvariant() switch
        {
            "BATTERY" => "Battery Alert",
            "TEMPERATURE" => "Temperature Alert", 
            "DEX" => "DEX Alert",
            "OUTOFTOUCH" => "Out of Touch",
            "DOOR" => "Door Alert",
            _ => "System Alert"
        };
    }

    private static bool IsValidPhoneNumber(string phoneNumber)
    {
        // Basic phone number validation - can be enhanced based on requirements
        return !string.IsNullOrWhiteSpace(phoneNumber) && 
               phoneNumber.Length >= 10 && 
               phoneNumber.All(c => char.IsDigit(c) || c == '+' || c == '-' || c == '(' || c == ')' || c == ' ');
    }
}
```

### 9.4 Alert Management Best Practices

```csharp
// Best practices for alert management
public static class AlertManagementBestPractices
{
    /// <summary>
    /// Process alert with automatic escalation and notification
    /// </summary>
    public static async Task ProcessAlertWithEscalation(
        AlertPostRequest alert,
        AlertManager alertManager,
        AlertMailer alertMailer)
    {
        // Create alert in system
        var createResult = alertManager.CreateAlert(alert);
        if (!createResult.IsSuccess)
        {
            throw new InvalidOperationException($"Failed to create alert: {createResult.Error}");
        }

        // Send initial notification
        alertMailer.SendEmail(alert);

        // Schedule escalation if critical alert
        if (alert.Alert.Severity == SmartCoolerAlertSeverityType.Critical)
        {
            await ScheduleAlertEscalation(createResult.Value.AlertId, alert, alertManager);
        }

        // Log alert creation for monitoring
        LogAlertCreation(alert, createResult.Value.AlertId);
    }

    /// <summary>
    /// Update alert status with proper notification management
    /// </summary>
    public static async Task UpdateAlertStatus(
        Guid alertId,
        SmartCoolerAlertStatusType newStatus,
        AlertManager alertManager,
        AlertMailer alertMailer)
    {
        // Resolve current alert
        var alertResult = await alertManager.ResolveAlert(alertId, CancellationToken.None);
        if (!alertResult.IsSuccess)
        {
            throw new InvalidOperationException($"Alert {alertId} not found: {alertResult.Error}");
        }

        var currentAlert = alertResult.Value;
        var connectionInfo = GetConnectionInfo(currentAlert.OperatorId);

        // Update alert status
        var closedOn = newStatus == SmartCoolerAlertStatusType.Closed ? DateTime.UtcNow : (DateTime?)null;
        alertManager.UpdateAlert(connectionInfo, alertId, null, newStatus, null, closedOn);

        // Send status change notification if configured
        if (ShouldNotifyOnStatusChange(currentAlert.Alert.Type, newStatus))
        {
            var updatedAlertResult = await alertManager.ResolveAlert(alertId, CancellationToken.None);
            if (updatedAlertResult.IsSuccess)
            {
                var operatorAlert = new OperatorAlert
                {
                    OperatorId = currentAlert.OperatorId,
                    Alert = updatedAlertResult.Value
                };
                
                alertMailer.SendEmail(operatorAlert);
            }
        }

        // Cancel escalation if alert is resolved/closed
        if (newStatus == SmartCoolerAlertStatusType.Closed || newStatus == SmartCoolerAlertStatusType.Resolved)
        {
            await CancelAlertEscalation(alertId);
        }
    }

    /// <summary>
    /// Batch process multiple alerts efficiently
    /// </summary>
    public static async Task BatchProcessAlerts(
        IEnumerable<AlertPostRequest> alerts,
        AlertManager alertManager,
        AlertMailer alertMailer,
        int maxConcurrency = 5)
    {
        var semaphore = new SemaphoreSlim(maxConcurrency);
        var tasks = alerts.Select(async alert =>
        {
            await semaphore.WaitAsync();
            try
            {
                await ProcessAlertWithEscalation(alert, alertManager, alertMailer);
            }
            finally
            {
                semaphore.Release();
            }
        });

        await Task.WhenAll(tasks);
        semaphore.Dispose();
    }

    private static async Task ScheduleAlertEscalation(Guid alertId, AlertPostRequest alert, AlertManager alertManager)
    {
        // Implementation would integrate with job scheduler (e.g., Hangfire, Quartz.NET)
        // to escalate unresolved critical alerts after specified time period
        await Task.Run(() =>
        {
            // Schedule escalation job
            var escalationDelay = GetEscalationDelay(alert.Alert.Type);
            // JobScheduler.Schedule(() => EscalateAlert(alertId), escalationDelay);
        });
    }

    private static TimeSpan GetEscalationDelay(SmartCoolerAlertType alertType)
    {
        return alertType switch
        {
            SmartCoolerAlertType.Temperature => TimeSpan.FromMinutes(30),
            SmartCoolerAlertType.Door => TimeSpan.FromMinutes(15),
            SmartCoolerAlertType.Communication => TimeSpan.FromHours(2),
            _ => TimeSpan.FromHours(1)
        };
    }

    private static bool ShouldNotifyOnStatusChange(SmartCoolerAlertType alertType, SmartCoolerAlertStatusType status)
    {
        // Configure notification rules based on alert type and status
        return status == SmartCoolerAlertStatusType.Closed || 
               status == SmartCoolerAlertStatusType.Resolved;
    }

    private static void LogAlertCreation(AlertPostRequest alert, Guid alertId)
    {
        // Log alert creation for monitoring and analytics
        var logData = new
        {
            AlertId = alertId,
            AlertType = alert.Alert.Type,
            Severity = alert.Alert.Severity,
            OperatorId = alert.OperatorId,
            DeviceId = alert.DeviceId,
            CreatedAt = DateTime.UtcNow
        };

        // Logger.Info("Alert created", logData);
    }
}
```

---

## 10. Integration Architecture and System Monitoring

### 10.1 Communication Service Integration Points

```
Integration Architecture:
┌─────────────────────────────────────────────────────────────────────┐
│                    CANTALOUPE SYSTEM INTEGRATION                   │
├─────────────────────────────────────────────────────────────────────┤
│                                                                     │
│  ┌─────────────────┐    ┌──────────────────┐    ┌─────────────────┐  │
│  │   Aeon Web      │    │   Service        │    │   Mobile Apps   │  │
│  │   Application   │    │   Processes      │    │   & External    │  │
│  │                 │    │                  │    │   Systems       │  │
│  │ • User Actions  │    │ • Sync Services  │    │ • Driver App    │  │
│  │ • Admin Tools   │    │ • Billing Jobs   │    │ • Operator APIs │  │
│  │ • Alerts UI     │    │ • Finance Tasks  │    │ • Third-party   │  │
│  └─────────────────┘    └──────────────────┘    └─────────────────┘  │
│           │                       │                       │          │
│           ▼                       ▼                       ▼          │
│  ┌─────────────────────────────────────────────────────────────────┐  │
│  │              COMMUNICATION SERVICES LAYER                      │  │
│  ├─────────────────────────────────────────────────────────────────┤  │
│  │                                                                 │  │
│  │  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐  ┌─────────┐  │
│  │  │ IMailManager│  │ SmsManager  │  │ AlertMailer │  │ Service │  │
│  │  │             │  │             │  │             │  │ Ticket  │  │
│  │  │ • Submit()  │  │ • Submit()  │  │ • SendEmail │  │ Notifier│  │
│  │  │ • Queue Mgmt│  │ • Carrier   │  │ • Templates │  │         │  │
│  │  │ • Templates │  │ • Validation│  │ • Alerts    │  │ • Email │  │
│  │  └─────────────┘  └─────────────┘  └─────────────┘  │ • SMS   │  │
│  │                                                     └─────────┘  │
│  └─────────────────────────────────────────────────────────────────┘  │
│           │                       │                       │          │
│           ▼                       ▼                       ▼          │
│  ┌─────────────────┐    ┌──────────────────┐    ┌─────────────────┐  │
│  │   Processing    │    │   External APIs  │    │   Database      │  │
│  │   Services      │    │   & Providers    │    │   Storage       │  │
│  │                 │    │                  │    │                 │  │
│  │ • Mail Proc.    │    │ • SendGrid API   │    │ • NoLogBackup   │  │
│  │ • SMS Proc.     │    │ • Twilio API     │    │ • SeedMaster    │  │
│  │ • Background    │    │ • SMTP Servers   │    │ • Operator DBs  │  │
│  │   Jobs          │    │ • Webhook APIs   │    │ • Templates     │  │
│  └─────────────────┘    └──────────────────┘    └─────────────────┘  │
│                                                                     │
└─────────────────────────────────────────────────────────────────────┘
```

### 10.2 Performance Monitoring and Metrics

```csharp
// Communication Services Performance Monitoring
public class CommunicationServicesMonitor
{
    private readonly IMonitoringManager monitoringManager;
    private readonly ILog log;
    private readonly Repository repository;

    public CommunicationServicesMonitor(
        IMonitoringManager monitoringManager,
        ILog log,
        Repository repository)
    {
        this.monitoringManager = monitoringManager;
        this.log = log;
        this.repository = repository;
    }

    /// <summary>
    /// Monitor email processing performance and health
    /// </summary>
    public async Task MonitorEmailServices()
    {
        var metrics = await CollectEmailMetrics();
        
        // Log performance metrics
        log.Info("Email Service Metrics", new
        {
            metrics.PendingEmails,
            metrics.ProcessedLast24Hours,
            metrics.FailureRateLast24Hours,
            metrics.AverageProcessingTimeMinutes,
            metrics.SendGridApiLatencyMs
        });

        // Register monitoring events
        var eventType = DetermineEmailEventType(metrics);
        monitoringManager.RegisterApplicationEvent(eventType, metrics.ProcessedLast24Hours, (int)metrics.FailureRateLast24Hours);

        // Check for alerts
        if (metrics.PendingEmails > 1000)
        {
            await SendEmailQueueAlert(metrics);
        }

        if (metrics.FailureRateLast24Hours > 0.05m) // 5% failure rate threshold
        {
            await SendEmailFailureAlert(metrics);
        }
    }

    /// <summary>
    /// Monitor SMS processing performance and health
    /// </summary>
    public async Task MonitorSmsServices()
    {
        var metrics = await CollectSmsMetrics();
        
        // Log performance metrics
        log.Info("SMS Service Metrics", new
        {
            metrics.PendingSms,
            metrics.ProcessedLast24Hours,
            metrics.FailureRateLast24Hours,
            metrics.TwilioApiLatencyMs,
            metrics.CarrierDistribution
        });

        // Register monitoring events
        var eventType = DetermineSmsEventType(metrics);
        monitoringManager.RegisterApplicationEvent(eventType, metrics.ProcessedLast24Hours, (int)metrics.FailureRateLast24Hours);

        // Check for alerts
        if (metrics.PendingSms > 500)
        {
            await SendSmsQueueAlert(metrics);
        }

        if (metrics.FailureRateLast24Hours > 0.10m) // 10% failure rate threshold for SMS
        {
            await SendSmsFailureAlert(metrics);
        }
    }

    /// <summary>
    /// Monitor alert management system health
    /// </summary>
    public async Task MonitorAlertServices()
    {
        var metrics = await CollectAlertMetrics();
        
        // Log alert system metrics
        log.Info("Alert System Metrics", new
        {
            metrics.ActiveAlerts,
            metrics.CriticalAlerts,
            metrics.AlertsCreatedLast24Hours,
            metrics.AlertsResolvedLast24Hours,
            metrics.AverageResolutionTimeHours,
            metrics.EscalationRate
        });

        // Check for system health issues
        if (metrics.CriticalAlerts > 50)
        {
            await SendCriticalAlertsNotification(metrics);
        }

        if (metrics.AverageResolutionTimeHours > 24)
        {
            await SendSlowResolutionNotification(metrics);
        }
    }

    private async Task<EmailServiceMetrics> CollectEmailMetrics()
    {
        var now = DateTime.UtcNow;
        var last24Hours = now.AddHours(-24);

        // Collect metrics from database
        using var dataAccess = repository.CreateDataAccess();
        
        var pendingCount = await dataAccess.MailRequestTable.Query
            .Where(r => r.CompletedUtcDateTime == null)
            .CountAsync();

        var processedLast24Hours = await dataAccess.MailRequestTable.Query
            .Where(r => r.CompletedUtcDateTime >= last24Hours)
            .CountAsync();

        var failedLast24Hours = await dataAccess.MailRequestTable.Query
            .Where(r => r.CompletedUtcDateTime >= last24Hours && r.StatusCode >= 400)
            .CountAsync();

        var avgProcessingTime = await dataAccess.MailRequestTable.Query
            .Where(r => r.CompletedUtcDateTime >= last24Hours && r.CompletedUtcDateTime != null)
            .AverageAsync(r => EF.Functions.DateDiffMinute(r.CreatedUtcDateTime, r.CompletedUtcDateTime.Value));

        return new EmailServiceMetrics
        {
            PendingEmails = pendingCount,
            ProcessedLast24Hours = processedLast24Hours,
            FailureRateLast24Hours = processedLast24Hours > 0 ? (decimal)failedLast24Hours / processedLast24Hours : 0,
            AverageProcessingTimeMinutes = avgProcessingTime ?? 0,
            SendGridApiLatencyMs = await MeasureSendGridLatency()
        };
    }

    private async Task<SmsServiceMetrics> CollectSmsMetrics()
    {
        var now = DateTime.UtcNow;
        var last24Hours = now.AddHours(-24);

        using var dataAccess = repository.CreateDataAccess();
        
        var pendingCount = await dataAccess.SmsRequestTable.Query
            .Where(r => r.ProcessedUtcDateTime == null)
            .CountAsync();

        var processedLast24Hours = await dataAccess.SmsRequestTable.Query
            .Where(r => r.ProcessedUtcDateTime >= last24Hours)
            .CountAsync();

        var carrierDistribution = await dataAccess.SmsRequestTable.Query
            .Where(r => r.ProcessedUtcDateTime >= last24Hours)
            .GroupBy(r => r.CarrierId)
            .Select(g => new { CarrierId = g.Key, Count = g.Count() })
            .ToListAsync();

        return new SmsServiceMetrics
        {
            PendingSms = pendingCount,
            ProcessedLast24Hours = processedLast24Hours,
            TwilioApiLatencyMs = await MeasureTwilioLatency(),
            CarrierDistribution = carrierDistribution.ToDictionary(x => x.CarrierId ?? 0, x => x.Count)
        };
    }

    private async Task<AlertServiceMetrics> CollectAlertMetrics()
    {
        // Implementation would query alert databases for metrics
        // This is a simplified example
        return new AlertServiceMetrics
        {
            ActiveAlerts = await GetActiveAlertCount(),
            CriticalAlerts = await GetCriticalAlertCount(),
            AlertsCreatedLast24Hours = await GetAlertsCreatedLast24Hours(),
            AlertsResolvedLast24Hours = await GetAlertsResolvedLast24Hours(),
            AverageResolutionTimeHours = await GetAverageResolutionTime(),
            EscalationRate = await GetEscalationRate()
        };
    }

    private ApplicationEventType DetermineEmailEventType(EmailServiceMetrics metrics)
    {
        if (metrics.FailureRateLast24Hours > 0.10m) return ApplicationEventType.Error;
        if (metrics.FailureRateLast24Hours > 0.05m) return ApplicationEventType.Warning;
        if (metrics.PendingEmails > 1000) return ApplicationEventType.Warning;
        return ApplicationEventType.Success;
    }

    private ApplicationEventType DetermineSmsEventType(SmsServiceMetrics metrics)
    {
        if (metrics.FailureRateLast24Hours > 0.20m) return ApplicationEventType.Error;
        if (metrics.FailureRateLast24Hours > 0.10m) return ApplicationEventType.Warning;
        if (metrics.PendingSms > 500) return ApplicationEventType.Warning;
        return ApplicationEventType.Success;
    }
}

// Metrics data models
public class EmailServiceMetrics
{
    public int PendingEmails { get; set; }
    public int ProcessedLast24Hours { get; set; }
    public decimal FailureRateLast24Hours { get; set; }
    public double AverageProcessingTimeMinutes { get; set; }
    public int SendGridApiLatencyMs { get; set; }
}

public class SmsServiceMetrics
{
    public int PendingSms { get; set; }
    public int ProcessedLast24Hours { get; set; }
    public decimal FailureRateLast24Hours { get; set; }
    public int TwilioApiLatencyMs { get; set; }
    public Dictionary<int, int> CarrierDistribution { get; set; } = new();
}

public class AlertServiceMetrics
{
    public int ActiveAlerts { get; set; }
    public int CriticalAlerts { get; set; }
    public int AlertsCreatedLast24Hours { get; set; }
    public int AlertsResolvedLast24Hours { get; set; }
    public double AverageResolutionTimeHours { get; set; }
    public decimal EscalationRate { get; set; }
}
```

### 10.3 System Health Dashboard

```sql
-- Communication Services Health Dashboard Queries
-- Email Processing Health
WITH EmailHealth AS (
    SELECT 
        COUNT(*) as TotalRequests,
        SUM(CASE WHEN CompletedUtcDateTime IS NULL THEN 1 ELSE 0 END) as PendingRequests,
        SUM(CASE WHEN StatusCode >= 200 AND StatusCode < 300 THEN 1 ELSE 0 END) as SuccessfulRequests,
        SUM(CASE WHEN StatusCode >= 400 THEN 1 ELSE 0 END) as FailedRequests,
        AVG(DATEDIFF(MINUTE, CreatedUtcDateTime, CompletedUtcDateTime)) as AvgProcessingMinutes
    FROM MailRequest
    WHERE CreatedUtcDateTime >= DATEADD(HOUR, -24, GETUTCDATE())
)
SELECT 
    TotalRequests,
    PendingRequests,
    SuccessfulRequests,
    FailedRequests,
    CAST(FailedRequests * 100.0 / NULLIF(TotalRequests, 0) AS DECIMAL(5,2)) as FailureRatePercent,
    AvgProcessingMinutes,
    CASE 
        WHEN PendingRequests > 1000 THEN 'Critical'
        WHEN FailedRequests * 100.0 / NULLIF(TotalRequests, 0) > 10 THEN 'Warning'
        ELSE 'Healthy'
    END as HealthStatus
FROM EmailHealth;

-- SMS Processing Health  
WITH SmsHealth AS (
    SELECT 
        COUNT(*) as TotalRequests,
        SUM(CASE WHEN ProcessedUtcDateTime IS NULL THEN 1 ELSE 0 END) as PendingRequests,
        SUM(CASE WHEN ProcessedUtcDateTime IS NOT NULL THEN 1 ELSE 0 END) as ProcessedRequests,
        AVG(DATEDIFF(MINUTE, CreatedUtcDateTime, ProcessedUtcDateTime)) as AvgProcessingMinutes
    FROM SmsRequest
    WHERE CreatedUtcDateTime >= DATEADD(HOUR, -24, GETUTCDATE())
)
SELECT 
    TotalRequests,
    PendingRequests, 
    ProcessedRequests,
    AvgProcessingMinutes,
    CASE 
        WHEN PendingRequests > 500 THEN 'Critical'
        WHEN AvgProcessingMinutes > 30 THEN 'Warning'
        ELSE 'Healthy'
    END as HealthStatus
FROM SmsHealth;

-- Alert System Health
SELECT 
    COUNT(*) as TotalActiveAlerts,
    SUM(CASE WHEN Severity = 'Critical' THEN 1 ELSE 0 END) as CriticalAlerts,
    SUM(CASE WHEN Status = 'New' AND CreatedUtcDateTime < DATEADD(HOUR, -4, GETUTCDATE()) THEN 1 ELSE 0 END) as StaleAlerts,
    AVG(CASE 
        WHEN ClosedOn IS NOT NULL 
        THEN DATEDIFF(HOUR, TriggeredOn, ClosedOn)
        ELSE NULL 
    END) as AvgResolutionHours
FROM SmartCoolerAlerts 
WHERE Status IN ('New', 'Acknowledged', 'InProgress')
   OR (Status = 'Closed' AND ClosedOn >= DATEADD(HOUR, -24, GETUTCDATE()));
```

---

## Summary

The **Communication Services Module** represents Cantaloupe's enterprise-grade messaging infrastructure, providing comprehensive email, SMS, and alert notification capabilities across the entire vending ecosystem. This module demonstrates sophisticated integration patterns with external services (SendGrid, Twilio), robust queue management, and scalable processing architectures.

### **Key Architectural Strengths**
- **Multi-Channel Communication**: Unified interface for email, SMS, and alert notifications
- **Enterprise Integration**: Professional SendGrid and Twilio API integration with proper error handling
- **Queue-Based Processing**: Reliable message queuing with background processing services
- **Template Management**: Flexible email templating with HTML/text support and attachments
- **User Preference Management**: Comprehensive notification settings and carrier integration
- **Monitoring & Analytics**: Real-time performance monitoring with health dashboards

### **Technology Excellence** 
- **.NET Framework 4.8 & .NET 8**: Hybrid architecture supporting legacy and modern patterns
- **Database-Driven Queuing**: Reliable message persistence with compression and attachment support
- **Third-Party Integration**: Professional API integration with proper retry logic and error handling
- **Security & Compliance**: Secure credential management and data protection
- **Performance Optimization**: Concurrent processing with semaphore-controlled threading

### **Business Impact**
- **Operational Efficiency**: Automated notifications reduce manual communication overhead
- **Customer Experience**: Timely alerts and updates improve service responsiveness
- **System Reliability**: Robust error handling ensures critical messages are delivered
- **Scalability**: Queue-based architecture supports high-volume message processing
- **Compliance**: Proper message tracking and audit trails for regulatory requirements

This module exemplifies enterprise communication service design, providing the reliable messaging infrastructure essential for mission-critical vending operations management while maintaining scalability and performance under high-volume conditions.
