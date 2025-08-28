# Cantaloupe Common Platform Module - Complete Architecture Documentation

**Module 1/34 - Core Infrastructure Foundation**  
**Analysis Duration**: 18 minutes deep dive  
**Documentation Level**: High-Level Architecture + Low-Level Implementation Details

---

## 📋 Table of Contents

1. [Module Overview & Architecture](#module-overview--architecture)
2. [Core Infrastructure Components](#core-infrastructure-components)
3. [Dependency Injection System](#dependency-injection-system)
4. [Configuration Management](#configuration-management)
5. [Logging Infrastructure](#logging-infrastructure)
6. [Hosting & Application Lifecycle](#hosting--application-lifecycle)
7. [Implementation Patterns](#implementation-patterns)
8. [Integration Guide](#integration-guide)
9. [Testing Framework](#testing-framework)
10. [Troubleshooting & Maintenance](#troubleshooting--maintenance)

---

## Module Overview & Architecture

### **What is Common Platform?**
The Common Platform module (`Cantaloupe.Common`) is the foundational infrastructure layer that provides essential services for the entire Cantaloupe ecosystem. It implements the core patterns for dependency injection, configuration management, logging, application hosting, and cross-cutting concerns.

### **High-Level Architecture**

```mermaid
graph TD
    A[Application Entry Point] --> B[HostBuilder.CreateDefaultHost]
    B --> C[ApplicationContext]
    B --> D[LoggerConfigurator]
    B --> E[Configuration Manager]
    B --> F[DryIoc Container]
    
    C --> G[Host Information]
    C --> H[Runtime Information]
    
    D --> I[NLog Infrastructure]
    D --> J[Console Logging]
    D --> K[File Logging]
    
    E --> L[YAML Configuration]
    E --> M[Azure App Configuration]
    E --> N[Command Line Args]
    
    F --> O[Service Registration]
    F --> P[Lifetime Management]
    F --> Q[Dependency Resolution]
    
    O --> R[IServiceCollection Extensions]
    R --> S[Application Services]
    R --> T[Infrastructure Services]
    R --> U[Testing Services]
```

### **Module Responsibilities**

| **Component** | **Responsibility** |
|---------------|-------------------|
| **HostBuilder** | Application bootstrapping and host configuration |
| **Container** | Dependency injection with DryIoc implementation |
| **Configuration** | Multi-source configuration management (YAML, Azure, CLI) |
| **Logging** | Structured logging with NLog and multiple providers |
| **Context** | Application context and runtime information |
| **Security** | Cryptography, password management, random generation |
| **Utilities** | Common utilities, extensions, and helper classes |

---

## Core Infrastructure Components

### **1. Application Context System**

```csharp
// File: Context/ApplicationContext.cs
public sealed class ApplicationContext : IApplicationContext
{
    // Singleton pattern - no DI dependency
    public static ApplicationContext Current { get; }
    
    // Core application information
    public string ApplicationName { get; }
    public string ApplicationVersion { get; }
    public bool IsWebsiteApplication { get; }
    public bool IsDevelopment { get; }
    
    // Host and runtime information
    public HostInformation ResolveHostInformation();
    public RuntimeInformation ResolveRuntimeInformation();
    
    // Application state management
    public ApplicationStateManager<T> GetStateManager<T>();
}

// Usage in HostBuilder
var applicationContext = ApplicationContext.Current;
LoggerConfigurator.Initialize(
    applicationContext.ApplicationName,
    applicationContext.IsWebsiteApplication);
```

### **2. Container Infrastructure (DryIoc)**

```csharp
// File: Container.cs
public static class Container
{
    private static Func<IServiceProvider> serviceProviderFactory = default!;
    
    public static void Initialize(Func<IServiceProvider> factory)
    {
        serviceProviderFactory = factory;
    }
    
    public static IServiceProvider Current => serviceProviderFactory();
    
    // Direct service resolution for non-DI scenarios
    public static T Resolve<T>() => Current.GetRequiredService<T>();
}

// File: Hosting/DryIocUtilities.cs
public static class DryIocUtilities
{
    // Custom scoped registration override for proper lifetime management
    public static bool OverrideScopedRegistration(IRegistrator registrator, ServiceDescriptor descriptor)
    {
        // Handle complex scoped lifetime scenarios
        // Prevent shorter lifespan dependencies in longer-lived parents
        return registrator.RegisterDescriptor(descriptor, ifAlreadyRegistered: IfAlreadyRegistered.Replace);
    }
}
```

### **3. Configuration Architecture**

```csharp
// File: Configuration/ApplicationConfigurationManager.cs
public static class ApplicationConfigurationManager
{
    public static BuildConfigurationResult BuildConfiguration(ApplicationContext context, string[] args)
    {
        var configurationBuilder = new ConfigurationBuilder();
        
        // Multi-source configuration priority:
        // 1. YAML files (appsettings.yaml, environment-specific)
        configurationBuilder.AddYamlFile("appsettings.yaml", optional: true);
        configurationBuilder.AddYamlFile($"appsettings.{context.Environment}.yaml", optional: true);
        
        // 2. Azure App Configuration (production)
        if (!context.IsDevelopment)
        {
            configurationBuilder.AddAzureAppConfiguration(options =>
            {
                options.Connect(connectionString)
                       .ConfigureRefresh(refresh => refresh.Register("*"));
            });
        }
        
        // 3. Command line arguments (highest priority)
        configurationBuilder.AddCommandLine(args);
        
        return new BuildConfigurationResult
        {
            Configuration = configurationBuilder.Build(),
            BuildTime = DateTime.UtcNow,
            Summary = GenerateConfigurationSummary()
        };
    }
}

// Configuration binding pattern
services.AddApplicationConfiguration<MyApplicationConfiguration>();

// Usage
public class MyService
{
    public MyService(MyApplicationConfiguration config)
    {
        // Strongly typed configuration automatically bound
        var setting = config.DatabaseConnectionString;
    }
}
```

### **4. Logging System Architecture**

```mermaid
graph TD
    A[LoggerConfigurator.Initialize] --> B[NLog Configuration]
    B --> C[Console Target]
    B --> D[File Target] 
    B --> E[EventLog Target]
    B --> F[Custom Targets]
    
    G[ILog Interface] --> H[Context.Log Implementation]
    H --> I[NLog Logger]
    
    J[Application Code] --> G
    J --> K[ILoggerProvider]
    K --> L[Custom Logger Providers]
    
    M[Structured Logging] --> N[Log Context]
    N --> O[Request Correlation]
    N --> P[User Context]
    N --> Q[Performance Metrics]
```

```csharp
// File: Context/Log.cs
public sealed class Log : ILog
{
    private readonly NLog.Logger logger;
    private readonly IReadOnlyCollection<ILogDataProvider> logDataProviders;
    
    public void Info(string message, object? data = null)
    {
        var logData = CombineLogData(data);
        logger.Info(message, logData);
    }
    
    public IDisposable WithContext(object contextData)
    {
        return ScopeContext.PushProperty("Context", contextData);
    }
    
    // Structured logging with data providers
    private object CombineLogData(object? additionalData)
    {
        var combinedData = new Dictionary<string, object>();
        
        // Add data from all registered providers
        foreach (var provider in logDataProviders)
        {
            var providerData = provider.GetLogData();
            foreach (var kvp in providerData)
            {
                combinedData[kvp.Key] = kvp.Value;
            }
        }
        
        // Add additional data
        if (additionalData != null)
        {
            foreach (var kvp in LogUtilities.ConvertObject(additionalData))
            {
                combinedData[kvp.Key] = kvp.Value;
            }
        }
        
        return combinedData;
    }
}

// Usage patterns
public class BusinessService
{
    private readonly ILog log;
    
    public async Task ProcessOrderAsync(int orderId)
    {
        using var context = log.WithContext(new { OrderId = orderId });
        
        log.Info("Processing order started", new { 
            CustomerId = order.CustomerId,
            OrderAmount = order.TotalAmount
        });
        
        try
        {
            await ProcessOrderInternal(order);
            log.Info("Order processed successfully");
        }
        catch (Exception ex)
        {
            log.Error("Order processing failed", ex, new { 
                ErrorType = ex.GetType().Name,
                OrderState = order.Status 
            });
            throw;
        }
    }
}
```

---

## Dependency Injection System

### **Service Collection Extensions Pattern**

```csharp
// File: IServiceCollectionExtensions.cs
public static class IServiceCollectionExtensions
{
    // Core services registration
    public static IServiceCollection AddCommonServices(this IServiceCollection services)
    {
        // Configuration services
        services.AddApplicationConfiguration<Common.ApplicationConfiguration>();
        
        // Logging infrastructure
        services.AddLogDataProvider<ApplicationLogDataProvider>();
        services.TryAddScoped<ILog, Context.Log>();
        
        // Core utilities
        services.TryAddSingleton<IApplicationContext>(_ => ApplicationContext.Current);
        services.TryAddSingleton(typeof(ApplicationStateManager<>));
        services.TryAddScoped<IRandomGenerator>(_ => RandomGenerator.Instance);
        services.TryAddScoped<IPasswordManager>(_ => PasswordManager.Instance);
        services.TryAddScoped<IGuidGenerator, GuidGenerator>();
        services.TryAddScoped<ISyncManager, SyncManager>();
        
        return services;
    }
    
    // Generic configuration binding
    public static IServiceCollection AddApplicationConfiguration<T>(this IServiceCollection services)
        where T : class
    {
        services.AddApplicationConfiguration<T>(
            ApplicationConfigurationManager.GetSectionName(typeof(T).Namespace!));
        return services;
    }
    
    // Scoped hosted service pattern
    public static IServiceCollection AddScopedHostedService<T>(this IServiceCollection services)
        where T : class, IHostedService
    {
        services.TryAddScoped<T>();
        services.AddHostedService<ScopedHostedServiceWrapper<T>>();
        return services;
    }
}

// Real implementation example from Seed.Aeon.Website
public override void ConfigureServices(IServiceCollection services)
{
    base.ConfigureServices(services);
    
    // Add core platform services
    services
        .AddDataOperatorSchemaLowLevelServices()
        .AddSchedulingServices()
        .AddImportExportServices()
        .AddWarehouseProcessorClientServices()
        .AddCoilsServices()
        .AddFinanceServices()
        .AddDeliveryServices()
        .AddStorageServices()
        .AddBillingServices();
    
    // Add application-specific configuration
    services.AddApplicationConfiguration<ApplicationConfiguration>();
    
    // Feature-specific services
    services.TryAddScoped<DeliveryFeatures.DeliveryInvoiceListFeature.Repository>();
    services.TryAddScoped<PricingFeatures.RemotePriceChangeCompatibilityFeature.Repository>();
    services.TryAddScoped<DriverUserIdResolver>();
}
```

### **Container Lifecycle Management**

```mermaid
graph TD
    A[Application Start] --> B[HostBuilder.CreateDefaultHost]
    B --> C[UseDryIocServiceProvider]
    C --> D[Build Host]
    D --> E[Create Single Scope]
    E --> F[Initialize Container.Current]
    F --> G[Setup Application Lifetime]
    G --> H[Application Running]
    H --> I[Application Stopped Event]
    I --> J[Dispose Single Scope]
    J --> K[Logger Shutdown]
```

```csharp
// File: Hosting/IHostBuilderExtensions.cs
public static IHost BuildHost(this IHostBuilder instance)
{
    var host = instance.Build();
    
    // Create single scope for application lifetime
    var singleScope = host.Services.CreateScope();
    var log = singleScope.ServiceProvider.GetRequiredService<ILog>();
    
    // Initialize global container access
    Container.Initialize(() => singleScope.ServiceProvider);
    
    // Setup application lifetime management
    SetupHostApplicationLifetime(host, log, singleScope);
    
    // Container validation for development
    ValidateContainer(host);
    
    LogApplicationStarted(host, log);
    return host;
}

private static void ValidateContainer(IHost host)
{
    var containerValidationErrors = host.Services.GetRequiredService<IContainer>().Validate();
    if (containerValidationErrors.Any())
    {
        throw new InvalidOperationException(
            $"Container validation failed: {string.Join(", ", containerValidationErrors.Select(e => e.Value))}");
    }
}
```

---

## Configuration Management

### **Multi-Source Configuration Pattern**

```csharp
// Configuration precedence (highest to lowest):
// 1. Command line arguments
// 2. Environment variables  
// 3. Azure App Configuration (production)
// 4. appsettings.{Environment}.yaml
// 5. appsettings.yaml

// Example configuration class
public class ApplicationConfiguration
{
    public class DatabaseConfiguration
    {
        public string ConnectionString { get; set; } = string.Empty;
        public int CommandTimeout { get; set; } = 30;
        public bool EnableRetryOnFailure { get; set; } = true;
    }
    
    public class LoggingConfiguration  
    {
        public string LogLevel { get; set; } = "Information";
        public bool EnableStructuredLogging { get; set; } = true;
        public string LogDirectory { get; set; } = "Logs";
    }
    
    public DatabaseConfiguration Database { get; set; } = new();
    public LoggingConfiguration Logging { get; set; } = new();
}

// YAML configuration example (appsettings.yaml)
/*
Common:
  Database:
    ConnectionString: "Server=localhost;Database=Cantaloupe;Integrated Security=true"
    CommandTimeout: 60
    EnableRetryOnFailure: true
  Logging:
    LogLevel: "Debug"
    EnableStructuredLogging: true
    LogDirectory: "C:\Logs\Cantaloupe"
*/

// Command line override example
// --Common:Database:ConnectionString="Server=prod;Database=Cantaloupe;..."
```

### **Configuration Binding and Validation**

```csharp
// Automatic configuration binding
services.AddApplicationConfiguration<ApplicationConfiguration>();

// Manual configuration with validation
services.Configure<ApplicationConfiguration>(config =>
{
    configuration.GetSection("Common").Bind(config);
    
    // Validation
    if (string.IsNullOrEmpty(config.Database.ConnectionString))
        throw new InvalidOperationException("Database connection string is required");
        
    if (config.Database.CommandTimeout <= 0)
        throw new InvalidOperationException("Database command timeout must be positive");
});

// Usage in services
public class DataRepository
{
    private readonly ApplicationConfiguration config;
    
    public DataRepository(ApplicationConfiguration config)
    {
        this.config = config;
    }
    
    public async Task<T> QueryAsync<T>(string sql)
    {
        using var connection = new SqlConnection(config.Database.ConnectionString);
        connection.CommandTimeout = config.Database.CommandTimeout;
        
        if (config.Database.EnableRetryOnFailure)
        {
            return await ExecuteWithRetryAsync(() => connection.QueryAsync<T>(sql));
        }
        
        return await connection.QueryAsync<T>(sql);
    }
}
```

---

## Hosting & Application Lifecycle

### **Complete Hosting Pattern**

```csharp
// File: Program.cs (Console Application Pattern)
internal sealed class Program
{
    public static async Task Main(string[] args)
    {
        await HostBuilder.CreateDefaultHost(args)
            .ConfigureServices((context, services) => ConfigureServices(services))
            .ExecuteConsoleAsync<EntryPointService>()
            .ConfigureAwait(false);
    }
    
    private static void ConfigureServices(IServiceCollection services)
    {
        // Add platform services
        services.AddSeedServices()
                .AddBillingServices();
                
        // Add application configuration
        services.AddApplicationConfiguration<ApplicationConfiguration>();
        
        // Add application services
        services.TryAddScoped<Repository>();
        services.TryAddScoped<IRepository, Repository>();
        services.Decorate<IRepository, CachedRepository>();
    }
}

// File: Startup.cs (Web Application Pattern)
public class Startup : BaseStartup
{
    public override void ConfigureServices(IServiceCollection services)
    {
        base.ConfigureServices(services);
        
        // Platform services
        services
            .AddSeedServices()
            .AddBillingServices()
            .AddStorageServices()
            .AddHttpClient();
            
        // Application configuration
        services.AddApplicationConfiguration<ApplicationConfiguration>();
        
        // Business services
        services.TryAddScoped<BillingProcessorWorker>();
        services.TryAddScoped<BillingCalculator>();
        services.TryAddScoped<Generator>();
    }
}
```

### **Application Lifecycle Events**

```csharp
// Application startup sequence:
// 1. ApplicationContext.Current initialization
// 2. LoggerConfigurator.Initialize()
// 3. UnhandledExceptionHandler.Start()
// 4. Configuration building
// 5. Host building with DryIoc
// 6. Container validation
// 7. Application started logging

private static void SetupHostApplicationLifetime(IHost host, ILog log, IDisposable singleScope)
{
    var hostApplicationLifetime = host.Services.GetRequiredService<IHostApplicationLifetime>();
    
    hostApplicationLifetime.ApplicationStarted.Register(() =>
    {
        log.Info("Application started successfully");
    });
    
    hostApplicationLifetime.ApplicationStopping.Register(() =>
    {
        log.Info("Application shutdown requested");
    });
    
    hostApplicationLifetime.ApplicationStopped.Register(() =>
    {
        log.Info("Application stopped");
        LoggerConfigurator.Shutdown();
        singleScope.Dispose();
    });
}
```

---

## Implementation Patterns

### **Service Extension Pattern**

```csharp
// Standard pattern for adding grouped services
public static class IServiceCollectionExtensions
{
    public static IServiceCollection AddBillingServices(this IServiceCollection services)
    {
        // Repositories
        services.TryAddScoped<IBillingRepository, BillingRepository>();
        services.TryAddScoped<IInvoiceRepository, InvoiceRepository>();
        
        // Business services
        services.TryAddScoped<BillingCalculator>();
        services.TryAddScoped<InvoiceGenerator>();
        
        // Decorators
        services.Decorate<IBillingRepository, CachedBillingRepository>();
        
        return services;
    }
}

// Usage across applications
services
    .AddBillingServices()
    .AddDeliveryServices()
    .AddWarehouseServices();
```

### **Configuration Section Pattern**

```csharp
// Automatic section name resolution
public static string GetSectionName(string namespaceName)
{
    // "Cantaloupe.Billing.ApplicationConfiguration" 
    // -> "Cantaloupe.Billing"
    return namespaceName;
}

// Strongly typed configuration classes
namespace Cantaloupe.Billing
{
    public class ApplicationConfiguration
    {
        // Automatically binds to "Cantaloupe.Billing" section
        public class ProcessingConfiguration
        {
            public int BatchSize { get; set; } = 100;
            public TimeSpan ProcessingInterval { get; set; } = TimeSpan.FromMinutes(5);
        }
        
        public ProcessingConfiguration Processing { get; set; } = new();
    }
}
```

### **Logging Context Pattern**

```csharp
public class OrderProcessingService
{
    private readonly ILog log;
    
    public async Task ProcessOrderAsync(Order order)
    {
        // Create logging context for the entire operation
        using var orderContext = log.WithContext(new { 
            OrderId = order.Id,
            CustomerId = order.CustomerId,
            OperationType = "OrderProcessing"
        });
        
        log.Info("Order processing started");
        
        try
        {
            await ValidateOrder(order);
            await CalculatePricing(order);
            await SaveOrder(order);
            
            log.Info("Order processing completed successfully");
        }
        catch (ValidationException ex)
        {
            log.Warn("Order validation failed", ex, new { 
                ValidationErrors = ex.Errors 
            });
            throw;
        }
        catch (Exception ex)
        {
            log.Error("Order processing failed unexpectedly", ex);
            throw;
        }
    }
}
```

---

## Integration Guide

### **Quick Start Checklist**

✅ **1. Add Common Services**
```csharp
public void ConfigureServices(IServiceCollection services)
{
    // Always add common services first
    services.AddCommonServices();
}
```

✅ **2. Setup Host Builder**
```csharp
public static async Task Main(string[] args)
{
    await HostBuilder.CreateDefaultHost(args)
        .ConfigureServices(ConfigureServices)
        .ExecuteConsoleAsync<EntryPointService>();
}
```

✅ **3. Add Configuration**
```csharp
services.AddApplicationConfiguration<MyApplicationConfiguration>();

// Create appsettings.yaml
/*
MyNamespace:
  Database:
    ConnectionString: "..."
  Logging:
    LogLevel: "Information"
*/
```

✅ **4. Setup Logging**
```csharp
public class MyService
{
    private readonly ILog log;
    
    public MyService(ILog log)
    {
        this.log = log;
    }
    
    public void DoWork()
    {
        log.Info("Work started");
        // ... work
        log.Info("Work completed");
    }
}
```

### **Common Integration Scenarios**

#### **Web Application Integration**
```csharp
// Global.asax.cs
public override void ConfigureServices(IServiceCollection services)
{
    base.ConfigureServices(services);
    
    // Add common infrastructure
    services.AddCommonServices();
    
    // Add web-specific services
    services.AddWebServices();
    
    // Add application configuration
    services.AddApplicationConfiguration<ApplicationConfiguration>();
}
```

#### **Background Service Integration**
```csharp
// Program.cs
public static async Task Main(string[] args)
{
    await HostBuilder.CreateDefaultHost(args)
        .ConfigureServices((context, services) =>
        {
            services.AddCommonServices();
            services.AddScopedHostedService<BackgroundWorkerService>();
        })
        .RunConsoleAsync();
}

public class BackgroundWorkerService : IHostedService
{
    private readonly ILog log;
    private readonly ApplicationConfiguration config;
    
    public BackgroundWorkerService(ILog log, ApplicationConfiguration config)
    {
        this.log = log;
        this.config = config;
    }
    
    public async Task StartAsync(CancellationToken cancellationToken)
    {
        log.Info("Background service starting");
        // Start background work
    }
}
```

---

## Testing Framework

### **Test Infrastructure Setup**

```csharp
// BaseCommonTester.cs
public abstract class BaseCommonTester : BaseTester
{
    protected IServiceProvider ServiceProvider { get; private set; } = default!;
    
    [SetUp]
    public void BaseCommonTesterSetUp()
    {
        ServiceProvider = CreateServiceProvider();
    }
    
    protected virtual IServiceProvider CreateServiceProvider()
    {
        var services = new ServiceCollection();
        ConfigureServices(services);
        
        var host = HostBuilder.CreateDefaultHost(Array.Empty<string>())
            .ConfigureServices((context, s) => 
            {
                foreach (var service in services)
                    s.Add(service);
            })
            .Build();
            
        return host.Services;
    }
    
    protected virtual void ConfigureServices(IServiceCollection services)
    {
        services.AddCommonServices();
        // Override with test-specific services
    }
}

// Example test
[TestFixture]
public class ConfigurationTester : BaseCommonTester
{
    [Test]
    public void ApplicationConfigurationBinding()
    {
        var config = ServiceProvider.GetRequiredService<ApplicationConfiguration>();
        
        config.Should().NotBeNull();
        config.Database.ConnectionString.Should().NotBeNullOrEmpty();
    }
}
```

### **Integration Test Patterns**

```csharp
// Container validation test
[Test]
public void ContainerValidation()
{
    var host = HostBuilder.CreateDefaultHost(Array.Empty<string>())
        .ConfigureServices((context, services) =>
        {
            services.AddCommonServices();
            services.AddMyApplicationServices();
        })
        .Build();
        
    // This will throw if container has issues
    var container = host.Services.GetRequiredService<IContainer>();
    var validationErrors = container.Validate();
    
    validationErrors.Should().BeEmpty("Container should be valid");
}

// Configuration binding test
[Test]
public void ConfigurationBinding()
{
    var host = HostBuilder.CreateDefaultHost(new[] { "TestSection:TestValue=123" })
        .ConfigureAppConfiguration((context, config) =>
        {
            config.AddInMemoryCollection(new[]
            {
                new KeyValuePair<string, string>("TestSection:TestValue", "456")
            });
        })
        .Build();
        
    var configuration = host.Services.GetRequiredService<IConfiguration>();
    
    // Command line should override in-memory
    configuration["TestSection:TestValue"].Should().Be("123");
}
```

---

## Troubleshooting & Maintenance

### **Common Issues and Solutions**

#### **1. Container Registration Issues**
```
Error: "Dependency X has a shorter lifespan than its parent Y"

Solution:
- Check service lifetimes (Singleton > Scoped > Transient)
- Don't inject scoped services into singletons
- Use factory pattern if needed

// Wrong
services.AddSingleton<ServiceWithScopedDependency>();
services.AddScoped<ScopedDependency>();

// Correct
services.AddScoped<ServiceWithScopedDependency>();
services.AddScoped<ScopedDependency>();
```

#### **2. Configuration Binding Issues**
```
Error: Configuration section not found

Solution:
1. Check section name matches namespace
2. Verify YAML structure
3. Check configuration precedence

// Debug configuration
public void ConfigureServices(IServiceCollection services)
{
    services.Configure<MyConfig>(config => 
    {
        var section = Configuration.GetSection("MyNamespace");
        if (!section.Exists())
            throw new InvalidOperationException("Configuration section 'MyNamespace' not found");
            
        section.Bind(config);
    });
}
```

#### **3. Logging Issues**
```
Issue: Logs not appearing

Solution:
1. Check logger configuration
2. Verify log level settings
3. Check file permissions

// Debug logging setup
LoggerConfigurator.Initialize("MyApp", false);

// Add console logging for debugging
var consoleTarget = new ConsoleTarget("console");
LogManager.Configuration.AddTarget(consoleTarget);
LogManager.Configuration.LoggingRules.Add(
    new LoggingRule("*", LogLevel.Debug, consoleTarget));
```

### **Performance Monitoring**

```csharp
// Application startup performance
private static void LogApplicationStarted(IHost host, ILog log)
{
    var buildConfigurationResult = host.Services.GetRequiredService<BuildConfigurationResult>();
    
    log.Info("Application started", new
    {
        ConfigurationBuildTime = buildConfigurationResult.BuildTime,
        StartupDuration = DateTime.UtcNow - buildConfigurationResult.BuildTime
    });
}

// Container resolution performance
[Conditional("DEBUG")]
private static void ValidateContainerPerformance(IHost host)
{
    var container = host.Services.GetRequiredService<IContainer>();
    var stopwatch = Stopwatch.StartNew();
    
    // Test critical service resolution
    var criticalServices = new[]
    {
        typeof(ILog),
        typeof(IConfiguration),
        typeof(ApplicationConfiguration)
    };
    
    foreach (var serviceType in criticalServices)
    {
        stopwatch.Restart();
        host.Services.GetRequiredService(serviceType);
        stopwatch.Stop();
        
        if (stopwatch.ElapsedMilliseconds > 100) // Threshold
        {
            Console.WriteLine($"Slow service resolution: {serviceType.Name} took {stopwatch.ElapsedMilliseconds}ms");
        }
    }
}
```

---

**✅ MODULE 1 DOCUMENTATION COMPLETE**

**Summary**: Common Platform Module provides the foundational infrastructure for dependency injection, configuration management, logging, and application hosting across the entire Cantaloupe ecosystem. This documentation covers both architectural patterns and practical implementation details with real code examples.

**Next Module**: Common.Data - Database access patterns and repositories (Module 2/34)

**Cross-References**: 
- Links to Permission System documentation (uses Common.Platform for DI)
- Integration with Delivery System (uses Common.Platform hosting)
- Security components depend on Common.Platform Context system
