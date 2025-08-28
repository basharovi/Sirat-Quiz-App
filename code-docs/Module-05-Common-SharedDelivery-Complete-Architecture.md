# Module 05: Common.SharedDelivery - Complete Architecture Documentation

## 1. Overview and Purpose

The **Common.SharedDelivery** module serves as a foundational shared library providing core delivery-related types, enumerations, and business logic components that are used across multiple systems within the Cantaloupe ecosystem. This module ensures consistent delivery business logic and data types across different applications while maintaining the single source of truth for delivery-related constants and shared functionality.

**Key Responsibilities:**
- **Shared Type System**: Common enumerations and data structures for delivery operations
- **Surcharging Engine**: Reusable surcharge calculation logic shared across systems
- **Pricing Plan Framework**: Sophisticated pricing and pack management system
- **Cross-System Integration**: Consistent interfaces for delivery functionality across applications
- **Dependency Injection Support**: Service registration extensions for delivery services
- **Multi-Framework Compatibility**: Support for .NET 8.0 and .NET Framework 4.8

**Business Context:**
This module acts as the delivery domain's shared foundation, ensuring that complex business logic like surcharging rules, pricing calculations, and order type classifications remain consistent whether accessed from Aeon, mobile applications, web services, or other system components.

## 2. Technical Architecture

### 2.1 Project Structure and Configuration

```xml
<!-- SharedDelivery.csproj - Lightweight shared library configuration -->
<Project Sdk="Microsoft.NET.Sdk">
  <PropertyGroup>
    <TargetFrameworks>net8.0;net48</TargetFrameworks>
    <RootNamespace>Cantaloupe.Delivery</RootNamespace>
  </PropertyGroup>

  <ItemGroup>
    <PackageReference Include="Cantaloupe.Common" />
  </ItemGroup>

  <Import Project="..\..\Common\ProjectShared.msbuild" />
</Project>
```

**Key Design Characteristics:**
- **Minimal Dependencies**: Only depends on Cantaloupe.Common for maximum reusability
- **Multi-Framework Support**: .NET 8.0 for modern systems, .NET 4.8 for legacy compatibility
- **Shared Namespace**: Uses Cantaloupe.Delivery namespace for consistency with delivery systems
- **Lightweight Design**: Focused on types and business logic without infrastructure concerns

### 2.2 Module Organization

```
Common/SharedDelivery/
├── DeliveryOrderCreatorType.cs          # Order creator enumeration
├── IServiceCollectionExtensions.cs     # Dependency injection support
├── Surcharging/                         # Surcharge calculation engine
│   ├── CalculatedSurcharge.cs          # Surcharge result record
│   ├── DeliveryOrderSurcharge.cs       # Surcharge configuration record
│   ├── DeliveryOrderSurchargeManager.cs # Core surcharge calculation logic
│   ├── DeliveryOrderSurchargeType.cs   # Surcharge type enumeration
│   ├── DeliveryOrderSurchargeRuleType.cs # Rule type enumeration
│   └── DeliveryOrderSurchargeComparisonType.cs # Comparison operator enum
└── PricingPlans/                        # Pricing and pack management framework
    ├── PricingPlan.cs                   # Core pricing calculation engine (204 lines)
    ├── IItemCategoryRule.cs             # Item category pricing interface
    ├── IPackRule.cs                     # Pack-specific pricing interface
    ├── Pack.cs                          # Pack data model
    ├── PricingPlanItemCategoryRulePackType.cs # Category rule types
    ├── PricingPlanPackFilterType.cs     # Pack filtering strategies
    └── Supporting Classes/               # Search keys and rule implementations
```

### 2.3 Core Architecture Patterns

**Record Types for Immutable Data:**
```csharp
public sealed record CalculatedSurcharge(decimal? SurchargeAmount, string? SurchargeName)
{
    public static CalculatedSurcharge Empty() => new(SurchargeAmount: null, SurchargeName: null);
}

public sealed record DeliveryOrderSurcharge
{
    public int DeliveryOrderSurchargeHistoryId { get; init; }
    public DeliveryOrderSurchargeType SurchargeType { get; set; } = default!;
    public string SurchargeName { get; init; } = default!;
    // Additional properties for fee structure and rules
}
```

**Dependency Injection Extensions:**
```csharp
public static class IServiceCollectionExtensions
{
    public static IServiceCollection AddSharedDeliveryServices(this IServiceCollection instance)
    {
        instance.TryAddScoped<DeliveryOrderSurchargeManager>();
        return instance;
    }
}
```

## 3. Core Components Deep Dive

### 3.1 Delivery Order Creator Type System

**DeliveryOrderCreatorType - Order Origin Classification:**
```csharp
public enum DeliveryOrderCreatorType
{
    [EnumMemberMapping("AEN")]
    Aeon,                           // Created via Aeon web application

    [EnumMemberMapping("WBO")]
    SyncDeliveryWebOrdering,        // Created via external web ordering systems

    [EnumMemberMapping("MOB")]
    SeedMobile,                     // Created via mobile applications

    [EnumMemberMapping("REC")]
    DeliveryRecurringOrder,         // Created automatically from recurring orders
}
```

**Usage Context:**
- **Surcharge Eligibility**: Different order types may have different surcharge rules
- **Business Logic Branching**: Systems apply different logic based on order creator
- **Audit and Reporting**: Tracking order sources for business intelligence
- **Integration Patterns**: External systems use specific creator types for identification

### 3.2 Surcharge Calculation Engine

**DeliveryOrderSurchargeManager - Core Business Logic:**
```csharp
public sealed class DeliveryOrderSurchargeManager
{
    public CalculatedSurcharge CalculateSurcharge(
        DeliveryOrderSurcharge? deliveryOrderSurcharge,
        DeliveryOrderCreatorType? deliveryOrderCreatorType,
        decimal totalAmountInCents)
    {
        // Early exits for invalid configurations
        if (deliveryOrderSurcharge == null)
            return CalculatedSurcharge.Empty();

        if (!IsChargeableDeliveryOrder(deliveryOrderSurcharge.SurchargeType, deliveryOrderCreatorType))
            return CalculatedSurcharge.Empty();

        if (!IsChargeableAmount(totalAmountInCents, deliveryOrderSurcharge))
            return CalculatedSurcharge.Empty();

        // Calculate surcharge amount (fee or percentage-based)
        var surchargeAmount = deliveryOrderSurcharge.FeeAmount ??
            Math.Round(deliveryOrderSurcharge.FeeRate!.Value * ConvertUtilities.CentsToDollars(totalAmountInCents), 2);

        return new CalculatedSurcharge(surchargeAmount, deliveryOrderSurcharge.SurchargeName);
    }
}
```

**Surcharge Rule Engine:**
```csharp
private static bool IsChargeableAmount(decimal deliveryOrderTotalAmountInCents, DeliveryOrderSurcharge effectiveOrderSurchargeHistory)
{
    switch (effectiveOrderSurchargeHistory.RuleType)
    {
        case DeliveryOrderSurchargeRuleType.All:
            return true;
            
        case DeliveryOrderSurchargeRuleType.DependsOnAmount:
            var deliveryOrderTotalAmount = ConvertUtilities.CentsToDollars(deliveryOrderTotalAmountInCents);

            return effectiveOrderSurchargeHistory.ComparisonType!.Value switch
            {
                DeliveryOrderSurchargeComparisonType.GreaterThanOrEqualTo => 
                    deliveryOrderTotalAmount >= effectiveOrderSurchargeHistory.DeliveryOrderTotalAmount,
                DeliveryOrderSurchargeComparisonType.LessThanOrEqualTo => 
                    deliveryOrderTotalAmount <= effectiveOrderSurchargeHistory.DeliveryOrderTotalAmount,
                _ => throw ExceptionUtilities.CreateUnexpectedEnumValue(effectiveOrderSurchargeHistory.ComparisonType!.Value),
            };
            
        default:
            throw ExceptionUtilities.CreateUnexpectedEnumValue(effectiveOrderSurchargeHistory.RuleType);
    }
}
```

### 3.3 Surcharge Type System

**DeliveryOrderSurchargeType - Business Rule Categories:**
```csharp
public enum DeliveryOrderSurchargeType
{
    [EnumMemberDescription("None")]
    [EnumMemberMapping("NON")]
    None,                           // No surcharge applied

    [EnumMemberDescription("All Orders")]
    [EnumMemberMapping("ALL")]
    All,                           // Apply to all order types

    [EnumMemberDescription("3rd party Web Orders")]
    [EnumMemberMapping("TWO")]
    ThirdPartyWebOrders,           // Apply only to external web orders
}
```

**DeliveryOrderSurchargeRuleType - Application Logic:**
```csharp
public enum DeliveryOrderSurchargeRuleType
{
    [EnumMemberDescription("All Orders")]
    [EnumMemberMapping("ALL")]
    All,                           // Apply regardless of order amount

    [EnumMemberDescription("Depends On Amount")]
    [EnumMemberMapping("DOA")]
    DependsOnAmount,               // Apply based on order total thresholds
}
```

**DeliveryOrderSurchargeComparisonType - Threshold Logic:**
```csharp
public enum DeliveryOrderSurchargeComparisonType
{
    [EnumMemberDescription("Greater Than or Equal To")]
    [EnumMemberMapping("GOE")]
    GreaterThanOrEqualTo,          // Minimum amount threshold

    [EnumMemberDescription("Less Than or Equal To")]
    [EnumMemberMapping("LOE")]
    LessThanOrEqualTo,             // Maximum amount threshold
}
```

### 3.4 Pricing Plans Framework

**PricingPlan - Sophisticated Pricing Engine:**
```csharp
public abstract partial class PricingPlan(
    decimal costPlusRate,
    PricingPlanPackFilterType packFilterType,
    IDictionary<int, IPackRule> packIdPackRulesDictionary,
    IList<IItemCategoryRule> hierarchicallyOrderedItemCategoryRules,
    Func<IDictionary<int, List<Pack>>> itemIdPacksDictionaryLoader,
    Func<List<int>> invoiceOnlyItemIdsLoader)
{
    // Core pricing calculation method
    public ValueHolder<decimal?>? CalculateAllowedPackPrice(
        int packId,
        string packName,
        int itemId,
        int packItemsCount,
        int? itemCategoryId,
        decimal? cost,
        bool isDefaultForDelivery)
    {
        return CheckPackAllowed(packId, packName, itemId, packItemsCount, itemCategoryId, isDefaultForDelivery)
            ? new ValueHolder<decimal?>(CalculatePrice(packId, packName, itemId, packItemsCount, itemCategoryId, cost, isDefaultForDelivery))
            : null;
    }
}
```

**Pack Filtering Strategies:**
```csharp
public enum PricingPlanPackFilterType
{
    AnyPack,                               // Allow all packs
    AnyPackButNotEachWithoutOverride,      // Restrict individual items without specific rules
    OnlyWithOverride,                      // Only allow packs with explicit pricing rules
}
```

**Item Category Rule System:**
```csharp
public interface IItemCategoryRule
{
    int ItemCategoryId { get; }
    PricingPlanItemCategoryRulePackType PackType { get; }
    string DefaultPackTypeName { get; }
    decimal? CostPlusRate { get; }
    decimal? Price { get; }
    int PricingPlanId { get; }
}

public interface IPackRule
{
    int ItemId { get; }
    int ItemsCount { get; }
    decimal? CostPlusRate { get; }
    decimal? Price { get; }
}
```

## 4. Integration Architecture

### 4.1 Cross-System Usage Patterns

**Mobile Application Integration:**
```csharp
// Mobile.Touch.csproj references shared components
<Compile Include="..\SharedDelivery\Surcharging\CalculatedSurcharge.cs">
  <Link>Delivery\Surcharging\CalculatedSurcharge.cs</Link>
</Compile>
<Compile Include="..\SharedDelivery\Surcharging\DeliveryOrderSurchargeManager.cs">
  <Link>Delivery\Surcharging\DeliveryOrderSurchargeManager.cs</Link>
</Compile>
<Compile Include="..\SharedDelivery\DeliveryOrderCreatorType.cs">
  <Link>Delivery\DeliveryOrderCreatorType.cs</Link>
</Compile>
```

**Common.Delivery Integration:**
```csharp
// DeliveryOrderSaveManager uses SharedDelivery components
using Cantaloupe.Delivery.Surcharging;

internal class DeliveryOrderSaveManager(
    DeliveryOrderSurchargeManager surchargeManager,
    // other dependencies
    ) : IDeliveryOrderSaveManager
{
    private CalculatedSurcharge? CalculateSurcharge(/* parameters */) =>
        surchargeManager.CalculateSurcharge(deliveryOrderSurcharge, creatorType, totalAmount);
}
```

### 4.2 Service Registration Integration

**Dependency Injection Setup:**
```csharp
public void ConfigureServices(IServiceCollection services)
{
    // Register shared delivery services
    services.AddSharedDeliveryServices();
    
    // This registers:
    // - DeliveryOrderSurchargeManager (scoped)
    // - Supporting services for pricing calculations
}
```

### 4.3 Public API Surface

**Exported Types (.NET 8.0 and .NET 4.8):**
```csharp
// Core surcharge calculation
Cantaloupe.Delivery.Surcharging.CalculatedSurcharge
Cantaloupe.Delivery.Surcharging.DeliveryOrderSurcharge
Cantaloupe.Delivery.Surcharging.DeliveryOrderSurchargeManager

// Pricing plan framework
Cantaloupe.Delivery.PricingPlans.PricingPlan
Cantaloupe.Delivery.PricingPlans.IItemCategoryRule
Cantaloupe.Delivery.PricingPlans.IPackRule

// Enumeration types
Cantaloupe.Delivery.DeliveryOrderCreatorType
Cantaloupe.Delivery.Surcharging.DeliveryOrderSurchargeType
Cantaloupe.Delivery.Surcharging.DeliveryOrderSurchargeRuleType
Cantaloupe.Delivery.Surcharging.DeliveryOrderSurchargeComparisonType
```

## 5. Business Workflows

### 5.1 Surcharge Calculation Workflow

```mermaid
graph TD
    A[Order Surcharge Request] --> B[Load Surcharge Configuration]
    B --> C[Check Order Type Eligibility]
    C --> D[Evaluate Amount-Based Rules]
    D --> E[Calculate Surcharge Amount]
    E --> F[Return CalculatedSurcharge]
    
    C --> G[Order Type Not Eligible]
    G --> H[Return Empty Surcharge]
    
    D --> I[Amount Rules Not Met]
    I --> H
    
    subgraph "Surcharge Types"
        J[None - No Surcharge]
        K[All - Apply to All Orders]
        L[ThirdPartyWebOrders - External Only]
    end
    
    subgraph "Rule Types"
        M[All - Regardless of Amount]
        N[DependsOnAmount - Threshold Based]
    end
```

### 5.2 Pricing Plan Calculation Workflow

```mermaid
graph TD
    A[Price Calculation Request] --> B[Check Pack Allowed]
    B --> C[Look for Specific Pack Rule]
    C --> D[Apply Pack Rule Pricing]
    
    B --> E[Pack Not Allowed]
    E --> F[Return Null]
    
    C --> G[No Specific Pack Rule]
    G --> H[Check Item Category Rules]
    H --> I[Apply Category-Based Pricing]
    
    H --> J[No Category Rules]
    J --> K[Apply Default Cost Plus Rate]
    
    subgraph "Filter Types"
        L[AnyPack - Allow All]
        M[OnlyWithOverride - Restricted]
        N[AnyButNotEach - Selective]
    end
```

### 5.3 Cross-System Integration Flow

```mermaid
graph TD
    A[Aeon Web App] --> D[SharedDelivery]
    B[Mobile App] --> D
    C[Common.Delivery] --> D
    
    D --> E[DeliveryOrderSurchargeManager]
    D --> F[PricingPlan Engine]
    D --> G[Shared Enumerations]
    
    E --> H[Surcharge Calculation]
    F --> I[Price Calculation]
    G --> J[Type Consistency]
    
    H --> K[Business Logic Results]
    I --> K
    J --> K
```

## 6. Advanced Features

### 6.1 Memoization and Performance Optimization

**Pricing Plan Caching:**
```csharp
public abstract partial class PricingPlan
{
    // Memoization for expensive item category rule lookups
    private readonly Dictionary<ItemCategoryRuleSearchKey, IItemCategoryRule> itemCategoryRuleMemoizationDictionary = 
        new Dictionary<ItemCategoryRuleSearchKey, IItemCategoryRule>();
    
    // Lazy loading for expensive data sets
    private readonly Lazy<List<int>> invoiceOnlyItemIdsLazy;
    private readonly Lazy<IDictionary<int, List<Pack>>> itemIdPacksDictionaryLazy;
}
```

**Benefits:**
- **Reduced Computation**: Expensive rule calculations are cached
- **Lazy Loading**: Large datasets only loaded when needed
- **Memory Efficiency**: Memoization prevents redundant calculations

### 6.2 Hierarchical Rule Processing

**Item Category Rule Resolution:**
```csharp
private IItemCategoryRule? FindItemCategoryRule(int itemCategoryId, string packName, bool isDefaultForDelivery)
{
    var searchKey = new ItemCategoryRuleSearchKey(itemCategoryId, packName, isDefaultForDelivery);
    
    if (itemCategoryRuleMemoizationDictionary.TryGetValue(searchKey, out var cachedRule))
        return cachedRule;

    // Hierarchical search through ordered rules
    var rule = HierarchicallyOrderedItemCategoryRules
        .FirstOrDefault(categoryRule => categoryRule.ItemCategoryId == itemCategoryId && 
                                      MatchesPackCriteria(categoryRule, packName, isDefaultForDelivery));

    itemCategoryRuleMemoizationDictionary[searchKey] = rule;
    return rule;
}
```

### 6.3 Multi-Framework Compatibility Strategies

**Conditional Compilation Support:**
```csharp
#if NET8_0_OR_GREATER
    // Modern C# 12 features, record types, pattern matching
    public static CalculatedSurcharge Empty() => new(SurchargeAmount: null, SurchargeName: null);
#else
    // .NET Framework 4.8 compatible implementations
    public static CalculatedSurcharge Empty() => new CalculatedSurcharge(null, null);
#endif
```

**Framework-Agnostic Design:**
- **Record Types**: Available in both frameworks through different implementations
- **Pattern Matching**: Graceful degradation for older C# versions
- **Dependency Injection**: Compatible with both Microsoft.Extensions.DependencyInjection versions

## 7. Implementation Patterns

### 7.1 Enumeration with Metadata Pattern

**Rich Enumeration Implementation:**
```csharp
public enum DeliveryOrderSurchargeType
{
    [EnumMemberDescription("None")]
    [EnumMemberMapping("NON")]
    None,

    [EnumMemberDescription("All Orders")]
    [EnumMemberMapping("ALL")]
    All,

    [EnumMemberDescription("3rd party Web Orders")]
    [EnumMemberMapping("TWO")]
    ThirdPartyWebOrders,
}
```

**Benefits:**
- **Serialization Control**: EnumMemberMapping controls database storage format
- **Localization Support**: EnumMemberDescription provides human-readable text
- **Type Safety**: Compile-time checking for enumeration usage

### 7.2 Strategy Pattern for Business Rules

**Surcharge Eligibility Strategy:**
```csharp
private static bool IsChargeableDeliveryOrder(DeliveryOrderSurchargeType surchargeType, DeliveryOrderCreatorType? deliveryOrderCreatorType)
{
    return surchargeType switch
    {
        DeliveryOrderSurchargeType.All => true,
        DeliveryOrderSurchargeType.None => false,
        DeliveryOrderSurchargeType.ThirdPartyWebOrders when deliveryOrderCreatorType == DeliveryOrderCreatorType.SyncDeliveryWebOrdering => true,
        _ => false,
    };
}
```

### 7.3 Immutable Data Structures

**Record Types for Data Consistency:**
```csharp
public sealed record CalculatedSurcharge(decimal? SurchargeAmount, string? SurchargeName);
public sealed record DeliveryOrderSurcharge
{
    // Immutable properties with init-only setters
    public string SurchargeName { get; init; } = default!;
    public decimal? FeeAmount { get; init; }
    public decimal? FeeRate { get; init; }
}
```

## 8. Error Handling and Edge Cases

### 8.1 Null Safety and Validation

**Defensive Programming Patterns:**
```csharp
public CalculatedSurcharge CalculateSurcharge(
    DeliveryOrderSurcharge? deliveryOrderSurcharge,
    DeliveryOrderCreatorType? deliveryOrderCreatorType,
    decimal totalAmountInCents)
{
    // Early return for null configurations
    if (deliveryOrderSurcharge == null)
        return CalculatedSurcharge.Empty();

    // Validate business rules before calculation
    if (!IsChargeableDeliveryOrder(deliveryOrderSurcharge.SurchargeType, deliveryOrderCreatorType))
        return CalculatedSurcharge.Empty();
}
```

### 8.2 Exception Handling Strategies

**Controlled Exception Handling:**
```csharp
return effectiveOrderSurchargeHistory.ComparisonType!.Value switch
{
    DeliveryOrderSurchargeComparisonType.GreaterThanOrEqualTo => /* calculation */,
    DeliveryOrderSurchargeComparisonType.LessThanOrEqualTo => /* calculation */,
    _ => throw ExceptionUtilities.CreateUnexpectedEnumValue(effectiveOrderSurchargeHistory.ComparisonType!.Value),
};
```

**Benefits:**
- **Fail Fast**: Invalid configurations cause immediate, clear failures
- **Debugging Support**: ExceptionUtilities provides rich diagnostic information
- **Type Safety**: Exhaustive pattern matching catches missing cases

## 9. Testing and Validation

### 9.1 Unit Testing Strategies

**Surcharge Calculation Testing:**
```csharp
[Test]
public void CalculateSurcharge_WithFeeAmount_ReturnsExactFee()
{
    // Setup: Surcharge with fixed fee amount
    var surcharge = new DeliveryOrderSurcharge
    {
        SurchargeType = DeliveryOrderSurchargeType.All,
        FeeAmount = 5.00m,
        RuleType = DeliveryOrderSurchargeRuleType.All
    };

    // Execute: Calculate surcharge
    var result = surchargeManager.CalculateSurcharge(surcharge, DeliveryOrderCreatorType.Aeon, 10000);

    // Verify: Exact fee amount returned
    result.SurchargeAmount.Should().Be(5.00m);
}

[Test]
public void CalculateSurcharge_WithPercentageRate_CalculatesCorrectly()
{
    // Test percentage-based surcharge calculation
}
```

### 9.2 Integration Testing

**Cross-System Compatibility:**
```csharp
[Test]
public void SharedDeliveryTypes_AreCompatibleAcrossSystems()
{
    // Verify that shared types work consistently across:
    // - Common.Delivery module
    // - Mobile applications
    // - Aeon web application
    // - External integration points
}
```

### 9.3 Performance Testing

**Load Testing Focus Areas:**
- Pricing plan calculation performance under high volume
- Memoization effectiveness for repeated calculations
- Memory usage patterns for large rule sets

## 10. Development and Maintenance Guidelines

### 10.1 Adding New Surcharge Types

**Extension Process:**
```csharp
// 1. Add new enum value
public enum DeliveryOrderSurchargeType
{
    // Existing values...
    
    [EnumMemberDescription("Volume Discount Orders")]
    [EnumMemberMapping("VDO")]
    VolumeDiscountOrders,
}

// 2. Update business logic
private static bool IsChargeableDeliveryOrder(DeliveryOrderSurchargeType surchargeType, DeliveryOrderCreatorType? deliveryOrderCreatorType)
{
    return surchargeType switch
    {
        // Existing cases...
        DeliveryOrderSurchargeType.VolumeDiscountOrders when /* custom logic */ => true,
        _ => false,
    };
}
```

### 10.2 Pricing Plan Extensions

**Adding New Rule Types:**
```csharp
public enum PricingPlanItemCategoryRulePackType
{
    SpecificPack,
    DefaulForDeliveryPack,
    AnyPack,
    // Add new rule type
    SeasonalPromotionPack,
}
```

### 10.3 Version Compatibility

**Maintaining Multi-Framework Support:**
```csharp
// Always test changes against both target frameworks
// Use conditional compilation for framework-specific features
// Maintain backward compatibility for serialized data
```

**Database Migration Considerations:**
- EnumMemberMapping values are stored in database
- Changes require careful migration strategy
- Consider backward compatibility for existing data

---

## Summary

The **Common.SharedDelivery** module provides the essential shared foundation for Cantaloupe's delivery ecosystem, delivering:

**Core Capabilities:**
- **Shared Type System**: Consistent enumerations and data structures across all delivery-related systems
- **Sophisticated Surcharge Engine**: Configurable business rules for delivery fees, fuel surcharges, and conditional charges
- **Advanced Pricing Framework**: Hierarchical pricing rules with pack filtering, cost-plus calculations, and item category management
- **Multi-System Integration**: Used by Aeon, mobile apps, Common.Delivery, and external integration points
- **Performance Optimization**: Memoization, lazy loading, and efficient calculation patterns

**Business Value:**
- **Consistency**: Single source of truth for delivery business logic across diverse applications
- **Flexibility**: Configurable surcharge and pricing rules adapt to changing business requirements
- **Maintainability**: Centralized logic reduces duplication and simplifies updates
- **Performance**: Optimized calculation patterns support high-volume operations
- **Integration**: Clean interfaces enable seamless cross-system communication

This module exemplifies the shared library pattern, providing maximum reusability while maintaining the sophisticated business logic required for complex delivery operations in the Cantaloupe vending ecosystem.
