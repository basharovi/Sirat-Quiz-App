# Module 14: API Services - Complete Architecture

## 🎯 Overview

This module documents Cantaloupe's comprehensive API services architecture, encompassing both modern RESTful APIs and legacy WCF services that provide external integration capabilities, internal service communication, and mobile application support. The API infrastructure serves as the primary interface for external partners, mobile applications, and inter-service communication across the Cantaloupe ecosystem.

## 📊 Architecture Diagram

```
                    Cantaloupe API Services Architecture

┌─ External Consumers ────────────────────────────────────────────────────────────┐
│                                                                                 │
│  ┌─Mobile Apps──┐  ┌─Third-Party──┐  ┌─Partner APIs─┐  ┌─Integration──┐         │
│  │ SeedMobile   │  │ POS Systems  │  │ VIP Systems  │  │ Sync Services │         │
│  │ Driver App   │  │ Payment      │  │ USA Tech     │  │ Billing APIs  │         │
│  │ Warehouse    │  │ Providers    │  │ Canteen      │  │ External CRM  │         │
│  └──────────────┘  └──────────────┘  └──────────────┘  └───────────────┘         │
│         │                │               │                      │               │
└─────────┼────────────────┼───────────────┼──────────────────────┼───────────────┘
          │                │               │                      │
          ▼                ▼               ▼                      ▼
┌─────────────────────────────────────────────────────────────────────────────────┐
│                        API Gateway & Load Balancer                             │
│                     (Authentication, Rate Limiting, Routing)                    │
└─────────────────────────────────────────────────────────────────────────────────┘
          │                │               │                      │
          ▼                ▼               ▼                      ▼
┌─────────────────────────────────────────────────────────────────────────────────┐
│                           API Service Layer                                    │
│                                                                                 │
│  ┌─RESTful APIs (.NET 8)──────────────────┐  ┌─WCF Services (.NET Framework)──┐ │
│  │                                        │  │                               │ │
│  │ ┌─SeedMobile.DriverWebApi─────────────┐ │  │ ┌─SyncPos.Website──────────┐   │ │
│  │ │ • Driver route management          │ │  │ │ • Product catalog sync   │   │ │
│  │ │ • Asset tracking integration      │ │  │ │ • Location data export   │   │ │
│  │ │ • Operator selection               │ │  │ │ • POS system integration │   │ │
│  │ │ • Schedule management              │ │  │ │ • ServiceContract/Operation │ │
│  │ │ • OpenAPI/Swagger documentation   │ │  │ └───────────────────────────┘   │ │
│  │ │ • Authentication & authorization  │ │  │                               │ │
│  │ └────────────────────────────────────┘ │  │ ┌─SyncVdiMicromarkets─────────┐ │
│  │                                        │  │ │ • Secure service endpoints │ │
│  │ ┌─Billing.Processor───────────────────┐ │  │ │ • VDI data integration    │ │
│  │ │ • Billing calculation APIs         │ │  │ │ • WCF service host        │ │
│  │ │ • Invoice generation endpoints     │ │  │ └───────────────────────────┘ │
│  │ │ • Export service APIs              │ │  │                               │ │
│  │ │ • Health check endpoints          │ │  │ ┌─SyncPrepickAutomation──────┐   │ │
│  │ │ • ServiceController pattern       │ │  │ │ • Automated sync services │   │ │
│  │ └────────────────────────────────────┘ │  │ │ • DryIoc service factory  │   │ │
│  │                                        │  │ │ • Service contract impl  │   │ │
│  │ ┌─SmartCoolerAlert.Website──────────────┐ │  │ └───────────────────────────┘   │ │
│  │ │ • Alert management APIs            │ │  └───────────────────────────────────┘ │
│  │ │ • NoSQL integration                │ │                                        │
│  │ │ • Health monitoring endpoints      │ │                                        │
│  │ │ • Custom error handling           │ │                                        │
│  │ └────────────────────────────────────┘ │                                        │
│  └────────────────────────────────────────┘                                        │
└─────────────────────────────────────────────────────────────────────────────────┘
                                       │
                                       ▼
┌─────────────────────────────────────────────────────────────────────────────────┐
│                          Backend Integration Layer                             │
│                                                                                 │
│  ┌─Service Integration─────────────────┐  ┌─Client Generation───────────────────┐ │
│  │                                     │  │                                    │ │
│  │ ┌─Database Access──────────────────┐ │  │ ┌─OpenAPI Code Generation────────┐  │ │
│  │ │ • SeedMaster database           │ │  │ │ • NSwag client generation     │  │ │
│  │ │ • Operator-specific databases   │ │  │ │ • TypeScript/C# client libs   │  │ │
│  │ │ • NoSQL document stores         │ │  │ │ • Automatic API versioning    │  │ │
│  │ │ • Connection pooling            │ │  │ │ • Public API surface tracking │  │ │
│  │ └─────────────────────────────────┘ │  │ └────────────────────────────────┘  │ │
│  │                                     │  │                                    │ │
│  │ ┌─Business Services────────────────┐ │  │ ┌─Client Libraries───────────────┐  │ │
│  │ │ • SeedServices integration      │ │  │ │ • Billing.ProcessorClient     │  │ │
│  │ │ • DeliveryServices              │ │  │ │ • Billing.Website.Client      │  │ │
│  │ │ • BillingServices               │ │  │ │ • BulkBilling.ProcessorClient │  │ │
│  │ │ • SchedulingServices            │ │  │ │ • Warehouse.ProcessorClient   │  │ │
│  │ │ • AssetTracking integration     │ │  │ │ • Auto-generated exceptions   │  │ │
│  │ └─────────────────────────────────┘ │  │ └────────────────────────────────┘  │ │
│  └─────────────────────────────────────┘  └────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────────────────────────┘
```

## 🏗️ Core Components

### 1. RESTful API Services (.NET 8)

**Modern REST API Architecture** using ASP.NET Core Web API with OpenAPI specification

#### 1.1 SeedMobile Driver API

**Purpose**: Mobile application backend providing route management and operational support for delivery drivers

**Project Structure**:
```
SeedMobile.DriverWebApi/
├── Program.cs                          # Application entry point
├── Startup.cs                          # Service configuration
├── api.http                           # HTTP testing definitions
├── SeedMobile.DriverWebApi_OpenAPI.json # OpenAPI specification
├── OperatorsFeature/
│   ├── OperatorsController.cs         # Operator selection API
│   ├── Data/OperatorsManager.cs       # Business logic
│   └── Models/OperatorSelectionSet.cs # Response models
├── RoutesFeature/
│   ├── RoutesController.cs            # Route management API
│   ├── Data/RoutesManager.cs          # Route business logic
│   └── Models/Route.cs                # Route data models
├── SchedulesFeature/                   # Schedule management
├── DeviceFeature/                      # Device management
└── AssetTrackingFeature/               # Asset tracking integration
```

**API Endpoints**:
```csharp
[ApiController]
[Route("api/[controller]")]
public class OperatorsController(OperatorsManager operatorsManager) : ControllerBase
{
    [HttpGet]
    [ProducesResponseType(typeof(OperatorSelectionSet), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [AllowOptionalOperator]
    [AllowOptionalSeedMobileDeviceKey]
    public IActionResult LoadAvailableOperators()
    {
        var currentIdentity = User.GetIdentity();
        var model = operatorsManager.GetOperatorSelectionSet(currentIdentity);
        return Ok(model);
    }
}

[ApiController]
[Route("api/[controller]")]
public class RoutesController(RoutesManager routesManager) : ControllerBase
{
    [HttpGet]
    [ProducesResponseType(typeof(List<Route>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [AllowOptionalSeedMobileDeviceKey]
    public IActionResult LoadRoutes()
    {
        var routes = routesManager.GetRoutes(User.GetIdentity());
        return Ok(routes.ToList());
    }
}
```

**Service Configuration**:
```csharp
public class Startup : BaseStartup
{
    protected override bool AuthorizationRequired => true;
    protected override bool RequestCompressionRequired => false;

    public override void ConfigureServices(IServiceCollection services)
    {
        base.ConfigureServices(services);
        services
            .AddSeedServices()
            .AddSchedulingServices()
            .AddStorageServices()
            .AddBasicAuthentication()
            .AddCoilsServices()
            .AddDeliveryServices();

        // Feature-specific services
        services.TryAddScoped<IRepository, Repository>();
        services.TryAddScoped<OperatorsManager>();
        services.TryAddScoped<RoutesRepository>();
        services.TryAddScoped<RoutesManager>();
        services.TryAddScoped<SchedulesRepository>();
        services.TryAddScoped<ScheduleBuilder>();
        
        services.AddAssetTracking();
    }

    protected override IEnumerable<IOperationProcessor> ResolveRequiredSwaggerProcessors(IServiceProvider serviceProvider)
    {
        return base.ResolveRequiredSwaggerProcessors(serviceProvider)
            .Concat(new IOperationProcessor[]
            {
                new OpenApiOperatorCodeHeaderProcessor(),
                new OpenApiSeedMobileDeviceKeyHeaderProcessor(),
                new OpenApiAcceptVersionHeaderProcessor(),
            });
    }
}
```

#### 1.2 Billing Processor API

**Purpose**: Enterprise billing system API providing billing calculation, invoice generation, and export services

**Service Architecture**:
```csharp
public sealed class ServiceController(
    Generating.BillingProcessorWorker billingProcessorWorker,
    GeneratingOld.BillingProcessorWorker oldBillingProcessorWorker,
    DetailedReportExportWorker detailedReportExportWorker)
    : ControllerBase
{
    [HttpPost]
    [Route(nameof(Ping))]
    public void Ping()
    {
        oldBillingProcessorWorker.Ping();
    }

    [HttpPost]
    [Route(nameof(PingNewEngine))]
    public void PingNewEngine()
    {
        billingProcessorWorker.Ping();
    }

    [HttpPost]
    [Route(nameof(PingExport))]
    public void PingExport()
    {
        detailedReportExportWorker.Ping();
    }
}
```

**Service Configuration**:
```csharp
public class Startup : BaseStartup
{
    public override void ConfigureServices(IServiceCollection services)
    {
        base.ConfigureServices(services);

        services
            .AddSeedServices()
            .AddBillingServices()
            .AddStorageServices()
            .AddHttpClient();
        
        services.AddApplicationConfiguration<ApplicationConfiguration>();

        // Billing processors
        services.TryAddScoped<Repository>();
        services.TryAddScoped<Generating.BillingCalculator>();
        services.TryAddScoped<Generating.Generator>();
        services.TryAddScoped<Generating.BillingProcessorWorker>();
        
        // Export services
        services.TryAddScoped<BlobExportManager>();
        services.TryAddScoped<DetailedReportExportWorker>();
        services.TryAddScoped<BillingPlanManagerFactory>();
    }
}
```

#### 1.3 Smart Cooler Alert API

**Purpose**: IoT device alert management system with real-time monitoring capabilities

**API Configuration**:
```csharp
public class Startup : BaseStartup
{
    protected override bool AuthorizationRequired => true;

    public override void ConfigureServices(IServiceCollection services)
    {
        base.ConfigureServices(services);

        services.TryAddScoped<IAuthorizationManager>(_ => 
            new OperatorLessAuthorizationManager(PermissionNames.SmartCoolerAlertWebsiteAccess));

        services.AddHealthChecks();
        services
            .AddIdentityServices()
            .AddHttpContextAccessor()
            .AddSeedServices()
            .AddBasicAuthentication()
            .AddNoSqlServices();

        // Alert-specific services
        services.AddNoSqlContainer<SmartCoolerAlertIntegration>();
        services.TryAddScoped<AlertManager>();
        services.TryAddScoped<AlertMailer>();
        services.TryAddScoped<Repository>();

        // Custom error handling
        services.AddControllers().ConfigureApiBehaviorOptions(options =>
        {
            options.InvalidModelStateResponseFactory = context =>
            {
                var problems = new CustomBadRequest(context).CreateCustomUnprocessableEntityResponse();
                return new BadRequestObjectResult(problems) { 
                    StatusCode = StatusCodes.Status422UnprocessableEntity 
                };
            };
        });
    }

    protected override IEnumerable<IOperationProcessor> ResolveRequiredSwaggerProcessors(IServiceProvider serviceProvider)
    {
        return base.ResolveRequiredSwaggerProcessors(serviceProvider)
            .Concat(new IOperationProcessor[]
            {
                new OpenApiAcceptVersionHeaderProcessor(),
            });
    }
}
```

### 2. WCF Services (.NET Framework)

**Legacy SOAP-based services** providing integration with older systems and specialized protocols

#### 2.1 SyncPos WCF Service

**Purpose**: Point-of-Sale system integration providing product catalog and location synchronization

**Service Contract**:
```csharp
[ServiceContract(Name = "Service", Namespace = "http://mycantaloupe.com/2015/01/SyncPos")]
public interface IService
{
    [OperationContract]
    Collection<Product> DownloadProducts([MessageParameter(Name = "OperatorCode")] string operatorCode);

    [OperationContract]
    Collection<ProductPack> DownloadProductPacks([MessageParameter(Name = "OperatorCode")] string operatorCode);

    [OperationContract]
    Collection<ProductPackBarcode> DownloadProductPackBarcodes([MessageParameter(Name = "OperatorCode")] string operatorCode);

    [OperationContract]
    Collection<Location> DownloadLocations([MessageParameter(Name = "OperatorCode")] string operatorCode);
}
```

**Service Implementation**:
```csharp
[ServiceBehavior(InstanceContextMode = InstanceContextMode.PerCall)]
public class Service(ILog log, IUserIdentityResolver userIdentityResolver) : IService
{
    internal const string Namespace = "http://schemas.datacontract.org/2004/07/Cantaloupe.Seed.SyncPos.Website";

    public Collection<Product> DownloadProducts(string operatorCode)
    {
        log.Info($"{operatorCode} products request from {GetAddress(OperationContext.Current)}.");
        AssertUtilities.ArgumentNotNullOrEmpty(operatorCode, "operatorId");
        var operatorInfo = LoadAndAssertOperatorInfo(operatorCode);
        var products = Repository.LoadProducts(operatorInfo.DataAccessConnectionInfo, operatorInfo.OperatorId);
        return products.WrapToCollection();
    }

    public Collection<ProductPack> DownloadProductPacks(string operatorCode)
    {
        log.Info($"{operatorCode} product packs request from {GetAddress(OperationContext.Current)}.");
        AssertUtilities.ArgumentNotNullOrEmpty(operatorCode, "operatorId");
        var operatorInfo = LoadAndAssertOperatorInfo(operatorCode);
        var productPacks = Repository.LoadProductPacks(operatorInfo.DataAccessConnectionInfo, operatorInfo.OperatorId);
        return productPacks.WrapToCollection();
    }

    // Additional service methods...
}
```

**WCF Configuration**:
```csharp
public class Startup : BaseStartup<Service, IService>
{
    public override void ConfigureServices(IServiceCollection services)
    {
        base.ConfigureServices(services);

        services
            .AddSeedServices()
            .AddSeedAuthentication(BuildAuthorizationManager)
            .AddApplicationConfiguration<ApplicationConfiguration>()
            .AddScoped<WcfBindingConfiguration>(serviceProvider => 
                serviceProvider.GetRequiredService<ApplicationConfiguration>().WcfBindingConfiguration);
    }

    private IAuthorizationManager BuildAuthorizationManager(IServiceProvider serviceProvider)
    {
        const string SyncPosWebsiteAccessPermission = "SyncPosWebsite.Access";
        return new OperatorLessAuthorizationManager(SyncPosWebsiteAccessPermission);
    }

    protected override ServiceBindingType ResolveBindingType() => ServiceBindingType.HttpBinding;
}
```

#### 2.2 Micromarkets VDI Service

**Service Host Configuration**:
```xml
<%@ ServiceHost Language="C#" Debug="true" Service="SyncVdiMicromarkets.Server" CodeBehind="SecureService.svc.cs" %>
```

#### 2.3 Prepick Automation Service

**Service Host with DryIoc Factory**:
```xml
<%@ ServiceHost Language="C#" Debug="true" Service="Cantaloupe.SyncPrepickAutomation.Website.IService" Factory="DryIoc.Wcf.DryIocServiceHostFactory, DryIoc.Wcf" %>
```

### 3. OpenAPI Code Generation System

**Automated client library generation** using NSwag for seamless API integration

#### 3.1 Client Generation Configuration

**Project Configuration**:
```xml
<PropertyGroup>
  <TargetFrameworks>net8.0;net48</TargetFrameworks>
  <OpenApiGenerateCodeOnBuild>true</OpenApiGenerateCodeOnBuild>
  <OpenApiGenerateCodeAtDesignTime>true</OpenApiGenerateCodeAtDesignTime>
  <OpenApiDefaultOutputDirectory>.</OpenApiDefaultOutputDirectory>
  <NSwagGenerateExceptionClasses>true</NSwagGenerateExceptionClasses>
</PropertyGroup>

<PropertyGroup>
  <WebsiteProjectName>$(MSBuildProjectName.Replace('Client', ''))</WebsiteProjectName>
  <ApiClientClassName>$(MSBuildProjectName.Replace('.', ''))</ApiClientClassName>
</PropertyGroup>

<ItemGroup>
  <OpenApiReference Include="..\$(WebsiteProjectName)\$(WebsiteProjectName)_OpenAPI.json">
    <CodeGenerator>NSwagCSharp</CodeGenerator>
    <ClassName>ApiClient</ClassName>
    <InterfaceName>IApiClient</InterfaceName>
    <Options>/GenerateClientInterfaces:true /ClientClassAccessModifier:internal /GenerateBaseUrlProperty:false /UseBaseUrl:false</Options>
  </OpenApiReference>
</ItemGroup>
```

#### 3.2 Generated Client Libraries

**Billing Processor Client**:
```csharp
// Auto-generated API client interface
public interface IApiClient
{
    Task PingAsync(CancellationToken cancellationToken = default);
    Task PingExportAsync(CancellationToken cancellationToken = default);
    Task PingNewEngineAsync(CancellationToken cancellationToken = default);
}

// Service registration extension
public static class IServiceCollectionExtensions
{
    public static IServiceCollection AddBillingProcessorClientServices(
        this IServiceCollection instance) => instance;
}

// Custom exception classes
public class ApiException : Exception
{
    public int StatusCode { get; }
    public IReadOnlyDictionary<string, IEnumerable<string>> Headers { get; }
    public string Response { get; }
}

public class ApiException<TResult> : ApiException
{
    public TResult Result { get; }
}
```

**Client Library Examples**:
- `Billing.ProcessorClient` - Billing service integration
- `Billing.Website.Client` - Billing web interface client
- `BulkBillingGroupChange.ProcessorClient` - Bulk billing operations
- `Warehouse.ProcessorClient` - Warehouse management integration

#### 3.3 Public API Surface Tracking

**PublicAPI.Shipped.txt** example:
```
#nullable enable
Cantaloupe.Billing.ProcessorClient.ApiException
Cantaloupe.Billing.ProcessorClient.ApiException.StatusCode.get -> int
Cantaloupe.Billing.ProcessorClient.ApiException<TResult>
Cantaloupe.Billing.ProcessorClient.ApiException<TResult>.Result.get -> TResult
Cantaloupe.Billing.ProcessorClient.IApiClient
Cantaloupe.Billing.ProcessorClient.IServiceCollectionExtensions
static Cantaloupe.Billing.ProcessorClient.IServiceCollectionExtensions.AddBillingProcessorClientServices(this Microsoft.Extensions.DependencyInjection.IServiceCollection! instance) -> Microsoft.Extensions.DependencyInjection.IServiceCollection!
~Cantaloupe.Billing.ProcessorClient.IApiClient.PingAsync() -> System.Threading.Tasks.Task
~Cantaloupe.Billing.ProcessorClient.IApiClient.PingExportAsync() -> System.Threading.Tasks.Task
```

### 4. Authentication and Authorization

#### 4.1 Modern API Authentication (.NET 8)

**JWT Token Authentication**:
```csharp
public class Startup : BaseStartup
{
    protected override bool AuthorizationRequired => true;

    protected override IEnumerable<IFilterMetadata> ResolveFilters()
    {
        return base.ResolveFilters().Concat([
            new TypeFilterAttribute(typeof(OperatorCodeFilter)),
            new SeedMobileDeviceKeyExceptionFilter()
        ]);
    }

    public override void ConfigureServices(IServiceCollection services)
    {
        services
            .AddBasicAuthentication()
            .AddSeedServices();

        services.TryAddScoped<IAuthorizationManager>(arg => 
            new AuthorizationManager(arg.GetRequiredService<IHttpContextAccessor>()));
    }
}
```

**Custom Authentication Attributes**:
```csharp
[AllowOptionalOperator]
[AllowOptionalSeedMobileDeviceKey]
public IActionResult LoadAvailableOperators()
{
    var currentIdentity = User.GetIdentity();
    // Implementation...
}
```

#### 4.2 WCF Service Authentication

**Operator-based Authorization**:
```csharp
private IAuthorizationManager BuildAuthorizationManager(IServiceProvider serviceProvider)
{
    const string SyncPosWebsiteAccessPermission = "SyncPosWebsite.Access";
    return new OperatorLessAuthorizationManager(SyncPosWebsiteAccessPermission);
}
```

### 5. API Documentation and Testing

#### 5.1 OpenAPI/Swagger Integration

**Swagger Processors**:
```csharp
protected override IEnumerable<IOperationProcessor> ResolveRequiredSwaggerProcessors(IServiceProvider serviceProvider)
{
    return base.ResolveRequiredSwaggerProcessors(serviceProvider)
        .Concat(new IOperationProcessor[]
        {
            new OpenApiOperatorCodeHeaderProcessor(),
            new OpenApiSeedMobileDeviceKeyHeaderProcessor(),
            new OpenApiAcceptVersionHeaderProcessor(),
        });
}
```

#### 5.2 HTTP Testing

**API Testing Configuration**:
```http
# api.http file for testing endpoints
GET {{baseUrl}}/api/operators
Authorization: Bearer {{token}}
OperatorCode: {{operatorCode}}

###

GET {{baseUrl}}/api/routes
Authorization: Bearer {{token}}
SeedMobileDeviceKey: {{deviceKey}}
```

## 🔄 Integration Patterns

### 1. Service-to-Service Communication

**HTTP Client Configuration**:
```csharp
services.AddHttpClient<IBillingProcessorClient, BillingProcessorClient>(client =>
{
    client.BaseAddress = new Uri(configuration.BillingProcessorBaseUrl);
    client.Timeout = TimeSpan.FromMinutes(5);
});

services.AddHttpClient<IWarehouseProcessorClient, WarehouseProcessorClient>();
```

**Client Usage Pattern**:
```csharp
public class BillingService(IBillingProcessorClient billingClient)
{
    public async Task TriggerBillingProcessing()
    {
        try
        {
            await billingClient.PingNewEngineAsync();
            log.Info("Billing processing triggered successfully");
        }
        catch (ApiException ex)
        {
            log.Error(ex, "Failed to trigger billing processing");
            throw;
        }
    }
}
```

### 2. Mobile Application Integration

**Mobile API Response Models**:
```csharp
public class OperatorSelectionSet
{
    public List<OperatorOption> Operators { get; set; } = [];
    public int? DefaultOperatorId { get; set; }
    public bool RequiresSelection { get; set; }
}

public class Route
{
    public int Id { get; set; }
    public string Name { get; set; }
    public string Description { get; set; }
    public List<RouteStop> Stops { get; set; } = [];
    public DateTime ScheduledDate { get; set; }
}
```

**Asset Tracking Integration**:
```csharp
services.AddAssetTracking();
services.TryAddScoped<IAssetTrackingProvider, AssetTrackingProvider>();
```

### 3. Legacy System Integration

**WCF Service Data Models**:
```csharp
[DataContract(Namespace = Service.Namespace)]
public class Product
{
    [DataMember]
    public int Id { get; set; }

    [DataMember]
    public string Name { get; set; }

    [DataMember]
    public string UPC { get; set; }

    [DataMember]
    public decimal Price { get; set; }
}

[DataContract(Namespace = Service.Namespace)]
public class Location
{
    [DataMember]
    public int LocationId { get; set; }

    [DataMember]
    public string LocationName { get; set; }

    [DataMember]
    public string Address { get; set; }
}
```

## 📊 Database Integration

### 1. Multi-Database Access Patterns

**Repository Pattern Implementation**:
```csharp
public class Repository(
    IDataAccessCreator dataAccessCreator,
    ITimeManager timeManager)
{
    public List<Product> LoadProducts(IDataAccessConnectionInfo connectionInfo, int operatorId)
    {
        using var dataAccess = dataAccessCreator.CreateOperatorEntityDataAccess(connectionInfo);
        using var transaction = dataAccess.BeginReadUncommittedTransaction();

        return dataAccess.ProductTable.Query
            .Where(p => p.OperatorId == operatorId && p.Active)
            .Select(p => new Product
            {
                Id = p.Id,
                Name = p.Name,
                UPC = p.UPC,
                Price = p.PriceInCents / 100m
            })
            .ToList();
    }
}
```

### 2. NoSQL Integration

**Document Store Configuration**:
```csharp
services.AddNoSqlServices();
services.AddNoSqlContainer<SmartCoolerAlertIntegration>();

public class AlertManager(INoSqlRepository<SmartCoolerAlertIntegration> repository)
{
    public async Task<SmartCoolerAlertIntegration> CreateAlert(CreateAlertRequest request)
    {
        var alert = new SmartCoolerAlertIntegration
        {
            Id = Guid.NewGuid().ToString(),
            DeviceId = request.DeviceId,
            AlertType = request.AlertType,
            Timestamp = DateTime.UtcNow,
            Acknowledged = false
        };

        await repository.CreateAsync(alert);
        return alert;
    }
}
```

## 🛠️ Development Patterns

### 1. Controller Patterns

**RESTful Controller Template**:
```csharp
[ApiController]
[Route("api/[controller]")]
[Authorize(Roles = PermissionNames.ApiAccess)]
public class ExampleController(IExampleService service, ILog log) : ControllerBase
{
    [HttpGet]
    [ProducesResponseType(typeof(ExampleResponse), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status500InternalServerError)]
    public async Task<IActionResult> GetExample()
    {
        try
        {
            var result = await service.GetExampleAsync();
            return Ok(result);
        }
        catch (Exception ex)
        {
            log.Error(ex, "Failed to get example data");
            return StatusCode(StatusCodes.Status500InternalServerError);
        }
    }

    [HttpPost]
    [ProducesResponseType(typeof(ExampleResponse), StatusCodes.Status201Created)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status422UnprocessableEntity)]
    public async Task<IActionResult> CreateExample([FromBody] CreateExampleRequest request)
    {
        if (!ModelState.IsValid)
            return BadRequest(ModelState);

        var result = await service.CreateExampleAsync(request);
        return CreatedAtAction(nameof(GetExample), new { id = result.Id }, result);
    }
}
```

### 2. Service Configuration Patterns

**BaseStartup Extension Pattern**:
```csharp
public class Startup : BaseStartup
{
    protected override bool AuthorizationRequired => true;
    protected override bool RequestCompressionRequired => false;

    public override void ConfigureServices(IServiceCollection services)
    {
        base.ConfigureServices(services);

        // Core platform services
        services
            .AddSeedServices()
            .AddBillingServices()
            .AddStorageServices();

        // Application configuration
        services.AddApplicationConfiguration<ApplicationConfiguration>();

        // Feature-specific services
        services.TryAddScoped<IRepository, Repository>();
        services.TryAddScoped<IBusinessService, BusinessService>();

        // HTTP clients
        services.AddHttpClient();
    }

    protected override void AddMiddlewares(IApplicationBuilder applicationBuilder, IWebHostEnvironment webHostEnvironment)
    {
        base.AddMiddlewares(applicationBuilder, webHostEnvironment);
        applicationBuilder.UseMiddleware<CustomMiddleware>();
    }
}
```

### 3. Error Handling Patterns

**Custom Exception Handling**:
```csharp
public class CustomBadRequest
{
    private readonly ActionContext context;

    public CustomBadRequest(ActionContext context)
    {
        this.context = context;
    }

    public ValidationProblemDetails CreateCustomUnprocessableEntityResponse()
    {
        var problems = new ValidationProblemDetails(context.ModelState)
        {
            Type = "https://tools.ietf.org/html/rfc7231#section-6.5.1",
            Title = "One or more validation errors occurred.",
            Status = StatusCodes.Status422UnprocessableEntity,
            Instance = context.HttpContext.Request.Path
        };

        return problems;
    }
}
```

## 📈 Monitoring and Health Checks

### 1. Health Check Configuration

**Health Check Setup**:
```csharp
public override void ConfigureServices(IServiceCollection services)
{
    services.AddHealthChecks()
        .AddDbContextCheck<ApplicationDbContext>()
        .AddHttpClient()
        .AddNoSqlHealthCheck();
}

protected override void AddMiddlewares(IApplicationBuilder applicationBuilder, IWebHostEnvironment webHostEnvironment)
{
    base.AddMiddlewares(applicationBuilder, webHostEnvironment);
    applicationBuilder.UseHealthChecks("/health");
}
```

### 2. API Versioning

**Version Header Middleware**:
```csharp
public class VersionHeaderMiddleware(RequestDelegate next)
{
    public async Task InvokeAsync(HttpContext context)
    {
        context.Response.Headers.Add("API-Version", "1.0");
        context.Response.Headers.Add("Service-Name", Assembly.GetExecutingAssembly().GetName().Name);
        
        await next(context);
    }
}
```

### 3. Request/Response Logging

**Structured Logging Integration**:
```csharp
public class ApiLoggingMiddleware(RequestDelegate next, ILog log)
{
    public async Task InvokeAsync(HttpContext context)
    {
        var startTime = DateTime.UtcNow;
        
        using var logContext = log.WithContext(new 
        { 
            RequestId = context.TraceIdentifier,
            Method = context.Request.Method,
            Path = context.Request.Path,
            UserAgent = context.Request.Headers["User-Agent"].FirstOrDefault()
        });

        try
        {
            await next(context);
        }
        finally
        {
            var duration = DateTime.UtcNow - startTime;
            log.Info($"API request completed in {duration.TotalMilliseconds}ms");
        }
    }
}
```

## 🎯 Business Impact

### 1. Mobile Application Support

**Driver Application Backend**:
- **Route optimization** and scheduling capabilities
- **Real-time asset tracking** for delivery vehicles
- **Operator selection** and multi-tenant support
- **Offline capability** with data synchronization

### 2. Third-Party Integration

**POS System Integration**:
- **Product catalog synchronization** with real-time updates
- **Location and machine data** export capabilities
- **Barcode management** and inventory tracking
- **Legacy system compatibility** through WCF services

### 3. Enterprise API Management

**Service Architecture Benefits**:
- **Auto-generated client libraries** reducing integration effort
- **Consistent error handling** across all API endpoints
- **Comprehensive documentation** through OpenAPI specifications
- **Version management** and backward compatibility

## 📋 Implementation Checklist

### RESTful API Development
- [ ] **Project Setup**: Create Web API project with proper targeting (.NET 8)
- [ ] **Startup Configuration**: Implement BaseStartup with required services
- [ ] **Controller Implementation**: Follow ApiController pattern with proper attributes
- [ ] **Authentication**: Configure appropriate authentication/authorization
- [ ] **OpenAPI Documentation**: Set up Swagger/OpenAPI generation
- [ ] **Error Handling**: Implement consistent error response patterns
- [ ] **Health Checks**: Add health check endpoints for monitoring
- [ ] **Client Generation**: Configure NSwag for automatic client library creation
- [ ] **Testing**: Create HTTP test files and integration tests
- [ ] **Deployment**: Configure for containerization and scaling

### WCF Service Development
- [ ] **Service Contract**: Define IService interface with proper attributes
- [ ] **Service Implementation**: Implement service with proper error handling
- [ ] **Startup Configuration**: Configure BaseStartup with WCF-specific settings
- [ ] **Binding Configuration**: Set up appropriate WCF binding type
- [ ] **Authentication**: Implement authorization manager pattern
- [ ] **Data Contracts**: Define data models with DataContract attributes
- [ ] **Logging**: Implement structured logging for operations
- [ ] **Testing**: Create SOAP testing capabilities
- [ ] **Legacy Support**: Ensure backward compatibility
- [ ] **Migration Planning**: Plan eventual migration to REST APIs

### Client Library Integration
- [ ] **NuGet Package Setup**: Configure project for NuGet package generation
- [ ] **OpenAPI Reference**: Set up OpenApiReference for code generation
- [ ] **Public API Tracking**: Implement PublicAPI.Shipped.txt tracking
- [ ] **Exception Handling**: Generate proper exception classes
- [ ] **Service Registration**: Create IServiceCollection extensions
- [ ] **HTTP Client Configuration**: Set up HttpClient with proper timeout/retry
- [ ] **Testing**: Create integration tests for generated clients
- [ ] **Documentation**: Document client library usage patterns
- [ ] **Versioning**: Implement client library versioning strategy

### Monitoring and Operations
- [ ] **Health Checks**: Implement comprehensive health monitoring
- [ ] **Structured Logging**: Set up centralized logging with context
- [ ] **Performance Monitoring**: Add application insights and metrics
- [ ] **Error Tracking**: Implement exception tracking and alerting
- [ ] **API Metrics**: Track request/response times and success rates
- [ ] **Security Monitoring**: Monitor authentication failures and suspicious activity
- [ ] **Capacity Planning**: Monitor resource usage and scaling requirements

---

## 🔗 Related Documentation

**Previous Module**: [Module 13: External Integrations](Module-13-External-Integrations-Complete-Architecture.md)  
**Next Module**: [Module 15: Service Bus](Module-15-Service-Bus-Complete-Architecture.md)  
**Category Overview**: [Integration Modules](../0-SEARCH-INDEX.md#category-4-integration-modules)  
**Architecture Reference**: [Backend Architecture](../architecture1.md)

**Cross-References**:
- [Authentication Systems](../Feature-Deep-Dives/authentication-systems.md)
- [Mobile Applications](../Feature-Deep-Dives/mobile-applications.md)
- [Third-Party Integration Patterns](../Technical-Patterns/integration-patterns.md)
- [WCF Service Architecture](../Technical-Patterns/wcf-service-patterns.md)

---

*Last Updated: 2024-12-28*  
*Module 14 of 34 - Category 4: Integration Modules*  
*Status: ✅ Complete*
