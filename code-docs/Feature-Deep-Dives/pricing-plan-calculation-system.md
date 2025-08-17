# Pricing Plan Calculation System - Complete End-to-End Technical Documentation

## Overview
This document provides comprehensive technical documentation for the Cantaloupe Pricing Plan calculation system, tracing every method call from the initial web request to the final price calculation and return. The system implements a sophisticated hierarchical pricing model with **branch-specific cost calculations**, pack-specific rules, category-based pricing logic, and cost-plus calculations.

## Table of Contents
1. [Complete End-to-End Method Flow](#complete-end-to-end-method-flow)
2. [Branch Cost Resolution System](#branch-cost-resolution-system)
3. [System Architecture Overview](#system-architecture-overview)
4. [Complete User Flow](#complete-user-flow)
5. [Core Calculation Engine](#core-calculation-engine)
6. [Decision Trees & Logic](#decision-trees--logic)
7. [Pricing Hierarchy & Inheritance](#pricing-hierarchy--inheritance)
8. [Pack Filtering & Rules](#pack-filtering--rules)
9. [Integration Points](#integration-points)
10. [Code Examples & Calculations](#code-examples--calculations)
11. [Error Handling & Edge Cases](#error-handling--edge-cases)
12. [Performance Considerations](#performance-considerations)

## Complete End-to-End Method Flow

### Full Call Stack Trace from Web Request to Final Price

```mermaid
sequenceDiagram
    participant Browser as Browser Request
    participant Controller as DeliveryOrderEditController
    participant RepoHelper as RepositoryHelper
    participant Repository as Repository
    participant PackManager as DeliveryOrderTemplatePackManager  
    participant PricingPlan as Delivery.PricingPlan
    participant SharedPP as SharedPricingPlans.PricingPlan
    participant Database as Database

    Browser->>Controller: POST /LoadItem(LoadItemRequestModel)
    Note over Controller: Line 87: public JsonResult LoadItem()

    Controller->>Repository: Repository.DeliveryPointExists(machineId)
    Repository-->>Controller: bool (validation check)
    
    Controller->>Repository: Repository.LoadPricingPlanId(machineId)
    Note over Repository: Queries Machine->Route->PricingPlan relationship
    Repository-->>Controller: int? pricingPlanId

    Controller->>PricingPlan: PricingPlan.Load(connectionInfo, pricingPlanId)
    Note over PricingPlan: Builds complete pricing plan with inheritance
    PricingPlan->>Database: Load pricing plan data + parent chains
    PricingPlan->>Database: Load pack rules dictionary
    PricingPlan->>Database: Load hierarchical category rules
    PricingPlan->>SharedPP: new SharedPricingPlans.PricingPlan(...)
    SharedPP-->>PricingPlan: Initialized pricing engine
    PricingPlan-->>Controller: PricingPlan instance

    Controller->>RepoHelper: RepositoryHelper.LoadMachineBranchId(machineId)
    Note over RepoHelper: CRITICAL: Resolves machine to branch for cost lookup
    RepoHelper->>Database: SELECT route.BranchId FROM Machine JOIN Route
    Database-->>RepoHelper: int branchId
    RepoHelper-->>Controller: branchId

    Controller->>Controller: LoadItem(machineId, itemId, branchId, pricingPlan, ...)
    Note over Controller: Private overload method

    Controller->>Repository: Repository.CreatePacks(machineId, itemId, ...)
    Repository-->>Controller: IList<ItemPacksRow> itemPacks

    Controller->>Repository: Repository.LoadItemCost(branchId, itemId)
    Note over Repository: BRANCH-SPECIFIC cost lookup - KEY DIFFERENCE
    Repository->>Database: LoadItemCosts() with branch filter
    Note over Database: Queries BranchItemCostHistory with branchId AND itemId
    Database-->>Repository: ItemCost with branch-specific cost
    Repository-->>Controller: ItemCost? itemCost

    Controller->>PackManager: deliveryOrderTemplatePackManager.CreateItems(...)
    Note over PackManager: Creates item models with calculated prices

    PackManager->>PackManager: CreateItems() method - Line 126
    Note over PackManager: Joins itemPacks with itemCosts, creates PackModels

    loop For each Pack in Item
        PackManager->>SharedPP: pricingPlan.CalculatePrice(packId, packName, itemId, ...)
        Note over PackManager: Passes ConvertUtilities.CentsToDollars(itemCost?.CostInCents)
        
        SharedPP->>SharedPP: Check pack-specific rules first
        SharedPP->>SharedPP: Check category rules (hierarchical)  
        SharedPP->>SharedPP: Apply cost-plus with BRANCH-SPECIFIC cost
        Note over SharedPP: Final calculation uses branch cost * (1 + rate)
        
        SharedPP-->>PackManager: decimal? calculatedPrice
        PackManager->>PackManager: Create PackModel with Price
    end

    PackManager-->>Controller: List<ItemModel> with priced packs
    Controller-->>Browser: JSON response with calculated prices
```

## Branch Cost Resolution System

### Critical Branch Cost Lookup Flow

The system's pricing accuracy depends on **branch-specific cost resolution**. Here's the complete flow:

#### 1. Machine to Branch Resolution
**Location**: `RepositoryHelper.LoadMachineBranchId`
```csharp
internal static int LoadMachineBranchId(int machineId)
{
    using var dataAccess = OldCurrentIdentityDataAccessCreator.CreateOperatorEntityDataAccess();
    using var dataAccessTransaction = dataAccess.BeginReadUncommittedTransaction();
    return (
        from machine in dataAccess.MachineTable.Query
        join route in dataAccess.RouteTable.Query on
            machine.RouteId equals route.Id
        where machine.Id == machineId
        select route.BranchId)
        .Single();
}
```

#### 2. Branch-Specific Item Cost Loading
**Location**: `Repository.LoadItemCost` → `LoadItemCosts`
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

    // Get the most recent cost date across all branches
    var maxCostDate = dataAccess.BranchItemCostHistoryTable.Query.Max(arg => (DateTime?)arg.CostDate);

    // Filter by SPECIFIC branch and most recent date
    var branchItemCostHistoryQuery = dataAccess.BranchItemCostHistoryTable.Query
        .Where(arg =>
            arg.BranchId == branchId &&          // BRANCH-SPECIFIC FILTER
            arg.CostDate == maxCostDate);

    return (
        from item in itemQuery
        join branchItemCostHistory in branchItemCostHistoryQuery on
            item.Id equals branchItemCostHistory.ItemId into branchItemCostHistoryEntities
        from branchItemCostHistory in branchItemCostHistoryEntities.DefaultIfEmpty()
        let branchCostInCents = (decimal?)branchItemCostHistory.CostInCents
        let costInCents = branchCostInCents ?? item.UnitCostInCents  // Fallback to item default
        where costInCents.HasValue
        select
            new ItemCost
            {
                ItemId = item.Id,
                CostInCents = costInCents.Value,    // BRANCH-SPECIFIC COST
            })
        .ToList();
}
```

#### 3. Cost Priority Logic
The system uses the following cost priority:
1. **Branch-specific cost** from `BranchItemCostHistoryTable` (highest priority)
2. **Item default cost** from `Item.UnitCostInCents` (fallback)

#### 4. Branch Cost in Pricing Calculation
**Location**: `DeliveryOrderTemplatePackManager.CreateItems`
```csharp
Price = pricingPlan?.CalculatePrice(
    pack.Id, pack.Name, itemPack.Item.Id, pack.ItemsCount, itemPack.Item.ItemCategoryId, 
    ConvertUtilities.CentsToDollars(itemCost?.CostInCents),  // BRANCH-SPECIFIC COST PASSED HERE
    pack.IsDefaultForDelivery),
```

### Branch Cost Database Schema

```sql
-- BranchItemCostHistoryTable structure
CREATE TABLE BranchItemCostHistory (
    BranchId INT NOT NULL,           -- Links to specific branch
    ItemId INT NOT NULL,             -- Links to specific item  
    CostInCents DECIMAL NOT NULL,    -- Branch-specific cost in cents
    CostDate DATETIME NOT NULL,      -- Effective date for cost
    PRIMARY KEY (BranchId, ItemId, CostDate)
);

-- Query pattern used by system:
SELECT TOP 1 CostInCents 
FROM BranchItemCostHistory 
WHERE BranchId = @branchId 
  AND ItemId = @itemId 
  AND CostDate = (SELECT MAX(CostDate) FROM BranchItemCostHistory)
ORDER BY CostDate DESC;
```

## System Architecture Overview

The pricing plan system is built on a multi-layered architecture with **branch-aware cost resolution**:

```mermaid
graph TB
    A[Web Request: POST /LoadItem] --> B[DeliveryOrderEditController.LoadItem Line 87]
    B --> C[Repository.LoadPricingPlanId - Get Machine's Plan]
    B --> D[RepositoryHelper.LoadMachineBranchId - BRANCH RESOLUTION]
    B --> E[PricingPlan.Load - Build Complete Plan]
    
    D --> F[Machine → Route → BranchId Query]
    F --> G[Repository.LoadItemCost with BranchId]
    G --> H[BranchItemCostHistoryTable Query]
    H --> I[Branch-Specific Cost Resolution]
    
    E --> J[SharedPricingPlans.PricingPlan Creation]
    J --> K[DeliveryOrderTemplatePackManager.CreateItems]
    K --> L[pricingPlan.CalculatePrice with Branch Cost]
    L --> M[SharedPricingPlans Calculation Engine]
    M --> N[Final Price with Branch-Specific Cost]
```

### Key Components
- **DeliveryOrderEditController**: Web entry point and orchestration
- **RepositoryHelper**: **Branch resolution from machine ID**
- **Repository**: **Branch-specific cost loading**
- **SharedPricingPlans**: Core calculation engine (cross-platform compatible)
- **Delivery.PricingPlan**: Delivery-specific implementation with database loading
- **DeliveryOrderTemplatePackManager**: Pack creation and pricing orchestration

## Complete User Flow

### 1. Web Request Initiation
**Endpoint**: `DeliveryOrderEditController.LoadItem` (Line 87)
**Location**: `C:\Cantaloupe\Versioned\main\Src\Aeon\Seed.Aeon.Website\DeliveryFeatures\DeliveryOrderEditFeature\DeliveryOrderEditController.cs:87`

```csharp
[HttpPost]
public JsonResult LoadItem(LoadItemRequestModel requestModel)
{
    // Step 1: Validate delivery point exists
    if (!Repository.DeliveryPointExists(requestModel.MachineId))
        return JsonEmptyResult();

    // Step 2: Load pricing plan ID for machine
    var pricingPlanId = Repository.LoadPricingPlanId(requestModel.MachineId);
    if (!pricingPlanId.HasValue)
        return JsonEmptyResult();

    // Step 3: Load complete pricing plan with inheritance
    var pricingPlan = PricingPlan.Load(User.GetIdentity().Operator.ConnectionInfo, pricingPlanId.Value);
    if (pricingPlan == null)
        return JsonEmptyResult();

    // Step 4: CRITICAL - Resolve machine to branch for cost lookup
    var branchId = RepositoryHelper.LoadMachineBranchId(requestModel.MachineId);

    // Step 5: Create items with branch-specific pricing
    var item = LoadItem(
        requestModel.MachineId,
        requestModel.ItemId,
        branchId,                      // BRANCH ID PASSED FOR COST LOOKUP
        pricingPlan,
        requestModel.ScheduleDate,
        requestModel.NeedLoadItemHistory,
        loadOnlyInvoiceOnlyItem: false);

    return item == null ? JsonEmptyResult() : Json(item);
}
```

### 2. Private LoadItem Method - The Core Logic
**Location**: Same file, private method

```csharp
private ItemModel? LoadItem(
    int machineId,
    int itemId,
    int branchId,        // BRANCH ID FOR COST RESOLUTION
    PricingPlan pricingPlan,
    DateTime? itemHistoryEndDate,
    bool needLoadItemHistory,
    bool loadOnlyInvoiceOnlyItem)
{
    // Load item packs and filter by pricing plan allowance
    var itemPacks = Repository.CreatePacks(machineId, itemId, CanOrderInvoiceOnlyItem(), loadOnlyInvoiceOnlyItem);

    var allowedItemPacks = itemPacks.SelectToList(
        arg =>
            new ItemPacksRow
            {
                Item = arg.Item,
                Packs = arg.Packs
                    .Where(pack => pack.IsPackEnabled && pricingPlan.CheckPackAllowed(pack, arg.Item))
                    .ToList(),
            });
    
    // CRITICAL: Load branch-specific item cost
    var itemCost = Repository.LoadItemCost(branchId, itemId);

    // Create items with pricing using branch-specific cost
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

### 3. Pricing Plan Loading & Hierarchy Resolution
**Location**: `C:\Cantaloupe\Versioned\main\Src\Common\Delivery\PricingPlan.cs`

```csharp
public static PricingPlan Load(IConnectionInfo connectionInfo, int pricingPlanId)
{
    // Load effective date for pricing plan
    var effectiveUtcDateTime = LoadLastPricingPlanChangeUtcDateTime(connectionInfo, pricingPlanId);
    
    // Load base pricing plan data
    var pricingPlanRow = LoadPricingPlanRow(connectionInfo, pricingPlanId, effectiveUtcDateTime);
    
    // Build complete inheritance chain
    var hierarchicallyOrderedItemCategoryRules = CreateHierarchicallyOrderedItemCategoryRules(
        connectionInfo, pricingPlanRow, effectiveUtcDateTime);
    
    // Load pack-specific rules
    var packIdPackRulesDictionary = LoadPackRules(connectionInfo, pricingPlanId, effectiveUtcDateTime)
        .ToDictionary(arg => arg.ItemId, arg => arg as IPackRule);
    
    // Create SharedPricingPlans instance with all rules
    return new SharedPricingPlans.PricingPlan(
        pricingPlanRow.CostPlusRate ?? 0m,
        (SharedPricingPlans.PricingPlanPackFilterType)pricingPlanRow.PackFilterType,
        packIdPackRulesDictionary,
        hierarchicallyOrderedItemCategoryRules,
        itemIdPacksDictionaryLoader,
        invoiceOnlyItemIdsLoader);
}
```

### 4. Item Model Creation with Branch-Specific Pricing
**Location**: `C:\Cantaloupe\Versioned\main\Src\Aeon\Seed.Aeon.Website\DeliveryFeatures\DeliveryCommon\DeliveryOrderTemplatePackManager.cs:126`

```csharp
internal List<ItemModel> CreateItems(
    int machineId,
    IEnumerable<ItemPacksRow> itemPackRows,
    IEnumerable<ItemCost> itemCosts,      // BRANCH-SPECIFIC COSTS
    PricingPlan? pricingPlan,
    DateTime? itemHistoryEndDate,
    bool needLoadItemHistory)
{
    return (
        from itemPack in itemPackRows
        join itemCost in itemCosts on
            itemPack.Item.Id equals itemCost.ItemId into itemCostEntities
        from itemCost in itemCostEntities.DefaultIfEmpty()
        let defaultPack = itemPack.Packs.FirstOrDefault(arg => arg.IsDefaultForDelivery) 
            ?? itemPack.Packs.OrderByDescending(arg => arg.ItemsCount).FirstOrDefault()
        let itemHistoryEnumerable = needLoadItemHistory
            ? Repository.LoadItemHistories(machineId, itemPack.Item.Id, itemHistoryEndDate).AsEnumerable()
            : Array.Empty<ItemHistory>()
        select
            new ItemModel
            {
                Id = itemPack.Item.Id,
                Caption = databaseDrivenDataTranslator.CreateItemTitle(itemPack.Item.ProductCode, itemPack.Item.Name),
                OrderedPacks = itemPack.Packs
                    .OrderBy(pack => pack.ItemsCount)
                    .ThenByCaseInsensitive(pack => pack.Name)
                    .SelectToList(
                        pack =>
                            new PackModel
                            {
                                Id = pack.Id,
                                ItemsCount = pack.ItemsCount,
                                Caption = databaseDrivenDataTranslator.CreatePackTitle(pack.Name, pack.ItemsCount),
                                // CRITICAL: Price calculation with branch-specific cost
                                Price = pricingPlan?.CalculatePrice(
                                    pack.Id, pack.Name, itemPack.Item.Id, pack.ItemsCount, 
                                    itemPack.Item.ItemCategoryId, 
                                    ConvertUtilities.CentsToDollars(itemCost?.CostInCents),  // BRANCH COST
                                    pack.IsDefaultForDelivery),
                                IsEach = pack.ItemsCount == Data.OperatorSchema.Entities.Pack.EachItemsCount,
                                IsDefault = pack == defaultPack,
                                Par = pack.Par,
                                Name = pack.Name,
                            }),
                Histories = ConvertItemHistories(itemHistoryEnumerable),
            })
        .ToList();
}
```

## Core Calculation Engine

### Main Calculation Logic - Complete Implementation
**Location**: `SharedPricingPlans.PricingPlan.CalculatePrice`

```csharp
public decimal? CalculatePrice(
    int packId,
    string packName,
    int itemId,
    int packItemsCount,
    int? itemCategoryId,
    decimal? cost,              // BRANCH-SPECIFIC COST PASSED HERE
    bool isDefaultForDelivery)
{
    // PRIORITY 1: Check pack-specific rules (highest priority)
    var packRule = PackIdPackRulesDictionary.GetValue(packId);
    if (packRule != null)
    {
        if (packRule.Price.HasValue)
            return packRule.Price.Value;  // Fixed price override
        return RoundPrice(CalculateCostPlusRatePackPrice(cost, packRule.CostPlusRate!.Value, itemId) * packItemsCount);
    }

    // PRIORITY 2: Smallest pack rule calculation for same item
    var smallestPackRuleEnumerable = CreateSmallestPackRuleEnumerable(
        PackIdPackRulesDictionary.Values
            .Where(arg => arg.ItemId == itemId)
            .Select(arg => new PackRule { 
                ItemsCount = arg.ItemsCount, 
                CostPlusRate = arg.CostPlusRate, 
                Price = arg.Price 
            }));
    
    if (smallestPackRuleEnumerable != null)
        return CalculateSmallestPackPrice(itemId, cost, packItemsCount, smallestPackRuleEnumerable);

    // PRIORITY 3: Category rules (hierarchical order)
    if (itemCategoryId.HasValue && HierarchicallyOrderedItemCategoryRules.Any())
    {
        var itemCategoryRule = FindItemCategoryRule(itemCategoryId.Value, packName, isDefaultForDelivery);
        if (itemCategoryRule != null)
        {
            if (itemCategoryRule.Price.HasValue)
                return itemCategoryRule.Price.Value;  // Fixed category price
            return RoundPrice(CalculateCostPlusRatePackPrice(cost, itemCategoryRule.CostPlusRate!.Value, itemId) * packItemsCount);
        }

        // Check category-specific pack rules
        var itemCategoryPackRuleEnumerable = HierarchicallyOrderedItemCategoryRules
            .Where(arg =>
                arg.ItemCategoryId == itemCategoryId.Value &&
                arg.Price.HasValue &&
                arg.PackType == PricingPlanItemCategoryRulePackType.SpecificPack)
            .Join(
                itemIdPacksDictionaryLazy.Value.GetValue(itemId) ?? new List<Pack>(),
                arg => arg.DefaultPackTypeName,
                arg => arg.Name,
                (itemRule, pack) => new PackRule { 
                    ItemsCount = pack.ItemsCount, 
                    CostPlusRate = itemRule.CostPlusRate, 
                    Price = itemRule.Price 
                },
                StringComparer.OrdinalIgnoreCase);
                
        var smallestCategoryPackRuleEnumerable = CreateSmallestPackRuleEnumerable(itemCategoryPackRuleEnumerable);
        if (smallestCategoryPackRuleEnumerable != null)
            return CalculateSmallestPackPrice(itemId, cost, packItemsCount, smallestCategoryPackRuleEnumerable);
    }

    // PRIORITY 4: Default cost-plus calculation (lowest priority)
    return RoundPrice(CalculateCostPlusRatePackPrice(cost, CostPlusRate, itemId) * packItemsCount);
}
```

### Smallest Pack Price Calculation Logic
**Location**: `SharedPricingPlans.PricingPlan.CalculateSmallestPackPrice`

```csharp
private decimal? CalculateSmallestPackPrice(
    int itemId,
    decimal? cost,
    int packItemsCount,
    IEnumerable<PackRule> smallestPackRuleEnumerable)
{
    var calculatedSmallestPackPrice = (decimal?)null;
    
    // Find the highest price among smallest pack rules
    foreach (var smallestPackRule in smallestPackRuleEnumerable.OrderBy(arg => arg.Price).ThenBy(arg => arg.CostPlusRate))
    {
        var smallestPackEachPrice = smallestPackRule.Price.HasValue
            ? smallestPackRule.Price.Value / smallestPackRule.ItemsCount  // Per-unit price
            : CalculateCostPlusRatePackPrice(cost, smallestPackRule.CostPlusRate!.Value, itemId);
            
        if (!calculatedSmallestPackPrice.HasValue || calculatedSmallestPackPrice.Value < smallestPackEachPrice)
            calculatedSmallestPackPrice = smallestPackEachPrice;
    }

    // Round to 5 digits for consistency, then multiply by pack size
    return calculatedSmallestPackPrice.HasValue
        ? RoundPrice((decimal?)(Math.Round(calculatedSmallestPackPrice.Value, 5) * packItemsCount))
        : null;
}
```

### Cost-Plus Rate Calculation with Branch Cost
```csharp
private decimal? CalculateCostPlusRatePackPrice(decimal? cost, decimal costPlusRate, int itemId)
{
    // Handle invoice-only items (always return cost without markup)
    if (invoiceOnlyItemIdsLazy.Value.Contains(itemId))
        return cost;
    
    // Standard cost-plus calculation with BRANCH-SPECIFIC COST
    return (costPlusRate + 1m) * cost;  // cost * (1 + rate)
}

private static decimal? RoundPrice(decimal? price) => 
    price.HasValue ? Math.Round(price.Value, 2) : null;
```

### Category Rule Matching Logic
```csharp
private IItemCategoryRule? FindItemCategoryRule(
    int itemCategoryId,
    string packName,
    bool isDefaultForDelivery)
{
    var searchKey = new ItemCategoryRuleSearchKey(itemCategoryId, packName, isDefaultForDelivery);

    // Check memoization cache first
    if (itemCategoryRuleMemoizationDictionary.TryGetValue(searchKey, out var memoizedRule))
        return memoizedRule;

    // Find matching rule with priority order
    var foundRule = HierarchicallyOrderedItemCategoryRules
        .Where(rule => CheckItemCategoryRuleMatches(rule, itemCategoryId, packName, isDefaultForDelivery))
        .GroupBy(arg => arg.PricingPlanId)  // Group by pricing plan (inheritance)
        .FirstOrDefault()                   // Take highest priority plan
        ?.OrderBy(arg => arg.PackType)      // Order by pack type specificity
        .FirstOrDefault();

    // Cache result for performance
    itemCategoryRuleMemoizationDictionary.Add(searchKey, foundRule!);
    return foundRule;
}

private static bool CheckItemCategoryRuleMatches(
    IItemCategoryRule itemCategoryRule,
    int itemCategoryId,
    string packName,
    bool isDefaultForDelivery)
{
    if (itemCategoryRule.ItemCategoryId != itemCategoryId)
        return false;

    return itemCategoryRule.PackType switch
    {
        PricingPlanItemCategoryRulePackType.AnyPack => true,
        PricingPlanItemCategoryRulePackType.SpecificPack => 
            itemCategoryRule.DefaultPackTypeName.EqualsCaseInsensitive(packName),
        PricingPlanItemCategoryRulePackType.DefaulForDeliveryPack => 
            isDefaultForDelivery,
        _ => throw ExceptionUtilities.CreateUnknownValue(itemCategoryRule.PackType)
    };
}
```

### Pack Allowance Check with Branch Context
```csharp
public bool CheckPackAllowed(
    int packId,
    string packName,
    int itemId,
    int packItemsCount,
    int? itemCategoryId,
    bool isDefaultForDelivery)
{
    const int EachPackItemsCount = 1;

    switch (PackFilterType)
    {
        case PricingPlanPackFilterType.AnyPack:
            return true;  // All packs allowed
            
        case PricingPlanPackFilterType.OnlyWithOverride:
        case PricingPlanPackFilterType.AnyPackButNotEachWithoutOverride:
            // Allow non-each packs if filter allows
            if (PackFilterType == PricingPlanPackFilterType.AnyPackButNotEachWithoutOverride 
                && packItemsCount != EachPackItemsCount)
                return true;
                
            // Check for pack-specific rules
            if (PackIdPackRulesDictionary.ContainsKey(packId))
                return true;
                
            // Check for category rules
            if (itemCategoryId.HasValue && 
                FindItemCategoryRule(itemCategoryId.Value, packName, isDefaultForDelivery) != null)
                return true;
                
            // Allow invoice-only items
            return invoiceOnlyItemIdsLazy.Value.Contains(itemId);
            
        default:
            throw ExceptionUtilities.CreateUnknownValue(PackFilterType);
    }
}
```

## Decision Trees & Logic

### Pack Allowance Decision Tree
```mermaid
graph TD
    A[CheckPackAllowed Called] --> B{Filter Type?}
    B -->|AnyPack| C[Always Allow - Return True]
    B -->|AnyPackButNotEachWithoutOverride| D{Pack is 'Each'?}
    B -->|OnlyWithOverride| E{Has Pack Rule Override?}
    D -->|Yes| F{Has Pack Rule?}
    D -->|No| C
    F -->|Yes| C
    F -->|No| G[Block - Return False]
    E -->|Yes| C
    E -->|No| G
```

### Price Calculation Priority Hierarchy
```mermaid
graph TD
    A[CalculatePrice Start] --> B{Pack-Specific Rule Exists?}
    B -->|Yes| C{Rule Has Fixed Price?}
    B -->|No| D[Check Category Rules]
    C -->|Yes| E[Return Fixed Price]
    C -->|No| F{Rule Has Cost-Plus Rate?}
    F -->|Yes| G[Calculate Cost-Plus with Pack Rate]
    F -->|No| D
    D --> H{Category Rule Matches?}
    H -->|Yes| I{Category Rule Has Fixed Price?}
    H -->|No| J[Use Default Cost-Plus Rate]
    I -->|Yes| K[Return Category Fixed Price]
    I -->|No| L{Category Rule Has Cost-Plus?}
    L -->|Yes| M[Calculate Cost-Plus with Category Rate]
    L -->|No| J
    G --> N[Return Calculated Price]
    M --> N
    J --> O[Calculate with Default Rate]
    O --> N
    E --> N
    K --> N
```

### Category Rule Matching Logic
```csharp
private bool CheckItemCategoryRulePackMatch(IItemCategoryRule itemCategoryRule, 
    int packId, string packName, bool isDefaultForDelivery)
{
    return itemCategoryRule.PackType switch
    {
        PricingPlanItemCategoryRulePackType.SpecificPack => 
            string.Equals(packName, itemCategoryRule.DefaultPackTypeName, StringComparison.OrdinalIgnoreCase),
            
        PricingPlanItemCategoryRulePackType.DefaulForDeliveryPack => 
            isDefaultForDelivery,
            
        PricingPlanItemCategoryRulePackType.AnyPack => 
            true,
            
        _ => false
    };
}
```

## Pricing Hierarchy & Inheritance

### Inheritance Chain Resolution
**Location**: `Delivery.PricingPlan.CreateHierarchicallyOrderedItemCategoryRules`

```csharp
private static List<IItemCategoryRule> CreateHierarchicallyOrderedItemCategoryRules(
    IConnectionInfo connectionInfo, PricingPlanHistoryRow pricingPlanRow, DateTime effectiveUtcDateTime)
{
    var result = new List<IItemCategoryRule>();
    
    // Add current pricing plan rules first (highest priority)
    result.AddRange(LoadItemCategoryRules(connectionInfo, pricingPlanRow.Id, effectiveUtcDateTime));
    
    // Traverse inheritance chain
    var currentPricingPlan = pricingPlanRow;
    while (currentPricingPlan.ParentPricingPlanId.HasValue)
    {
        var parentPricingPlan = LoadPricingPlanRow(connectionInfo, 
            currentPricingPlan.ParentPricingPlanId.Value, effectiveUtcDateTime);
            
        // Add parent rules (lower priority)
        result.AddRange(LoadItemCategoryRules(connectionInfo, 
            parentPricingPlan.Id, effectiveUtcDateTime));
            
        currentPricingPlan = parentPricingPlan;
    }
    
    return result;
}
```

### Inheritance Priority Rules
1. **Pack Rules**: Highest priority, always override everything
2. **Current Plan Category Rules**: Higher priority than parent rules
3. **Parent Plan Category Rules**: Inherited in hierarchical order
4. **Default Cost-Plus Rate**: Lowest priority fallback

## Pack Filtering & Rules

### Filter Type Definitions
**Location**: `SharedPricingPlans.PricingPlanPackFilterType.cs`

```csharp
public enum PricingPlanPackFilterType
{
    AnyPack = 0,                           // Allow all packs
    AnyPackButNotEachWithoutOverride = 1,  // Allow all except 'Each' without specific rule
    OnlyWithOverride = 2                   // Only allow packs with explicit rules
}
```

### Pack Rule Interface
**Location**: `SharedPricingPlans.IPackRule.cs`

```csharp
public interface IPackRule
{
    int ItemId { get; }          // Item identifier
    int ItemsCount { get; }      // Number of items in pack
    decimal? CostPlusRate { get; } // Optional cost-plus multiplier
    decimal? Price { get; }      // Optional fixed price
}
```

### Category Rule Interface
**Location**: `SharedPricingPlans.IItemCategoryRule.cs`

```csharp
public interface IItemCategoryRule
{
    int ItemCategoryId { get; }                    // Category identifier
    PricingPlanItemCategoryRulePackType PackType { get; } // Pack matching type
    string? DefaultPackTypeName { get; }           // Pack name for specific matching
    decimal? CostPlusRate { get; }                // Optional cost-plus multiplier
    decimal? Price { get; }                       // Optional fixed price
    int PricingPlanId { get; }                    // Owning pricing plan
}
```

## Integration Points

### Controller Integration
**File**: `DeliveryOrderEditController.cs`
- **Method**: `LoadItem` - Primary entry point for item loading with pricing
- **Responsibility**: Orchestrates pricing plan loading and item creation

### Pack Manager Integration
**File**: `DeliveryOrderTemplatePackManager.cs`
- **Method**: `CreateItems` - Creates item models with calculated prices
- **Method**: `CreateOrderPacksForOrderTemplate` - Template-specific pack creation

### Repository Integration
**File**: `DeliveryOrderEditFeature.Repository.cs`
- **Method**: `LoadPricingPlanId` - Retrieves pricing plan ID for machine
- **Method**: `CreateItemPackQuery` - Builds pack data queries

## Code Examples & Calculations

### Complete End-to-End Example: Branch-Specific Pricing

#### Scenario Setup
- **Machine ID**: 1001 (Chicago Branch)
- **Item**: Coca-Cola 12oz Can
- **Item ID**: 5001
- **Branch**: Chicago (ID: 10)
- **Default Cost**: $1.20 (Item.UnitCostInCents = 120)
- **Chicago Branch Cost**: $1.35 (BranchItemCostHistory = 135 cents)
- **Cost-Plus Rate**: 25% (0.25)

#### Step-by-Step Execution

**1. Machine to Branch Resolution**
```csharp
// RepositoryHelper.LoadMachineBranchId(1001)
SELECT route.BranchId 
FROM Machine m
JOIN Route r ON m.RouteId = r.Id 
WHERE m.Id = 1001
-- Result: BranchId = 10 (Chicago)
```

**2. Branch-Specific Cost Loading**
```csharp
// Repository.LoadItemCost(branchId: 10, itemId: 5001)
SELECT TOP 1 bich.CostInCents
FROM BranchItemCostHistory bich
WHERE bich.BranchId = 10 
  AND bich.ItemId = 5001
  AND bich.CostDate = (SELECT MAX(CostDate) FROM BranchItemCostHistory)
-- Result: 135 cents ($1.35) - CHICAGO-SPECIFIC COST

-- If no branch cost exists, falls back to:
SELECT i.UnitCostInCents FROM Item i WHERE i.Id = 5001
-- Fallback: 120 cents ($1.20)
```

**3. Price Calculation with Branch Cost**
```csharp
// pricingPlan.CalculatePrice() called with:
decimal? branchCost = 1.35m;  // Chicago-specific cost
decimal costPlusRate = 0.25m; // 25% markup

// Final calculation:
decimal finalPrice = branchCost * (1 + costPlusRate);
// = $1.35 * 1.25 = $1.6875
// Rounded: $1.69
```

#### Cost Comparison by Branch

| Branch | Item Cost | Cost+25% | Final Price |
|--------|-----------|----------|-------------|
| Chicago (10) | $1.35 | $1.35 × 1.25 | **$1.69** |
| New York (20) | $1.45 | $1.45 × 1.25 | **$1.81** |
| Default | $1.20 | $1.20 × 1.25 | **$1.50** |

### Example 2: Pack Rule Override with Branch Cost
```csharp
// Scenario: 6-pack with pack-specific rule
var packRule = new PackRule 
{
    ItemId = 5001,
    ItemsCount = 6,
    CostPlusRate = 0.30m  // 30% markup override for 6-packs
};

// Chicago branch cost: $1.35
// Calculation: $1.35 * 1.30 = $1.755 per unit
// For 6-pack: $1.755 * 6 = $10.53
```

### Example 3: Category Rule with Branch Cost
```csharp
// Category rule for "Beverages" category
var categoryRule = new ItemCategoryRule
{
    ItemCategoryId = 3,  // Beverages
    PackType = PricingPlanItemCategoryRulePackType.DefaulForDeliveryPack,
    CostPlusRate = 0.35m  // 35% markup for default beverage packs
};

// Chicago branch cost: $1.35
// Category calculation: $1.35 * 1.35 = $1.8225
// Rounded: $1.82
```

### Example 4: Invoice-Only Item Handling
```csharp
// Invoice-only items always return cost without markup
private decimal? CalculateCostPlusRatePackPrice(decimal? cost, decimal costPlusRate, int itemId)
{
    if (invoiceOnlyItemIdsLazy.Value.Contains(itemId))
        return cost;  // Return $1.35 (branch cost) without markup
    
    return (costPlusRate + 1m) * cost;  // Normal calculation
}
```

### Example 5: Multi-Branch Cost Scenario
```csharp
// Same item, different branches in same request
public class MultiBranchPricingExample
{
    public void CalculatePricesForDifferentMachines()
    {
        var requests = new[]
        {
            new { MachineId = 1001, ExpectedBranch = "Chicago", ExpectedCost = 1.35m },
            new { MachineId = 2001, ExpectedBranch = "New York", ExpectedCost = 1.45m },
            new { MachineId = 3001, ExpectedBranch = "Atlanta", ExpectedCost = 1.25m }
        };

        foreach (var request in requests)
        {
            // Each request follows the same flow but gets different branch costs
            var branchId = RepositoryHelper.LoadMachineBranchId(request.MachineId);
            var itemCost = Repository.LoadItemCost(branchId, itemId: 5001);
            var finalPrice = itemCost * 1.25m; // 25% markup
            
            Console.WriteLine($"Machine {request.MachineId} ({request.ExpectedBranch}): " +
                            $"Cost ${itemCost:F2} → Price ${finalPrice:F2}");
        }
    }
}
```

### Example 6: Fallback Cost Logic
```csharp
// Branch cost loading with fallback
private static List<ItemCost> LoadItemCosts(int branchId, Func<IOperatorDataAccess, IQueryable<Item>> createItemQuery)
{
    return (
        from item in itemQuery
        join branchItemCostHistory in branchItemCostHistoryQuery on
            item.Id equals branchItemCostHistory.ItemId into branchCostEntities
        from branchCost in branchCostEntities.DefaultIfEmpty()
        let branchCostInCents = (decimal?)branchCost.CostInCents
        let finalCostInCents = branchCostInCents ?? item.UnitCostInCents  // FALLBACK LOGIC
        where finalCostInCents.HasValue
        select new ItemCost
        {
            ItemId = item.Id,
            CostInCents = finalCostInCents.Value,  // Branch cost OR default cost
        })
        .ToList();
}

// Example outcomes:
// - Item with branch cost: Uses 135 cents (branch-specific)
// - Item without branch cost: Uses 120 cents (item default)
```

### Example 7: Real-World Pricing Calculation Flow
```csharp
// Complete method call trace for Machine 1001, Item 5001
public decimal CalculateRealWorldExample()
{
    // 1. Web request: LoadItem(machineId: 1001, itemId: 5001)
    var machineId = 1001;
    var itemId = 5001;
    
    // 2. Load pricing plan
    var pricingPlanId = Repository.LoadPricingPlanId(machineId);  // Returns: 100
    var pricingPlan = PricingPlan.Load(connectionInfo, pricingPlanId);
    
    // 3. Resolve branch
    var branchId = RepositoryHelper.LoadMachineBranchId(machineId);  // Returns: 10 (Chicago)
    
    // 4. Load branch-specific cost
    var itemCost = Repository.LoadItemCost(branchId, itemId);  // Returns: $1.35
    
    // 5. Calculate price
    var packId = 2001;  // 12oz Can pack
    var packName = "12oz Can";
    var packItemsCount = 1;
    var itemCategoryId = 3;  // Beverages
    var isDefaultForDelivery = true;
    
    var finalPrice = pricingPlan.CalculatePrice(
        packId, packName, itemId, packItemsCount, itemCategoryId, 
        1.35m,  // CHICAGO BRANCH COST
        isDefaultForDelivery);
    
    // Result: $1.69 (Chicago-specific price)
    return finalPrice.Value;
}
```

## Error Handling & Edge Cases

### Null Cost Handling
```csharp
private decimal? CalculateCostPlusRatePackPrice(decimal? itemCost, decimal costPlusRate)
{
    if (!itemCost.HasValue)
        return null; // Cannot calculate without cost
    
    if (invoiceOnlyItemIdsLoader().Contains(itemId))
        return RoundPrice(0m); // Invoice-only items are free
    
    return RoundPrice(itemCost.Value * (1 + costPlusRate));
}
```

### Missing Pricing Plan
```csharp
// In DeliveryOrderTemplatePackManager.CreateOrderPacksForOrderTemplate
if (!pricingPlanId.HasValue)
    throw new UserFriendlyException(localizationResources.PricingPlanNotFound);
```

### Division by Zero Protection
```csharp
// Cost-plus rates are additive, not multiplicative for division
// Rate of 0.25 means 25% markup, calculated as cost * 1.25
// No division by zero risk in this calculation model
```

## Performance Considerations

### Lazy Loading
```csharp
// Pack dictionary and invoice-only items loaded on demand
private readonly Func<IDictionary<int, List<Pack>>> itemIdPacksDictionaryLoader;
private readonly Func<List<int>> invoiceOnlyItemIdsLoader;
```

### Caching Strategy
- Pricing plan data loaded once per request
- Category rules cached in hierarchical order
- Pack rules stored in dictionary for O(1) lookup

### Database Query Optimization
```csharp
// Single query loads all necessary data
private static IQueryable<ItemPackRow> CreateItemPackQuery(IOperatorDataAccess dataAccess, int machineId)
{
    return from pack in dataAccess.PackTable.Query
           join item in dataAccess.ItemTable.Query on pack.ItemId equals item.Id
           join deliveryOrderTemplatePack in CreateDeliveryOrderTemplatePackQuery(dataAccess, machineId) 
               on pack.Id equals deliveryOrderTemplatePack.PackId into joinedEntities
           from deliveryOrderTemplatePack in joinedEntities.DefaultIfEmpty()
           select new ItemPackRow { /* mapped data */ };
}
```

## Summary

The Cantaloupe Pricing Plan system implements a sophisticated, **branch-aware** hierarchical pricing model that supports:

### Key Architectural Features

- **Branch-Specific Cost Resolution**: Each machine resolves to a specific branch via the Machine → Route → Branch relationship, ensuring costs reflect local market conditions
- **Multi-level inheritance** with parent pricing plan chains
- **Flexible pack filtering** with three distinct strategies (AnyPack, AnyPackButNotEachWithoutOverride, OnlyWithOverride)
- **Rule-based pricing** with pack-specific and category-based overrides
- **Cost-plus calculations** with configurable rates applied to branch-specific costs
- **Special handling** for invoice-only items and 'Each' packs
- **Performance optimization** through lazy loading, caching, and memoization

### Critical Branch Cost Flow

1. **Machine Resolution**: `RepositoryHelper.LoadMachineBranchId(machineId)` → BranchId
2. **Cost Lookup**: `Repository.LoadItemCost(branchId, itemId)` → Branch-specific cost
3. **Price Calculation**: Cost-plus formula applied to **branch-specific cost**
4. **Fallback Logic**: Branch cost → Item default cost if no branch cost exists

### Calculation Priority Hierarchy

1. **Pack-Specific Rules**: Highest priority, always override everything else
2. **Smallest Pack Rules**: Cross-pack calculations for same item
3. **Category Rules**: Hierarchical evaluation with inheritance
4. **Default Cost-Plus**: Applied to **branch-specific cost** as fallback

### Why Branch Costs Matter

The branch cost system ensures that:
- **Regional pricing reflects local costs** (Chicago: $1.35 vs New York: $1.45)
- **Consistent markup percentages** across different branches
- **Accurate profit margins** based on actual procurement costs
- **Scalable multi-location operations** with location-specific economics

### Complete Method Call Chain

```
POST /LoadItem
└── DeliveryOrderEditController.LoadItem() [Line 87]
    ├── Repository.LoadPricingPlanId(machineId)
    ├── PricingPlan.Load(connectionInfo, pricingPlanId)
    ├── RepositoryHelper.LoadMachineBranchId(machineId) ⭐ BRANCH RESOLUTION
    └── LoadItem(machineId, itemId, branchId, pricingPlan, ...)
        ├── Repository.CreatePacks(machineId, itemId, ...)
        ├── Repository.LoadItemCost(branchId, itemId) ⭐ BRANCH-SPECIFIC COST
        └── DeliveryOrderTemplatePackManager.CreateItems(...)
            └── pricingPlan.CalculatePrice(..., branchSpecificCost, ...)
                └── SharedPricingPlans calculation with branch cost ⭐ FINAL CALCULATION
```

### Performance Optimizations

- **Lazy loading** of pack dictionaries and invoice-only item lists
- **Memoization** of category rule lookups
- **Single database queries** for cost resolution
- **Hierarchical rule caching** for inheritance chains

The system maintains clear separation of concerns with SharedPricingPlans providing cross-platform calculation logic, while Delivery.PricingPlan handles database integration and web controllers orchestrate the complete **branch-aware** user experience.
