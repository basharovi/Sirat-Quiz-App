# Delivery Feature - Complete Technical Documentation (Part 5 of 12)
## Template & Recurring Order Repository Methods

This document provides maximum-level detail for the repository methods supporting order templates and recurring order automation. Part 5 covers template management, recurring order data operations, service ticket integration, and complex pack management systems.

### Files Covered in Part 5
- `C:\Cantaloupe\Versioned\main\Src\Aeon\Seed.Aeon.Website\DeliveryFeatures\DeliveryOrderEditFeature\Repository.OrderTemplate.cs`
- `C:\Cantaloupe\Versioned\main\Src\Aeon\Seed.Aeon.Website\DeliveryFeatures\DeliveryOrderEditFeature\Repository.RecurringOrder.cs`

---

## 1. Repository.OrderTemplate.cs - Order Template Data Operations

**File Location**: `C:\Cantaloupe\Versioned\main\Src\Aeon\Seed.Aeon.Website\DeliveryFeatures\DeliveryOrderEditFeature\Repository.OrderTemplate.cs`

### 1.1 Basic Template Loading Methods

```csharp
public static DeliveryOrderTemplateRow? LoadDeliveryOrderTemplate(int orderTemplateId)
{
    using var dataAccess = OperatorEntityDataAccess;
    using var dataAccessTransaction = dataAccess.BeginReadUncommittedTransaction();
    
    return dataAccess.DeliveryOrderTemplateTable.Query
        .Where(arg => arg.Id == orderTemplateId)
        .Select(arg => new DeliveryOrderTemplateRow
        {
            Id = arg.Id,
            MachineId = arg.MachineId,
            Note = arg.Note,
        })
        .SingleOrDefault();
}

public static DeliveryOrderTemplateRow? LoadDeliveryOrderTemplateByMachineId(int machineId)
{
    using var dataAccess = OperatorEntityDataAccess;
    using var dataAccessTransaction = dataAccess.BeginReadUncommittedTransaction();
    
    return dataAccess.DeliveryOrderTemplateTable.Query
        .Where(arg => arg.MachineId == machineId)
        .Select(arg => new DeliveryOrderTemplateRow 
        { 
            Id = arg.Id, 
            MachineId = arg.MachineId, 
            Note = arg.Note 
        })
        .SingleOrDefault();
}
```

**Template Loading Features:**
- **Direct Lookup**: Load template by ID with null handling
- **Machine-Based Lookup**: Find template associated with delivery point
- **Transaction Safety**: Read-uncommitted isolation for performance
- **Complete Data**: Loads all template metadata needed for operations
- **Null Safety**: Returns null if template doesn't exist

### 1.2 Template Pack Loading with Sorting Options

```csharp
public static List<DeliveryOrderPackRow> LoadOrderTemplatePacks(
    int machineId, 
    DeliveryOrderTemplateSortingType? orderTemplateSortingType)
{
    using var dataAccess = OperatorEntityDataAccess;
    using var dataAccessTransaction = dataAccess.BeginReadUncommittedTransaction();

    var itemPackQuery = CreateItemPackQuery(dataAccess, machineId);

    var orderTemplatePacks = (
        from deliveryOrderTemplate in dataAccess.DeliveryOrderTemplateTable.Query
        join deliveryOrderTemplatePack in dataAccess.DeliveryOrderTemplatePackTable.Query on
            deliveryOrderTemplate.Id equals deliveryOrderTemplatePack.DeliveryOrderTemplateId
        join itemPack in itemPackQuery on
            deliveryOrderTemplatePack.PackId equals itemPack.Pack.Id
        where
            deliveryOrderTemplate.MachineId == machineId &&
            !itemPack.Item.Deleted
        select new
        {
            deliveryOrderTemplatePack.Id,
            Row = new DeliveryOrderPackRow
            {
                Item = itemPack.Item,
                Pack = itemPack.Pack,
                PriceInCents = null,              // Templates store quantities, not prices
                OriginalPriceInCents = null,      // Prices calculated at order time
                Quantity = deliveryOrderTemplatePack.Quantity,
            },
        })
        .AsEnumerable();

    // Apply sorting if specified
    if (orderTemplateSortingType == null)
        return orderTemplatePacks.SelectToList(arg => arg.Row);

    return (orderTemplateSortingType switch
        {
            DeliveryOrderTemplateSortingType.DeliveryOrderTemplatePackId => 
                orderTemplatePacks.OrderBy(arg => arg.Id),
            DeliveryOrderTemplateSortingType.ItemCode => 
                orderTemplatePacks.OrderBy(arg => arg.Row.ProductCode),
            _ => throw ExceptionUtilities.CreateUnknownValue(orderTemplateSortingType),
        })
        .SelectToList(arg => arg.Row);
}
```

**Template Pack Loading Features:**
- **Deleted Item Filtering**: Excludes deleted items from templates
- **Price Separation**: Templates don't store prices (calculated at order time)
- **Flexible Sorting**: Supports ID-based or product code-based sorting
- **Performance Optimization**: Defers sorting until after database query
- **Complete Item Data**: Joins with item and pack tables for full context

### 1.3 Item Pack Creation for Templates

```csharp
public static IList<ItemPacksRow> LoadItemPacksForOrderTemplate(IOperatorDataAccess dataAccess, int machineId)
{
    var itemIdQuery =
        from deliveryOrderTemplatePack in dataAccess.DeliveryOrderTemplatePackTable.Query
        join pack in dataAccess.PackTable.Query on
            deliveryOrderTemplatePack.PackId equals pack.Id
        select pack.ItemId;
        
    return CreateItemPacks(dataAccess, machineId, itemIdQuery);
}

public static IList<DeliveryFeatures.DeliveryCommon.DeliveryOrderTemplatePackRow> LoadDeliveryPointOrderTemplatePacks(
    IOperatorDataAccess dataAccess, 
    int deliveryOrderTemplateId)
{
    return dataAccess.DeliveryOrderTemplatePackTable.Query
        .Where(arg => arg.DeliveryOrderTemplateId == deliveryOrderTemplateId)
        .SelectToList(arg => new DeliveryFeatures.DeliveryCommon.DeliveryOrderTemplatePackRow
        {
            PackId = arg.PackId,
            Quantity = arg.Quantity,
            Par = arg.Par,
        });
}
```

**Item Pack Features:**
- **Template Context**: Only loads items/packs that are in the template
- **Efficient Queries**: Uses subqueries to minimize data transfer
- **Par Level Integration**: Includes standard order quantities (par levels)
- **Common Interface**: Uses shared DeliveryCommon types for consistency
- **Machine Context**: Applies delivery point-specific pack configurations

### 1.4 Template Saving with Transaction Management

```csharp
public static void SaveDeliveryOrderTemplate(
    IOperatorDataAccess dataAccess,
    int? deliveryOrderTemplateId,
    int machineId,
    string? note,
    IEnumerable<DeliveryFeatures.DeliveryCommon.DeliveryOrderTemplatePackRow> existingPacks,
    IEnumerable<SaveOrderTemplatePackModel> savingPacks,
    IEnumerable<int>? associatedMachineIds)
{
    DeliveryCommon.Repository.SaveDeliveryOrderTemplate(
        dataAccess,
        deliveryOrderTemplateId,
        machineId,
        new ValueHolder<string?>(note),
        existingPacks,
        savingPacks.Select(arg => new DeliveryFeatures.DeliveryCommon.DeliveryOrderTemplatePackRow
        {
            PackId = arg.Id,
            Quantity = arg.Quantity.Value,
            Par = arg.Par?.Value,
        }),
        associatedMachineIds);
}
```

**Template Saving Features:**
- **Delegated Implementation**: Uses shared delivery common repository
- **Value Holder Pattern**: Explicit handling of null values for notes
- **Model Transformation**: Converts UI models to data models
- **Multi-Machine Support**: Handles associated machine assignments
- **Transaction Context**: Operates within existing transaction scope

### 1.5 Cost Loading for Template Items

```csharp
public static List<ItemCost> LoadDeliveryOrderTemplateItemCosts(int branchId, int deliveryOrderTemplateId)
{
    return LoadItemCosts(
        branchId,
        dataAccess =>
            dataAccess.ItemTable.Query
                .Where(item =>
                    dataAccess.DeliveryOrderTemplatePackTable.Query
                        .Any(deliveryOrderTemplatePack =>
                            deliveryOrderTemplatePack.DeliveryOrderTemplateId == deliveryOrderTemplateId &&
                            dataAccess.PackTable.Query.Any(pack =>
                                pack.Id == deliveryOrderTemplatePack.PackId &&
                                pack.ItemId == item.Id))));
}
```

**Cost Loading Strategy:**
- **Template-Scoped**: Only loads costs for items in the template
- **Subquery Optimization**: Uses EXISTS pattern for efficient filtering
- **Branch-Specific**: Applies branch-level cost overrides
- **Reuses Infrastructure**: Uses shared LoadItemCosts method
- **Performance Focused**: Minimizes data transfer with targeted queries

### 1.6 Associated Machine Management

```csharp
public static List<int> LoadDeliveryOrderTemplateAssociatedMachines(int deliveryOrderTemplateId)
{
    using var dataAccess = OperatorEntityDataAccess;
    using var dataAccessTransaction = dataAccess.BeginReadUncommittedTransaction();

    return dataAccess.DeliveryOrderTemplateMachineTable.Query
        .Where(arg => arg.DeliveryOrderTemplateId == deliveryOrderTemplateId)
        .SelectToList(arg => arg.MachineId);
}
```

**Associated Machine Features:**
- **Multi-Machine Templates**: Templates can apply to multiple delivery points
- **Simple Lookup**: Direct query for associated machine IDs
- **Performance**: Loads only IDs for efficient processing
- **Template Scoping**: Results scoped to specific template

### 1.7 Branch-Level Template Configuration

```csharp
public static DeliveryOrderTemplateSortingType? LoadDeliveryOrderTemplateSortingType(int branchId)
{
    using var dataAccess = OperatorEntityDataAccess;
    using var dataAccessTransaction = dataAccess.BeginReadUncommittedTransaction();

    return dataAccess.BranchDeliverySettingTable.Query
        .Where(arg => !arg.Deleted && arg.BranchId == branchId)
        .Select(arg => (string?)arg.OrderTemplateSortingType)
        .SingleOrDefault()
        .MapToNullable<DeliveryOrderTemplateSortingType>();
}
```

**Branch Configuration Features:**
- **Branch-Level Settings**: Per-branch template display preferences
- **Soft Delete Filtering**: Respects deleted flag on settings
- **Enum Mapping**: Converts string database values to typed enums
- **Nullable Return**: Handles cases where no setting is configured

---

## 2. Repository.RecurringOrder.cs - Recurring Order Data Operations

**File Location**: `C:\Cantaloupe\Versioned\main\Src\Aeon\Seed.Aeon.Website\DeliveryFeatures\DeliveryOrderEditFeature\Repository.RecurringOrder.cs`

### 2.1 Item Pack Loading for Recurring Orders

```csharp
internal static IList<ItemPacksRow> LoadItemPacksForRecurringOrder(
    IOperatorDataAccess dataAccess, 
    int machineId, 
    int recurringOrderId)
{
    var itemIdQuery =
        from recurringOrderPack in dataAccess.DeliveryRecurringOrderPackTable.Query
        join pack in dataAccess.PackTable.Query on
            recurringOrderPack.PackId equals pack.Id
        where recurringOrderPack.DeliveryRecurringOrderId == recurringOrderId
        select pack.ItemId;
        
    return CreateItemPacks(dataAccess, machineId, itemIdQuery);
}

private static IList<ItemPacksRow> CreateItemPacks(
    IOperatorDataAccess dataAccess, 
    int machineId, 
    IQueryable<int> itemIdQuery)
{
    var itemPackQuery = CreateItemPackQuery(dataAccess, machineId)
        .Where(arg => itemIdQuery.Contains(arg.Item.Id));
        
    return itemPackQuery
        .AsEnumerable()
        .GroupBy(arg => arg.Item.Id)
        .SelectToList(group => new ItemPacksRow
        {
            Item = group.First().Item,
            Packs = group.SelectToList(arg => arg.Pack),
        });
}
```

**Recurring Order Item Pack Features:**
- **Recurring Order Context**: Only loads items configured in recurring order
- **Pack Grouping**: Groups packs by item for hierarchical display
- **Machine Context**: Applies delivery point-specific configurations
- **Efficient Processing**: Uses single query with in-memory grouping
- **Template Integration**: Includes par levels from order templates

### 2.2 Complete Recurring Order Loading

```csharp
internal static RecurringOrderRow LoadRecurringOrder(int recurringOrderId)
{
    using var dataAccess = OldCurrentIdentityDataAccessCreator.CreateOperatorEntityDataAccess();
    using var transaction = dataAccess.BeginReadUncommittedTransaction();

    return dataAccess.DeliveryRecurringOrderTable.Query
        .Where(arg =>
            arg.Id == recurringOrderId &&
            !arg.Deleted)
        .Select(arg => new RecurringOrderRow
        {
            MachineId = arg.MachineId,
            RecurringOrderInterval = arg.RecurringOrderInterval,
            RecurringOrderIntervalUnit = arg.RecurringOrderIntervalUnit,
            NextScheduleDate = arg.NextScheduleDate,
            EndDate = arg.EndDate,
            AutoDeliveryType = arg.AutoDeliveryType,
            DeliveryRecurringOrderServiceTicketSettingId = arg.DeliveryRecurringOrderServiceTicketSettingId,
            MasterInvoiceSupportEnabled = arg.MasterInvoiceSupportEnabled,
            Active = arg.Active,
            CreateInAdvanceDaysCount = arg.CreateInAdvanceDaysCount,
            Note = arg.Note,
            IsPendingProcessing = arg.IsPendingProcessing,
        })
        .SingleOrDefault();
}
```

**Recurring Order Loading Features:**
- **Complete Data Model**: Loads all recurring order configuration
- **Soft Delete Handling**: Excludes deleted recurring orders
- **Scheduling Information**: Interval, unit, next schedule date, end date
- **Service Integration**: Service ticket setting ID for automated tickets
- **Processing State**: Tracks pending processing status
- **Master Invoice Support**: Flag for invoice consolidation

### 2.3 Service Ticket Integration

```csharp
internal static RecurringOrderServiceTicketSetting LoadRecurringOrderServiceTicketSetting(
    int deliveryRecurringOrderServiceTicketSettingId)
{
    using var dataAccess = OldCurrentIdentityDataAccessCreator.CreateOperatorEntityDataAccess();
    using var transaction = dataAccess.BeginReadUncommittedTransaction();

    return dataAccess.DeliveryRecurringOrderServiceTicketSettingTable.Query
        .Where(arg => arg.Id == deliveryRecurringOrderServiceTicketSettingId)
        .Select(arg => new RecurringOrderServiceTicketSetting
        {
            Description = arg.Description,
            AssignedToUserId = arg.AssignedToUserId,
            ContactName = arg.ContactName,
            ContactPhoneNumber = arg.ContactPhoneNumber,
            ContactEmail = arg.ContactEmail,
            ProblemCategoryId = arg.ProblemCategoryId,
            InvoicePdfDetailsEnabled = arg.InvoicePdfDetailsEnabled,
        })
        .Single();
}

internal static ServiceTicketRow LoadServiceTicket(int serviceTicketId)
{
    using var dataAccess = OldCurrentIdentityDataAccessCreator.CreateOperatorEntityDataAccess();
    using var transaction = dataAccess.BeginReadUncommittedTransaction();
    
    return dataAccess.ServiceTicketTable.Query
        .Where(arg => arg.Id == serviceTicketId)
        .Select(arg => new ServiceTicketRow
        {
            Closed = arg.Closed,
            ClosedByUserId = arg.ClosedByUserId,
            ClosedUtcDateTime = arg.ClosedUtcDateTime,
        })
        .Single();
}
```

**Service Ticket Features:**
- **Automatic Ticket Creation**: Configuration for auto-generated service tickets
- **Contact Information**: Customer contact details for service follow-up
- **Assignment Management**: Pre-assigned service technician
- **Problem Categorization**: Predefined problem categories
- **Invoice Integration**: Option to include invoice details in tickets
- **Ticket Status Tracking**: Current status and closure information

### 2.4 Order History and Status Tracking

```csharp
internal static RecurringOrderLatestOrderRow? LoadRecurringOrderLatestOrder(int recurringOrderId)
{
    using var dataAccess = OldCurrentIdentityDataAccessCreator.CreateOperatorEntityDataAccess();
    using var dataAccessTransaction = dataAccess.BeginReadUncommittedTransaction();
    
    return CreateDeliveryOrderQuery(dataAccess, recurringOrderId)
        .Where(arg => !arg.DeliveredUtcDateTime.HasValue)
        .OrderByDescending(arg => arg.ScheduleDate)
        .Select(arg => new RecurringOrderLatestOrderRow
        {
            Id = arg.Id,
            ScheduleDate = arg.ScheduleDate,
        })
        .FirstOrDefault();
}

internal static RecurringOrderPreviousInvoiceRow? LoadRecurringOrderPreviousInvoice(int recurringOrderId)
{
    using var dataAccess = OldCurrentIdentityDataAccessCreator.CreateOperatorEntityDataAccess();
    using var dataAccessTransaction = dataAccess.BeginReadUncommittedTransaction();
    
    return CreateDeliveryOrderQuery(dataAccess, recurringOrderId)
        .Where(arg => arg.DeliveredUtcDateTime.HasValue)
        .OrderByDescending(arg => arg.ScheduleDate)
        .Select(arg => new RecurringOrderPreviousInvoiceRow
        {
            Id = arg.Id,
            ScheduleDate = arg.ScheduleDate,
        })
        .FirstOrDefault();
}

private static IQueryable<Data.OperatorSchema.Entities.DeliveryOrder> CreateDeliveryOrderQuery(
    IOperatorDataAccess dataAccess, 
    int recurringOrderId)
{
    return dataAccess.DeliveryOrderTable.Query
        .Where(arg => !arg.Deleted && arg.DeliveryRecurringOrderId == recurringOrderId);
}
```

**Order History Features:**
- **Latest Open Order**: Most recent undelivered order from recurring schedule
- **Previous Invoice**: Most recent delivered order (invoice)
- **Sorted Results**: Orders sorted by schedule date descending
- **Status Filtering**: Separates delivered (invoices) from pending orders
- **Reference Display**: Provides order ID and date for UI links

### 2.5 Recurring Order Pack Management

```csharp
internal static IList<DeliveryOrderPackRow> LoadRecurringOrderPacks(
    IOperatorDataAccess dataAccess, 
    int recurringOrderId, 
    int machineId)
{
    return (
        from recurringOrderPack in dataAccess.DeliveryRecurringOrderPackTable.Query
        join itemPack in CreateItemPackQuery(dataAccess, machineId) on
            recurringOrderPack.PackId equals itemPack.Pack.Id
        where recurringOrderPack.DeliveryRecurringOrderId == recurringOrderId
        select new
        {
            recurringOrderPack.Id,
            Row = new DeliveryOrderPackRow
            {
                Item = itemPack.Item,
                Pack = itemPack.Pack,
                PriceInCents = recurringOrderPack.PriceInCents,
                Quantity = recurringOrderPack.Quantity,
            },
        })
        .AsEnumerable()
        .OrderBy(arg => arg.Id)
        .SelectToList(arg => arg.Row);
}
```

**Pack Management Features:**
- **Price Storage**: Recurring orders can store specific pack prices
- **Quantity Configuration**: Standard quantities for each pack
- **Item Integration**: Full item and pack details for display
- **Consistent Ordering**: Ordered by pack ID for predictable results
- **Machine Context**: Delivery point-specific pack configurations

### 2.6 Complex Recurring Order Saving

```csharp
internal static int SaveRecurringOrder(SaveRecurringOrderRequestModel model)
{
    using var dataAccess = OldCurrentIdentityDataAccessCreator.CreateOperatorEntityDataAccess();
    using var transaction = dataAccess.BeginRepeatableReadTransaction();

    // Load existing service ticket setting for cleanup
    var oldDeliveryRecurringOrderServiceTicketSettingId = model.RecurringOrderId.HasValue
        ? dataAccess.DeliveryRecurringOrderTable.Query
            .Where(arg => arg.Id == model.RecurringOrderId.Value)
            .Select(arg => arg.DeliveryRecurringOrderServiceTicketSettingId)
            .Single()
        : null;

    // Save service ticket configuration
    var deliveryRecurringOrderServiceTicketSettingId = SaveDeliveryRecurringOrderServiceTicketSetting(
        dataAccess, model, oldDeliveryRecurringOrderServiceTicketSettingId);
    
    // Save main recurring order record
    var recurringOrderId = SaveDeliveryRecurringOrder(
        dataAccess, model, deliveryRecurringOrderServiceTicketSettingId);
    
    // Clean up old service ticket setting if no longer needed
    if (oldDeliveryRecurringOrderServiceTicketSettingId.HasValue && 
        !deliveryRecurringOrderServiceTicketSettingId.HasValue)
        dataAccess.DeliveryRecurringOrderServiceTicketSettingTable
            .Delete(arg => arg.Id == oldDeliveryRecurringOrderServiceTicketSettingId.Value);

    // Save pack configurations
    SaveDeliveryRecurringOrderPacks(dataAccess, recurringOrderId, model);
    
    // Save associated machine assignments
    SaveDeliveryRecurringOrderAssociatedMachines(dataAccess, recurringOrderId, model.AssociatedMachineIds);

    transaction.Commit();
    return recurringOrderId;
}
```

**Recurring Order Saving Features:**
- **RepeatableRead Isolation**: Ensures consistency during complex save operation
- **Service Ticket Integration**: Manages service ticket settings lifecycle
- **Pack Management**: Handles complex pack configuration changes
- **Multi-Machine Support**: Manages associated machine assignments
- **Cleanup Operations**: Removes orphaned service ticket settings
- **Transaction Safety**: All operations within single transaction

### 2.7 Service Ticket Setting Management

```csharp
private static int? SaveDeliveryRecurringOrderServiceTicketSetting(
    IOperatorDataAccess dataAccess, 
    SaveRecurringOrderRequestModel model, 
    int? oldDeliveryRecurringOrderServiceTicketSettingId)
{
    if (model.ServiceTicketSetting == null)
        return null;

    var saveContext = dataAccess.DeliveryRecurringOrderServiceTicketSettingTable
        .Set(arg => arg.Description, model.ServiceTicketSetting.Description)
        .Set(arg => arg.AssignedToUserId, model.ServiceTicketSetting.AssignedToUserId)
        .Set(arg => arg.ContactName, model.ServiceTicketSetting.ContactName)
        .Set(arg => arg.ContactPhoneNumber, model.ServiceTicketSetting.ContactPhoneNumber)
        .Set(arg => arg.ContactEmail, model.ServiceTicketSetting.ContactEmail)
        .Set(arg => arg.ProblemCategoryId, model.ServiceTicketSetting.ProblemCategoryId)
        .Set(arg => arg.InvoicePdfDetailsEnabled, model.ServiceTicketSetting.InvoicePdfDetailsEnabled);

    if (oldDeliveryRecurringOrderServiceTicketSettingId.HasValue)
    {
        saveContext.Update(arg => arg.Id == oldDeliveryRecurringOrderServiceTicketSettingId.Value);
        return oldDeliveryRecurringOrderServiceTicketSettingId.Value;
    }

    return saveContext.InsertAndGetId();
}
```

**Service Ticket Setting Features:**
- **Upsert Logic**: Updates existing or creates new service ticket settings
- **Complete Configuration**: Saves all service ticket parameters
- **Contact Management**: Customer contact information for service follow-up
- **Assignment Handling**: Pre-assigns tickets to specific users
- **Problem Categorization**: Categorizes automatic service tickets
- **PDF Integration**: Option to include invoice details in service tickets

### 2.8 Pack Difference Management

```csharp
private static void SaveDeliveryRecurringOrderPacks(
    IOperatorDataAccess dataAccess, 
    int recurringOrderId, 
    SaveRecurringOrderRequestModel model)
{
    // Load existing packs for comparison
    var existingPacks = new List<(int Id, int PackId, int Quantity, int? PriceInCents)>();
    if (model.RecurringOrderId.HasValue)
    {
        existingPacks.AddRange(
            dataAccess.DeliveryRecurringOrderPackTable.Query
                .Where(arg => arg.DeliveryRecurringOrderId == recurringOrderId)
                .Select(arg => new { arg.Id, arg.PackId, arg.Quantity, arg.PriceInCents })
                .AsEnumerable()
                .Select(arg => (arg.Id, arg.PackId, arg.Quantity, arg.PriceInCents)));
    }

    // Prepare saving packs with price logic
    var savingPacks = model.Packs.SelectToList(arg => new
    {
        PackId = arg.Id,
        Quantity = arg.Quantity.Value.Value,
        PriceInCents = arg.Price.Value.HasValue && arg.Price.Value.Value != arg.OriginalPrice
            ? arg.CalculatePriceInCents()
            : (int?)null,
    });

    // Calculate differences between existing and saving packs
    var packDifference = EnumerationDifferenceBuilder.Build(
        existingPacks,
        savingPacks,
        sourceKeySelector: arg => new { arg.PackId, arg.PriceInCents },
        targetKeySelector: arg => new { arg.PackId, arg.PriceInCents });

    // Delete removed packs
    foreach (var recurringOrderPack in packDifference.DeletedElements)
        dataAccess.DeliveryRecurringOrderPackTable.Delete(arg => arg.Id == recurringOrderPack.Id);

    // Insert new packs
    foreach (var recurringOrderPack in packDifference.AddedElements)
    {
        dataAccess.DeliveryRecurringOrderPackTable
            .Set(arg => arg.DeliveryRecurringOrderId, recurringOrderId)
            .Set(arg => arg.PackId, recurringOrderPack.PackId)
            .Set(arg => arg.PriceInCents, recurringOrderPack.PriceInCents)
            .Set(arg => arg.Quantity, recurringOrderPack.Quantity)
            .Insert();
    }

    // Update quantities on matched packs
    foreach (var matchedElement in packDifference.MatchedElements
        .Where(arg => arg.Source.Quantity != arg.Target.Quantity))
    {
        dataAccess.DeliveryRecurringOrderPackTable
            .Set(arg => arg.Quantity, matchedElement.Target.Quantity)
            .Update(arg => arg.Id == matchedElement.Source.Id);
    }
}
```

**Pack Difference Management:**
- **Smart Comparison**: Compares packs by PackId and PriceInCents
- **Price Override Logic**: Stores price only when different from original
- **Efficient Updates**: Only updates packs that actually changed
- **Three-Way Operations**: Handles inserts, updates, and deletes
- **Quantity Tracking**: Updates quantities on existing packs when changed
- **Performance Optimized**: Minimizes database operations through difference calculation

This documentation represents Part 5 of the comprehensive technical guide covering template and recurring order repository methods with complete implementation details.

**Status: Part 5 Complete - Template & Recurring Order Repository Methods Documented**
**Next: Part 6 will cover Validation Systems and Business Rules**
