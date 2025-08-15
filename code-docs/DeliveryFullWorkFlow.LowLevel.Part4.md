# Delivery Feature - Complete Technical Documentation (Part 4 of 12)
## Repository Classes & Data Access Layer

This document provides maximum-level detail for all repository classes and data access methods that support the delivery system. Part 4 covers query construction, data loading strategies, transaction management, and database optimization techniques used throughout the delivery workflow.

### Files Covered in Part 4
- `C:\Cantaloupe\Versioned\main\Src\Aeon\Seed.Aeon.Website\DeliveryFeatures\DeliveryOrderEditFeature\Repository.cs`
- `C:\Cantaloupe\Versioned\main\Src\Aeon\Seed.Aeon.Website\DeliveryFeatures\DeliveryOrderEditFeature\Repository.Order.cs`
- `C:\Cantaloupe\Versioned\main\Src\Aeon\Seed.Aeon.Website\DeliveryFeatures\DeliveryOrderEditFeature\Repository.OrderTemplate.cs`
- `C:\Cantaloupe\Versioned\main\Src\Aeon\Seed.Aeon.Website\DeliveryFeatures\DeliveryOrderEditFeature\Repository.RecurringOrder.cs`

---

## 1. Repository.cs - Core Data Access Foundation

**File Location**: `C:\Cantaloupe\Versioned\main\Src\Aeon\Seed.Aeon.Website\DeliveryFeatures\DeliveryOrderEditFeature\Repository.cs`
**Class**: `internal static partial class Repository`

### 1.1 Security & Validation Methods

```csharp
public static bool CheckTaxJurisdictionAssigned(int machineId)
{
    using var dataAccess = OldCurrentIdentityDataAccessCreator.CreateOperatorEntityDataAccess();
    using var dataAccessTransaction = dataAccess.BeginReadUncommittedTransaction();
    
    return dataAccess.CreateRepository().CreateCustomerLocationMachineQuery()
        .Where(arg => arg.Machine.Id == machineId)
        .Any(arg =>
            arg.Machine.TaxJurisdictionId.HasValue ||
            arg.Location.TaxJurisdictionId.HasValue ||
            arg.Customer.TaxJurisdictionId.HasValue);
}

public static bool DeliveryPointExists(int machineId)
{
    var deliveryPointAssetType = AssetType.DeliveryPoint.MapToString();
    using var dataAccess = OldCurrentIdentityDataAccessCreator.CreateOperatorEntityDataAccess();
    using var dataAccessTransaction = dataAccess.BeginReadUncommittedTransaction();
    
    return dataAccess.CreateRepository()
        .CreateNotDeletedMachineQuery()
        .Any(arg => arg.Id == machineId && arg.AssetType == deliveryPointAssetType);
}
```

**Security Features:**
- **Tax Jurisdiction Validation**: Ensures proper tax calculation setup at machine, location, or customer level
- **Delivery Point Verification**: Confirms machine is configured as a delivery point (not just any machine type)
- **Transaction Isolation**: Uses `ReadUncommitted` for performance on validation queries
- **User Context**: Automatically applies current user's machine access filters

### 1.2 Customer Data Loading with Pricing Integration

```csharp
public static IList<CustomerModel> LoadCustomers(int? machineId)
{
    using var dataAccess = OldCurrentIdentityDataAccessCreator.CreateOperatorEntityDataAccess();
    using var dataAccessTransaction = dataAccess.BeginReadUncommittedTransaction();
    
    return (
        from customer in CreateDeliveryPointCustomerQuery(dataAccess, machineId)
        join deliveryPricingPlanHistory in CreateDeliveryPricingPlanHistoryQuery(dataAccess) on
            customer.DeliveryPricingPlanId equals deliveryPricingPlanHistory.DeliveryPricingPlanId 
            into joinedDeliveryPricingPlanHistoryEntities
        from deliveryPricingPlanHistory in joinedDeliveryPricingPlanHistoryEntities.DefaultIfEmpty()
        select new CustomerModel
        {
            Id = customer.Id,
            Name = customer.Name,
            PricingPlanId = (int?)deliveryPricingPlanHistory.DeliveryPricingPlanId,
            PricingPlanName = deliveryPricingPlanHistory.Name,
        })
        .ToList();
}

private static IQueryable<Customer> CreateDeliveryPointCustomerQuery(IOperatorDataAccess dataAccess, int? machineId)
{
    var locationQuery = CreateDeliveryPointLocationQuery(dataAccess, machineId);
    return dataAccess.CustomerTable.Query
        .Where(customer => locationQuery.Any(location => location.CustomerId == customer.Id));
}
```

**Customer Loading Strategy:**
- **Delivery Point Filtering**: Only loads customers with delivery points
- **Pricing Plan Integration**: Includes current pricing plan information
- **Left Join Pattern**: Handles customers without explicit pricing plans
- **Machine Context**: Filters by specific machine or all accessible machines
- **Historical Data**: Uses delivery pricing plan history for current active plans

### 1.3 Complex Item Pack Creation System

```csharp
public static IList<ItemPacksRow> CreatePacks(int machineId, string searchText, bool canOrderInvoiceOnlyItem, bool loadOnlyInvoiceOnlyItem)
{
    return CreatePacks(machineId, canOrderInvoiceOnlyItem, loadOnlyInvoiceOnlyItem, 
        itemQuery => itemQuery.Where(item => 
            item.Name.Contains(searchText) || 
            item.ProductCode.Contains(searchText)));
}

public static IList<ItemPacksRow> CreatePacks(int machineId, int itemId, bool canOrderInvoiceOnlyItem, bool loadOnlyInvoiceOnlyItem)
{
    return CreatePacks(machineId, canOrderInvoiceOnlyItem, loadOnlyInvoiceOnlyItem, 
        itemQuery => itemQuery.Where(arg => arg.Id == itemId));
}

private static IList<ItemPacksRow> CreatePacks(
    int machineId, 
    bool canOrderInvoiceOnlyItem, 
    bool loadOnlyInvoiceOnlyItem, 
    Func<IQueryable<Item>, IQueryable<Item>> itemQueryDecorator)
{
    using var dataAccess = OldCurrentIdentityDataAccessCreator.CreateOperatorEntityDataAccess();
    using var dataAccessTransaction = dataAccess.BeginReadUncommittedTransaction();
    
    var itemQuery = dataAccess.ItemTable.Query;
    if (loadOnlyInvoiceOnlyItem)
        itemQuery = itemQuery.Where(arg => arg.IsInvoiceOnly);

    var itemIdQuery = itemQueryDecorator(itemQuery)
        .Where(item =>
            !item.Deleted &&
            !item.IsIngredient &&
            (!item.IsInvoiceOnly || canOrderInvoiceOnlyItem))
        .Select(item => item.Id);

    return CreateItemPacks(dataAccess, machineId, itemIdQuery)
        .OrderByCaseInsensitive(arg => arg.Item.ProductCode)
        .ThenByCaseInsensitive(arg => arg.Item.Name)
        .ToList();
}
```

**Pack Creation Features:**
- **Search Flexibility**: Supports text search across item names and product codes
- **Permission Filtering**: Respects invoice-only item permissions
- **Ingredient Exclusion**: Filters out ingredients that aren't orderable
- **Template Integration**: Includes par levels from order templates
- **Performance Optimization**: Uses ID-based queries to minimize data transfer
- **Consistent Sorting**: Orders by product code then name for predictable results

### 1.4 Advanced Cost Loading with Branch Hierarchy

```csharp
public static ItemCost? LoadItemCost(int branchId, int itemId)
{
    return LoadItemCosts(
        branchId,
        dataAccess => dataAccess.ItemTable.Query.Where(arg => arg.Id == itemId))
        .SingleOrDefault();
}

private static List<ItemCost> LoadItemCosts(int branchId, Func<IOperatorDataAccess, IQueryable<Item>> createItemQuery)
{
    using var dataAccess = OldCurrentIdentityDataAccessCreator.CreateOperatorEntityDataAccess();
    using var dataAccessTransaction = dataAccess.BeginReadUncommittedTransaction();
    
    var itemQuery = createItemQuery(dataAccess);

    // Get the most recent cost date across all branch item cost history
    var maxCostDate = dataAccess.BranchItemCostHistoryTable.Query.Max(arg => (DateTime?)arg.CostDate);

    var branchItemCostHistoryQuery = dataAccess.BranchItemCostHistoryTable.Query
        .Where(arg =>
            arg.BranchId == branchId &&
            arg.CostDate == maxCostDate);

    return (
        from item in itemQuery
        join branchItemCostHistory in branchItemCostHistoryQuery on
            item.Id equals branchItemCostHistory.ItemId into branchItemCostHistoryEntities
        from branchItemCostHistory in branchItemCostHistoryEntities.DefaultIfEmpty()
        let branchCostInCents = (decimal?)branchItemCostHistory.CostInCents
        let costInCents = branchCostInCents ?? item.UnitCostInCents  // Fallback to item default cost
        where costInCents.HasValue
        select new ItemCost
        {
            ItemId = item.Id,
            CostInCents = costInCents.Value,
        })
        .ToList();
}
```

**Cost Loading Strategy:**
- **Date-Based History**: Uses most recent cost data available
- **Branch-Specific**: Prioritizes branch-level cost over item default
- **Fallback Logic**: Uses item's default cost if no branch-specific cost exists
- **Null Handling**: Excludes items without any cost information
- **Performance**: Single query with left join for efficiency

### 1.5 Machine Summary Loading with Complex Joins

```csharp
public static IList<MachineSummary> LoadMachineSummaries(int? machineId)
{
    using var dataAccess = OldCurrentIdentityDataAccessCreator.CreateOperatorEntityDataAccess();
    using var dataAccessTransaction = dataAccess.BeginReadUncommittedTransaction();
    
    var machineQuery = CreateDeliveryPointMachineQuery(dataAccess, machineId);
    var deliveryPricingPlanHistoryQuery = CreateDeliveryPricingPlanHistoryQuery(dataAccess);
    var deliveryOrderQuery = CreateDeliveryOrderQuery(dataAccess);
    var associatedAssetsQuery = CreateAssociatedAssetsQuery(dataAccess, machineQuery);

    return (
        from machine in machineQuery
        join machineScheduleStaticSetting in dataAccess.MachineScheduleStaticSettingTable.Query on
            machine.Id equals machineScheduleStaticSetting.MachineId into machineScheduleStaticSettingEntities
        from machineScheduleStaticSetting in machineScheduleStaticSettingEntities.DefaultIfEmpty()
        join locationScheduleStaticSetting in dataAccess.MachineScheduleStaticSettingTable.Query on
            machine.LocationId equals locationScheduleStaticSetting.LocationId into locationScheduleStaticSettingEntities
        from locationScheduleStaticSetting in locationScheduleStaticSettingEntities.DefaultIfEmpty()
        join deliveryPricingPlanHistory in deliveryPricingPlanHistoryQuery on
            machine.DeliveryPricingPlanId equals deliveryPricingPlanHistory.DeliveryPricingPlanId 
            into deliveryPricingPlanHistoryEntities
        from deliveryPricingPlanHistory in deliveryPricingPlanHistoryEntities.DefaultIfEmpty()
        join deliveryOrderTemplate in dataAccess.DeliveryOrderTemplateTable.Query on
            machine.Id equals deliveryOrderTemplate.MachineId into deliveryOrderTemplateEntities
        from deliveryOrderTemplate in deliveryOrderTemplateEntities.DefaultIfEmpty()
        join associatedAsset in associatedAssetsQuery on
            machine.Id equals associatedAsset.MachineId into associatedAssetEntities
        let hasPreviousDeliveryOrder = deliveryOrderQuery.Any(arg => arg.MachineId == machine.Id)
        let machineScheduleStaticSettingId = (int?)machineScheduleStaticSetting.Id
        select new
        {
            machine.Id,
            machine.RouteId,
            machine.LocationId,
            machine.AssetId,
            machine.Place,
            PricingPlanId = (int?)deliveryPricingPlanHistory.DeliveryPricingPlanId,
            PricingPlanName = deliveryPricingPlanHistory.Name,
            HasPreviousDeliveryOrder = hasPreviousDeliveryOrder,
            HasDeliveryOrderTemplate = deliveryOrderTemplate != null,
            MachineScheduleStaticSettingId = machineScheduleStaticSettingId ?? (int?)locationScheduleStaticSetting.Id,
            machine.DeliveryPointReferenceNumber,
            AssociatedAssets = associatedAssetEntities,
        })
        .AsEnumerable()
        .SelectToList(arg => new MachineSummary
        {
            Id = arg.Id,
            RouteId = arg.RouteId,
            LocationId = arg.LocationId,
            AssetId = arg.AssetId,
            Place = arg.Place,
            PricingPlanId = arg.PricingPlanId,
            PricingPlanName = arg.PricingPlanName,
            HasPreviousDeliveryOrder = arg.HasPreviousDeliveryOrder,
            HasDeliveryOrderTemplate = arg.HasDeliveryOrderTemplate,
            MachineScheduleStaticSettingId = arg.MachineScheduleStaticSettingId,
            DeliveryPointReferenceNumber = arg.DeliveryPointReferenceNumber,
            AssociatedAssets = arg.AssociatedAssets.Select(asset =>
                new IdNamePair 
                { 
                    Id = asset.AssociatedMachineId, 
                    Name = $"{asset.AssociatedAssetId}-{asset.TypeOverride ?? asset.ClassName}" 
                }),
        });
}
```

**Machine Summary Features:**
- **Schedule Integration**: Links machine or location-level scheduling settings
- **Pricing Plan History**: Current active pricing plans with names
- **Template Detection**: Flags machines with existing order templates
- **Order History**: Indicates if machine has previous delivery orders
- **Associated Assets**: Related machines for multi-machine locations
- **Reference Numbers**: Customer-specific delivery point identifiers
- **Hierarchical Settings**: Machine settings override location settings

### 1.6 Query Construction Helper Methods

```csharp
private static IQueryable<DeliveryPricingPlanHistory> CreateDeliveryPricingPlanHistoryQuery(IOperatorDataAccess dataAccess)
{
    return dataAccess.DeliveryPricingPlanHistoryTable.Query
        .Where(arg => arg.EndUtcDateTime == Constants.MaxEndUtcDateTime);
}

private static IQueryable<Machine> CreateDeliveryPointMachineQuery(IOperatorDataAccess dataAccess, int? machineId)
{
    var machineIdQuery = machineId.HasValue
        ? dataAccess.MachineTable.Query.Where(arg => arg.Id == machineId).Select(arg => arg.Id)
        : Cantaloupe.Scheduling.Repositories.Repository.CreateSchedulingMachineQuery(dataAccess)
            .Where(arg => arg.IsDeliveryPoint).Select(arg => arg.Id);
            
    return dataAccess.CreateCurrentUserFiltersRepository()
        .CreateMachineQuery()
        .Where(machine => machineIdQuery.Any(machineIdArg => machineIdArg == machine.Id));
}

private static IQueryable<DeliveryOrder> CreateDeliveryOrderQuery(IOperatorDataAccess dataAccess)
{
    return dataAccess.DeliveryOrderTable.Query.Where(arg => !arg.Deleted);
}
```

**Query Helper Benefits:**
- **Reusability**: Consistent query patterns across multiple methods
- **Security Integration**: Automatically applies user access filters
- **Performance**: Optimized subquery patterns
- **Historical Data**: Handles temporal data with end date filtering
- **Type Safety**: Strongly typed query construction

### 1.7 Order Pack Loading with Complex Joins

```csharp
public static IList<DeliveryOrderPackRow> LoadOrderPacks(IOperatorDataAccess dataAccess, int machineId, int orderId)
{
    var itemPackQuery = CreateItemPackQuery(dataAccess, machineId);
    return (
        from deliveryOrderPack in CreateDeliveryOrderPackQuery(dataAccess, orderId)
        join itemPack in itemPackQuery on
            deliveryOrderPack.PackId equals itemPack.Pack.Id
        select new
        {
            deliveryOrderPack.LastUpdatedType,
            deliveryOrderPack.Id,
            Row = new DeliveryOrderPackRow
            {
                Item = itemPack.Item,
                Pack = itemPack.Pack,
                PriceInCents = deliveryOrderPack.PriceInCents,
                OriginalPriceInCents = deliveryOrderPack.OriginalPriceInCents,
                Quantity = deliveryOrderPack.Quantity,
            },
        })
        .AsEnumerable()
        .OrderBy(arg => arg.Id)
        .Select(arg =>
        {
            arg.Row.UpdatedType = arg.LastUpdatedType.MapTo<DeliveryOrderPackUpdateType>();
            return arg.Row;
        })
        .ToList();
}

private static IQueryable<ItemPackRow> CreateItemPackQuery(IOperatorDataAccess dataAccess, int machineId)
{
    return
        from pack in dataAccess.PackTable.Query
        join item in dataAccess.ItemTable.Query on
            pack.ItemId equals item.Id
        join deliveryOrderTemplatePack in CreateDeliveryOrderTemplatePackQuery(dataAccess, machineId) on
            pack.Id equals deliveryOrderTemplatePack.PackId into joinedDeliveryOrderTemplatePackEntities
        from deliveryOrderTemplatePack in joinedDeliveryOrderTemplatePackEntities.DefaultIfEmpty()
        select new ItemPackRow
        {
            Item = new ItemRow
            {
                Id = item.Id,
                ProductCode = item.ProductCode,
                Name = item.Name,
                ItemCategoryId = item.ItemCategoryId,
                IsInvoiceOnlyItem = item.IsInvoiceOnly,
                Deleted = item.Deleted,
            },
            Pack = new PackRow
            {
                Id = pack.Id,
                ItemsCount = pack.ItemsCount,
                Name = pack.Name,
                IsDefaultForDelivery = pack.IsDefaultForDelivery,
                Par = deliveryOrderTemplatePack.Par,    // Template par level
                IsPackEnabled = pack.Enabled,
            },
        };
}
```

**Order Pack Loading Features:**
- **Template Integration**: Includes par levels from order templates
- **Update Tracking**: Preserves pack update type history
- **Price Preservation**: Maintains both original and current prices
- **Consistent Ordering**: Orders by pack ID for deterministic results
- **Type Mapping**: Converts database enums to business model enums
- **Comprehensive Data**: Loads all item and pack details needed for UI

### 1.8 Template Pack Management with Upsert Logic

```csharp
public static void SaveDeliveryOrderTemplatePacks(
    int machineId,
    IEnumerable<BaseSavePackModel> deliveryOrderTemplatePacks)
{
    using var dataAccess = OldCurrentIdentityDataAccessCreator.CreateOperatorEntityDataAccess();
    using var transaction = dataAccess.BeginTransaction();

    foreach (var pack in deliveryOrderTemplatePacks)
        SaveDeliveryOrderTemplatePack(dataAccess, machineId, pack.Id, pack.Par.Value);

    transaction.Commit();
}

private static void SaveDeliveryOrderTemplatePack(IOperatorDataAccess dataAccess, int machineId, int packId, int? par)
{
    var deliveryOrderTemplateId = GetDeliveryOrderTemplateId(dataAccess, machineId);
    var saveContext = dataAccess.DeliveryOrderTemplatePackTable
        .Set(arg => arg.Par, par);

    try
    {
        // Try to insert new pack
        saveContext
            .Set(arg => arg.DeliveryOrderTemplateId, deliveryOrderTemplateId)
            .Set(arg => arg.PackId, packId)
            .Insert();
    }
    catch (Exception exception)
    {
        if (!exception.IsConstraintViolation(DeliveryOrderTemplatePack.DeliveryOrderTemplateIdPackIdUniqueConstraintName))
            throw;

        // Update existing pack if insert failed due to uniqueness
        saveContext
            .Update(arg =>
                arg.DeliveryOrderTemplateId == deliveryOrderTemplateId &&
                arg.PackId == packId);
    }
}

private static int GetDeliveryOrderTemplateId(IOperatorDataAccess dataAccess, int machineId)
{
    try
    {
        // Try to create new template
        return dataAccess.DeliveryOrderTemplateTable
            .Set(arg => arg.MachineId, machineId)
            .InsertAndGetId();
    }
    catch (Exception exception)
    {
        if (!exception.IsConstraintViolation(DeliveryOrderTemplate.MachineIdUniqueConstraintName))
            throw;
    }

    // Return existing template if creation failed
    return dataAccess.DeliveryOrderTemplateTable.Query
        .Where(arg => arg.MachineId == machineId)
        .Select(arg => arg.Id)
        .First();
}
```

**Template Pack Management Features:**
- **Upsert Pattern**: Insert new or update existing packs
- **Template Auto-Creation**: Creates template if it doesn't exist
- **Constraint Handling**: Gracefully handles uniqueness violations
- **Transaction Safety**: All operations within single transaction
- **Error Recovery**: Continues processing after expected constraint violations

---

## 2. Repository.Order.cs - Order-Specific Data Operations

**File Location**: `C:\Cantaloupe\Versioned\main\Src\Aeon\Seed.Aeon.Website\DeliveryFeatures\DeliveryOrderEditFeature\Repository.Order.cs`

### 2.1 Complete Order Loading with Security

```csharp
public static DeliveryOrderRow? LoadDeliveryOrder(int deliveryOrderId)
{
    using var dataAccess = OperatorEntityDataAccess;
    using var dataAccessTransaction = dataAccess.BeginReadUncommittedTransaction();
    return LoadDeliveryOrder(dataAccess, deliveryOrderId);
}

private static DeliveryOrderRow? LoadDeliveryOrder(IOperatorDataAccess dataAccess, int deliveryOrderId)
{
    var userMachineQuery = dataAccess.CreateCurrentUserFiltersRepository().CreateMachineQuery();

    return (
        from order in dataAccess.DeliveryOrderTable.Query
        join machineTimeZone in dataAccess.CreateRepository().CreateMachineTimeZoneQuery() on
            order.MachineId equals machineTimeZone.Machine.Id
        select new { DeliveryOrder = order, machineTimeZone.SystemTimeZoneId })
        .Where(arg =>
            arg.DeliveryOrder.Id == deliveryOrderId &&
            userMachineQuery.Any(machine => machine.Id == arg.DeliveryOrder.MachineId) &&
            !arg.DeliveryOrder.Deleted)
        .Select(arg => new
        {
            Row = new DeliveryOrderRow
            {
                MachineId = arg.DeliveryOrder.MachineId,
                ScheduleDate = arg.DeliveryOrder.ScheduleDate,
                InvoiceDate = arg.DeliveryOrder.InvoiceDate,
                TotalAmountInCents = arg.DeliveryOrder.TotalAmountInCents,
                Note = arg.DeliveryOrder.Note,
                SignatureImageBlobId = arg.DeliveryOrder.SignatureImageBlobId,
                DeliveredUtcDateTime = arg.DeliveryOrder.DeliveredUtcDateTime,
                PhotoAuditImageBlobId = arg.DeliveryOrder.PhotoAuditImageBlobId,
                DeliveredByUserId = arg.DeliveryOrder.DeliveredByUserId,
                MailRequestId = arg.DeliveryOrder.MailRequestId,
                HasMailSendingAttempt = arg.DeliveryOrder.HasMailSendingAttempt,
                ReferenceNumber = arg.DeliveryOrder.ReferenceNumber,
                CreatedByUserId = arg.DeliveryOrder.CreatedByUserId,
                CreatedUtcDateTime = arg.DeliveryOrder.CreatedUtcDateTime,
                CreatedFromRecurringOrder = arg.DeliveryOrder.DeliveryRecurringOrderId.HasValue,
                DeliveryMasterInvoiceId = arg.DeliveryOrder.DeliveryMasterInvoiceId,
                ServiceTicketId = arg.DeliveryOrder.ServiceTicketId,
                SurchargeAmount = arg.DeliveryOrder.SurchargeAmount,
                SurchargeName = arg.DeliveryOrder.SurchargeName,
                SystemTimeZoneId = arg.SystemTimeZoneId,
            },
            arg.DeliveryOrder.WebOrderingStatus,
            arg.DeliveryOrder.CreatorType,
        })
        .AsEnumerable()
        .Select(arg => arg.Row with
        {
            WebOrderingStatus = arg.WebOrderingStatus.MapTo<DeliveryWebOrderingStatus>(),
            CreatorType = arg.CreatorType.MapTo<DeliveryOrderCreatorType>(),
        })
        .SingleOrDefault();
}
```

**Order Loading Security Features:**
- **User Machine Filtering**: Only loads orders for machines user can access
- **Soft Delete Handling**: Excludes deleted orders from results
- **Time Zone Integration**: Includes system time zone for proper date display
- **Complete Data Model**: Loads all order fields needed for UI operations
- **Enum Mapping**: Converts database enums to business model types
- **Null Safety**: Returns null if order doesn't exist or user lacks access

### 2.2 Delivery Point Information Loading

```csharp
internal static DeliveryPointRow LoadDeliveryPoint(int machineId)
{
    using var dataAccess = OperatorEntityDataAccess;
    using var transaction = dataAccess.BeginReadUncommittedTransaction();

    return (
        from customerLocationMachine in dataAccess.CreateRepository().CreateCustomerLocationMachineQuery()
        join branch in dataAccess.BranchTable.Query on
            customerLocationMachine.Customer.BranchId equals branch.Id
        join timeZone in dataAccess.TimeZoneTable.Query on
            branch.TimeZoneId equals timeZone.Id
        join @operator in dataAccess.OperatorTable.Query on
            branch.OperatorId equals @operator.Id
        where customerLocationMachine.Machine.Id == machineId
        select new
        {
            Row = new DeliveryPointRow
            {
                LocationId = customerLocationMachine.Location.Id,
                CustomerId = customerLocationMachine.Customer.Id,
                BranchId = branch.Id,
                SystemTimeZoneId = timeZone.SystemTimeZoneId,
                DeliveryInvoiceTaxDetailEnabled = customerLocationMachine.Location.DeliveryInvoiceTaxDetailEnabled ?? 
                                                 customerLocationMachine.Customer.DeliveryInvoiceTaxDetailEnabled,
                DeliveryPaymentTerm = new DeliveryPaymentTermRow
                {
                    LocationDeliveryPaymentDiscountTermInDays = customerLocationMachine.Location.DeliveryPaymentDiscountTermInDays,
                    LocationDeliveryPaymentDiscountRate = customerLocationMachine.Location.DeliveryPaymentDiscountRate,
                    CustomerDeliveryPaymentDiscountTermInDays = customerLocationMachine.Customer.DeliveryPaymentDiscountTermInDays,
                    CustomerDeliveryPaymentDiscountRate = customerLocationMachine.Customer.DeliveryPaymentDiscountRate,
                },
                DeliveryInvoicePrefix = @operator.DeliveryInvoicePrefix,
            },
            LocationDeliveryPaymentTermType = customerLocationMachine.Location.DeliveryPaymentTermType,
            CustomerDeliveryPaymentTermType = customerLocationMachine.Customer.DeliveryPaymentTermType,
        })
        .AsEnumerable()
        .Select(arg =>
        {
            arg.Row.DeliveryPaymentTerm.LocationDeliveryPaymentTermType = arg.LocationDeliveryPaymentTermType.MapToNullable<DeliveryPaymentTermType>();
            arg.Row.DeliveryPaymentTerm.CustomerDeliveryPaymentTermType = arg.CustomerDeliveryPaymentTermType.MapTo<DeliveryPaymentTermType>();
            return arg.Row;
        })
        .Single();
}
```

**Delivery Point Loading Features:**
- **Hierarchical Data**: Customer → Location → Machine relationship
- **Time Zone Resolution**: Branch-based time zone for proper scheduling
- **Payment Terms**: Location and customer payment discount configurations
- **Tax Configuration**: Tax detail reporting preferences
- **Invoice Formatting**: Operator-specific invoice prefix for formatting
- **Fallback Logic**: Location settings override customer settings where applicable

### 2.3 Configuration Validation Methods

```csharp
internal static bool CheckHasSurchargeConfiguration(int machineId)
{
    using var dataAccess = OperatorEntityDataAccess;
    using var transaction = dataAccess.BeginReadUncommittedTransaction();

    return (
        from deliveryOrderSurchargeHistory in dataAccess.DeliveryOrderSurchargeHistoryTable.Query
        join customerLocationMachine in dataAccess.CreateRepository().CreateCustomerLocationMachineQuery() on
            deliveryOrderSurchargeHistory.DeliveryOrderSurchargeId equals 
            customerLocationMachine.Location.DeliveryOrderSurchargeId ?? customerLocationMachine.Customer.DeliveryOrderSurchargeId
        where
            customerLocationMachine.Machine.Id == machineId &&
            deliveryOrderSurchargeHistory.EndUtcDateTime == Constants.MaxEndUtcDateTime
        select 1)
        .Any();
}

public static int LoadRouteId(int machineId)
{
    using var dataAccess = OperatorEntityDataAccess;
    using var dataAccessTransaction = dataAccess.BeginReadUncommittedTransaction();
    
    return dataAccess.MachineTable.Query
        .Where(arg => arg.Id == machineId)
        .Select(arg => arg.RouteId)
        .Single();
}
```

**Configuration Validation:**
- **Surcharge Detection**: Determines if delivery surcharges are configured
- **Historical Data**: Uses current active surcharge configurations
- **Hierarchy Support**: Checks location or customer level surcharge settings
- **Route Information**: Required for scheduling and delivery planning
- **Performance Optimized**: Single-purpose queries for specific validations

### 2.4 Open Orders Management

```csharp
public static IList<OpenOrderRow> LoadOpenOrders(int? machineId)
{
    using var dataAccess = OperatorEntityDataAccess;
    using var transaction = dataAccess.BeginReadUncommittedTransaction();

    var deliveryOrderQuery = CreateDeliveryOrderQuery(dataAccess);
    return (
        from machine in CreateDeliveryPointMachineQuery(dataAccess, machineId)
        join location in dataAccess.LocationTable.Query on
            machine.LocationId equals location.Id
        join customer in dataAccess.CustomerTable.Query on
            location.CustomerId equals customer.Id
        join branch in dataAccess.BranchTable.Query on
            customer.BranchId equals branch.Id
        join @operator in dataAccess.OperatorTable.Query on
            branch.OperatorId equals @operator.Id
        join deliveryOrder in deliveryOrderQuery on
            machine.Id equals deliveryOrder.MachineId
        where !deliveryOrder.DeliveredUtcDateTime.HasValue
        select new OpenOrderRow
        {
            MachineId = deliveryOrder.MachineId,
            OrderId = deliveryOrder.Id,
            ScheduleDate = deliveryOrder.ScheduleDate,
            DeliveryInvoicePrefix = @operator.DeliveryInvoicePrefix,
        })
        .ToList();
}
```

**Open Orders Features:**
- **Pending Filter**: Only includes non-delivered orders
- **Machine Scoping**: Can filter by specific machine or show all
- **Invoice Formatting**: Includes prefix for proper order number display
- **Comprehensive Context**: Loads full customer/location/branch hierarchy
- **Security Applied**: Automatically filters by user's machine access

This documentation represents Part 4 of the comprehensive technical guide covering repository classes and data access methods with complete implementation details.

**Status: Part 4 Complete - Repository Classes & Data Access Layer Documented**
**Next: Part 5 will cover Order Template and Recurring Order Repository Methods**
