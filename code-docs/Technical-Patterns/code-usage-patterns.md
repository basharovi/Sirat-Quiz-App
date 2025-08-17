# Code Usage Patterns

## Context
Comprehensive inventory of real C# usage patterns across the Cantaloupe codebase to ensure consistency and guide development. Extracted from analysis of `Versioned/main/Src/` and `Websites/Seed.Aeon/`.

## Flow
```mermaid
graph TD
    A[Developer Question] --> B{Pattern Type?}
    B -->|Data Storage| C[Enum/Money Patterns]
    B -->|Data Access| D[EF Core/Repository Patterns]
    B -->|Business Logic| E[Service/Manager Patterns]
    B -->|Error Handling| F[Exception/Validation Patterns]
    C --> G[Apply Pattern]
    D --> G
    E --> G
    F --> G
```

## Data & Entities

### Enum Storage & Mapping
| Pattern | Storage Type | Conversion Method | Use Case |
|---------|--------------|-------------------|----------|
| Required Enum | `string` (DB) | `.MapTo<T>()` | Non-nullable enum properties |
| Optional Enum | `string` (DB) | `.MapToNullable<T>()` | Nullable enum properties |
| Enum to String | N/A | `.MapToString()` | Saving enum to database |

### Money Handling
| Property Pattern | Storage Type | Conversion | Display Format |
|------------------|--------------|------------|----------------|
| `*PriceInCents` | `int` | `ConvertUtilities.DollarsToCents()` | `LocalizationUtilities.FormatCurrency()` |
| `*CostInCents` | `int` | `ConvertUtilities.CentsToDollars()` | Same as above |

## Business Rules / Edge Cases

### Enum Rules
- ❌ **NEVER rename enum values** once persisted to client/DB (breaking change)
- ✅ **ALWAYS add client persistence warnings** for UI-facing enums
- ✅ **ALWAYS use feature prefixes** for enum type names (`DeliveryOrderPackUpdateType`)
- ✅ **ALWAYS store as strings** in database for readability

### Money Rules  
- ❌ **NEVER store decimal currency** values directly in database
- ✅ **ALWAYS use `*InCents` suffix** for integer cent properties
- ✅ **ALWAYS distinguish Price vs Cost** in property naming
- ✅ **ALWAYS use ConvertUtilities** for money conversions

### Repository Rules
- ✅ **ALWAYS use `ReadUncommittedTransaction`** for performance queries
- ✅ **ALWAYS use BulkInsert/BulkUpdate** for large operations
- ✅ **ALWAYS use primary constructors** for dependency injection
- ❌ **NEVER perform manual money calculations** without utilities

## Files to Check

### Core Pattern Files
- `Versioned/main/Src/Libraries/Platform/Utilities/ConvertUtilities.cs` - Money conversion utilities
- `Versioned/main/Src/Libraries/Platform/Utilities/LocalizationUtilities.cs` - Display formatting
- Repository pattern examples throughout feature folders

### Enum Examples
- `Versioned/main/Src/Aeon/Seed.Aeon.Website/Scripts/Cantaloupe.Seed.Aeon/DeliveryFeatures/Common/RouteListColumn.cs`
- `Versioned/main/Src/Aeon/Seed.Aeon.Website/Scripts/Cantaloupe.Seed.Aeon/DeliveryFeatures/Common/CustomerListColumn.cs`
- 50+ enum definitions across feature folders

### Money Pattern Examples  
- `Versioned/main/Src/Libraries/Business/Data/Data.OperatorSchema/Entities/DeliveryPricingPlanPackRuleHistory.cs`
- `Versioned/main/Src/Libraries/Business/Data/Data.OperatorSchema/Entities/PlanogramItem.cs`
- 30+ `*InCents` properties across entities

### Repository Examples
- All feature Repository.cs files in `Versioned/main/Src/Aeon/Seed.Aeon.Website/DeliveryFeatures/*/`
- Static and instance repository patterns throughout codebase

## Open Questions / TODO

- [ ] Standardize async patterns - currently inconsistent across codebase
- [ ] Evaluate Result<T> pattern adoption vs exception-based error handling  
- [ ] Consider enum converter utilities for more complex enum scenarios
- [ ] Document mapping layer responsibilities more clearly (where business logic belongs)
- [ ] Audit precision requirements for `[DecimalPrecision]` attributes

---

## Detailed Patterns

### Enum End-to-End Implementation

**Definition & Attributes:**
```csharp
// Standard enum definition
public enum DeliveryOrderPackUpdateType { Manual, Automatic, PricingPlan }

// Client persistence warning (common pattern)  
// This enum values persisted on client's browser. You can not rename values.
public enum RouteListColumn { Name, Address, City, State }
```

**EF Configuration & Storage:**
```csharp
// Repository save pattern - string storage
.Set(arg => arg.PackFilterType, model.PackFilterType?.MapToString())

// Repository load pattern - string to enum
PackFilterType = arg.PackFilterType.MapToNullable<DeliveryPricingPlanPackFilterType>()
```

**Mapping Pipeline:**
```
DTO (string) → .MapTo<Enum>() → Domain (enum) → .MapToString() → Entity (string)
```

### Money Handling Implementation

**Entity Properties:**
```csharp
public int PriceInCents { get; set; }         // Entity properties
public int? OriginalPriceInCents { get; set; } // Nullable when optional  
public int DesiredPriceInCents { get; }       // Readonly properties
public int CostInCents { get; set; }          // Cost vs Price distinction
```

**Conversion Utilities:**
```csharp
// Domain models use decimal, entities use int cents
var priceInCents = ConvertUtilities.DollarsToCents(arg.Price);        // decimal → int
var price = ConvertUtilities.CentsToDollars(arg.PriceInCents);        // int → decimal

// User input parsing
var amount = ConvertUtilities.DollarsToCents(
    ConvertUtilities.ParseCurrency(textBoxValue));
```

**Display Flow:**
```
User Input (string) → ParseCurrency() → decimal → DollarsToCents() → int (storage)
int (storage) → CentsToDollars() → decimal → FormatCurrency() → string (display)
```

### EF Core & Persistence Patterns

**Decimal Precision:**
```csharp
[DecimalPrecision(8, 5)]    // 8 digits total, 5 after decimal - for rates
public decimal? CostPlusRate { get; set; }

[DecimalPrecision(19, 4)]   // For larger financial values  
public decimal BasePrice { get; set; }

[DecimalPrecision(18, 6)]   // For quantities
public decimal Quantity { get; set; }
```

**Entity Key Conventions:**
```csharp
[Key]
[Column("DeliveryPricingPlanHistoryId")]  
public int Id { get; set; }
```

**Query Patterns:**
```csharp
// Read uncommitted for performance
using var transaction = dataAccess.BeginReadUncommittedTransaction();

// Bulk operations for performance
dataAccess.EntityTable.BulkInsert(entities);
dataAccess.EntityTable.CreateBulkUpdateContext(updates).BulkUpdate();
```

### Repository Architecture Patterns

**Primary Constructor Injection (Modern Pattern):**
```csharp
// Prevalent modern C# pattern
public class Repository(
    ICurrentIdentityOperatorDataAccessFactory operatorDataAccessFactory,
    IUserIdentityResolver userIdentityResolver)
{
    internal List<Entity> LoadEntities() { /* Implementation */ }
}
```

**Static Repository Pattern (Legacy):**
```csharp
// Legacy pattern still in use
internal static class Repository
{
    public static EntityModel LoadEntity(int id) { }
    public static void SaveEntity(EntityModel model) { }
}
```

**Connection Management:**
```csharp
using var dataAccess = dataAccessFactory.Create();
using var transaction = dataAccess.BeginReadUncommittedTransaction();
return dataAccess.EntityTable.Query.Where(...).SelectToList(...);
```

### Error Handling & Validation

**Exception Patterns:**
```csharp
// Standard argument validation
throw new ArgumentNullException(nameof(parameter));
throw new ArgumentException($"Invalid value: {value}", nameof(parameter));

// Business logic exceptions
throw new InvalidOperationException("Business rule violation");
```

**Validation Approach:**
- Client-side: JavaScript validation for UX
- Server-side: Guard clauses and exceptions  
- No Result<T> pattern found - exception-based error handling

### Service Layer Naming Conventions

| Service Type | Responsibility | Example |
|--------------|----------------|---------|
| Repository | Data access layer | `DeliveryPricingPlanRepository` |
| Controller | Web API endpoints | `DeliveryPricingPlanController` |
| Manager | Business logic coordination | `DeliveryOrderManager` |  
| Builder | Complex object construction | `EmailSettingsBuilder` |
