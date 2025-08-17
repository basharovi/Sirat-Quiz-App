# API Controller Patterns

## Context
Standard patterns for ASP.NET Core Web API controllers in the Cantaloupe codebase, covering REST conventions, authentication, request/response patterns, and error handling across all delivery and business features.

## Flow
```mermaid
graph TD
    A[HTTP Request] --> B[Controller Action]
    B --> C[Authentication Check]
    C --> D[Permission Validation]
    D --> E[Request Validation]
    E --> F[Business Logic]
    F --> G[Repository/Data Access]
    G --> H[Response Mapping]
    H --> I[HTTP Response]
```

## Data & Entities

### Standard Controller Structure
| Component | Pattern | Example | Notes |
|-----------|---------|---------|-------|
| Controller Name | `{Feature}Controller` | `DeliveryOrderEditController` | Feature-based naming |
| Base Class | `Controller` | `public class Controller : Controller` | Standard ASP.NET Core base |
| Constructor | Primary constructor | `public Controller(IDependency dep)` | Modern C# pattern |
| Action Names | RESTful verbs | `Get`, `Post`, `Put`, `Delete` | HTTP verb alignment |
| Route Patterns | Feature-based | `[Route("api/delivery/orders")]` | Consistent API structure |

### Request/Response Patterns
| Pattern | Request Type | Response Type | Example |
|---------|--------------|---------------|---------|
| Get Single | `int id` | `EntityModel` | `GetOrder(int id)` |
| Get List | `FilterModel` | `List<EntityModel>` | `GetOrders(OrderFilter filter)` |
| Create | `CreateModel` | `EntityModel` or `void` | `PostOrder(CreateOrderModel model)` |
| Update | `UpdateModel` | `EntityModel` or `void` | `PutOrder(UpdateOrderModel model)` |
| Delete | `int id` | `void` | `DeleteOrder(int id)` |

## Business Rules / Edge Cases

### Authentication & Authorization
- ✅ **ALWAYS use** `[Authorize]` attribute on controller or action level
- ✅ **ALWAYS validate** specific permissions using custom attributes or manual checks
- ✅ **ALWAYS check** operator context for multi-tenant operations
- ❌ **NEVER skip** permission validation even for internal APIs

### Request Validation
- ✅ **ALWAYS validate** model state using `ModelState.IsValid`
- ✅ **ALWAYS use** `[Required]`, `[Range]`, etc. attributes on request models
- ✅ **ALWAYS sanitize** user input, especially for SQL queries or file operations
- ❌ **NEVER trust** client-side validation alone

### Error Handling
- ✅ **ALWAYS return** appropriate HTTP status codes (200, 400, 404, 500)
- ✅ **ALWAYS provide** meaningful error messages for 400 Bad Request
- ✅ **ALWAYS log** exceptions with sufficient context for debugging
- ❌ **NEVER expose** sensitive information in error responses

### Performance & Caching
- ✅ **ALWAYS use** `ReadUncommittedTransaction` for read-only operations
- ✅ **CONSIDER** response caching for frequently requested data
- ✅ **ALWAYS paginate** large result sets
- ❌ **NEVER return** unbounded collections without pagination

## Files to Check

### Controller Examples
- `Versioned/main/Src/Aeon/Seed.Aeon.Website/DeliveryFeatures/DeliveryOrderEditFeature/DeliveryOrderEditController.cs`
- `Versioned/main/Src/Aeon/Seed.Aeon.Website/DeliveryFeatures/DeliveryMasterInvoiceEditFeature/DeliveryMasterInvoiceEditController.cs`
- `Versioned/main/Src/Aeon/Seed.Aeon.Website/DeliveryFeatures/DeliveryPaymentEditFeature/DeliveryPaymentEditController.cs`

### Base Classes & Utilities
- `Versioned/main/Src/Libraries/Platform/Web/` - Base controller classes
- `Versioned/main/Src/Libraries/Platform/Utilities/` - Request/response utilities
- Authorization attributes and permission helpers

### Model Examples
- Request/Response models in each feature folder
- Validation attribute examples
- DTO mapping patterns

## Open Questions / TODO

- [ ] Standardize API versioning strategy across all controllers
- [ ] Document consistent pagination patterns and metadata
- [ ] Create base controller with common functionality (error handling, logging)
- [ ] Establish OpenAPI/Swagger documentation standards
- [ ] Define consistent async/await patterns for controller actions

---

## Detailed Patterns

### Controller Structure Template

```csharp
[Route("api/delivery/orders")]
[Authorize]
public class DeliveryOrderEditController(
    ICurrentIdentityOperatorDataAccessFactory dataAccessFactory,
    IUserIdentityResolver userIdentityResolver) : Controller
{
    [HttpGet("{id}")]
    public ActionResult<DeliveryOrderModel> Get(int id)
    {
        // Validation
        if (id <= 0)
            return BadRequest("Invalid order ID");
            
        // Permission check (if needed beyond [Authorize])
        // Business logic
        var model = Repository.LoadOrder(id);
        
        if (model == null)
            return NotFound($"Order {id} not found");
            
        return Ok(model);
    }
    
    [HttpPost]
    public ActionResult<DeliveryOrderModel> Post([FromBody] CreateDeliveryOrderModel request)
    {
        if (!ModelState.IsValid)
            return BadRequest(ModelState);
            
        try
        {
            var model = Repository.CreateOrder(request);
            return CreatedAtAction(nameof(Get), new { id = model.Id }, model);
        }
        catch (ArgumentException ex)
        {
            return BadRequest(ex.Message);
        }
        catch (InvalidOperationException ex)
        {
            return Conflict(ex.Message);
        }
    }
}
```

### Request Model Patterns

```csharp
public class CreateDeliveryOrderModel
{
    [Required]
    public int DeliveryPointId { get; set; }
    
    [Required]
    public DateTime ScheduledDate { get; set; }
    
    [Required]
    [MinLength(1, ErrorMessage = "At least one pack is required")]
    public List<DeliveryOrderPackModel> Packs { get; set; } = new();
    
    [Range(0, double.MaxValue, ErrorMessage = "Total must be non-negative")]
    public decimal Total { get; set; }
}

public class DeliveryOrderPackModel  
{
    [Required]
    public int ItemId { get; set; }
    
    [Required]
    public int PackId { get; set; }
    
    [Range(1, int.MaxValue, ErrorMessage = "Quantity must be positive")]
    public int Quantity { get; set; }
    
    [Range(0, int.MaxValue, ErrorMessage = "Price must be non-negative")]  
    public int PriceInCents { get; set; }
}
```

### Response Model Patterns

```csharp
public class DeliveryOrderModel
{
    public int Id { get; set; }
    public int DeliveryPointId { get; set; }
    public string DeliveryPointName { get; set; }
    public DateTime ScheduledDate { get; set; }
    public DateTime? DeliveredDate { get; set; }
    public decimal Total { get; set; }
    public string Status { get; set; }
    public List<DeliveryOrderPackModel> Packs { get; set; } = new();
}

// For list operations
public class DeliveryOrderListModel
{
    public int Id { get; set; }
    public string DeliveryPointName { get; set; }
    public DateTime ScheduledDate { get; set; }
    public decimal Total { get; set; }
    public string Status { get; set; }
    // Minimal fields for list display
}
```

### Error Response Patterns

```csharp
// Validation errors
if (!ModelState.IsValid)
{
    var errors = ModelState
        .Where(x => x.Value.Errors.Count > 0)
        .ToDictionary(
            kvp => kvp.Key,
            kvp => kvp.Value.Errors.Select(e => e.ErrorMessage).ToArray()
        );
    return BadRequest(errors);
}

// Business logic errors
try
{
    // Business operation
}
catch (ArgumentException ex)
{
    return BadRequest(new { message = ex.Message, type = "validation" });
}
catch (InvalidOperationException ex)
{
    return Conflict(new { message = ex.Message, type = "business_rule" });
}
catch (UnauthorizedAccessException)
{
    return Forbid();
}
```

### Pagination Patterns

```csharp
[HttpGet]
public ActionResult<PagedResult<DeliveryOrderListModel>> Get(
    [FromQuery] int page = 1,
    [FromQuery] int pageSize = 50,
    [FromQuery] string search = null)
{
    if (page < 1) page = 1;
    if (pageSize < 1 || pageSize > 100) pageSize = 50;
    
    var result = Repository.LoadOrdersPaged(page, pageSize, search);
    
    return Ok(new PagedResult<DeliveryOrderListModel>
    {
        Items = result.Items,
        TotalCount = result.TotalCount,
        Page = page,
        PageSize = pageSize,
        TotalPages = (int)Math.Ceiling((double)result.TotalCount / pageSize)
    });
}
```

### Authentication & Permission Patterns

```csharp
[Authorize]
[RequirePermission("AeonDeliveryOrderEditPage")]
public class DeliveryOrderEditController : Controller
{
    // Actions inherit authorization
    
    [RequirePermission("DeliveryDeleteOrder")]
    public ActionResult Delete(int id)
    {
        // Additional permission required for delete
    }
}
```
