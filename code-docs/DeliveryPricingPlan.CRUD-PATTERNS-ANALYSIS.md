# C# CRUD Operations & Patterns - DeliveryFeatures Analysis

## Overview
This document analyzes CRUD (Create, Read, Update, Delete) patterns across the `c:\Cantaloupe\Versioned\main\Src\Aeon\Seed.Aeon.Website\DeliveryFeatures\` directory to understand comprehensive end-to-end patterns in the Cantaloupe C# codebase.

**Analysis Scope**: DeliveryFeatures controllers, repositories, models, and data access patterns.

---

## Table of Contents
1. [Controller Architecture](#controller-architecture)  
2. [CRUD Operation Patterns](#crud-operation-patterns)
3. [Data Access Layer (Repository)](#data-access-layer-repository)
4. [Model & DTO Patterns](#model--dto-patterns) 
5. [Validation & Error Handling](#validation--error-handling)
6. [Authorization & Security](#authorization--security)
7. [File Organization & Naming](#file-organization--naming)
8. [Complete CRUD Example](#complete-crud-example)
9. [C# Category Analysis](#c-category-analysis)
10. [Best Practices Summary](#best-practices-summary)

---

## Controller Architecture

### Base Controller Pattern
```csharp
// Primary constructor with dependency injection
public sealed class DeliveryPricingPlanListController(
    IExcelExporter excelExporter,
    Repository repository,
    DeliveryPricingPlanListServerLocalizedResources serverLocalizedResources,
    DeliveryPricingPlanListLocalizationResources localizationResources)
    : BaseController
{
    // Implementation
}
```
**Examples**: `DeliveryPricingPlanListController.cs:20`, `DeliveryOrderEditController.cs:33`

### Controller Method Return Types
```csharp
// Standard return patterns
public ViewResult Index()                              // Initial page load
public JsonResult ListInitialData()                   // AJAX data loading  
public JsonResult SavePricingPlan(RequestModel model) // Create/Update operations
public FileStreamResult ExcelExport(RequestModel model) // File downloads
```
**Examples**: Found 25+ controllers following this pattern

### Authorization Attributes
```csharp
// Class-level base protection
[Authorize(Roles = PermissionNames.AeonDeliveryPricingPlanDetailPage)]
public partial class DeliveryPricingPlanEditController

// Method-level specific permissions
[Authorize(Roles = PermissionNames.AeonDeliveryPricingPlanEditPage)]
public JsonResult SavePricingPlan(SavePricingPlanRequestModel requestModel)

[Authorize(Roles = PermissionNames.AeonDeliveryPricingPlanDelete)]
public JsonResult Delete(DeleteRequestModel requestModel)
```

---

## CRUD Operation Patterns

### **CREATE** Operations
```csharp
// Controller pattern
[HttpPost]
[Authorize(Roles = PermissionNames.AeonDeliveryPricingPlanEditPage)]
public JsonResult SavePricingPlan(SavePricingPlanRequestModel requestModel)
{
    AssertModelStateIsValid();
    
    // Validation
    ValidateSave(requestModel);
    if (!ModelState.IsValid)
        return ValidationJsonResult();
    
    // Business logic
    SavedPricingPlan? savedPricingPlan = null;
    try
    {
        savedPricingPlan = PricingPlanSaveManager.Save(CreateSaveModel(requestModel), null);
    }
    catch (Exception exception) when (exception.IsConstraintViolation(DeliveryPricingPlan.NameUniqueConstraintName))
    {
        ModelState.ValidateMvvmWithTranslation(requestModel, arg => arg.Name, validator => validator.AddIsUnique(false));
    }
    
    // Success handling
    if (savedPricingPlan?.SaveResult == SaveResult.Saved)
    {
        Response.AddRedirectToUrlHeader(Url.DeliveryPricingPlanDetail(savedPricingPlan.PricingPlanId!.Value));
        this.PutTempDataRedirectModel(FormatUtilities.Format(localizedResources.PlanSaved, requestModel.Name.Value));
    }
    
    return ValidationJsonResult();
}
```

### **READ** Operations
```csharp
// List/Index pattern
[HttpPost]
public JsonResult ListInitialData()
{
    var model = CreateListInitialData();
    return Json(model);
}

private ListInitialDataModel CreateListInitialData()
{
    var pricingPlans = repository.LoadPricingPlanSummaries();
    var sortedPricingPlans = PricingPlanManager.CreateSortedPricingPlans(pricingPlans);
    
    // Permission-based URL assignment
    if (User.IsInRole(PermissionNames.AeonDeliveryPricingPlanDetailPage))
        sortedPricingPlans.ForEach(arg => arg.DetailUrl = Url.DeliveryPricingPlanDetail(arg.PricingPlanId));
        
    return new ListInitialDataModel
    {
        PricingPlans = sortedPricingPlans,
        AddUrl = User.IsInRole(PermissionNames.AeonDeliveryPricingPlanCreate) ? Url.DeliveryPricingPlanCreate() : null,
        // ... other properties
    };
}

// Detail/Edit pattern  
[HttpPost]
public JsonResult EditInitialData(EditInitialDataRoutingModel routingModel)
{
    var connectionInfo = User.GetIdentity().Operator.ConnectionInfo;
    
    if (routingModel.PricingPlanId.HasValue)
    {
        pricingPlanId = routingModel.PricingPlanId.Value;
        lastChangeUtcDateTime = Delivery.Repository.LoadLastPricingPlanChangeUtcDateTime(connectionInfo, routingModel.PricingPlanId.Value);
        if (!lastChangeUtcDateTime.HasValue)
            throw DeliveryManager.CreatePricingPlanNotFoundException();
    }
    // ... load and return model
}
```

### **UPDATE** Operations
```csharp
// Same as CREATE - handles both Create and Update
public JsonResult SavePricingPlan(SavePricingPlanRequestModel requestModel)
{
    // Determine if Create or Update
    var lastChangeUtcDateTime = requestModel.DeliveryPricingPlanId.HasValue
        ? Delivery.Repository.LoadLastPricingPlanChangeUtcDateTime(User.GetIdentity().Operator.ConnectionInfo, requestModel.DeliveryPricingPlanId.Value)
        : null;
        
    // Create vs Update validation
    if (requestModel.DeliveryPricingPlanId.HasValue && !lastChangeUtcDateTime.HasValue)
        throw DeliveryManager.CreatePricingPlanNotFoundException();
        
    // Single save method handles both cases
    savedPricingPlan = PricingPlanSaveManager.Save(CreateSaveModel(requestModel), lastChangeUtcDateTime);
}
```

### **DELETE** Operations  
```csharp
[HttpPost]
[Authorize(Roles = PermissionNames.AeonDeliveryPricingPlanDelete)]
public JsonResult Delete(DeleteRequestModel requestModel)
{
    using var dataAccess = operatorDataAccessFactory.Create();
    using var transaction = dataAccess.BeginReadUncommittedTransaction();

    // Validation before delete
    ValidateDelete(dataAccess, requestModel.DeliveryPricingPlanId);
    if (ModelState.IsValid)
    {
        PricingPlanSaveManager.Delete(requestModel.DeliveryPricingPlanId);
        this.PutTempDataRedirectModel(localizedResources.PlanDeleted);
    }
    return ValidationJsonResult();
}

private void ValidateDelete(IOperatorDataAccess dataAccess, int deliveryPricingPlanId)
{
    var isPricingPlanHasDescendants = Repository.CheckPricingPlanHasDescendants(dataAccess, deliveryPricingPlanId);
    var isPricingPlanBeingUsedAsMasterPricingPlan = Repository.CheckPricingPlanBeingUserAsMasterPricingPlan(dataAccess, deliveryPricingPlanId);

    if (isPricingPlanHasDescendants)
        ModelState.AddModelError(localizedResources.PlanHasDescendantsError);
    if (isPricingPlanBeingUsedAsMasterPricingPlan)
        ModelState.AddModelError(localizedResources.PlanBeingUsedAsMasterPricingPlanError);
}
```

---

## Data Access Layer (Repository)

### Repository Constructor Pattern
```csharp
// Primary constructor with dependency injection
public sealed class Repository(Cantaloupe.Web.ICurrentIdentityOperatorDataAccessFactory operatorDataAccessFactory)
{
    // All methods use dataAccessFactory.Create() pattern
}
```

### Data Access Patterns
```csharp
// Standard query pattern
internal IList<PricingPlanModel> LoadPricingPlanSummaries()
{
    using var dataAccess = operatorDataAccessFactory.Create();
    return DeliveryPricingPlanCommon.Repository.CreateActivePricingPlanHistoryQuery(dataAccess)
        .AsEnumerable()
        .SelectToList(arg =>
            new PricingPlanModel
            {
                PricingPlanId = arg.PricingPlanHistory.DeliveryPricingPlanId,
                ParentPricingPlanId = arg.PricingPlanHistory.ParentDeliveryPricingPlanId,
                Name = arg.PricingPlanHistory.Name,
                // ... other mappings
            });
}

// Transaction pattern
internal IList<PackRow> LoadPacks()
{
    using var dataAccess = operatorDataAccessFactory.Create();
    using var dataAccessTransaction = dataAccess.BeginTransaction(IsolationLevel.ReadUncommitted);
    
    var itemQuery = CreateItemQuery(dataAccess);
    return (
        from item in itemQuery
        join pack in dataAccess.PackTable.Query on item.Id equals pack.ItemId
        join itemCategory in dataAccess.ItemCategoryTable.Query on item.ItemCategoryId equals itemCategory.Id into itemCategoryEntities
        from itemCategory in itemCategoryEntities.DefaultIfEmpty()
        where pack.Enabled
        select new PackRow
        {
            PackId = pack.Id,
            ItemsCount = pack.ItemsCount,
            // ... other properties
        })
        .ToList();
}
```

### Common Query Patterns
```csharp
// Entity filtering pattern
private static IQueryable<Item> CreateItemQuery(IOperatorDataAccess dataAccess) 
    => dataAccess.ItemTable.Query.Where(arg => !arg.Deleted);

// Permission-based filtering
var branchQuery = dataAccess.CreateCurrentUserFiltersRepository().CreateBranchQuery()
    .Where(arg => !arg.Deleted);

// Dictionary creation pattern  
internal Dictionary<int, decimal?> LoadCostInCentsByItemIdMap(int branchId)
{
    using var dataAccess = operatorDataAccessFactory.Create();
    using var dataAccessTransaction = dataAccess.BeginTransaction(IsolationLevel.ReadUncommitted);
    
    return Delivery.Repository.CreateItemCostSummaryQuery(dataAccess, branchQuery, itemQuery)
        .ToDictionary(arg => arg.Item.Id, arg => arg.CostInCents);
}
```

---

## Model & DTO Patterns

### Request Model Pattern
```csharp
[TsInterface(Namespace = TypeScriptNamespaces.DeliveryPricingPlanEditScripts)]
public sealed class SavePricingPlanRequestModel
{
    private readonly Collection<SavePackRuleModel> packRules = new();
    private readonly Collection<SaveItemCategoryRuleModel> itemCategoryRules = new();

    public int? DeliveryPricingPlanId { get; set; }

    [Required]
    [Display(Name = "Plan Name")]
    public ValidatableValue<string> Name { get; set; } = default!;

    [Required]
    [Display(Name = "Parent Pricing Plan")]
    public ValidatableValue<int?> ParentDeliveryPricingPlanId { get; set; } = default!;

    public string? Description { get; set; }
    public decimal? CostPlusInPercentage { get; set; }
    public DeliveryPricingPlanPackFilterType PackFilterType { get; set; }

    public IList<SavePackRuleModel> PackRules => packRules;
    public IList<SaveItemCategoryRuleModel> ItemCategoryRules => itemCategoryRules;
}
```

### Response Model Pattern
```csharp
public sealed class ListInitialDataModel
{
    public IList<PricingPlanModel> PricingPlans { get; set; } = default!;
    public string? AddUrl { get; set; }
    public string? ImportExportUrl { get; set; }
    public DownloadInitialData? ExcelExportInitialData { get; set; }
    public DeliveryPricingPlanListServerLocalizedResources ServerLocalizedResources { get; set; } = default!;
    public bool IsInvoiceOnlyItemsExists { get; set; }
}
```

### Data Transfer Objects (DTOs)
```csharp
// Row objects for data transfer
public class PackRow
{
    public int PackId { get; set; }
    public int ItemsCount { get; set; }
    public string PackName { get; set; } = default!;
    public int ItemId { get; set; }
    public bool IsInvoiceOnly { get; set; }
    public string ProductCode { get; set; } = default!;
    public string ItemName { get; set; } = default!;
    // ... other properties
}

// Model objects for business logic
public class PricingPlanModel
{
    public int PricingPlanId { get; set; }
    public int? ParentPricingPlanId { get; set; }
    public string Name { get; set; } = default!;
    public string? Description { get; set; }
    public decimal? CostPlusInPercentage { get; set; }
    public string? DetailUrl { get; set; }
    public string? EditUrl { get; set; }
}
```

---

## Validation & Error Handling

### Model State Validation
```csharp
// Standard validation pattern
public JsonResult SavePricingPlan(SavePricingPlanRequestModel requestModel)
{
    AssertModelStateIsValid();
    
    ValidateSave(requestModel);
    if (!ModelState.IsValid)
        return ValidationJsonResult();
        
    // Business logic...
    return ValidationJsonResult();
}

// Custom validation methods
private void ValidateSave(SavePricingPlanRequestModel requestModel)
{
    // Business rule validation
    if (someBusinessCondition)
        ModelState.AddModelError("Error message");
}
```

### Exception Handling
```csharp
// Constraint violation handling  
try
{
    savedPricingPlan = PricingPlanSaveManager.Save(CreateSaveModel(requestModel), lastChangeUtcDateTime);
}
catch (Exception exception) when (exception.IsConstraintViolation(DeliveryPricingPlan.NameUniqueConstraintName))
{
    ModelState.ValidateMvvmWithTranslation(requestModel, arg => arg.Name, validator => validator.AddIsUnique(false));
}

// Business logic exceptions
if (requestModel.DeliveryPricingPlanId.HasValue && !lastChangeUtcDateTime.HasValue)
    throw DeliveryManager.CreatePricingPlanNotFoundException();
```

### Error Response Pattern
```csharp
// ValidationJsonResult pattern - returns ModelState errors as JSON
return ValidationJsonResult();

// Success with redirect
Response.AddRedirectToUrlHeader(Url.DeliveryPricingPlanDetail(savedPricingPlan.PricingPlanId!.Value));
this.PutTempDataRedirectModel(FormatUtilities.Format(localizedResources.PlanSaved, requestModel.Name.Value));
```

---

## Authorization & Security

### Permission-Based Access
```csharp
// Class-level authorization
[Authorize(Roles = PermissionNames.AeonDeliveryPricingPlanDetailPage)]
public partial class DeliveryPricingPlanEditController

// Method-level authorization  
[Authorize(Roles = PermissionNames.AeonDeliveryPricingPlanEditPage)]
public JsonResult SavePricingPlan(SavePricingPlanRequestModel requestModel)

[Authorize(Roles = PermissionNames.AeonDeliveryPricingPlanDelete)]
public JsonResult Delete(DeleteRequestModel requestModel)
```

### Role-Based UI Features
```csharp
// Conditional URL assignment based on permissions
if (User.IsInRole(PermissionNames.AeonDeliveryPricingPlanDetailPage))
    sortedPricingPlans.ForEach(arg => arg.DetailUrl = Url.DeliveryPricingPlanDetail(arg.PricingPlanId));

if (User.IsInRole(PermissionNames.AeonDeliveryPricingPlanEditPage))
    sortedPricingPlans.ForEach(arg => arg.EditUrl = Url.DeliveryPricingPlanEdit(arg.PricingPlanId));

// Conditional features
AddUrl = User.IsInRole(PermissionNames.AeonDeliveryPricingPlanCreate) ? Url.DeliveryPricingPlanCreate() : null,
```

### Identity & Context
```csharp
// Current user context
var connectionInfo = User.GetIdentity().Operator.ConnectionInfo;
var userIdentity = User.GetIdentity();

// User filtering in repositories  
var branchQuery = dataAccess.CreateCurrentUserFiltersRepository().CreateBranchQuery();
```

---

## File Organization & Naming

### Feature-Based Organization
```
DeliveryFeatures/
├── DeliveryPricingPlanListFeature/
│   ├── DeliveryPricingPlanListController.cs      // Main controller
│   ├── Repository.cs                             // Data access
│   ├── ListInitialDataModel.cs                   // Response models
│   ├── PricingPlanModel.cs                       // Domain models
│   ├── PackRow.cs                                // DTOs
│   └── *.cshtml                                  // Views
├── DeliveryPricingPlanEditFeature/
│   ├── DeliveryPricingPlanEditController.cs      // Main controller  
│   ├── DeliveryPricingPlanEditController.*.cs    // Partial classes
│   ├── Repository.cs                             // Data access
│   ├── Save*RequestModel.cs                      // Request models
│   ├── Edit*Model.cs                             // Edit models
│   ├── Delete*.cs                                // Delete models
│   └── *.cshtml                                  // Views
```

### Naming Conventions
```csharp
// Controller naming
{Feature}Controller.cs              // Main controller
{Feature}Controller.{Aspect}.cs     // Partial controllers

// Model naming  
{Action}RequestModel.cs             // Request DTOs
{Action}ResponseModel.cs            // Response DTOs  
{Entity}Model.cs                    // Domain models
{Entity}Row.cs                      // Data transfer objects
{Action}InitialDataModel.cs         // Initial page load models

// Repository naming
Repository.cs                       // Main repository per feature
{Specific}Repository.cs             // Specialized repositories
```

---

## Complete CRUD Example

### DeliveryPricingPlan Feature - Full CRUD
```csharp
// 1. LIST (Read Multiple)
[HttpPost]
public JsonResult ListInitialData()
{
    var pricingPlans = repository.LoadPricingPlanSummaries(); // Repository call
    var sortedPricingPlans = PricingPlanManager.CreateSortedPricingPlans(pricingPlans); // Business logic
    
    // Permission-based features
    if (User.IsInRole(PermissionNames.AeonDeliveryPricingPlanDetailPage))
        sortedPricingPlans.ForEach(arg => arg.DetailUrl = Url.DeliveryPricingPlanDetail(arg.PricingPlanId));
    
    return Json(new ListInitialDataModel { PricingPlans = sortedPricingPlans, /* ... */ });
}

// 2. DETAIL (Read Single)  
[HttpPost]
public JsonResult EditInitialData(EditInitialDataRoutingModel routingModel)
{
    var connectionInfo = User.GetIdentity().Operator.ConnectionInfo;
    
    // Load existing or prepare new
    if (routingModel.PricingPlanId.HasValue)
    {
        var lastChangeUtcDateTime = Delivery.Repository.LoadLastPricingPlanChangeUtcDateTime(connectionInfo, routingModel.PricingPlanId.Value);
        if (!lastChangeUtcDateTime.HasValue)
            throw DeliveryManager.CreatePricingPlanNotFoundException();
    }
    
    // Build comprehensive model
    var model = new EditInitialDataModel { /* ... */ };
    return Json(model);
}

// 3. SAVE (Create + Update)
[HttpPost]
[Authorize(Roles = PermissionNames.AeonDeliveryPricingPlanEditPage)]
public JsonResult SavePricingPlan(SavePricingPlanRequestModel requestModel)
{
    AssertModelStateIsValid();
    ValidateSave(requestModel);
    if (!ModelState.IsValid)
        return ValidationJsonResult();

    SavedPricingPlan? savedPricingPlan = null;
    try
    {
        savedPricingPlan = PricingPlanSaveManager.Save(CreateSaveModel(requestModel), lastChangeUtcDateTime);
    }
    catch (Exception exception) when (exception.IsConstraintViolation(DeliveryPricingPlan.NameUniqueConstraintName))
    {
        ModelState.ValidateMvvmWithTranslation(requestModel, arg => arg.Name, validator => validator.AddIsUnique(false));
    }
    
    if (savedPricingPlan?.SaveResult == SaveResult.Saved)
    {
        Response.AddRedirectToUrlHeader(Url.DeliveryPricingPlanDetail(savedPricingPlan.PricingPlanId!.Value));
        this.PutTempDataRedirectModel(FormatUtilities.Format(localizedResources.PlanSaved, requestModel.Name.Value));
    }
    
    return ValidationJsonResult();
}

// 4. DELETE
[HttpPost] 
[Authorize(Roles = PermissionNames.AeonDeliveryPricingPlanDelete)]
public JsonResult Delete(DeleteRequestModel requestModel)
{
    using var dataAccess = operatorDataAccessFactory.Create();
    using var transaction = dataAccess.BeginReadUncommittedTransaction();

    ValidateDelete(dataAccess, requestModel.DeliveryPricingPlanId);
    if (ModelState.IsValid)
    {
        PricingPlanSaveManager.Delete(requestModel.DeliveryPricingPlanId);
        this.PutTempDataRedirectModel(localizedResources.PlanDeleted);
    }
    return ValidationJsonResult();
}
```

---

## C# Category Analysis

### **Language Features Used**
```csharp
// 1. Primary Constructors (C# 12)
public sealed class DeliveryPricingPlanListController(
    IExcelExporter excelExporter,
    Repository repository) : BaseController

// 2. Nullable Reference Types (C# 8)
public string? Description { get; set; }
public ValidatableValue<string> Name { get; set; } = default!;

// 3. Pattern Matching (C# 8/9/10)
catch (Exception exception) when (exception.IsConstraintViolation(DeliveryPricingPlan.NameUniqueConstraintName))

switch (savedPricingPlan.SaveResult)
{
    case SaveResult.Saved: /* ... */ break;
    case SaveResult.FailedBecauseOfInheritanceCycle: /* ... */ break;
}

// 4. LINQ Query Expressions (C# 3)
return (
    from item in itemQuery
    join pack in dataAccess.PackTable.Query on item.Id equals pack.ItemId
    join itemCategory in dataAccess.ItemCategoryTable.Query on item.ItemCategoryId equals itemCategory.Id into itemCategoryEntities
    from itemCategory in itemCategoryEntities.DefaultIfEmpty()
    where pack.Enabled
    select new PackRow { /* ... */ }
).ToList();

// 5. Collection Expressions & Initialization (C# 3+)
private readonly Collection<SavePackRuleModel> packRules = new();
public IList<SavePackRuleModel> PackRules => packRules;

// 6. Expression Bodies (C# 6)
public IList<SavePackRuleModel> PackRules => packRules;
private static IQueryable<Item> CreateItemQuery(IOperatorDataAccess dataAccess) 
    => dataAccess.ItemTable.Query.Where(arg => !arg.Deleted);

// 7. String Interpolation (C# 6)
AssertUtilities.State(pricingPlan != null, $"Pricing Plan ID {deliveryPricingPlanId} not found for '{effectiveUtcDateTime}'.");

// 8. Using Declarations (C# 8)
using var dataAccess = operatorDataAccessFactory.Create();
using var transaction = dataAccess.BeginReadUncommittedTransaction();

// 9. Local Functions (C# 7)
private ListInitialDataModel CreateListInitialData()
{
    var pricingPlans = repository.LoadPricingPlanSummaries();
    // Local processing logic
}
```

### **Framework Patterns Used**
```csharp
// 1. ASP.NET MVC Attributes
[HttpPost]
[Authorize(Roles = PermissionNames.AeonDeliveryPricingPlanEditPage)]
[TsInterface(Namespace = TypeScriptNamespaces.DeliveryPricingPlanEditScripts)]

// 2. Data Annotations
[Required]
[Display(Name = "Plan Name")]
public ValidatableValue<string> Name { get; set; } = default!;

// 3. Dependency Injection (Constructor)
public sealed class Repository(ICurrentIdentityOperatorDataAccessFactory operatorDataAccessFactory)

// 4. Entity Framework Patterns
using var dataAccessTransaction = dataAccess.BeginTransaction(IsolationLevel.ReadUncommitted);
```

### **Design Patterns Used**
```csharp
// 1. Repository Pattern
public class Repository(ICurrentIdentityOperatorDataAccessFactory operatorDataAccessFactory)
{
    internal IList<PricingPlanModel> LoadPricingPlanSummaries() { }
}

// 2. Factory Pattern  
ICurrentIdentityOperatorDataAccessFactory operatorDataAccessFactory

// 3. Builder Pattern
var model = new EditInitialDataModel { /* property initialization */ };

// 4. Service Layer Pattern  
PricingPlanSaveManager.Save(CreateSaveModel(requestModel), lastChangeUtcDateTime);

// 5. Command Pattern (Implicit)
public JsonResult SavePricingPlan(SavePricingPlanRequestModel requestModel)
```

---

## Best Practices Summary

### **CRUD Operation Best Practices**
1. **Single Save Method**: Handle both Create and Update in one method using nullable ID
2. **Validation Before Action**: Always validate before performing CRUD operations
3. **Transaction Management**: Use proper transaction scoping for data consistency
4. **Permission Checking**: Apply both class-level and method-level authorization  
5. **Error Handling**: Handle constraint violations and business rule failures gracefully

### **Repository Best Practices**
1. **Using Statements**: Always use `using` for data access disposal
2. **Transaction Isolation**: Use `ReadUncommitted` for performance where appropriate
3. **Query Reusability**: Create shared query methods for common filters
4. **Mapping at Repository**: Convert entities to domain models in repository layer
5. **Dictionary Patterns**: Use `ToDictionary()` for efficient lookups

### **Model Best Practices**  
1. **Request/Response Separation**: Separate models for requests and responses
2. **Validation Attributes**: Use data annotations for client/server validation
3. **TypeScript Generation**: Use `[TsInterface]` for frontend integration
4. **Nullable References**: Properly handle nullable vs non-nullable properties
5. **Collection Initialization**: Use `Collection<T>` with property exposure

### **Security Best Practices**
1. **Layered Authorization**: Class-level base + method-level specific permissions
2. **User Context**: Access `User.GetIdentity()` for current user information  
3. **Permission-Based Features**: Conditionally expose functionality based on roles
4. **Input Validation**: Always validate input at controller and model levels

---

## Key File Locations Referenced
- **Controllers**: `c:\Cantaloupe\Versioned\main\Src\Aeon\Seed.Aeon.Website\DeliveryFeatures\{Feature}\*Controller.cs`
- **Repositories**: `c:\Cantaloupe\Versioned\main\Src\Aeon\Seed.Aeon.Website\DeliveryFeatures\{Feature}\Repository.cs`
- **Models**: `c:\Cantaloupe\Versioned\main\Src\Aeon\Seed.Aeon.Website\DeliveryFeatures\{Feature}\*Model.cs`
- **Entity Framework**: `c:\Cantaloupe\Versioned\main\Src\Libraries\Business\Data\Data.OperatorSchema\Entities\`

**Analysis Coverage**: 25+ DeliveryFeatures controllers analyzed for comprehensive CRUD patterns.
