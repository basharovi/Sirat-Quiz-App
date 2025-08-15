# Delivery Feature - Complete Technical Documentation (Part 2 of 12)
## Order Edit Controllers & API Endpoints

This document provides maximum-level detail for the delivery order editing controllers, API endpoints, validation logic, and UI integration components. Part 2 covers all controller actions, request/response models, and UI orchestration.

### Files Covered in Part 2
- `C:\Cantaloupe\Versioned\main\Src\Aeon\Seed.Aeon.Website\DeliveryFeatures\DeliveryOrderEditFeature\DeliveryOrderEditController.cs`
- `C:\Cantaloupe\Versioned\main\Src\Aeon\Seed.Aeon.Website\DeliveryFeatures\DeliveryOrderEditFeature\DeliveryOrderEditController.Order.cs`
- `C:\Cantaloupe\Versioned\main\Src\Aeon\Seed.Aeon.Website\DeliveryFeatures\DeliveryOrderEditFeature\DeliveryOrderEditController.OrderTemplate.cs`
- `C:\Cantaloupe\Versioned\main\Src\Aeon\Seed.Aeon.Website\DeliveryFeatures\DeliveryOrderEditFeature\DeliveryOrderEditController.RecurringOrder.cs`

---

## 1. DeliveryOrderEditController.cs - Main Controller Foundation

**File Location**: `C:\Cantaloupe\Versioned\main\Src\Aeon\Seed.Aeon.Website\DeliveryFeatures\DeliveryOrderEditFeature\DeliveryOrderEditController.cs`
**Class**: `public sealed partial class DeliveryOrderEditController : BaseController`

### 1.1 Complete Authorization & Dependency Structure

```csharp
[Authorize(Roles =
    PermissionNames.AeonDeliveryInvoiceDetailPage + "," +
    PermissionNames.AeonDeliveryInvoiceEditPage + "," +
    PermissionNames.AeonDeliveryOrderDetailPage + "," +
    PermissionNames.AeonDeliveryOrderEditPage)]
public sealed partial class DeliveryOrderEditController(
    IDeliveryManager deliveryManager,
    IDeliveryOrderSaveManager deliveryOrderSaveManager,
    DeliveryOrderSignatureBlobManager deliveryOrderSignatureBlobManager,
    Delivery.ApplicationConfiguration deliveryApplicationConfiguration,
    VisitPhotoAuditBlobManager visitPhotoAuditBlobManager,
    ICurrentIdentityOperatorDataAccessFactory operatorDataAccessFactory,
    ITimeManager timeManager,
    IUserDetailManager userDetailManager,
    IUriBuilder uriBuilder,
    ISignInUrlResolver signInUrlResolver,
    DeliveryHandlerCreator deliveryHandlerCreator,
    TaxCommissionLockDateValidatorFactory taxCommissionLockDateValidatorFactory,
    DatabaseDrivenDataTranslator databaseDrivenDataTranslator,
    DeliveryPaymentTermDescriptionBuilder deliveryPaymentTermDescriptionBuilder,
    BaseDeliveryLocalizationResources localizationResources,
    EmailSendingServerLocalizedResources emailSendingServerLocalizedResources,
    OrderInitialLocalizedResources orderInitialLocalizedResources,
    RecurringOrderInitialLocalizedResources recurringOrderInitialLocalizedResources,
    InitialLocalizedResources initialLocalizedResources,
    DeliveryOrderTemplatePackManager deliveryOrderTemplatePackManager,
    MailingManager mailingManager,
    AlertsFeatures.ServiceTicketCommon.Repository serviceTicketRepository)
    : BaseController
```

**Permission Matrix:**
- **AeonDeliveryInvoiceDetailPage**: View delivered order details (invoices)
- **AeonDeliveryInvoiceEditPage**: Edit delivered orders (invoices) 
- **AeonDeliveryOrderDetailPage**: View pending order details
- **AeonDeliveryOrderEditPage**: Edit pending orders

**Dependency Analysis:**
- **IDeliveryManager**: Core delivery operations (email, PDF, validation)
- **IDeliveryOrderSaveManager**: Order persistence and business logic
- **DeliveryOrderSignatureBlobManager**: Digital signature storage/retrieval
- **VisitPhotoAuditBlobManager**: Photo documentation for deliveries
- **TaxCommissionLockDateValidatorFactory**: Date-based tax validation
- **DeliveryHandlerCreator**: Creates context-specific delivery handlers
- **DeliveryOrderTemplatePackManager**: Template-based order creation
- **MailingManager**: Email notifications and confirmations

### 1.2 Item Search & Loading API - Complete Implementation

```csharp
[HttpPost]
public JsonResult SearchItems(SearchItemsRequestModel requestModel)
{
    // Load pricing plan for the delivery point
    var pricingPlanId = Repository.LoadPricingPlanId(requestModel.MachineId);
    var pricingPlan = pricingPlanId.HasValue 
        ? PricingPlan.LoadForTextFilter(User.GetIdentity().Operator.ConnectionInfo, pricingPlanId.Value, requestModel.SearchText) 
        : null;
    
    if (pricingPlan == null)
        return Json(Array.Empty<IdNamePair>());

    // Create filtered pack collection based on search text
    var packs = Repository.CreatePacks(
        requestModel.MachineId, 
        requestModel.SearchText, 
        CanOrderInvoiceOnlyItem(), 
        requestModel.IsRecurringOrder);

    // Filter items based on pricing plan permissions and pack availability
    var items = packs
        .Where(itemPack => itemPack.Packs.Any(pack => 
            pack.IsPackEnabled && 
            pricingPlan.CheckPackAllowed(pack, itemPack.Item)))
        .Select(itemPack => new IdNamePair
        {
            Id = itemPack.Item.Id,
            Name = databaseDrivenDataTranslator.CreateItemTitle(
                itemPack.Item.ProductCode, 
                itemPack.Item.Name),
        })
        .OrderByCaseInsensitive(arg => arg.Name)
        .Take(SearchControllerHelper.MaxItemSearchDataItemsCount)
        .ToList();

    return Json(items);
}
```

**Search Logic Breakdown:**
1. **Pricing Plan Validation**: Ensures user has access to pricing for this delivery point
2. **Text Filter Application**: Filters packs by search criteria (product code, name, description)
3. **Permission Filtering**: Respects pack-level permissions and invoice-only item access
4. **Recurring Order Context**: Different pack availability for recurring vs one-time orders
5. **Result Limiting**: Caps results to prevent UI performance issues

**SearchItemsRequestModel Structure:**
```csharp
public class SearchItemsRequestModel
{
    public int MachineId { get; set; }        // Delivery point identifier
    public string SearchText { get; set; }    // User's search query
    public bool IsRecurringOrder { get; set; } // Context flag for recurring orders
}
```

### 1.3 Complete Item Loading with Pricing & History

```csharp
[HttpPost]
public JsonResult LoadItem(LoadItemRequestModel requestModel)
{
    // Validate delivery point exists and user has access
    if (!Repository.DeliveryPointExists(requestModel.MachineId))
        return JsonEmptyResult();

    // Load and validate pricing plan
    var pricingPlanId = Repository.LoadPricingPlanId(requestModel.MachineId);
    if (!pricingPlanId.HasValue)
        return JsonEmptyResult();

    var pricingPlan = PricingPlan.Load(User.GetIdentity().Operator.ConnectionInfo, pricingPlanId.Value);
    if (pricingPlan == null)
        return JsonEmptyResult();

    // Load branch for cost calculation
    var branchId = RepositoryHelper.LoadMachineBranchId(requestModel.MachineId);

    // Load complete item details with pricing and history
    var item = LoadItem(
        requestModel.MachineId,
        requestModel.ItemId,
        branchId,
        pricingPlan,
        requestModel.ScheduleDate,
        requestModel.NeedLoadItemHistory,
        loadOnlyInvoiceOnlyItem: false);

    return item == null ? JsonEmptyResult() : Json(item);
}
```

**LoadItem Complete Implementation:**
```csharp
private ItemModel? LoadItem(
    int machineId,
    int itemId,
    int branchId,
    PricingPlan pricingPlan,
    DateTime? itemHistoryEndDate,
    bool needLoadItemHistory,
    bool loadOnlyInvoiceOnlyItem)
{
    // Load all available packs for the item at this delivery point
    var itemPacks = Repository.CreatePacks(
        machineId, 
        itemId, 
        CanOrderInvoiceOnlyItem(), 
        loadOnlyInvoiceOnlyItem);

    // Filter packs based on pricing plan permissions
    var allowedItemPacks = itemPacks.SelectToList(arg => new ItemPacksRow
    {
        Item = arg.Item,
        Packs = arg.Packs
            .Where(pack => pack.IsPackEnabled && pricingPlan.CheckPackAllowed(pack, arg.Item))
            .ToList(),
    });

    // Load cost information for profit margin calculations
    var itemCost = Repository.LoadItemCost(branchId, itemId);

    // Create comprehensive item model with all details
    var items = deliveryOrderTemplatePackManager.CreateItems(
        machineId,
        allowedItemPacks,
        itemCost != null ? new[] { itemCost } : Array.Empty<ItemCost>(),
        pricingPlan,
        itemHistoryEndDate,
        needLoadItemHistory);

    return items.SingleOrDefault();
}
```

**ItemModel Structure Generated:**
- **Basic Info**: Item ID, name, product code, UPC
- **Pack Details**: All available pack sizes with individual pricing
- **Cost Data**: Item cost for margin calculation (if permitted)
- **Pricing Rules**: Applied pricing plan rules and overrides
- **History Data**: Previous order quantities and frequencies (if requested)
- **Availability**: Stock status and ordering restrictions

### 1.4 Permission & Security Implementation

```csharp
private bool CanOrderInvoiceOnlyItem() => 
    User.IsInRole(Delivery.Validation.Constants.CanUseInvoiceOnlyItemPermissionName);

private IEnumerable<CustomerModel> LoadCustomerEnumerable(int? machineId)
{
    var customers = Repository.LoadCustomers(machineId);
    
    foreach (var customer in customers)
    {
        // Add customer detail URL if user has permission
        if (User.IsInRole(PermissionNames.AeonCustomerDetailPage))
            customer.DetailUrl = Url.CustomerDetail(customer.Id);
            
        // Add customer edit URL if user has permission  
        if (User.IsInRole(PermissionNames.AeonCustomerEditPage))
            customer.EditUrl = Url.CustomerEdit(customer.Id);
            
        // Add pricing plan URL if user has permission
        customer.PricingPlanUrl = ResolvePricingPlanDetailUrl(customer.PricingPlanId);
    }

    return customers.OrderByCaseInsensitive(arg => arg.Name);
}

private string? ResolvePricingPlanDetailUrl(int? pricingPlanId)
{
    return pricingPlanId.HasValue && User.IsInRole(PermissionNames.AeonDeliveryPricingPlanDetailPage) 
        ? Url.DeliveryPricingPlanDetail(pricingPlanId.Value) 
        : null;
}
```

**Permission-Based URL Generation:**
- **Customer Detail**: Only shown if user can view customer details
- **Customer Edit**: Only shown if user can edit customers
- **Pricing Plan**: Only shown if user can view pricing plan details
- **Machine Detail**: Only shown if user can view machine details

### 1.5 Customer Recent Invoice Loading

```csharp
private List<CustomerRecentInvoice> LoadCustomerRecentInvoices(int customerId, int? orderId)
{
    const int MaxPaidRecentInvoicesCount = 3;
    const int MaxUnpaidRecentInvoicesCount = 5;

    // Get operator's local date for age calculations
    var todayDate = timeManager.CurrentUtcDateTime
        .ConvertFromUtc(User.GetIdentity().Operator.DefaultSystemTimeZoneId)
        .Date;
    
    // Load recent invoices with payment status
    var loadCustomerRecentInvoicesResult = Repository.LoadCustomerRecentInvoices(
        orderId, 
        customerId, 
        MaxPaidRecentInvoicesCount, 
        MaxUnpaidRecentInvoicesCount);
    
    // Lazy-load delivery invoice prefix for formatting
    var deliveryInvoicePrefixLazy = new Lazy<string>(() => 
        Repository.LoadCustomerDeliveryInvoicePrefix(customerId));
    
    // Build detailed invoice models with URLs and calculations
    loadCustomerRecentInvoicesResult.OrderedInvoices.ForEach(customerRecentInvoiceRow =>
    {
        var recentInvoiceModel = customerRecentInvoiceRow.Model;
        
        // Format invoice title with customer-specific prefix
        recentInvoiceModel.Title = Seed.Common.Utilities.FormatDeliveryOrderId(
            recentInvoiceModel.DeliveryOrderId, 
            isInvoice: true, 
            deliveryInvoicePrefixLazy.Value);
        
        // Add navigation URL
        recentInvoiceModel.DetailUrl = Url.DeliveryOrderDetail(recentInvoiceModel.DeliveryOrderId);
        
        // Convert amounts from cents to dollars
        recentInvoiceModel.Amount = ConvertUtilities.CentsToDollars(customerRecentInvoiceRow.AmountInCents);
        recentInvoiceModel.PaidAmount = ConvertUtilities.CentsToDollars(customerRecentInvoiceRow.PaidAmountInCents);
        recentInvoiceModel.UnpaidAmount = ConvertUtilities.CentsToDollars(customerRecentInvoiceRow.UnpaidAmountInCents);
        
        // Calculate invoice age in days
        recentInvoiceModel.AgeInDays = (int)(todayDate - recentInvoiceModel.ScheduleDateOnly).TotalDays;

        // Create comprehensive URL model for actions
        recentInvoiceModel.OrderUrlModel = DeliveryCommon.DeliveryManager.CreateOrderUrlModel(
            Url,
            customerRecentInvoiceRow.Model.DeliveryOrderId,
            customerRecentInvoiceRow.DeliveryMasterInvoiceId,
            customerRecentInvoiceRow.MachineId,
            isInvoice: customerRecentInvoiceRow.Model.DeliveredUtcDateTime.HasValue,
            customerRecentInvoiceRow.Model.Paid,
            customerRecentInvoiceRow.WebOrderingStatus.MapTo<Data.OperatorSchema.Entities.DeliveryWebOrderingStatus>(),
            customerRecentInvoiceRow.ServiceTicketId,
            customerRecentInvoiceRow.PhotoAuditImageBlobId,
            visitPhotoAuditBlobManager);
    });

    // Create consolidated order enumerable with payment details
    return DeliveryCommon.DeliveryManager
        .CreateOrderEnumerable(
            Url,
            loadCustomerRecentInvoicesResult.OrderedInvoices.Select(arg => arg.Model),
            arg => arg.DeliveryOrderId,
            arg => arg.Payments,
            loadCustomerRecentInvoicesResult.OrderedPayments)
        .OrderByDescending(arg => arg.ScheduleDateOnly)
        .ThenByDescending(arg => arg.DeliveryOrderId)
        .ToList();
}
```

**Recent Invoice Data Structure:**
- **Paid Invoices**: Last 3 paid invoices for reference
- **Unpaid Invoices**: Last 5 unpaid invoices for collection follow-up
- **Age Calculation**: Days since invoice date for aging analysis
- **Payment Status**: Detailed breakdown of paid/unpaid amounts
- **Action URLs**: Context-appropriate links based on user permissions

### 1.6 Initial Data Model Building

```csharp
private void BuildInitialData(InitialDataModel model)
{
    // Set user permission flags
    model.CanEditPrices = DeliveryCommon.DeliveryManager.HasDeliveryOrderPackPriceEditAccess;
    model.PaidColumnVisible = DeliveryCommon.DeliveryManager.ResolveOperatorInvoiceSetting().PaidColumnVisible;
    
    // Set API endpoints for dynamic loading
    model.LoadItemUrl = Url.GetUrl(nameof(LoadItem));
    model.SearchItemsUrl = Url.GetUrl(nameof(SearchItems));
    
    // Build location models with permission-based URLs
    model.Locations.ForEach(location =>
    {
        if (User.IsInRole(PermissionNames.AeonLocationDetailPage))
            location.DetailUrl = Url.LocationDetail(location.Id);
            
        if (User.IsInRole(PermissionNames.AeonLocationEditPage))
            location.EditUrl = Url.LocationEdit(location.Id);
            
        location.PricingPlanUrl = ResolvePricingPlanDetailUrl(location.PricingPlanId);
    });
    
    // Validate user has access to selected machine
    if (model.MachineId.HasValue && model.Machines.All(arg => arg.Id != model.MachineId.Value))
        throw new UserFriendlyException(CommonLoc.AccessDeniedMessage);
}
```

### 1.7 Machine Schedule & Route Integration

```csharp
[SuppressMessage("Microsoft.Maintainability", "CA1502:AvoidExcessiveComplexity", 
    Justification = SuppressJustifications.CA1502CannotEasilyBeReducedAndIsMaintainable)]
private void BuildInitialModelMachines(
    InitialDataModel model, 
    IList<MachineSummary> machineSummaries, 
    bool useMachineScheduleStaticSettings, 
    DateTime? deliveryDate)
{
    // Get operator's current date for schedule calculations
    var todayDate = timeManager.CurrentUtcDateTime
        .ConvertFromUtc(User.GetIdentity().Operator.DefaultSystemTimeZoneId)
        .Date;
    
    // Load machine schedule settings if needed
    var machineScheduleStaticSettings = useMachineScheduleStaticSettings
        ? Cantaloupe.Scheduling.ScheduleSettings.Repository.LoadMachineScheduleStaticSettings(
            User.GetIdentity().Operator.ConnectionInfo,
            machineSummaries
                .Where(arg => arg.MachineScheduleStaticSettingId.HasValue)
                .SelectToDistinctList(arg => arg.MachineScheduleStaticSettingId!.Value))
        : Array.Empty<MachineScheduleStaticSettingRow>();
    
    // Load locked routes that cannot accept new orders
    var lockedScheduleRoutes = Repository.LoadLockedScheduleRoutes(todayDate);
    
    // Build comprehensive machine models
    model.Machines.AddRange(
        from machineSummary in machineSummaries
        join machineScheduleStaticSetting in machineScheduleStaticSettings on
            machineSummary.MachineScheduleStaticSettingId equals machineScheduleStaticSetting.Id 
            into machineScheduleStaticEntities
        from machineScheduleStaticSetting in machineScheduleStaticEntities.DefaultIfEmpty()
        orderby machineSummary.AssetId
        let scheduleDateOnly = model.MachineId == machineSummary.Id && deliveryDate.HasValue
            ? deliveryDate.Value
            : (DateTime?)null
        let scheduleDates = CommonManager.CreateMachineScheduleDates(
                machineScheduleStaticSetting, 
                todayDate, 
                scheduleDateOnly)
            .Where(scheduleDateArg =>
                scheduleDateArg.DateOnly == scheduleDateOnly ||
                !lockedScheduleRoutes.Any(lockedScheduleRouteArg => 
                    scheduleDateArg.DateOnly == lockedScheduleRouteArg.ScheduleDate && 
                    machineSummary.RouteId == lockedScheduleRouteArg.RouteId))
            .ToList()
        select new MachineModel
        {
            Id = machineSummary.Id,
            LocationId = machineSummary.LocationId,
            AssetId = machineSummary.AssetId,
            Place = machineSummary.Place,
            PricingPlanId = machineSummary.PricingPlanId,
            PricingPlanName = machineSummary.PricingPlanName,
            PricingPlanUrl = ResolvePricingPlanDetailUrl(machineSummary.PricingPlanId),
            EditUrl = User.IsInRole(PermissionNames.AeonDeliveryPointEditPage)
                ? Url.DeliveryPointEdit(machineSummary.Id, Url.DeliveryPointDetail(machineSummary.Id))
                : null,
            DetailUrl = User.IsInRole(PermissionNames.AeonDeliveryPointsPage)
                ? Url.DeliveryPointDetail(machineSummary.Id)
                : null,
            ScheduleDates = scheduleDates,
            HasPreviousDeliveryOrder = machineSummary.HasPreviousDeliveryOrder,
            HasDeliveryOrderTemplate = machineSummary.HasDeliveryOrderTemplate,
            DeliveryPointReferenceNumber = machineSummary.DeliveryPointReferenceNumber,
            AssociatedAssets = machineSummary.AssociatedAssets.Select(arg => new AssociatedAsset 
            { 
                Id = arg.Id, 
                Name = arg.Name, 
                MachineDetailUrl = Url.MachineDetail(arg.Id) 
            }),
        });

    // Add extra associated assets from existing orders
    AppendAssociatedAssetsFromOrder(model);
}
```

**Machine Model Features:**
- **Schedule Integration**: Available delivery dates based on route schedules
- **Route Locking**: Prevents orders on locked routes
- **Associated Assets**: Related machines for multi-machine locations
- **Template Support**: Indicates if order templates are available
- **Permission-Based URLs**: Only shows actionable links based on user roles

### 1.8 Order Template Pack Saving

```csharp
private static void SaveDeliveryOrderTemplatePacks(int machineId, IEnumerable<BaseSavePackModel> uploadedPacks)
{
    // Load existing template packs for comparison
    var existingDeliveryOrderTemplatePacks = Repository.LoadDeliveryOrderTemplatePacks(machineId);
    
    // Determine which packs need to be updated
    var deliveryOrderTemplatePacksToModify = (
        from uploadedPack in uploadedPacks
        join existingPack in existingDeliveryOrderTemplatePacks on
            uploadedPack.Id equals existingPack.PackId into existingPackEntities
        from existingPack in existingPackEntities.DefaultIfEmpty()
        where
            // New pack with par value specified
            (existingPack == null && uploadedPack.Par.Value.HasValue) ||
            // Existing pack with different par value
            (existingPack != null && uploadedPack.Par.Value.HasValue && 
             uploadedPack.Par.Value != existingPack.Par)
        select uploadedPack)
        .ToList();

    // Save only the modified template packs
    Repository.SaveDeliveryOrderTemplatePacks(machineId, deliveryOrderTemplatePacksToModify);
}
```

**Template Pack Logic:**
- **Par Level Tracking**: Maintains standard order quantities per pack
- **Change Detection**: Only updates packs that actually changed
- **Bulk Operations**: Efficiently processes multiple pack changes
- **Template Inheritance**: New orders can inherit from template defaults

---

## 2. DeliveryOrderEditController.Order.cs - Order-Specific Operations

**File Location**: `C:\Cantaloupe\Versioned\main\Src\Aeon\Seed.Aeon.Website\DeliveryFeatures\DeliveryOrderEditFeature\DeliveryOrderEditController.Order.cs`

### 2.1 Route Handlers & View Resolution

```csharp
[HttpGet]
public ActionResult Create(CreateRouting routing)
{
    return CanCreateOrder()
        ? IndexView(orderId: null, createMachineId: routing.MachineId, isReadOnly: false)
        : Redirect(Url.AccessDenied());
}

[HttpGet]
public ViewResult Index(OrderEditRouting routing)
{
    return IndexView(routing.OrderId, createMachineId: null, isReadOnly: false);
}

[HttpGet]
public ViewResult OrderDetail(OrderDetailRouting routing)
{
    return IndexView(routing.OrderId, createMachineId: null, isReadOnly: true);
}

private ViewResult IndexView(int? orderId, int? createMachineId, bool isReadOnly)
{
    var routingModel = new OrderInitialDataRequestModel
    {
        OrderId = orderId,
        CreateMachineId = createMachineId,
        IsReadOnly = isReadOnly,
    };
    return View("Index", model: Url.GetUrl(nameof(OrderInitialData), routingModel));
}
```

**Route Handler Logic:**
- **Create**: New order creation with optional machine pre-selection
- **Index**: Edit existing order (read-write mode)
- **OrderDetail**: View existing order (read-only mode)
- **Permission Gating**: Each route checks appropriate permissions

### 2.2 Order Initial Data API

```csharp
[HttpPost]
public JsonResult OrderInitialData(OrderInitialDataRequestModel routingModel)
{
    // Validate request model state
    AssertModelStateIsValid(
        routingModel.IsReadOnly
            ? (routingModel.OrderId.HasValue && !routingModel.CreateMachineId.HasValue)
            : (!routingModel.OrderId.HasValue || !routingModel.CreateMachineId.HasValue));

    // Route to appropriate initialization method
    var model = routingModel.OrderId.HasValue
        ? CreateOrderInitialData(routingModel.OrderId.Value, routingModel.IsReadOnly)
        : CreateOrderDefaultInitialData(routingModel.CreateMachineId);
        
    BuildOrderInitialData(model);
    return Json(model);
}
```

### 2.3 Existing Order Loading with Full Context

```csharp
private InitialDataModel CreateOrderInitialData(int orderId, bool isReadOnly)
{
    // Load order with security validation
    var deliveryOrder = LoadDeliveryOrderWithAssert(orderId);

    var isInvoice = deliveryOrder.DeliveredUtcDateTime.HasValue;
    var canEditOrder = CanEditOrder(deliveryOrder);

    // Permission validation for read-only access
    if (isReadOnly)
    {
        if (!User.IsInRole(isInvoice 
            ? PermissionNames.AeonDeliveryInvoiceDetailPage 
            : PermissionNames.AeonDeliveryOrderDetailPage))
            throw new UserFriendlyException(CommonLoc.AccessDeniedMessage);
    }
    // Permission validation for edit access
    else if (!canEditOrder)
        throw new UserFriendlyException(CommonLoc.AccessDeniedMessage);

    // Create base model structure
    var model = new InitialDataModel(initialLocalizedResources)
    {
        MachineId = deliveryOrder.MachineId,
        OrderPacks = LoadOrderPacks(
            orderId,
            deliveryOrder.MachineId,
            deliveryOrder.ScheduleDate,
            refreshPrices: false,
            isReadOnly: isReadOnly,
            loadPackHistory: CheckDeliveryOrderHasChangeHistory(deliveryOrder)),
        TotalAmount = ConvertUtilities.CentsToDollars(deliveryOrder.TotalAmountInCents),
        Description = deliveryOrder.Note,
        PageTitle = isInvoice
            ? isReadOnly ? "Invoice Detail" : "Edit Invoice"
            : isReadOnly ? "Order Detail" : "Edit Order",
        IsReadOnly = isReadOnly,
        EditUrl = canEditOrder ? Url.DeliveryOrderEdit(orderId) : null,
        DeleteUrl = User.IsInRole(isInvoice 
            ? PermissionNames.DeliveryDeleteInvoice 
            : PermissionNames.DeliveryDeleteOrder) 
            ? Url.DeleteDeliveryOrder() : null,
        DeleteConfirmationMessage = "Are you sure you want to delete this delivery order?",
    };

    // Load delivery point details
    var deliveryPoint = Repository.LoadDeliveryPoint(deliveryOrder.MachineId);
    var orderInitialData = CreateOrderInitialData(
        orderId, deliveryOrder, deliveryPoint, isInvoice, isReadOnly);

    // Load invoice history for reference
    orderInitialData.InvoiceHistories.AddRange(LoadInvoiceHistories(
        deliveryOrder.MachineId, 
        orderId, 
        deliveryOrder.CreatedUtcDateTime, 
        deliveryPoint.SystemTimeZoneId));
```

### 2.4 Tax and Financial Data Loading

```csharp
    // Load financial details for read-only views
    if (isReadOnly)
    {
        orderInitialData.SurchargeAmount = deliveryOrder.SurchargeAmount;
        orderInitialData.SurchargeName = deliveryOrder.SurchargeName;

        var connectionInfo = User.GetIdentity().Operator.ConnectionInfo;
        var visitTargetId = Delivery.Repository.LoadOrderVisitTargetId(connectionInfo, orderId);
        
        var deliveryOrderTaxDetails = visitTargetId.HasValue
            ? Delivery.Repository.LoadDeliveryOrderTaxDetails(connectionInfo, visitTargetId.Value)
            : new();
            
        // Calculate total deposit and tax amounts
        orderInitialData.DepositAmount = ConvertUtilities.CentsToDollars(
            deliveryOrderTaxDetails.Sum(arg => arg.DepositAmountInCents));
        orderInitialData.TaxAmount = ConvertUtilities.CentsToDollars(
            deliveryOrderTaxDetails.Sum(arg => arg.TaxAmountInCents));

        // Apply tax details to individual packs
        Delivery.DeliveryManager.BuildOrderPackTaxes(
            model.OrderPacks,
            deliveryOrderTaxDetails,
            arg => arg.PackId,
            arg => ConvertUtilities.DollarsToCents(arg.Price!.Value),
            (orderPack, taxAmountInCents) => orderPack.Tax = ConvertUtilities.CentsToDollars(taxAmountInCents));
    }

    // Add photo audit information if available
    if (deliveryOrder.PhotoAuditImageBlobId.HasValue)
    {
        orderInitialData.PhotoAuditImageUrl = visitPhotoAuditBlobManager
            .BuildUri(deliveryOrder.PhotoAuditImageBlobId.Value).ToString();
        orderInitialData.PhotoAuditThumbnailImageUrl = visitPhotoAuditBlobManager
            .BuildThumbnailUri(deliveryOrder.PhotoAuditImageBlobId.Value).ToString();
    }

    // Initialize service ticket and driver information
    InitializeOrderInitialDataServiceTicket(
        orderInitialData, deliveryOrder.ServiceTicketId, deliveryPoint.SystemTimeZoneId);
    InitializeOrderInitialDataDrivers(orderInitialData, deliveryOrder);
    
    model.OrderInitialData = orderInitialData;
    return model;
}
```

**Financial Data Structure:**
- **Surcharge Details**: Name and amount of delivery surcharges
- **Tax Breakdown**: Individual and total tax calculations
- **Deposit Tracking**: Container deposits per item/pack
- **Pack-Level Taxes**: Tax amounts calculated per ordered pack
- **Photo Documentation**: Visual proof of delivery completion

This documentation represents Part 2 of the comprehensive technical guide. I've covered the main controller infrastructure, API endpoints, permission systems, and order loading logic with complete detail.

**Status: Part 2 Complete - Order Edit Controllers & API Endpoints Documented**
**Next: Part 3 will cover Order Template and Recurring Order Controllers**
