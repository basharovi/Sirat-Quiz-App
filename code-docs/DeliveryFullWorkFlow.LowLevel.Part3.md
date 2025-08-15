# Delivery Feature - Complete Technical Documentation (Part 3 of 12)
## Order Template & Recurring Order Controllers

This document provides maximum-level detail for order template management and recurring order automation systems. Part 3 covers template creation, recurring order scheduling, validation logic, and UI integration for automated delivery workflows.

### Files Covered in Part 3
- `C:\Cantaloupe\Versioned\main\Src\Aeon\Seed.Aeon.Website\DeliveryFeatures\DeliveryOrderEditFeature\DeliveryOrderEditController.OrderTemplate.cs`
- `C:\Cantaloupe\Versioned\main\Src\Aeon\Seed.Aeon.Website\DeliveryFeatures\DeliveryOrderEditFeature\DeliveryOrderEditController.RecurringOrder.cs`

---

## 1. DeliveryOrderEditController.OrderTemplate.cs - Template Management System

**File Location**: `C:\Cantaloupe\Versioned\main\Src\Aeon\Seed.Aeon.Website\DeliveryFeatures\DeliveryOrderEditFeature\DeliveryOrderEditController.OrderTemplate.cs`

### 1.1 Template Authorization & Route Handling

```csharp
[Authorize(Roles = PermissionNames.DeliveryOrderTemplateEdit)]
public ViewResult OrderTemplateEdit(OrderTemplateRoutingModel routingModel)
{
    // Validate that either template ID or target machine is provided
    AssertModelStateIsValid(routingModel.DeliveryOrderTemplateId.HasValue || routingModel.TargetMachineId.HasValue);

    // Route to appropriate initialization method based on parameters
    var initialDataUrl = routingModel.DeliveryOrderTemplateId.HasValue
        ? Url.GetUrl("EditOrderTemplateInitialData", new EditOrderTemplateInitialDataRoutingModel 
            { DeliveryOrderTemplateId = routingModel.DeliveryOrderTemplateId.Value })
        : Url.GetUrl("AddOrderTemplateInitialData", new AddOrderTemplateInitialDataRoutingModel 
            { TargetMachineId = routingModel.TargetMachineId.Value });

    return View("OrderTemplateEdit", model: initialDataUrl);
}
```

**Authorization Requirements:**
- **DeliveryOrderTemplateEdit**: Required for all template operations
- **Route Validation**: Ensures either edit (template ID) or create (machine ID) context
- **URL Generation**: Dynamic API endpoint selection based on operation type

### 1.2 Order Template Loading API

```csharp
[HttpPost]
public JsonResult OrderTemplate(OrderTemplateRequestModel requestModel)
{
    // Load existing template for the delivery point
    var deliveryOrderTemplate = Repository.LoadDeliveryOrderTemplateByMachineId(requestModel.MachineId);

    // Generate order packs based on template (if exists)
    var orderPacks = deliveryOrderTemplate != null
        ? deliveryOrderTemplatePackManager.CreateOrderPacksForOrderTemplate(
            deliveryOrderTemplate.Id, requestModel.MachineId)
        : new List<OrderPackModel>();
    
    // Extract template note
    var note = deliveryOrderTemplate?.Note;
    
    // Load customer recent invoices for reference
    var recentInvoices = LoadCustomerRecentInvoices(requestModel.CustomerId, orderId: null);
    
    // Load associated machines for multi-point templates
    var associatedMachines = deliveryOrderTemplate != null
        ? Repository.LoadDeliveryOrderTemplateAssociatedMachines(deliveryOrderTemplate.Id)
        : new List<int>();

    // Build comprehensive response
    var responseModel = new OrderTemplateResponseModel { Note = note };
    responseModel.OrderPacks.AddRange(orderPacks);
    responseModel.RecentInvoices.AddRange(recentInvoices);
    responseModel.AssociatedMachineIds.AddRange(associatedMachines);

    return Json(responseModel);
}
```

**OrderTemplateResponseModel Structure:**
- **Note**: Template description/instructions
- **OrderPacks**: Pre-configured item quantities with current pricing
- **RecentInvoices**: Customer invoice history for reference
- **AssociatedMachineIds**: Multi-location template assignments

### 1.3 Template Initial Data Creation

```csharp
[HttpPost]
public JsonResult EditOrderTemplateInitialData(EditOrderTemplateInitialDataRoutingModel routingModel)
{
    return OrderTemplateInitialData(routingModel, 
        arg => CreateOrderTemplateInitialData(arg.DeliveryOrderTemplateId, arg.IsReadOnly));
}

private InitialDataModel CreateOrderTemplateInitialData(int orderTemplateId, bool isReadOnly)
{
    // Load template with existence validation
    var orderTemplate = LoadOrderTemplateWithCheck(orderTemplateId);
    
    // Generate order packs with current pricing
    var orderPacks = deliveryOrderTemplatePackManager.CreateOrderPacksForOrderTemplate(
        orderTemplateId, orderTemplate.MachineId);
    
    // Load associated machine assignments
    var associatedMachineIds = Repository.LoadDeliveryOrderTemplateAssociatedMachines(orderTemplateId);

    return new InitialDataModel(initialLocalizedResources)
    {
        MachineId = orderTemplate.MachineId,
        OrderTemplateInitialData = new OrderTemplateInitialDataModel
        {
            OrderTemplateId = orderTemplateId,
            DownloadUrl = Url.DeliveryOrderTemplatePackImportExport(
                importStrategyType: null, 
                nameof(DeliveryOrderTemplatePackImportExportController.ExcelExportTemplate), 
                orderTemplateId),
        },
        OrderPacks = orderPacks,
        TotalAmount = orderPacks.Sum(arg => arg.Price * arg.Quantity),
        Description = orderTemplate.Note,
        PageTitle = isReadOnly ? localizationResources.OrderTemplate : localizationResources.EditOrderTemplate,
        IsReadOnly = isReadOnly,
        EditUrl = User.IsInRole(PermissionNames.DeliveryOrderTemplateEdit) 
            ? Url.DeliveryOrderTemplateEdit(orderTemplateId) : null,
        DeleteUrl = User.IsInRole(PermissionNames.DeliveryOrderTemplateEdit) 
            ? Url.GetUrl(nameof(DeleteOrderTemplate)) : null,
        DeleteConfirmationMessage = localizationResources.ConfirmDeleteTemplate,
        AssociatedMachineIds = associatedMachineIds,
    };
}
```

**Template Features:**
- **Excel Export**: Download template as Excel file for offline editing
- **Multi-Machine Support**: Templates can apply to multiple delivery points
- **Price Calculation**: Real-time total calculation with current pricing
- **Permission-Based Actions**: Edit/delete links only shown if user has permissions

### 1.4 Template Validation & Error Handling

```csharp
private DeliveryOrderTemplateRow LoadOrderTemplateWithCheck(int orderTemplateId)
{
    var orderTemplate = Repository.LoadDeliveryOrderTemplate(orderTemplateId);

    if (orderTemplate == null)
        throw OrderTemplateNotFoundException();

    return orderTemplate;
}

private UserFriendlyException OrderTemplateNotFoundException()
{
    return new UserFriendlyException(localizationResources.OrderTemplateNotFound);
}
```

**Error Handling Strategy:**
- **Existence Validation**: Ensures template exists before operations
- **User-Friendly Messages**: Localized error messages for missing templates
- **Early Validation**: Fails fast to prevent invalid operations

### 1.5 Template Building & UI Integration

```csharp
private void BuildOrderTemplateInitialData(InitialDataModel model)
{
    // Set API endpoints
    model.SaveUrl = Url.GetUrl(nameof(SaveOrderTemplate));
    model.ExcelImportUrl = User.IsInRole(PermissionNames.AeonImportExportDeliveryOrderTemplates)
        ? Url.DeliveryOrderTemplateImportExportWizard(DeliveryOrderTemplateImportExportWizardFeature.ImportStrategyType.AddOrMerge)
        : null;
    
    // Load related data
    model.Customers.AddRange(LoadCustomerEnumerable(model.MachineId));
    model.Locations.AddRange(Repository.LoadLocations(model.MachineId).OrderBy(arg => arg.Name));

    // Set navigation URLs
    if (!model.IsReadOnly)
        model.CancelUrl = CreateOrderTemplateDetailUrl(model.MachineId.Value);

    // Build machine data without schedule settings (templates are time-agnostic)
    var machineSummaries = Repository.LoadMachineSummaries(model.MachineId);
    BuildInitialModelMachines(model, machineSummaries, 
        useMachineScheduleStaticSettings: false, deliveryDate: null);
    
    BuildInitialData(model);
}
```

**UI Integration Features:**
- **Excel Import/Export**: Bulk template management capabilities
- **Customer/Location Lists**: Context for template application
- **Navigation Logic**: Cancel returns to delivery point detail
- **Schedule Agnostic**: Templates don't depend on specific delivery dates

### 1.6 Template Saving with Transaction Management

```csharp
[HttpPost]
[Authorize(Roles = PermissionNames.DeliveryOrderTemplateEdit)]
public JsonResult SaveOrderTemplate(SaveOrderTemplateRequestModel requestModel)
{
    var responseModel = new SaveOrderTemplateResponse();

    // Create validation infrastructure
    var taxCommissionLockDateValidator = taxCommissionLockDateValidatorFactory
        .CreateForDeliveryOrder(User.GetIdentity().Operator.ConnectionInfo);
    
    var orderValidationManager = new DeliveryOrderTemplateValidationManager(
        requestModel,
        existingDeliveryOrder: null,
        taxCommissionLockDateValidator,
        canUseInvoiceOnlyItem: User.IsInRole(Delivery.Validation.Constants.CanUseInvoiceOnlyItemPermissionName),
        ModelState,
        databaseDrivenDataTranslator,
        localizationResources);
    
    // Validate template data
    var validateSaveOrderPacksResult = orderValidationManager.ValidateOrder();
    responseModel.NotFoundPackIds = validateSaveOrderPacksResult.NotFoundPackIds;

    if (!ModelState.IsValid)
        return ValidationJsonResult(responseModel);

    // Load existing template for update operations
    var deliveryOrderTemplate = Repository.LoadDeliveryOrderTemplateByMachineId(requestModel.MachineId);
    
    // Execute save operation with transaction safety
    using (var dataAccess = operatorDataAccessFactory.Create())
    using (var transaction = dataAccess.BeginSerializableTransaction())
    {
        var existingPacks = deliveryOrderTemplate != null
            ? Repository.LoadDeliveryPointOrderTemplatePacks(dataAccess, deliveryOrderTemplate.Id)
            : Array.Empty<DeliveryCommon.DeliveryOrderTemplatePackRow>();

        Repository.SaveDeliveryOrderTemplate(
            dataAccess,
            deliveryOrderTemplate?.Id,
            requestModel.MachineId,
            requestModel.Note,
            existingPacks,
            savingPacks: requestModel.Packs,
            requestModel.AssociatedMachineIds);

        transaction.Commit();
    }

    // Handle response based on redirect preference
    if (requestModel.RedirectOnSuccess)
    {
        this.PutTempDataRedirectModel(localizationResources.OrderTemplateSaved);
        Response.AddRedirectToUrlHeader(CreateOrderTemplateDetailUrl(requestModel.MachineId));
    }
    else
        Response.AddLastMadeActionHeader(localizationResources.SavedAsTemplate);

    return ValidationJsonResult(responseModel);
}
```

**Template Saving Features:**
- **Complete Validation**: Template validation using existing order validation logic
- **Transaction Safety**: Serializable transaction prevents concurrent modification issues
- **Pack Diffing**: Only updates changed packs for efficiency
- **Multi-Machine Updates**: Handles associated machine assignments
- **Flexible Response**: Supports both redirect and inline feedback patterns

### 1.7 Template Deletion

```csharp
[Authorize(Roles = PermissionNames.DeliveryOrderTemplateEdit)]
public JsonResult DeleteOrderTemplate(DeleteOrderTemplateRequestModel requestModel)
{
    // Delete template and all associated packs
    DeliveryCommon.Repository.DeleteDeliveryOrderTemplate(requestModel.MachineId);

    // Set success message and redirect
    this.PutTempDataRedirectModel(localizationResources.OrderTemplateDeleted);
    Response.AddRedirectToUrlHeader(CreateOrderTemplateDetailUrl(requestModel.MachineId));

    return JsonEmptyResult();
}

private string CreateOrderTemplateDetailUrl(int machineId)
{
    return Url.DeliveryPointDetail(machineId, TabType.OrderTemplate);
}
```

**Deletion Features:**
- **Cascade Delete**: Removes template and all associated pack configurations
- **User Feedback**: Confirms deletion with localized message
- **Navigation**: Returns user to delivery point template tab

---

## 2. DeliveryOrderEditController.RecurringOrder.cs - Automated Order System

**File Location**: `C:\Cantaloupe\Versioned\main\Src\Aeon\Seed.Aeon.Website\DeliveryFeatures\DeliveryOrderEditFeature\DeliveryOrderEditController.RecurringOrder.cs`

### 2.1 Recurring Order Authorization & Routing

```csharp
[Authorize(Roles = PermissionNames.DeliveryRecurringOrderEdit)]
public ViewResult RecurringOrderEdit(RecurringOrderEditRoutingModel editRoutingModel)
{
    // Validate routing parameters
    AssertModelStateIsValid(editRoutingModel.DeliveryRecurringOrderId.HasValue || 
                           editRoutingModel.TargetMachineId.HasValue);

    // Route to appropriate initialization endpoint
    var initialDataUrl = editRoutingModel.DeliveryRecurringOrderId.HasValue
        ? Url.GetUrl("EditRecurringOrderInitialData", new EditRecurringOrderInitialDataRoutingModel 
            { 
                DeliveryRecurringOrderId = editRoutingModel.DeliveryRecurringOrderId.Value, 
                IsReadOnly = false 
            })
        : Url.GetUrl("AddRecurringOrderInitialData", new AddRecurringOrderInitialDataRoutingModel 
            { TargetMachineId = editRoutingModel.TargetMachineId.Value });
            
    return View("RecurringOrderEdit", model: initialDataUrl);
}

public ViewResult RecurringOrderDetail(RecurringOrderDetailRoutingModel detailRoutingModel)
{
    var initialDataUrl = Url.GetUrl("EditRecurringOrderInitialData", 
        new EditRecurringOrderInitialDataRoutingModel 
        { 
            DeliveryRecurringOrderId = detailRoutingModel.DeliveryRecurringOrderId, 
            IsReadOnly = true 
        });

    return View("RecurringOrderEdit", model: initialDataUrl);
}
```

**Recurring Order Permissions:**
- **DeliveryRecurringOrderEdit**: Required for creating/editing recurring orders
- **Read-Only Access**: Detail view doesn't require edit permissions
- **Context Routing**: Different endpoints for edit vs. view operations

### 2.2 Complete Recurring Order Data Loading

```csharp
private InitialDataModel CreateRecurringOrderInitialData(int recurringOrderId, bool isReadOnly)
{
    // Validate recurring order exists
    DeliveryFeatures.DeliveryCommon.DeliveryManager.CheckRecurringOrderExists(recurringOrderId);

    // Load core recurring order data
    var recurringOrder = Repository.LoadRecurringOrder(recurringOrderId);
    
    // Load service ticket settings if configured
    var serviceTicketSetting = recurringOrder.DeliveryRecurringOrderServiceTicketSettingId.HasValue
        ? Repository.LoadRecurringOrderServiceTicketSetting(
            recurringOrder.DeliveryRecurringOrderServiceTicketSettingId.Value)
        : null;
    
    // Create order packs with current pricing
    var orderPacks = CreateOrderPacksForRecurringOrder(recurringOrderId, recurringOrder.MachineId);
    
    // Build base model structure
    var model = new InitialDataModel(initialLocalizedResources)
    {
        MachineId = recurringOrder.MachineId,
        OrderPacks = orderPacks,
        TotalAmount = orderPacks.Sum(arg => arg.Price * arg.Quantity),
        Description = recurringOrder.Note,
        PageTitle = FormatUtilities.Format(
            "{0}: {1}",
            isReadOnly ? localizationResources.RecurringOrder : localizationResources.EditRecurringOrder,
            Seed.Common.Utilities.FormatDeliveryRecurringOrderId(recurringOrderId)),
        IsReadOnly = isReadOnly,
        EditUrl = User.IsInRole(PermissionNames.DeliveryRecurringOrderEdit) 
            ? Url.DeliveryRecurringOrderEdit(recurringOrderId) : null,
        DeleteUrl = User.IsInRole(PermissionNames.DeliveryRecurringOrderEdit) 
            ? Url.DeleteDeliveryRecurringOrder(recurringOrderId) : null,
        CancelUrl = !isReadOnly ? Url.DeliveryRecurringOrderDetail(recurringOrderId) : null,
        DeleteConfirmationMessage = DeliveryFeatures.DeliveryCommon.DeliveryManager.RecurringOrderDeleteConfirmationMessage,
        RecurringOrderListUrl = CreateRecurringOrderListUrl(recurringOrder.MachineId),
        RecurringOrderDeletedMessage = localizationResources.RecurringOrderDeleted,
    };
```

### 2.3 Recurring Order Configuration Data

```csharp
    // Build comprehensive recurring order configuration
    var recurringOrderInitialData = new RecurringOrderInitialDataModel(recurringOrderInitialLocalizedResources)
    {
        RecurringOrderId = recurringOrderId,
        RecurringOrderInterval = recurringOrder.RecurringOrderInterval,
        RecurringOrderIntervalUnit = recurringOrder.RecurringOrderIntervalUnit.MapTo<DeliveryRecurringOrderIntervalUnit>(),
        NextScheduleDate = recurringOrder.NextScheduleDate,
        EndDate = recurringOrder.EndDate,
        AutoDeliveryType = recurringOrder.AutoDeliveryType.MapTo<DeliveryRecurringOrderAutoDeliveryType>(),
        ServiceTicketSetting = serviceTicketSetting,
        MasterInvoiceSupportEnabled = recurringOrder.MasterInvoiceSupportEnabled,
        Active = recurringOrder.Active,
        IsPendingProcessing = recurringOrder.IsPendingProcessing,
        CreateInAdvanceDaysCount = recurringOrder.CreateInAdvanceDaysCount,
    };

    // Load invoice prefix for formatting
    var deliveryInvoicePrefixLazy = new Lazy<string>(() => 
        Repository.LoadMachineDeliveryInvoicePrefix(recurringOrder.MachineId));
    
    // Load previous invoice information
    var previousInvoice = Repository.LoadRecurringOrderPreviousInvoice(recurringOrderId);
    if (previousInvoice != null)
    {
        recurringOrderInitialData.PreviousInvoiceDetailUrl = Url.DeliveryOrderDetail(previousInvoice.Id);
        recurringOrderInitialData.PreviousInvoiceText = Seed.Common.Utilities.FormatDeliveryOrderId(
            previousInvoice.Id, isInvoice: true, deliveryInvoicePrefixLazy.Value);
        recurringOrderInitialData.PreviousInvoiceScheduleDate = previousInvoice.ScheduleDate;
    }
    
    // Load latest order information
    var latestOrder = Repository.LoadRecurringOrderLatestOrder(recurringOrderId);
    if (latestOrder != null)
    {
        recurringOrderInitialData.LatestOrderDetailUrl = Url.DeliveryOrderDetail(latestOrder.Id);
        recurringOrderInitialData.LatestOrderText = Seed.Common.Utilities.FormatDeliveryOrderId(
            latestOrder.Id, isInvoice: false, deliveryInvoicePrefixLazy.Value);
        recurringOrderInitialData.LatestOrderScheduleDate = latestOrder.ScheduleDate;
    }

    BuildRecurringOrderInitialData(recurringOrderInitialData, recurringOrder.MachineId);
    model.RecurringOrderInitialData = recurringOrderInitialData;

    return model;
}
```

**Recurring Order Configuration:**
- **Interval Settings**: How often orders are generated (daily, weekly, monthly)
- **Auto Delivery Types**: Manual approval vs. automatic delivery
- **Date Management**: Next schedule date and optional end date
- **Service Integration**: Automatic service ticket creation
- **Master Invoice Support**: Consolidation into master invoices
- **Processing State**: Tracks if order generation is pending

### 2.4 Order Pack Creation for Recurring Orders

```csharp
private List<OrderPackModel> CreateOrderPacksForRecurringOrder(int recurringOrderId, int machineId)
{
    // Load cost information for profit calculations
    var branchId = RepositoryHelper.LoadMachineBranchId(machineId);
    var itemCosts = Repository.LoadDeliveryRecurringOrderItemCosts(branchId, recurringOrderId);

    using (var dataAccess = operatorDataAccessFactory.Create())
    {
        // Load pricing plan for the delivery point
        int? pricingPlanId;
        using (dataAccess.BeginReadUncommittedTransaction())
            pricingPlanId = Repository.LoadPricingPlanId(dataAccess, machineId);
            
        if (!pricingPlanId.HasValue)
            throw new UserFriendlyException(localizationResources.PricingPlanNotFound);

        // Load pricing plan context for recurring order
        var pricingPlan = PricingPlan.LoadForRecurringOrder(
            User.GetIdentity().Operator.ConnectionInfo, 
            pricingPlanId.Value, 
            recurringOrderId);
        
        // Load available packs and configured order packs
        var pricingPlanPacks = Repository.LoadItemPacksForRecurringOrder(dataAccess, machineId, recurringOrderId);
        var orderPacks = Repository.LoadRecurringOrderPacks(dataAccess, recurringOrderId, machineId);
        
        // Build comprehensive order pack models
        var builtOrderPacks = deliveryOrderTemplatePackManager.CreateOrderPacks(
            machineId,
            itemHistoryEndDate: null,
            needLoadItemHistory: false,
            orderPacks,
            itemCosts,
            pricingPlan,
            pricingPlanPacks);

        // Set original prices and apply current pricing
        foreach (var builtOrderPack in builtOrderPacks)
        {
            var currentBuiltOrderPack = builtOrderPack.Item.OrderedPacks
                .First(arg => arg.Id == builtOrderPack.PackId);
            builtOrderPack.OriginalPrice = currentBuiltOrderPack.Price;
            
            if (!builtOrderPack.Price.HasValue)
                builtOrderPack.Price = currentBuiltOrderPack.Price;
        }
        
        return builtOrderPacks;
    }
}
```

**Order Pack Features for Recurring Orders:**
- **Pricing Context**: Uses recurring order-specific pricing plan
- **Cost Integration**: Includes item costs for margin analysis
- **Original Price Tracking**: Maintains original configured prices
- **Current Price Application**: Applies current pricing when original not set
- **Transaction Safety**: Uses read-uncommitted for performance on read operations

### 2.5 Recurring Order UI Configuration

```csharp
private void BuildRecurringOrderInitialData(InitialDataModel model)
{
    AssertUtilities.NotNull(model.RecurringOrderInitialData, nameof(model.RecurringOrderInitialData));
    AssertUtilities.NotNull(model.MachineId, nameof(model.MachineId));

    // Set API endpoints
    model.SaveUrl = Url.GetUrl(nameof(SaveRecurringOrder));
    model.Customers.AddRange(LoadCustomerEnumerable(model.MachineId.Value));
    model.Locations.AddRange(Repository.LoadLocations(model.MachineId.Value).OrderBy(arg => arg.Name));
    
    // Configure recurring order specific URLs
    model.RecurringOrderInitialData.ChangeDeliveryRecurringOrderStateUrl = 
        User.IsInRole(PermissionNames.DeliveryRecurringOrderEdit) 
            ? Url.ChangeDeliveryRecurringOrderState() : null;
    
    // Set up interval unit options
    model.RecurringOrderInitialData.RecurringOrderIntervalUnits = 
        EnumDescriptionCreator.Create<DeliveryRecurringOrderIntervalUnit>();

    // Configure create-in-advance options with localization
    var daysPluralFormGroup = new PluralFormGroup(
        oneTemplate: localizationResources.OneDay, 
        manyTemplate: localizationResources.ManyDays);
    model.RecurringOrderInitialData.CreateInAdvanceDays = Enumerable
        .Range(1, 30)
        .SelectToList(arg => new IdNamePair 
        { 
            Id = arg, 
            Name = daysPluralFormGroup.LocalizeAndFormat(arg) 
        });
    
    // Load machine and time zone information
    var machineSummaries = Repository.LoadMachineSummaries(model.MachineId.Value);
    var machineSystemTimeZoneId = Seed.Common.CommonManager.LoadMachineSystemTimeZoneId(model.MachineId.Value);
    model.RecurringOrderInitialData.CurrentBranchDate = timeManager.CurrentUtcDateTime
        .ConvertFromUtc(machineSystemTimeZoneId).Date;
    
    // Load service ticket configuration
    model.RecurringOrderInitialData.ServiceTicketAssignedToUsers = serviceTicketRepository
        .LoadServiceAssignableToTicketUserIds()
        .SelectToList(arg => new IdNamePair
        {
            Id = arg,
            Name = userDetailManager.GetUserDetail(arg).Description,
        })
        .OrderByCaseInsensitive(arg => arg.Name);
    
    model.RecurringOrderInitialData.DefaultProblemCategoryId = 
        Repository.LoadRecurringOrderProblemCategoryId();
    model.RecurringOrderInitialData.ProblemCategories = 
        serviceTicketRepository.LoadProblemCategories();

    // Load associated machine configurations
    model.AssociatedMachineIds = model.RecurringOrderInitialData.RecurringOrderId.HasValue
        ? Repository.LoadRecurringOrderAssociatedMachineIds(
            model.RecurringOrderInitialData.RecurringOrderId.Value)
        : null;

    BuildInitialModelMachines(model, machineSummaries, false, null);
    BuildInitialData(model);
}
```

**UI Configuration Features:**
- **Interval Options**: Days, weeks, months with proper localization
- **Advanced Scheduling**: 1-30 days advance order creation
- **Service Integration**: Assignable users and problem categories
- **Time Zone Awareness**: Current date in delivery point's time zone
- **Multi-Machine Support**: Associated delivery points

### 2.6 Recurring Order Saving with Validation

```csharp
[HttpPost]
[Authorize(Roles = PermissionNames.DeliveryRecurringOrderEdit)]
public JsonResult SaveRecurringOrder(SaveRecurringOrderRequestModel requestModel)
{
    AssertModelStateIsValid();

    // Validate existing recurring order if updating
    if (requestModel.RecurringOrderId.HasValue)
        DeliveryFeatures.DeliveryCommon.DeliveryManager.CheckRecurringOrderExists(
            requestModel.RecurringOrderId.Value);

    // Set up validation infrastructure
    var userIdentity = User.GetIdentity();
    var taxCommissionLockDateValidator = taxCommissionLockDateValidatorFactory
        .CreateForDeliveryOrder(userIdentity.Operator.ConnectionInfo);
    
    var recurringOrderValidationManager = new DeliveryRecurringOrderValidationManager(
        requestModel,
        existingDeliveryOrder: null,
        taxCommissionLockDateValidator,
        canUseInvoiceOnlyItem: User.IsInRole(Delivery.Validation.Constants.CanUseInvoiceOnlyItemPermissionName),
        ModelState,
        databaseDrivenDataTranslator,
        localizationResources);
    
    // Validate recurring order configuration and packs
    var validateSaveOrderPacksResult = recurringOrderValidationManager.ValidateOrder();
    var responseModel = new SaveRecurringOrderResponse
    {
        NotFoundPackIds = validateSaveOrderPacksResult.NotFoundPackIds,
        ValidatedPacks = validateSaveOrderPacksResult.ValidatedPacks,
    };

    if (ModelState.IsValid)
    {
        // Save recurring order configuration
        var recurringOrderId = Repository.SaveRecurringOrder(requestModel);
        
        // Trigger processing for immediate order generation if needed
        DeliveryManager.SetRecurringOrderProcessing(
            userIdentity.Operator.ConnectionInfo, 
            userIdentity.Operator.CatalogId, 
            recurringOrderId);
        
        // Set success feedback and redirect
        this.PutTempDataRedirectModel(localizationResources.RecurringOrderSaved);
        Response.AddRedirectToUrlHeader(CreateRecurringOrderListUrl(requestModel.MachineId));
    }
    
    return ValidationJsonResult(responseModel);
}
```

**Recurring Order Saving Features:**
- **Complete Validation**: Reuses order validation logic for consistency
- **Processing Trigger**: Initiates order generation after save
- **User Feedback**: Success message with redirect to recurring order list
- **Error Handling**: Returns validation errors with specific pack issues

### 2.7 Default Configuration & Master Invoice Integration

```csharp
private InitialDataModel CreateRecurringOrderDefaultInitialData(int targetMachineId)
{
    var initialData = new InitialDataModel(initialLocalizedResources)
    {
        MachineId = targetMachineId,
        RecurringOrderInitialData = new RecurringOrderInitialDataModel(recurringOrderInitialLocalizedResources)
        {
            RecurringOrderInterval = 1,                                           // Monthly by default
            RecurringOrderIntervalUnit = DeliveryRecurringOrderIntervalUnit.Month,
            AutoDeliveryType = DeliveryRecurringOrderAutoDeliveryType.OnScheduleDate,
            Active = true,
            CreateInAdvanceDaysCount = 2,                                        // Create 2 days early
        },
        PageTitle = localizationResources.NewRecurringOrder,
        IsReadOnly = false,
        CancelUrl = CreateRecurringOrderListUrl(targetMachineId),
        AssociatedMachineIds = null,
    };

    // Load associated machines if editing existing
    if (initialData.RecurringOrderInitialData.RecurringOrderId.HasValue)
    {
        initialData.AssociatedMachineIds = Repository.LoadRecurringOrderAssociatedMachineIds(
            initialData.RecurringOrderInitialData.RecurringOrderId.Value);
    }

    BuildRecurringOrderInitialData(initialData.RecurringOrderInitialData, targetMachineId);
    return initialData;
}

private void BuildRecurringOrderInitialData(RecurringOrderInitialDataModel initialData, int machineId)
{
    // Determine if master invoice is required for this delivery point
    initialData.MasterInvoiceRequired = DeliveryMasterInvoiceManager.MasterInvoiceRequired(
        User.GetIdentity().Operator.ConnectionInfo, machineId);
}
```

**Default Configuration:**
- **Monthly Interval**: Most common recurring order pattern
- **Auto Delivery**: Orders automatically delivered on schedule date
- **Active by Default**: New recurring orders start enabled
- **2-Day Advance**: Orders created 2 days before delivery date
- **Master Invoice Integration**: Automatically determines if master invoices are required

This documentation represents Part 3 of the comprehensive technical guide covering order template and recurring order management with complete implementation details.

**Status: Part 3 Complete - Order Template & Recurring Order Controllers Documented**
**Next: Part 4 will cover Repository Classes and Data Access Methods**
