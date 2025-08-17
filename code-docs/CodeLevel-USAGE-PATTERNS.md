# C# Usage Patterns Documentation

## Overview
This document inventories real usage patterns across our C# codebase to ensure consistency and guide development. Generated from analysis of `c:\Cantaloupe\Versioned\main\Src\` and `c:\Cantaloupe\Websites\Seed.Aeon\`.

**How to keep updated**: Re-run the codebase audit tools and regenerate sections as needed.

---

## Table of Contents
1. [Enums (End-to-End)](#enums-end-to-end)
2. [Money Conventions](#money-conventions)
3. [Mapping & Extensions](#mapping--extensions)
4. [EF Core & Persistence](#ef-core--persistence)
5. [Services/Managers/Repositories](#servicesmanagersrepositories)
6. [Error Handling & Logging](#error-handling--logging)
7. [DTOs/Records](#dtosrecords)
8. [Async Patterns](#async-patterns)
9. [Snippets & Recipes](#snippets--recipes)
10. [Appendix](#appendix)

---

## Enums (End-to-End)

### Definition & Attributes
```csharp
// Standard enum definition
public enum DeliveryOrderPackUpdateType { Manual, Automatic, PricingPlan }

// Client persistence warning (common pattern)
// This enum values persisted on client's browser. You can not rename values.
public enum RouteListColumn { Name, Address, City, State }
```
**Examples**: 
- `RouteListColumn.cs:6`, `CustomerListColumn.cs:6`, `ItemListColumn.cs:6`
- 50+ enum definitions found in feature folders

### EF Configuration & Storage
Enums are stored as **strings** in database (no EF Core converters found):
```csharp
// In Repository - string storage via MapToString()
.Set(arg => arg.PackFilterType, model.PackFilterType?.MapToString())

// Loading - string to enum via MapTo<T>()
PackFilterType = arg.PackFilterType.MapToNullable<DeliveryPricingPlanPackFilterType>()
```
**Examples**: Repository.cs:85, Repository.cs:79

### Mapping Patterns
```csharp
// Three core extension methods
enumValue.MapToString()                    // Enum → string
stringValue.MapTo<EnumType>()              // string → enum (required)
stringValue.MapToNullable<EnumType>()      // string → enum? (optional)
```
**Examples**: Repository.cs:220, Repository.cs:484-485

### Naming Conventions
- **Type Suffix Pattern**: `DeliveryOrderPackUpdateType`, `WarehouseTransactionType`
- **Feature Prefixed**: Enums prefixed with feature name for clarity
- **No Abbreviations**: Full descriptive names

### Do/Don't
- ✅ **DO**: Use MapTo methods for enum conversions
- ✅ **DO**: Add client persistence warnings for UI-facing enums  
- ✅ **DO**: Store as strings in DB for readability
- ❌ **DON'T**: Rename enum values once persisted to client/DB
- ❌ **DON'T**: Use EF converters for enum storage

---

## Money Conventions

### Naming Pattern
```csharp
public int PriceInCents { get; set; }         // Entity properties
public int? OriginalPriceInCents { get; set; } // Nullable when optional
public int DesiredPriceInCents { get; }       // Readonly properties
public int CostInCents { get; set; }          // Cost vs Price distinction
```
**Examples**: 
- `DeliveryPricingPlanPackRuleHistory.cs`, `PlanogramItem.cs:23`
- 30+ *InCents properties across codebase

### Conversion Utilities
```csharp
// Domain models use decimal, entities use int cents
var priceInCents = ConvertUtilities.DollarsToCents(arg.Price);        // decimal → int
var price = ConvertUtilities.CentsToDollars(arg.PriceInCents);        // int → decimal

// User input parsing
var amount = ConvertUtilities.DollarsToCents(
    ConvertUtilities.ParseCurrency(textBoxValue));
```
**Examples**: 
- `Repository.cs:106`, `Repository.cs:164`, `EmailSettingsBuilder.ascx.cs:173`
- `ConvertUtilities.cs:15-45` (main utility methods)

### Inbound/Outbound Flow
```
User Input (string) 
  → ParseCurrency() → decimal 
  → DollarsToCents() → int (Entity)
  → CentsToDollars() → decimal (Domain)
  → FormatCurrency() → string (Display)
```

### Display Formatting
```csharp
// Standard formatting pattern
LocalizationUtilities.FormatCurrency(ConvertUtilities.CentsToDollars(priceInCents))
```

### Do/Don't
- ✅ **DO**: Store money as `*PriceInCents` integers in entities
- ✅ **DO**: Use ConvertUtilities for all money conversions
- ✅ **DO**: Distinguish Price vs Cost in naming
- ❌ **DON'T**: Store decimal currency values in database directly
- ❌ **DON'T**: Perform manual money calculations without utilities

---

## Mapping & Extensions

### Key Extension Methods
```csharp
// Located in platform utilities
string.MapTo<T>()           // String to enum conversion
string.MapToNullable<T>()   // String to nullable enum  
Enum.MapToString()          // Enum to string
```
**Examples**: 
- `Repository.cs:350`, `Repository.cs:912-913`
- 15+ MapTo usage patterns across repositories

### Typical Mapping Pipeline
```
DTO (string) → .MapTo<Enum>() → Domain (enum) → .MapToString() → Entity (string)
```

### Entity-Domain Mapping Pattern
```csharp
// Repository loading pattern
return new DomainModel
{
    Status = entity.Status.MapTo<StatusType>(),
    OptionalStatus = entity.Status.MapToNullable<StatusType>(),
    // ... other properties
};

// Repository saving pattern
entity.Status = model.Status.MapToString();
```

---

## EF Core & Persistence

### Decimal Precision
```csharp
[DecimalPrecision(8, 5)]    // 8 digits total, 5 after decimal
public decimal? CostPlusRate { get; set; }

[DecimalPrecision(19, 4)]   // For larger financial values
public decimal BasePrice { get; set; }
```
**Examples**: 
- `DeliveryPricingPlanHistory.cs:28`, `BillingPlan.cs:24`
- Common precisions: (8,5) for rates, (19,4) for money, (18,6) for quantities

### Entity Key Conventions
```csharp
[Key]
[Column("DeliveryPricingPlanHistoryId")]
public int Id { get; set; }
```
**Pattern**: Explicit column names matching table + "Id" suffix

### Query Patterns
```csharp
// Read uncommitted for performance
using var transaction = dataAccess.BeginReadUncommittedTransaction();

// Bulk operations for performance
dataAccess.EntityTable.BulkInsert(entities);
dataAccess.EntityTable.CreateBulkUpdateContext(updates).BulkUpdate();
```
**Examples**: Repository patterns across all features

### Connection Management
```csharp
using var dataAccess = dataAccessFactory.Create();
using var transaction = dataAccess.BeginReadUncommittedTransaction();
return dataAccess.EntityTable.Query.Where(...).SelectToList(...);
```

---

## Services/Managers/Repositories

### Repository Responsibilities
```csharp
// Static repositories - pure data access
internal static class Repository
{
    public static EntityModel LoadEntity(int id) { }
    public static void SaveEntity(EntityModel model) { }
}

// Instance repositories - with dependency injection
public class Repository(ICurrentIdentityOperatorDataAccessFactory dataAccessFactory)
{
    internal List<Entity> LoadEntities() { }
}
```
**Examples**: 
- `Repository.cs:15`, `Repository.cs:20`
- 20+ Repository classes with mix of static and instance patterns

### Constructor Dependency Injection
```csharp
// Modern C# primary constructor pattern (prevalent)
public class Repository(
    ICurrentIdentityOperatorDataAccessFactory operatorDataAccessFactory,
    IUserIdentityResolver userIdentityResolver)
{
    // Implementation
}
```
**Examples**: All new repository classes use this pattern

### Where Mapping Lives
- **Repository Layer**: Entity ↔ Domain model mapping
- **Controller Layer**: Request DTO ↔ Domain model mapping  
- **Domain Layer**: Business logic, no mapping

### Service Naming Conventions
- **Repository**: Data access layer
- **Controller**: Web API endpoints  
- **Manager**: Business logic coordination
- **Builder**: Complex object construction

---

## Error Handling & Logging

### Exception Patterns
```csharp
// Standard argument validation
throw new ArgumentNullException(nameof(parameter));
throw new ArgumentException($"Invalid value: {value}", nameof(parameter));

// Business logic exceptions
throw new InvalidOperationException("Business rule violation");
```
**Examples**: 
- `Lingo.cs:41-97` (ArgumentNullException patterns)
- No Result<T> pattern found - exception-based error handling

### Validation Approach
- **Client-side**: JavaScript validation for UX
- **Server-side**: Guard clauses and exceptions
- **No Result Pattern**: Direct exception throwing

---

## DTOs/Records

### Naming Conventions
```csharp
// Request/Response suffixes
public class LoadInitialDataResponse { }
public class SaveRequestModel : IEntityCustomFieldValuesSaveRequestModel { }

// Row suffix for data transfer
public class PricingPlanHistoryRow { }
```

### Interface Implementations
```csharp
// Common interfaces for save operations
public sealed class SaveRequest : IEntityCustomFieldValuesSaveRequestModel
{
    // Properties
}
```
**Examples**: Multiple save request models implement this interface

---

## Async Patterns

### Limited Async Usage
```csharp
// Async where external services are called
public async Task<JsonResult> SaveTransaction(TSaveTransactionRequestModel requestModel)
{
    await warehouseProcessorClient.PostTransactionAsync(
        userIdentity.Operator.CatalogId, 
        warehouseTransactionId, 
        userIdentity.Id, 
        CancellationToken.None);
}
```
**Examples**: 
- `BaseWarehouseTransactionEditController.cs:242,319`
- Async mainly for external API calls, most DB operations are synchronous

### ConfigureAwait Pattern
```csharp
var result = await geometryRepository.LoadScheduleRouteGeometryAsync(
    scheduling.ScheduleId, operatorId).ConfigureAwait(false);
```
**Examples**: `Repository.cs:181`

---

## Snippets & Recipes

### Money Field Pattern
```csharp
// Entity
public int PriceInCents { get; set; }

// Repository conversion
Price = ConvertUtilities.CentsToDollars(entity.PriceInCents),
entity.PriceInCents = ConvertUtilities.DollarsToCents(model.Price)

// Display formatting  
LocalizationUtilities.FormatCurrency(ConvertUtilities.CentsToDollars(priceInCents))
```

### Enum Mapping Pattern
```csharp
// Save to DB
.Set(arg => arg.Status, model.Status.MapToString())

// Load from DB  
Status = arg.Status.MapTo<StatusType>(),
OptionalStatus = arg.Status.MapToNullable<StatusType>()
```

### Repository Transaction Pattern
```csharp
using var dataAccess = dataAccessFactory.Create();
using var transaction = dataAccess.BeginReadUncommittedTransaction();
return dataAccess.EntityTable.Query.Where(...).SelectToList(...);
```

### Bulk Operations Pattern
```csharp
// High-performance bulk insert/update
dataAccess.EntityTable.BulkInsert(entities);

var bulkContext = dataAccess.EntityTable.CreateBulkUpdateContext(updates);
bulkContext.BulkUpdate();
```

### Primary Constructor with DI
```csharp
public class Repository(
    ICurrentIdentityOperatorDataAccessFactory dataAccessFactory,
    ISpecializedService specializedService)
{
    public ReturnType ProcessData(InputType input)
    {
        using var dataAccess = dataAccessFactory.Create();
        // Implementation
    }
}
```

---

## Appendix

### Pattern Summary Statistics
- **Enums**: 50+ definitions, all string-stored
- **Money Fields**: 30+ *InCents properties  
- **Repositories**: 20+ classes, mix of static/instance
- **MapTo Extensions**: 15+ usage sites
- **Decimal Precision**: Common patterns (8,5), (19,4), (18,6)

### Search Queries Used
- `grep_search: "enum "` - Found enum definitions
- `grep_search: "PriceInCents"` - Found money field usage  
- `grep_search: "ConvertUtilities"` - Found conversion patterns
- `grep_search: "MapTo"` - Found mapping extension usage
- `grep_search: "DecimalPrecision"` - Found EF precision configs
- `grep_search: "class.*Repository"` - Found repository classes
- `grep_search: "async Task|Task<|CancellationToken"` - Found async patterns

### Re-running This Audit
1. Use code-aware search tools on C# files only
2. Focus on consistent patterns across feature boundaries  
3. Include file paths + line numbers for all examples
4. Update this document and regenerate JSON index

### Key File Locations
- **Utilities**: `c:\Cantaloupe\Versioned\main\Src\Common\ConvertUtilities.cs`
- **Entities**: `c:\Cantaloupe\Versioned\main\Src\Libraries\Business\Data\Data.OperatorSchema\Entities\`
- **Repositories**: Feature-based under `c:\Cantaloupe\Websites\Seed.Aeon\{Feature}Feature\`
- **Enums**: Distributed across feature folders, no central location
