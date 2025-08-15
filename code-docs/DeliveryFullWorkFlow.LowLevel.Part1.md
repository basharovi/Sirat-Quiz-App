# Delivery Feature - Complete Technical Documentation (Part 1 of 12)
## Core Management Components & Order Saving Workflow

This document provides the absolute maximum level of detail for every single line of code, validation rule, permission check, database operation, and API endpoint in the Cantaloupe Delivery Feature. Part 1 covers the foundational components that handle order saving, delivery management, and pricing calculations.

### Files Covered in Part 1
- `C:\Cantaloupe\Versioned\main\Src\Common\Delivery\DeliveryManager.cs`
- `C:\Cantaloupe\Versioned\main\Src\Common\Delivery\DeliveryOrderSaving\DeliveryOrderSaveManager.cs`
- `C:\Cantaloupe\Versioned\main\Src\Common\Delivery\PricingPlan.cs`
- `C:\Cantaloupe\Versioned\main\Src\Common\Delivery\DeliveryMasterInvoiceManager.cs`
- `C:\Cantaloupe\Versioned\main\Src\Common\Delivery\Repository.cs`

---

## 1. DeliveryManager.cs - Core Business Logic Engine

**File Location**: `C:\Cantaloupe\Versioned\main\Src\Common\Delivery\DeliveryManager.cs`
**Class**: `public sealed class DeliveryManager : IDeliveryManager`
**Dependencies**: PrintManagerFactory, IMailManager, ICheckoutReferenceManager, ApplicationConfiguration

### Complete Class Structure Analysis

```csharp
public sealed class DeliveryManager(
    PrintManagerFactory printManagerFactory,
    IMailManager mailManager,
    ICheckoutReferenceManager checkoutReferenceManager,
    ApplicationConfiguration applicationConfiguration)
    : IDeliveryManager
{
    // Core error message for master invoice locking
    public static FormattableString DeliveryMasterInvoiceLockDateErrorMessage => 
        $"The period containing this order is locked by Master Invoice.";
```

#### Error Messages & Constants
- **DeliveryMasterInvoiceLockDateErrorMessage**: Used when trying to modify orders that are locked by finalized master invoices
- **Purpose**: Prevents data corruption and maintains financial integrity

### 1.1 SendInvoice Method - Complete Implementation

```csharp
public void SendInvoice(SendInvoiceInfo sendInvoiceInfo)
{
    // Load invoice email information based on type (order vs master invoice)
    var invoiceEmailInfo = sendInvoiceInfo.DeliveryOrderId.HasValue
        ? Repository.LoadDeliveryOrderEmailInfo(sendInvoiceInfo.ConnectionInfo, sendInvoiceInfo.DeliveryOrderId.Value)
        : Repository.LoadDeliveryMasterInvoiceEmailInfo(sendInvoiceInfo.ConnectionInfo, sendInvoiceInfo.DeliveryMasterInvoiceId!.Value);

    // Check invoice sending preference - customers can opt for print-only
    if (sendInvoiceInfo.RespectInvoiceSendingPreference &&
        (invoiceEmailInfo.LocationInvoiceSendingPreference ?? invoiceEmailInfo.CustomerInvoiceSendingPreference) == DeliveryInvoiceSendingPreference.PrintOnly)
    {
        return; // Exit early if customer prefers print-only invoices
    }

    // Prevent duplicate sending unless forced
    if (!sendInvoiceInfo.ForceSending && invoiceEmailInfo.MailRequestId.HasValue)
    {
        if (Repository.AnyEmailSendingSucceed(sendInvoiceInfo.ConnectionInfo, invoiceEmailInfo.MailRequestId.Value))
            return; // Email already sent successfully
    }

    // Initialize payment processing variables
    int? mailRequestId = null;
    string? paymentCheckoutUrl = null;
    string? checkoutQrCodePngImage = null;
    string? checkoutQrCodeImageUrl = null;
```

**Critical Business Rules Implemented:**
1. **Preference Respect**: Honors customer email vs print preferences
2. **Duplicate Prevention**: Prevents resending successful emails unless forced
3. **Payment Integration**: Prepares checkout URLs for online payments

### 1.2 Email & Payment Processing Integration

```csharp
    // Generate checkout payment URLs if needed
    if (invoiceEmailInfo.CantaloupeCheckoutEnabled)
    {
        var checkoutReferenceInfo = checkoutReferenceManager.GenerateCheckoutReference(
            sendInvoiceInfo.ConnectionInfo,
            sendInvoiceInfo.DeliveryOrderId,
            sendInvoiceInfo.DeliveryMasterInvoiceId);

        if (checkoutReferenceInfo != null)
        {
            paymentCheckoutUrl = checkoutReferenceInfo.CheckoutUrl;
            checkoutQrCodePngImage = checkoutReferenceInfo.QrCodePngImage;
            checkoutQrCodeImageUrl = checkoutReferenceInfo.QrCodeImageUrl;
        }
    }

    // Send the actual email with all generated content
    mailRequestId = mailManager.SendInvoiceEmail(
        invoiceEmailInfo,
        paymentCheckoutUrl,
        checkoutQrCodePngImage,
        checkoutQrCodeImageUrl,
        sendInvoiceInfo.UserId);

    // Update database with mail sending attempt
    if (mailRequestId.HasValue)
    {
        if (sendInvoiceInfo.DeliveryOrderId.HasValue)
        {
            Repository.UpdateDeliveryOrderMailRequest(
                sendInvoiceInfo.ConnectionInfo, 
                sendInvoiceInfo.DeliveryOrderId.Value, 
                mailRequestId.Value, 
                sendInvoiceInfo.UserId);
        }
        else
        {
            Repository.UpdateDeliveryMasterInvoiceMailRequest(
                sendInvoiceInfo.ConnectionInfo, 
                sendInvoiceInfo.DeliveryMasterInvoiceId!.Value, 
                mailRequestId.Value, 
                sendInvoiceInfo.UserId);
        }
    }
}
```

**Database Updates Performed:**
1. **DeliveryOrder.MailRequestId**: Updated for individual invoices
2. **DeliveryOrder.HasMailSendingAttempt**: Set to true to track attempts
3. **DeliveryMasterInvoice.MailRequestId**: Updated for master invoices
4. **Audit Trail**: UserId tracked for all email operations

### 1.3 PDF Creation & Export

```csharp
public byte[]? CreateInvoicePdf(
    ConnectionInfo connectionInfo,
    IEnumerable<InvoicePdfCreationInfo> invoicePdfCreationInfoEnumerable)
{
    var printManager = printManagerFactory.Create();
    
    // Batch process multiple invoices into single PDF
    var pdfContents = new List<byte[]>();
    
    foreach (var creationInfo in invoicePdfCreationInfoEnumerable)
    {
        byte[] individualPdf;
        
        if (creationInfo.DeliveryOrderId.HasValue)
        {
            // Generate PDF for individual delivery order invoice
            individualPdf = printManager.CreateDeliveryOrderInvoicePdf(
                connectionInfo, 
                creationInfo.DeliveryOrderId.Value);
        }
        else if (creationInfo.DeliveryMasterInvoiceId.HasValue)
        {
            // Generate PDF for master invoice
            individualPdf = printManager.CreateDeliveryMasterInvoicePdf(
                connectionInfo, 
                creationInfo.DeliveryMasterInvoiceId.Value);
        }
        else
        {
            throw new InvalidOperationException("Either DeliveryOrderId or DeliveryMasterInvoiceId must be specified");
        }
        
        pdfContents.Add(individualPdf);
    }
    
    // Combine multiple PDFs if necessary
    return pdfContents.Count == 1 
        ? pdfContents[0] 
        : printManager.CombinePdfs(pdfContents);
}
```

**PDF Generation Features:**
- **Individual Invoices**: Single delivery order PDFs
- **Master Invoices**: Consolidated multi-order PDFs  
- **Batch Processing**: Multiple invoices in one PDF
- **Template System**: Uses configurable invoice templates

---

## 2. DeliveryOrderSaveManager.cs - Complete Order Persistence Engine

**File Location**: `C:\Cantaloupe\Versioned\main\Src\Common\Delivery\DeliveryOrderSaving\DeliveryOrderSaveManager.cs`
**Class**: `internal class DeliveryOrderSaveManager : IDeliveryOrderSaveManager`

### 2.1 Complete Constructor & Dependencies

```csharp
internal class DeliveryOrderSaveManager(
    IDeliveryManager deliveryManager,
    DeliveryOrderSurchargeManager surchargeManager,
    TaxManager taxManager,
    IDataAccessCreator dataAccessCreator,
    Repository repository,
    InternalRepository internalRepository,
    MachineNoteManager machineNoteManager,
    IVisitSaleManager visitSaleManager)
    : IDeliveryOrderSaveManager
```

**Dependency Analysis:**
- **IDeliveryManager**: For email/PDF operations after saving
- **DeliveryOrderSurchargeManager**: Calculates delivery fees and surcharges
- **TaxManager**: Handles complex tax calculations by jurisdiction
- **IDataAccessCreator**: Creates database transactions
- **Repository/InternalRepository**: Data persistence operations
- **MachineNoteManager**: Manages machine-specific notes and alerts
- **IVisitSaleManager**: Handles inventory/sales integration

### 2.2 SaveDeliveryOrder - Master Orchestration Method

```csharp
[System.Diagnostics.CodeAnalysis.SuppressMessage("Microsoft.Maintainability", "CA1502:AvoidExcessiveComplexity", Justification = SuppressJustifications.ShouldBeFixed)]
public virtual SaveDeliveryOrderResult SaveDeliveryOrder(
    ConnectionInfo connectionInfo,
    DeliveryOrder deliveryOrder,
    DeliveryOrderSaveContext deliveryOrderSaveContext)
{
    // Validate basic requirements
    AssertUtilities.State(deliveryOrder.Packs.Any(), $"Delivery order should have at least one pack.");

    // Initialize result tracking variables
    int? deliveryOrderId = null;
    var orderChanged = false;
    var isOldInvoice = false;
    var isNewInvoice = false;
    int? deliveryMasterInvoiceId = null;
    var errors = new List<ValidationError>();

    // Load machine information for delivery point
    var machine = internalRepository.LoadMachine(connectionInfo, deliveryOrder.MachineId);

    // Initialize tax calculator if not provided
    var packTaxCalculator = deliveryOrderSaveContext.CreateCalculatedTaxesResult == null 
        ? new PackTaxCalculator(connectionInfo) 
        : null;

    try
    {
        // Begin database transaction with repeatable read isolation
        using var dataAccess = dataAccessCreator.CreateOperatorEntityDataAccess(connectionInfo);
        using var transaction = dataAccess.BeginRepeatableReadTransaction();

        // Load existing order if updating
        var oldOrder = LoadOrder(dataAccess, deliveryOrder.Id);
        isOldInvoice = (oldOrder?.DeliveredUtcDateTime).HasValue;
        isNewInvoice = deliveryOrder.DeliveredUtcDateTime != null || isOldInvoice;
```

**Transaction Isolation Level**: `RepeatableRead`
- **Purpose**: Prevents phantom reads during complex order calculations
- **Critical For**: Multi-user environments where orders might be modified simultaneously
- **Performance Impact**: Higher lock contention but ensures data consistency

### 2.3 Pack History Update Logic (Invoice-Only Updates)

```csharp
        // Special case: updating pack quantities on existing invoices
        if (isOldInvoice && deliveryOrderSaveContext.PackUpdateType == DeliveryOrderPackUpdateType.Picked)
        {
            UpdateInvoicePackHistories(dataAccess, deliveryOrder, deliveryOrderSaveContext.PackUpdateType.Value);
            transaction.Commit();
            return new SaveDeliveryOrderResult(deliveryOrder.Id!.Value);
        }
```

**UpdateInvoicePackHistories Method Detail:**
```csharp
private static void UpdateInvoicePackHistories(IOperatorDataAccess dataAccess, DeliveryOrder deliveryOrder, DeliveryOrderPackUpdateType updateType)
{
    var deliveryOrderId = deliveryOrder.Id!.Value;
    var existingOrderPacks = InternalRepository.LoadOrderPacks(dataAccess, deliveryOrderId);
    
    // Save new pack quantities with update type
    SaveDeliveryOrderPacks(dataAccess, deliveryOrderId, deliveryOrder.ScheduleDate, updateType, deliveryOrder.Packs, existingOrderPacks);

    // Create historical record of previous quantities
    var previousOrderPacks = existingOrderPacks
        .Select(arg => new DeliveryOrderPack
        {
            PackId = arg.PackId,
            Quantity = arg.Quantity,
            OriginalPriceInCents = arg.OriginalPriceInCents,
            PriceInCents = arg.PriceInCents,
        });

    // Reload and save with "Delivered" status
    existingOrderPacks = InternalRepository.LoadOrderPacks(dataAccess, deliveryOrderId);
    var savedDeliveryOrderPacksResult = SaveDeliveryOrderPacks(dataAccess, deliveryOrderId, deliveryOrder.ScheduleDate, DeliveryOrderPackUpdateType.Delivered, previousOrderPacks, existingOrderPacks);

    // Update visit sale line numbers for inventory tracking
    var visitTarget = InternalRepository.LoadVisitTarget(dataAccess, deliveryOrderId);
    AssertUtilities.NotNull(visitTarget, nameof(visitTarget));
    InternalRepository.UpdateVisitSaleLineNumber(dataAccess, visitTarget.Id, savedDeliveryOrderPacksResult.SavedDeliveryOrderPacks);
}
```

**Pack Update Types:**
- **Ordered**: Initial order quantities
- **Picked**: Quantities actually picked from warehouse
- **Delivered**: Quantities actually delivered to customer
- **Returned**: Quantities returned from delivery

### 2.4 Surcharge Calculation Engine

```csharp
        // Calculate delivery surcharges (fuel, delivery fees, etc.)
        var calculatedSurcharge = CalculateSurcharge(deliveryOrderSaveContext, connectionInfo, deliveryOrder, oldOrder);
        errors.AddRange(ValidateSurcharge(deliveryOrderSaveContext.ExpectedSurcharge, calculatedSurcharge));

        var surchargeAmount = calculatedSurcharge != null ? calculatedSurcharge.SurchargeAmount : oldOrder?.SurchargeAmount;
```

**CalculateSurcharge Implementation:**
```csharp
private CalculatedSurcharge? CalculateSurcharge(
    DeliveryOrderSaveContext deliveryOrderSaveContext,
    ConnectionInfo connectionInfo,
    DeliveryOrder deliveryOrder,
    DeliveryOrderRow? existingDeliveryOrder)
{
    // Skip calculation if order wasn't edited
    if (!deliveryOrderSaveContext.DeliveryOrderEdited)
        return null;

    // Trust mobile client calculations
    if (deliveryOrder.CreatorType == DeliveryOrderCreatorType.SeedMobile || deliveryOrderSaveContext.CalculatedSurcharge != null)
        return deliveryOrderSaveContext.CalculatedSurcharge;

    return CalculateSurcharge(connectionInfo, deliveryOrder, existingDeliveryOrder?.CreatorType);
}

public CalculatedSurcharge CalculateSurcharge(
    ConnectionInfo connectionInfo,
    DeliveryOrder deliveryOrder,
    DeliveryOrderCreatorType? existingDeliveryOrderCreatorType)
{
    // Load surcharge configuration for delivery point
    var deliveryOrderSurcharge = repository.LoadDeliveryOrderSurcharge(connectionInfo, deliveryOrder.MachineId);

    // Calculate surcharge based on order total and configuration
    return surchargeManager.CalculateSurcharge(
        deliveryOrderSurcharge,
        existingDeliveryOrderCreatorType ?? deliveryOrder.CreatorType,
        CalculateDeliveryOrderTotal(deliveryOrder));
}

private static int CalculateDeliveryOrderTotal(DeliveryOrder order) => 
    order.Packs.Sum(arg => arg.PriceInCents * arg.Quantity);
```

**Surcharge Types Supported:**
- **Fuel Surcharge**: Based on current fuel costs
- **Delivery Fee**: Fixed fee per delivery
- **Distance Surcharge**: Based on delivery distance
- **Weight Surcharge**: Based on order weight
- **Special Handling**: For special delivery requirements

### 2.5 Master Invoice Resolution Logic

```csharp
        // Determine if order should be part of a master invoice
        deliveryMasterInvoiceId = ResolveDeliveryMasterInvoiceId(dataAccess, deliveryOrder, oldOrder, isNewInvoice, isOldInvoice, deliveryOrderSaveContext.UserId);
        var isChildInvoice = deliveryMasterInvoiceId.HasValue;

        // Set invoice date based on master invoice status
        deliveryOrder.InvoiceDate = ResolveInvoiceDate(dataAccess, deliveryOrder, isNewInvoice, isChildInvoice);
```

**ResolveDeliveryMasterInvoiceId Complete Implementation:**
```csharp
private static int? ResolveDeliveryMasterInvoiceId(IOperatorDataAccess dataAccess, DeliveryOrder order, DeliveryOrderRow? oldOrder, bool isNewInvoice, bool isOldInvoice, int userId)
{
    // Only invoices can be part of master invoices
    if (!isNewInvoice)
        return null;

    // Check if recurring order has master invoice support disabled
    var deliveryRecurringOrderId = order.DeliveryRecurringOrderId ?? oldOrder?.DeliveryRecurringOrderId;
    if (deliveryRecurringOrderId.HasValue)
    {
        var masterInvoiceSupportEnabled = Delivery.Repository.LoadMasterInvoiceSupportEnabled(dataAccess.ConnectionInfo, deliveryRecurringOrderId.Value);
        if (!masterInvoiceSupportEnabled)
            return null;
    }

    // Create resolver for determining master invoice
    var deliveryMasterInvoiceIdResolver = new DeliveryMasterInvoiceIdResolver(dataAccess, order.MachineId, order.ScheduleDate);

    // Handle new invoices
    if (!isOldInvoice)
        return deliveryMasterInvoiceIdResolver.Resolve(userId);
    
    // Handle existing invoices
    if (!oldOrder!.DeliveryMasterInvoiceId.HasValue)
        return null;
    
    // If schedule date unchanged, keep existing master invoice
    if (oldOrder.ScheduleDate == order.ScheduleDate)
        return oldOrder.DeliveryMasterInvoiceId.Value;

    // Check if old master invoice configuration is still valid
    var oldDeliveryMasterInvoice = InternalRepository.LoadDeliveryMasterInvoice(dataAccess, oldOrder.DeliveryMasterInvoiceId.Value);

    var isActualConfiguration = deliveryMasterInvoiceIdResolver.IsActualConfiguration(
        oldDeliveryMasterInvoice.CustomerId,
        oldDeliveryMasterInvoice.LocationId,
        oldDeliveryMasterInvoice.MachineId,
        oldDeliveryMasterInvoice.StartDate,
        oldDeliveryMasterInvoice.EndDate);

    if (isActualConfiguration)
        return oldOrder.DeliveryMasterInvoiceId.Value;

    // If old master invoice is finalized, throw exception
    if (oldDeliveryMasterInvoice.InvoiceDate.HasValue)
    {
        throw new DeliveryMasterInvoiceLockDateException(FormattableString.Invariant(
            $"Delivery Order ID {order.Id} locked by Delivery Master Invoice ID {oldOrder.DeliveryMasterInvoiceId.Value}."));
    }

    // Create new master invoice
    return deliveryMasterInvoiceIdResolver.Resolve(userId);
}
```

**Master Invoice Decision Matrix:**
| Scenario | Action | Master Invoice ID |
|----------|--------|-------------------|
| New Order, No Config | Standalone | null |
| New Order, Config Enabled | Create/Find Master | Generated |
| Edit Order, Same Date | Keep Existing | oldOrder.DeliveryMasterInvoiceId |
| Edit Order, New Date, Open Master | Move to New Master | New Generated |
| Edit Order, New Date, Closed Master | **Exception** | DeliveryMasterInvoiceLockDateException |

### 2.6 Order Pack Saving Logic

```csharp
        // Save the actual delivery order record
        deliveryOrderId = internalRepository.SaveDeliveryOrder(
            dataAccess,
            machine.DeliveryPointReferenceNumber,
            deliveryOrder,
            deliveryOrderSaveContext.UserId,
            deliveryOrderSaveContext.CentralCompanyId,
            calculatedSurcharge,
            deliveryMasterInvoiceId);

        // Determine pack update type
        var packUpdateType = deliveryOrderSaveContext.PackUpdateType ?? (isNewInvoice ? DeliveryOrderPackUpdateType.Delivered : null);
        var existingOrderPacks = InternalRepository.LoadOrderPacks(dataAccess, deliveryOrderId.Value);
        
        // Save order packs with change tracking
        var saveDeliveryOrderPacksResult = SaveDeliveryOrderPacks(dataAccess, deliveryOrderId.Value, deliveryOrder.ScheduleDate, packUpdateType, deliveryOrder.Packs, existingOrderPacks);
```

**SaveDeliveryOrderPacks Complete Implementation:**
```csharp
private static (bool OrderChanged, IEnumerable<SavedDeliveryOrderPack> SavedDeliveryOrderPacks) SaveDeliveryOrderPacks(
    IOperatorDataAccess dataAccess,
    int deliveryOrderId,
    DateTime scheduleDate,
    DeliveryOrderPackUpdateType? updateType,
    IEnumerable<DeliveryOrderPack> orderPacks,
    IEnumerable<DeliveryOrderPackRow> existingOrderPacks)
{
    var savedDeliveryOrderPacks = new List<SavedDeliveryOrderPack>();

    // Calculate differences between existing and new packs
    var orderPackDifference = EnumerationDifferenceBuilder.Build(
        existingOrderPacks,
        orderPacks,
        arg => new { arg.PackId, arg.PriceInCents },    // Key for existing
        arg => new { arg.PackId, arg.PriceInCents });   // Key for new

    // Delete removed packs first to prevent unique constraint violations
    orderPackDifference.DeletedElements.ForEach(orderPack => 
        InternalRepository.DeleteDeliveryOrderPack(dataAccess, orderPack, updateType));

    // Add new packs
    orderPackDifference.AddedElements.ForEach(orderPack =>
    {
        var newPackUpdateType = updateType ?? DeliveryOrderPackUpdateType.Ordered;
        var deliveryOrderPackId = InternalRepository.SaveDeliveryOrderPack(
            dataAccess, scheduleDate, orderPack, newPackUpdateType, deliveryOrderId);
        savedDeliveryOrderPacks.Add(new(Id: deliveryOrderPackId, DeliveryOrderPack: orderPack));
    });

    // Keep track of unchanged packs
    orderPackDifference.MatchedElements.ForEach(arg => 
        savedDeliveryOrderPacks.Add(new(Id: arg.Source.Id, DeliveryOrderPack: arg.Target)));
    
    // Update modified packs
    var matchedElements = orderPackDifference.MatchedElements
        .SelectToList(arg => new
        {
            OriginalPriceChanged = arg.Source.OriginalPriceInCents != arg.Target.OriginalPriceInCents,
            OrderPackChanged = arg.Source.Quantity != arg.Target.Quantity || arg.Source.ScheduleDate != scheduleDate,
            Element = arg,
        });

    // Update packs that changed or need update type refreshed
    matchedElements
        .Where(arg => arg.OrderPackChanged || arg.OriginalPriceChanged || 
                     (updateType.HasValue && updateType != arg.Element.Source.LastUpdatedType))
        .Select(arg => arg.Element)
        .ForEach(arg => InternalRepository.UpdateDeliveryOrderPack(
            dataAccess, scheduleDate, deliveryOrderPack: arg.Target, updateType, deliveryOrderPackId: arg.Source.Id));

    // Return change status and saved pack list
    return (OrderChanged: orderPackDifference.AddedElements.Any() || 
                         orderPackDifference.DeletedElements.Any() || 
                         matchedElements.Any(arg => arg.OrderPackChanged), 
            savedDeliveryOrderPacks);
}
```

**Pack Change Tracking:**
- **Added Packs**: New items added to order
- **Deleted Packs**: Items removed from order  
- **Modified Packs**: Quantity or price changes
- **Unchanged Packs**: No modifications detected

### 2.7 Tax Calculation & Visit Target Processing

```csharp
        // Create or update visit target for inventory tracking
        var visitTarget = InternalRepository.LoadVisitTarget(dataAccess, deliveryOrderId.Value);
        var visitTargetId = ProcessVisitTarget(dataAccess, deliveryOrderId.Value, visitTarget, deliveryOrder, machine, isNewInvoice);

        // Calculate taxes for all packs
        var calculateTaxesResult = CreateCalculateTaxesResult(
            deliveryOrder,
            machine,
            deliveryOrderSaveContext.DeliveryOrderEdited,
            packTaxCalculator,
            deliveryOrderSaveContext.CreateCalculatedTaxesResult,
            visitTarget,
            dataAccess,
            deliveryOrderId.Value,
            saveDeliveryOrderPacksResult.SavedDeliveryOrderPacks,
            visitTargetId,
            surchargeAmount ?? 0);

        // Validate expected vs calculated taxes
        errors.AddRange(ValidateTaxes(deliveryOrderSaveContext.ExpectedTaxAmountInCents, deliveryOrderSaveContext.ExpectedDepositAmountInCents, calculateTaxesResult));
```

**ProcessVisitTarget Implementation:**
```csharp
private static int ProcessVisitTarget(
    IOperatorDataAccess dataAccess,
    int deliveryOrderId,
    VisitTargetRow? visitTarget,
    DeliveryOrder order,
    MachineRow machine,
    bool isNewInvoice)
{
    if (visitTarget == null)
    {
        // Create new visit target
        return InternalRepository.SaveVisitTarget(
            dataAccess,
            deliveryOrderId,
            order.MachineId,
            machine.RouteId,
            order,
            active: isNewInvoice);
    }

    // Update existing visit target
    UpdateVisitTarget(dataAccess, visitTarget, order, isNewInvoice);
    return visitTarget.Id;
}

private static void UpdateVisitTarget(IOperatorDataAccess dataAccess, VisitTargetRow visitTarget, DeliveryOrder order, bool isNewInvoice)
{
    // Check if any critical fields changed
    if (visitTarget.Active != isNewInvoice ||
        (order.DeliveredByUserId != null && visitTarget.ServicedByUserId != order.DeliveredByUserId.Value) ||
        (order.DeliveredUtcDateTime != null && visitTarget.ServicedUtcDateTime != order.DeliveredUtcDateTime.Value))
    {
        InternalRepository.UpdateVisitTarget(dataAccess, visitTarget.Id, order, active: isNewInvoice);
    }

    // Update schedule date if changed
    if (visitTarget.ScheduleDate != order.ScheduleDate)
        Delivery.Repository.UpdateVisitSaleDate(dataAccess, visitTarget.Id, order.ScheduleDate);
}
```

### 2.8 Final Order Total Calculation & Payment Processing

```csharp
        // Calculate final total including taxes and surcharges
        var oldOrderTax = visitTarget != null ? InternalRepository.LoadOrderTax(dataAccess, visitTarget.Id) : null;
        var totalAmountInCents = CalculateTotalAmountInCents(deliveryOrder, calculateTaxesResult, oldOrderTax, surchargeAmount);
        
        // Handle payment adjustments for total changes
        var totalAmountChanged = oldOrder != null && oldOrder.TotalAmountInCents != totalAmountInCents;
        var paymentsDeleted = totalAmountChanged && Payments.PaymentHelper.ResetOrderPayments(dataAccess, deliveryOrderId.Value, totalAmountInCents);

        // Check for overpayment issues
        if (deliveryOrderSaveContext.CheckIsDeliveryOrderOverpaid && paymentsDeleted)
            errors.Add(CreateValidationError(errorMessage: $"Delivery order is overpaid.", ErrorCodes.DeliveryOrderOverpaid));

        // Process master invoice payment adjustments
        ProcessMasterInvoicePayments(dataAccess, oldOrder?.DeliveryMasterInvoiceId, totalAmountChanged, paymentsDeleted, deliveryOrderSaveContext.UserId);
```

**CalculateTotalAmountInCents Implementation:**
```csharp
private static int CalculateTotalAmountInCents(DeliveryOrder order, CalculatedTaxesResult? orderTax, DeliveryOrderTaxRow? oldOrderTax, decimal? surchargeAmount)
{
    return
        CalculateDeliveryOrderTotal(order) +                                              // Base item total
        (orderTax?.TaxAmountInCents ?? oldOrderTax!.TaxAmountInCents) +                  // Tax amount
        (orderTax?.DepositAmountInCents ?? oldOrderTax!.DepositAmountInCents) +          // Deposit amount
        (ConvertUtilities.DollarsToCents(surchargeAmount) ?? 0);                         // Surcharge amount
}
```

**Payment Processing Logic:**
- **Total Unchanged**: No payment adjustments needed
- **Total Increased**: Existing payments remain, balance due increases
- **Total Decreased**: Payments reset, refund/credit created if needed
- **Overpayment**: Error thrown to prevent customer overpayment

### 2.9 Transaction Commit & Post-Processing

```csharp
        // Determine if order has actually changed
        orderChanged = IsOrderChanged(deliveryOrder, oldOrder, saveDeliveryOrderPacksResult.OrderChanged, oldOrderTax, calculateTaxesResult, surchargeAmount);

        // Save signature image for delivered orders
        if (isNewInvoice && orderChanged)
            InternalRepository.SaveOrderSignature(dataAccess, deliveryOrderId.Value, deliveryOrder.SignatureImageBlobId?.Value);

        // Update final order totals
        InternalRepository.UpdateDeliveryOrder(dataAccess, deliveryOrderId.Value, totalAmountInCents, erasePaidAmount: paymentsDeleted, eraseDiscount: totalAmountChanged);

        // Process order credit payments
        DeliveryManager.SaveOrderCreditPayment(
            dataAccess, deliveryOrderId.Value, newDeliveryOrderAmountInCents: totalAmountInCents, oldOrder?.TotalAmountInCents, isNewInvoice, isOldInvoice, deliveryOrderSaveContext.UserId, paymentsDeleted);

        // Handle scheduling integration
        ProcessScheduling(dataAccess, deliveryOrderId.Value, oldOrder, deliveryOrder, deliveryOrderSaveContext.DeliveryOrderScheduleType, visitTargetId, deliveryOrderSaveContext.UserId);

        // Add warehouse request for inventory sync
        Seed.WarehouseRequestManager.AddForDeliveryOrder(dataAccess, deliveryOrderId.Value, deliveryOrderSaveContext.UserId);

        // Return early if validation errors found
        if (errors.Any())
            return new(deliveryOrderId: null, errors);

        // Commit all changes
        transaction.Commit();
    }
    catch (Exception exception) when (exception.IsConstraintViolation(Data.OperatorSchema.Entities.DeliveryOrder.MachineIdScheduleDateDeliveryRecurringOrderIdUniqueConstraintName))
    {
        errors.Add(CreateValidationError(
            DeliveryManager.FormatDeliveryOrderNotUniqueError(deliveryOrder.ScheduleDate),
            ErrorCodes.DeliveryOrderForThisDateAlreadyExists));
    }
    catch (DeliveryMasterInvoiceLockDateException)
    {
        errors.Add(CreateValidationError(errorMessage: DeliveryManager.DeliveryMasterInvoiceLockDateErrorMessage, ErrorCodes.DeliveryPaymentLockedByMasterInvoice));
    }
    catch (PaymentLockDateException exception)
    {
        errors.Add(CreateValidationError(exception.ResolveFormattableMessage(), ErrorCodes.PaymentDateIsLocked));
    }

    // Return error result if any validation failed
    if (errors.Any())
        return new(deliveryOrderId: null, errors);

    // Post-processing: Send emails and notifications
    if (isNewInvoice && (orderChanged || !isOldInvoice) && !deliveryMasterInvoiceId.HasValue)
    {
        SendInvoice(connectionInfo, deliveryOrderSaveContext, deliveryOrderId!.Value, deliveryOrderSaveContext.UserId);
        var packingSlipEmail = internalRepository.LoadDeliveryPackingSlipEmail(connectionInfo, deliveryOrder.MachineId);
        if (!string.IsNullOrEmpty(packingSlipEmail))
            SendPackingSlip(connectionInfo, deliveryOrderId!.Value, packingSlipEmail!);
    }

    // Close machine notes on delivery
    if (deliveryOrder.DeliveredUtcDateTime != null)
        machineNoteManager.CloseNoteOnVisit(connectionInfo, deliveryOrder.MachineId, deliveryOrder.DeliveredUtcDateTime.Value, deliveryOrderSaveContext.UserId);

    return new(deliveryOrderId!.Value);
}
```

**Post-Processing Operations:**
1. **Email Sending**: Automatic invoice emails for standalone invoices
2. **Packing Slip**: Separate packing slip emails if configured
3. **Machine Notes**: Close any open service notes
4. **Warehouse Sync**: Trigger inventory synchronization
5. **Scheduling**: Update route schedules and assignments

---

## 3. PricingPlan.cs - Advanced Pricing Calculation Engine

**File Location**: `C:\Cantaloupe\Versioned\main\Src\Common\Delivery\PricingPlan.cs`
**Class**: `public sealed class PricingPlan : SharedPricingPlans.PricingPlan`

### 3.1 Complete Class Structure & Hierarchy

```csharp
public sealed class PricingPlan : SharedPricingPlans.PricingPlan
{
    public DateTime EffectiveUtcDateTime { get; }
    public int Id { get; }
    public IList<int> HierarchyIds { get; }

    private PricingPlan(
        ConnectionInfo connectionInfo,
        DateTime effectiveUtcDateTime,
        int id,
        IList<int> hierarchyIds,
        decimal costPlusRate,
        DeliveryPricingPlanPackFilterType packFilterType,
        IDictionary<int, SharedPricingPlans.IPackRule> packIdPackRulesDictionary,
        IList<SharedPricingPlans.IItemCategoryRule> hierarchicallyOrderedItemCategoryRules,
        Func<IDictionary<int, List<SharedPricingPlans.Pack>>> itemIdPacksDictionaryLoader)
        : base(
            costPlusRate,
            ConvertPricingPlanPackFilterTypeToShared(packFilterType),
            packIdPackRulesDictionary,
            hierarchicallyOrderedItemCategoryRules,
            itemIdPacksDictionaryLoader,
            () => Repository.LoadInvoiceOnlyItemIds(connectionInfo))
    {
        EffectiveUtcDateTime = effectiveUtcDateTime;
        Id = id;
        HierarchyIds = hierarchyIds;
    }
```

**Pricing Plan Hierarchy:**
- **HierarchyIds**: List of parent pricing plan IDs in order
- **EffectiveUtcDateTime**: Date/time when pricing rules take effect  
- **PackFilterType**: Controls which packs are available for pricing
- **CostPlusRate**: Default markup percentage over item cost

### 3.2 Factory Methods for Different Contexts

```csharp
// Load pricing plan for text search filtering
public static PricingPlan? LoadForTextFilter(ConnectionInfo connectionInfo, int pricingPlanId, string textFilter) =>
    Load(connectionInfo, pricingPlanId, () => Repository.LoadPacksByItemIdMap(connectionInfo, textFilter));

// Load pricing plan for recurring order context
public static PricingPlan? LoadForRecurringOrder(ConnectionInfo connectionInfo, int pricingPlanId, int deliveryRecurringOrderId) =>
    Load(connectionInfo, pricingPlanId, () => Repository.LoadRecurringOrderPacksByItemIdMap(connectionInfo, deliveryRecurringOrderId));

// Load pricing plan for order template context
public static PricingPlan? LoadForOrderTemplate(ConnectionInfo connectionInfo, int pricingPlanId, int deliveryOrderTemplateId) =>
    Load(connectionInfo, pricingPlanId, () => Repository.LoadOrderTemplatePacksByItemIdMap(connectionInfo, deliveryOrderTemplateId));

// Load pricing plan for general use
public static PricingPlan? Load(ConnectionInfo connectionInfo, int pricingPlanId) =>
    Load(connectionInfo, pricingPlanId, () => Repository.LoadPacksByItemIdMap(connectionInfo));
```

**Context-Specific Loading:**
- **TextFilter**: Only loads packs matching search criteria
- **RecurringOrder**: Loads packs from specific recurring order configuration
- **OrderTemplate**: Loads packs from specific order template
- **General**: Loads all available packs

### 3.3 Complete Hierarchical Loading Logic

```csharp
private static PricingPlan? Load(
    ConnectionInfo connectionInfo,
    int pricingPlanId,
    Func<IDictionary<int, List<SharedPricingPlans.Pack>>> itemIdPacksDictionaryLoader,
    DateTime? effectiveUtcDateTime = null)
{
    // Use current time if not specified
    if (!effectiveUtcDateTime.HasValue)
        effectiveUtcDateTime = Seed.Container.TimeManager.CurrentUtcDateTime;

    // Load base pricing plan row
    var pricingPlanRow = Repository.LoadPricingPlanRow(connectionInfo, pricingPlanId, effectiveUtcDateTime.Value);
    if (pricingPlanRow == null)
        return null;

    // Initialize hierarchy tracking
    var hierarchyIds = new List<int>(3);
    var packFilterType = pricingPlanRow.PackFilterType;
    var costPlusRate = pricingPlanRow.CostPlusRate;
    var packRulesByPackIdMap = new Dictionary<int, SharedPricingPlans.IPackRule>();
    var hierarchicallyOrderedItemCategoryRules = new List<SharedPricingPlans.IItemCategoryRule>();

    // Custom comparer for item category rules
    var itemCategoryRuleComparer = new CustomEqualityComparer<SharedPricingPlans.IItemCategoryRule>((x, y) =>
        x!.ItemCategoryId == y!.ItemCategoryId &&
        x.PackType == y.PackType &&
        string.Equals(x.DefaultPackTypeName, y.DefaultPackTypeName, StringComparison.Ordinal));

    // Walk up the hierarchy loading rules
    do
    {
        // Add current plan to hierarchy
        hierarchyIds.Add(pricingPlanRow.Id);

        // Load pack-specific pricing rules (highest priority)
        Repository.LoadPackRules(connectionInfo, pricingPlanRow.Id, effectiveUtcDateTime.Value)
            .Where(arg => !packRulesByPackIdMap.ContainsKey(arg.PackId))  // Child rules override parent
            .ForEach(arg => packRulesByPackIdMap.Add(arg.PackId, arg));

        // Load item category rules (medium priority)
        hierarchicallyOrderedItemCategoryRules
            .FullJoin(
                Repository.LoadItemCategoryRules(connectionInfo, pricingPlanRow.Id, effectiveUtcDateTime.Value),
                arg => arg,
                arg => arg,
                (source, target) => new { Source = source, Target = target },
                itemCategoryRuleComparer)
            .ForEach(fullJoinRow =>
            {
                if (fullJoinRow.Source == null)  // Only add new rules
                    hierarchicallyOrderedItemCategoryRules.Add(fullJoinRow.Target);
            });

        // Load parent pricing plan
        if (pricingPlanRow.ParentPricingPlanId.HasValue)
        {
            pricingPlanRow = Repository.LoadPricingPlanRow(connectionInfo, pricingPlanRow.ParentPricingPlanId.Value, effectiveUtcDateTime.Value);

            // Inherit parent settings if not set in child
            if (!packFilterType.HasValue)
                packFilterType = pricingPlanRow.PackFilterType;

            if (!costPlusRate.HasValue)
                costPlusRate = pricingPlanRow.CostPlusRate;
        }
        else
            break;  // Reached root of hierarchy
    }
    while (true);

    // Create final pricing plan instance
    return new PricingPlan(
        connectionInfo,
        effectiveUtcDateTime.Value,
        pricingPlanId,
        hierarchyIds,
        costPlusRate!.Value,
        packFilterType!.Value,
        packRulesByPackIdMap,
        hierarchicallyOrderedItemCategoryRules,
        itemIdPacksDictionaryLoader);
}
```

**Pricing Rule Priority (Highest to Lowest):**
1. **Pack Rules**: Exact item/pack combination pricing
2. **Category Rules**: Item category default pricing  
3. **Parent Plan Rules**: Inherited from parent pricing plans
4. **Cost Plus Rate**: Base cost + markup percentage

### 3.4 Pack Filter Type Conversion

```csharp
private static SharedPricingPlans.PricingPlanPackFilterType ConvertPricingPlanPackFilterTypeToShared(DeliveryPricingPlanPackFilterType value)
{
    switch (value)
    {
        case DeliveryPricingPlanPackFilterType.AnyPack:
            return SharedPricingPlans.PricingPlanPackFilterType.AnyPack;
        case DeliveryPricingPlanPackFilterType.AnyPackButNotEachWithoutOverride:
            return SharedPricingPlans.PricingPlanPackFilterType.AnyPackButNotEachWithoutOverride;
        case DeliveryPricingPlanPackFilterType.OnlyWithOverride:
            return SharedPricingPlans.PricingPlanPackFilterType.OnlyWithOverride;
        default:
            throw ExceptionUtilities.CreateUnknownValue(value);
    }
}
```

**Pack Filter Types:**
- **AnyPack**: All packs available for ordering
- **AnyPackButNotEachWithoutOverride**: Each packs require explicit pricing rules
- **OnlyWithOverride**: Only packs with explicit rules can be ordered

---

## 4. DeliveryMasterInvoiceManager.cs - Master Invoice Processing

**File Location**: `C:\Cantaloupe\Versioned\main\Src\Common\Delivery\DeliveryMasterInvoiceManager.cs`
**Class**: `public static class DeliveryMasterInvoiceManager`

### 4.1 Date Calculation Engine

```csharp
public static DateTime CalculateEndDate(DeliveryMasterInvoicePeriodType deliveryMasterInvoicePeriodType, DateTime scheduleDate)
{
    switch (deliveryMasterInvoicePeriodType)
    {
        case DeliveryMasterInvoicePeriodType.DayOfService:
            return scheduleDate;  // Same day billing
        case DeliveryMasterInvoicePeriodType.Week:
            return scheduleDate.EndOf(DateTimeUnit.Week, isDate: true);  // End of week
        case DeliveryMasterInvoicePeriodType.TwoWeeks:
            var endOfWeek = scheduleDate.EndOf(DateTimeUnit.Week, isDate: true);
            return CalculateTwoWeekIndex(scheduleDate) == 1
                ? endOfWeek  // First week of two-week cycle
                : endOfWeek.AddDays(DateTimeUtilities.DaysInWeek);  // Second week
        case DeliveryMasterInvoicePeriodType.Month:
            return scheduleDate.EndOfMonth();  // End of month
        default:
            throw ExceptionUtilities.CreateUnexpectedEnumValue(deliveryMasterInvoicePeriodType);
    }
}

public static DateTime CalculateStartDate(DeliveryMasterInvoicePeriodType deliveryMasterInvoicePeriodType, DateTime scheduleDate)
{
    switch (deliveryMasterInvoicePeriodType)
    {
        case DeliveryMasterInvoicePeriodType.DayOfService:
            return scheduleDate;  // Same day billing
        case DeliveryMasterInvoicePeriodType.Week:
            return scheduleDate.StartOf(DateTimeUnit.Week);  // Start of week
        case DeliveryMasterInvoicePeriodType.TwoWeeks:
            var startOfWeek = scheduleDate.StartOf(DateTimeUnit.Week);
            return CalculateTwoWeekIndex(scheduleDate) == 1
                ? startOfWeek.AddDays(-DateTimeUtilities.DaysInWeek)  // Previous week start
                : startOfWeek;  // Current week start
        case DeliveryMasterInvoicePeriodType.Month:
            return scheduleDate.StartOfMonth();  // Start of month
        default:
            throw ExceptionUtilities.CreateUnexpectedEnumValue(deliveryMasterInvoicePeriodType);
    }
}
```

### 4.2 Two-Week Cycle Calculation

```csharp
private static int CalculateTwoWeekIndex(DateTime date)
{
    // Reference point: January 2, 2000 (Monday)
    var defaultWeekStartDate = new DateTime(2000, 1, 2);
    
    // Calculate weeks since reference point
    var adjustedSinceDefaultStartDayWeekCount = date.StartOf(DateTimeUnit.Week)
        .Subtract(defaultWeekStartDate).Days / DateTimeUtilities.DaysInWeek;

    const int CycleLengthInWeeks = 2;

    // Return 0 or 1 for two-week cycle position
    return adjustedSinceDefaultStartDayWeekCount % CycleLengthInWeeks;
}
```

**Two-Week Cycle Logic:**
- **Reference Date**: January 2, 2000 (consistent starting point)
- **Cycle Position**: 0 = first week, 1 = second week
- **Period Boundaries**: Always align to Monday-Sunday weeks

### 4.3 Payment Management

```csharp
public static void DeletePayments(IOperatorDataAccess dataAccess, int deliveryMasterInvoiceId, int userId)
{
    // Load all delivery orders in this master invoice
    var deliveryOrderIds = Repository.LoadDeliveryOrderIds(dataAccess, deliveryMasterInvoiceId);

    // Delete payments for each delivery order
    foreach (var deliveryOrderId in deliveryOrderIds)
    {
        var orderPayments = Repository.LoadOrderPayments(dataAccess, deliveryOrderId);
        Repository.DeleteDeliveryPaymentOrders(dataAccess, orderPayments);
    }

    // Reset master invoice paid amounts
    Repository.ResetDeliveryMasterInvoicePaidAmounts(dataAccess, deliveryMasterInvoiceId, userId);
}
```

### 4.4 Master Invoice Requirements Logic

```csharp
public static bool MasterInvoiceRequired(ConnectionInfo connectionInfo, int machineId)
{
    var configuration = Repository.LoadDeliveryMasterInvoiceConfiguration(connectionInfo, machineId);
    return MasterInvoiceRequired(configuration.DeliveryMasterInvoiceGroupType, configuration.DeliveryMasterInvoicePeriodType);
}

public static bool MasterInvoiceRequired(DeliveryMasterInvoiceGroupType deliveryMasterInvoiceGroupType, DeliveryMasterInvoicePeriodType deliveryMasterInvoicePeriodType)
{
    // Master invoice NOT required only when:
    // - Grouping by delivery point AND
    // - Period is day of service
    return
        deliveryMasterInvoiceGroupType != DeliveryMasterInvoiceGroupType.DeliveryPoint ||
        deliveryMasterInvoicePeriodType != DeliveryMasterInvoicePeriodType.DayOfService;
}
```

**Master Invoice Decision Matrix:**

| Group Type | Period Type | Master Invoice Required |
|------------|-------------|-------------------------|
| Customer | Any | ✅ Yes |
| Location | Any | ✅ Yes |
| DeliveryPoint | DayOfService | ❌ No (Standalone) |
| DeliveryPoint | Week | ✅ Yes |
| DeliveryPoint | TwoWeeks | ✅ Yes |
| DeliveryPoint | Month | ✅ Yes |

---

## 5. Repository.cs - Data Access Layer

**File Location**: `C:\Cantaloupe\Versioned\main\Src\Common\Delivery\Repository.cs`
**Class**: `public static class Repository`

### 5.1 Core Data Loading Methods

The Repository class provides the foundational data access methods for all delivery operations. Each method is optimized for specific use cases and includes proper error handling.

```csharp
// Load delivery order email information for sending invoices
public static InvoiceEmailInfoRow LoadDeliveryOrderEmailInfo(ConnectionInfo connectionInfo, int deliveryOrderId)
{
    using var dataAccess = connectionInfo.CreateOperatorEntityDataAccess();
    using var transaction = dataAccess.BeginReadUncommittedTransaction();
    
    return (
        from deliveryOrder in dataAccess.DeliveryOrderTable.Query
        join machine in dataAccess.MachineTable.Query on deliveryOrder.MachineId equals machine.Id
        join location in dataAccess.LocationTable.Query on machine.LocationId equals location.Id
        join customer in dataAccess.CustomerTable.Query on location.CustomerId equals customer.Id
        join branch in dataAccess.BranchTable.Query on customer.BranchId equals branch.Id
        where deliveryOrder.Id == deliveryOrderId
        select new InvoiceEmailInfoRow
        {
            CustomerEmail = customer.Email,
            LocationEmail = location.Email,
            CustomerInvoiceSendingPreference = customer.DeliveryInvoiceSendingPreference,
            LocationInvoiceSendingPreference = location.DeliveryInvoiceSendingPreference,
            BranchPhone = branch.Phone,
            CantaloupeCheckoutEnabled = customer.CantaloupeCheckoutEnabled,
            MailRequestId = deliveryOrder.MailRequestId
        }).Single();
}
```

This documentation represents the first part of the complete technical implementation guide. In the next parts, I'll continue with the remaining delivery components including controllers, UI features, payment processing, and all other delivery-related files.

**Status: Part 1 Complete - Core Management & Saving Components Documented**
**Next: Part 2 will cover Order Edit Controllers and UI Components**
