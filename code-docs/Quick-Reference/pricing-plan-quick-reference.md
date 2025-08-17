# Pricing Plan System - Quick Reference Guide

## Overview
This is a quick reference guide for developers working with the Cantaloupe Pricing Plan calculation system. It provides essential code snippets, common patterns, and troubleshooting information for immediate use.

## Key Files & Locations

### Core Engine
- **SharedPricingPlans.PricingPlan**: `C:\Cantaloupe\Versioned\main\Src\Common\Delivery\SharedPricingPlans\PricingPlan.cs`
- **Delivery.PricingPlan**: `C:\Cantaloupe\Versioned\main\Src\Common\Delivery\PricingPlan.cs`

### Web Integration
- **DeliveryOrderEditController**: `C:\Cantaloupe\Versioned\main\Src\Aeon\Seed.Aeon.Website\DeliveryFeatures\DeliveryOrderEditFeature\DeliveryOrderEditController.cs:87`
- **DeliveryOrderTemplatePackManager**: `C:\Cantaloupe\Versioned\main\Src\Aeon\Seed.Aeon.Website\DeliveryFeatures\DeliveryCommon\DeliveryOrderTemplatePackManager.cs`

### Interfaces & Enums
- **IPackRule**: `C:\Cantaloupe\Versioned\main\Src\Common\Delivery\SharedPricingPlans\IPackRule.cs`
- **IItemCategoryRule**: `C:\Cantaloupe\Versioned\main\Src\Common\Delivery\SharedPricingPlans\IItemCategoryRule.cs`
- **PricingPlanPackFilterType**: `C:\Cantaloupe\Versioned\main\Src\Common\Delivery\SharedPricingPlans\PricingPlanPackFilterType.cs`

## Essential Code Patterns

### 1. Loading a Pricing Plan
```csharp
// Standard pricing plan loading
int? pricingPlanId = Repository.LoadPricingPlanId(machineId);
if (!pricingPlanId.HasValue)
    throw new UserFriendlyException(localizationResources.PricingPlanNotFound);

var pricingPlan = PricingPlan.Load(userIdentity.Operator.ConnectionInfo, pricingPlanId.Value);
```

### 2. Calculating a Price
```csharp
// Calculate price for a specific pack
decimal? calculatedPrice = pricingPlan.CalculatePrice(
    packId: pack.Id,
    packName: pack.Name,
    itemId: item.Id,
    packItemsCount: pack.ItemsCount,
    itemCategoryId: item.ItemCategoryId,
    itemCost: ConvertUtilities.CentsToDollars(itemCost?.CostInCents),
    isDefaultForDelivery: pack.IsDefaultForDelivery
);
```

### 3. Checking Pack Allowance
```csharp
// Check if pack is allowed based on filter rules
bool isPackAllowed = pricingPlan.CheckPackAllowed(
    packId: pack.Id,
    packName: pack.Name,
    itemId: item.Id,
    packItemsCount: pack.ItemsCount,
    itemCategoryId: item.ItemCategoryId,
    itemCost: itemCost,
    isDefaultForDelivery: pack.IsDefaultForDelivery
);
```

### 4. Creating Pricing Plan Instance
```csharp
// Create SharedPricingPlans instance (usually done by Delivery.PricingPlan.Load)
var pricingPlan = new SharedPricingPlans.PricingPlan(
    costPlusRate: 0.25m, // 25% markup
    packFilterType: SharedPricingPlans.PricingPlanPackFilterType.AnyPack,
    packIdPackRulesDictionary: packRules,
    hierarchicallyOrderedItemCategoryRules: categoryRules,
    itemIdPacksDictionaryLoader: () => LoadItemPacks(),
    invoiceOnlyItemIdsLoader: () => LoadInvoiceOnlyItems()
);
```

## Common Calculation Scenarios

### Cost-Plus Calculation
```csharp
// Basic cost-plus: cost × (1 + rate)
decimal itemCost = 1.50m;
decimal costPlusRate = 0.25m; // 25%
decimal finalPrice = Math.Round(itemCost * (1 + costPlusRate), 2); // $1.88
```

### Pack Rule Override
```csharp
// Pack-specific rules override everything else
var packRule = new PackRule 
{
    ItemId = packId,
    ItemsCount = 12,
    Price = 2.99m // Fixed price - ignores cost-plus
};
// Result: Always $2.99 regardless of item cost
```

### Category Rule Examples
```csharp
// Category rule for "Beverages" - default packs only
var categoryRule = new ItemCategoryRule
{
    ItemCategoryId = 3, // Beverages
    PackType = PricingPlanItemCategoryRulePackType.DefaulForDeliveryPack,
    CostPlusRate = 0.30m // 30% markup for default beverage packs
};
```

## Filter Type Quick Reference

### AnyPack (0)
```csharp
// Allows all packs - no restrictions
packFilterType = PricingPlanPackFilterType.AnyPack;
// Result: All packs are available for pricing
```

### AnyPackButNotEachWithoutOverride (1)
```csharp
// Allows all packs except 'Each' without specific pack rules
packFilterType = PricingPlanPackFilterType.AnyPackButNotEachWithoutOverride;
// Result: 
// - Multi-packs: Always allowed
// - Each packs: Only if they have pack-specific rules
```

### OnlyWithOverride (2)
```csharp
// Only allows packs with explicit pack rules
packFilterType = PricingPlanPackFilterType.OnlyWithOverride;
// Result: Only packs with pack-specific rules are available
```

## Troubleshooting Common Issues

### Issue 1: Null Price Returned
**Symptom**: `CalculatePrice` returns null
**Causes**:
- Pack is blocked by filter type
- No item cost available
- Pack rule exists but has no price or cost-plus rate

**Debug Code**:
```csharp
// Check pack allowance first
bool isAllowed = pricingPlan.CheckPackAllowed(packId, packName, itemId, 
    packItemsCount, itemCategoryId, itemCost, isDefaultForDelivery);
if (!isAllowed)
    Console.WriteLine($"Pack {packId} is blocked by filter type");

// Check item cost
if (!itemCost.HasValue)
    Console.WriteLine($"No cost available for item {itemId}");
```

### Issue 2: Unexpected Price Calculation
**Symptom**: Price doesn't match expected calculation
**Investigation**:
```csharp
// Check rule hierarchy order
Console.WriteLine($"Pack rules: {packIdPackRulesDictionary.ContainsKey(packId)}");
Console.WriteLine($"Category rules count: {hierarchicallyOrderedItemCategoryRules.Count}");
Console.WriteLine($"Default cost-plus rate: {costPlusRate}");
```

### Issue 3: Pack Rules Not Applied
**Symptom**: Pack-specific rules are ignored
**Check**:
```csharp
// Ensure pack rule dictionary is properly keyed
if (packIdPackRulesDictionary.TryGetValue(packId, out var packRule))
{
    Console.WriteLine($"Pack rule found - Price: {packRule.Price}, Rate: {packRule.CostPlusRate}");
}
else
{
    Console.WriteLine($"No pack rule found for pack ID: {packId}");
}
```

## Performance Tips

### 1. Lazy Loading Best Practices
```csharp
// Use lazy loading for expensive operations
Func<IDictionary<int, List<Pack>>> itemIdPacksDictionaryLoader = () =>
{
    // This will only execute when first accessed
    return LoadPacksFromDatabase();
};
```

### 2. Rule Hierarchy Optimization
```csharp
// Order category rules by specificity (most specific first)
var optimizedCategoryRules = categoryRules
    .OrderBy(rule => rule.PackType == PricingPlanItemCategoryRulePackType.SpecificPack ? 0 : 1)
    .ThenBy(rule => rule.PackType == PricingPlanItemCategoryRulePackType.DefaulForDeliveryPack ? 0 : 1)
    .ToList();
```

### 3. Dictionary Lookups
```csharp
// Use dictionary lookups instead of LINQ Where clauses
var packRulesDictionary = packRules.ToDictionary(rule => rule.ItemId);
// Fast: O(1) lookup
var packRule = packRulesDictionary.TryGetValue(packId, out var rule) ? rule : null;
```

## Testing Patterns

### Unit Test Example
```csharp
[Test]
public void CalculatePrice_WithPackRule_ReturnsFixedPrice()
{
    // Arrange
    var packRules = new Dictionary<int, IPackRule>
    {
        [123] = new PackRule { ItemId = 123, Price = 2.99m }
    };
    
    var pricingPlan = new PricingPlan(0.25m, PricingPlanPackFilterType.AnyPack, 
        packRules, new List<IItemCategoryRule>(), () => new Dictionary<int, List<Pack>>(), 
        () => new List<int>());
    
    // Act
    var result = pricingPlan.CalculatePrice(123, "12-pack", 456, 12, 1, 1.50m, false);
    
    // Assert
    Assert.AreEqual(2.99m, result);
}
```

### Integration Test Pattern
```csharp
[Test]
public void LoadItem_WithValidMachine_ReturnsPricedItems()
{
    // Arrange
    var controller = new DeliveryOrderEditController(/* dependencies */);
    var request = new LoadItemRequestModel { MachineId = 123 };
    
    // Act
    var result = controller.LoadItem(request) as JsonResult;
    
    // Assert
    var itemModel = result.Data as ItemModel;
    Assert.IsNotNull(itemModel.OrderedPacks.First().Price);
}
```

## Common Error Codes

### UserFriendlyException Messages
- `PricingPlanNotFound`: Machine doesn't have associated pricing plan
- `PricingPlanNotFoundException`: Pricing plan data couldn't be loaded
- `InvalidCostPlusRate`: Cost-plus rate is negative or invalid

### Null Return Values
- `CalculatePrice` returns null: Cannot calculate (blocked pack or no cost)
- `CalculateAllowedPackPrice` returns null: Pack not allowed by filter rules

## Quick Debugging Checklist

1. **Check machine has pricing plan**: `Repository.LoadPricingPlanId(machineId)`
2. **Verify item cost exists**: Ensure `itemCost` parameter is not null
3. **Validate pack filter rules**: Test with `CheckPackAllowed` method
4. **Inspect rule hierarchy**: Check pack rules before category rules
5. **Review inheritance chain**: Verify parent pricing plans load correctly
6. **Test cost-plus calculations**: Ensure rates are in decimal format (0.25 = 25%)

## Related Documentation
- **Main Technical Guide**: `pricing-plan-calculation-system.md`
- **User Flow Diagrams**: `pricing-plan-user-flow-diagrams.md`
- **Code-Level Usage Patterns**: `../CodeLevel-USAGE-PATTERNS.md`
