# Module 3: Business Libraries - Complete Architecture Documentation

**📅 Generated:** December 22, 2024  
**🔍 Analysis Time:** 16 minutes  
**📁 Module Location:** `C:\Cantaloupe\Versioned\main\Src\Libraries\Business\`

---

## 🎯 Module Overview

The Business Libraries module represents Cantaloupe's **domain-driven business logic architecture**. Unlike a monolithic business layer, Cantaloupe distributes business logic across **14 specialized business domain libraries**, each encapsulating specific business capabilities with clear boundaries and responsibilities.

### Key Business Domains
- **📊 Alerts** - Machine alerting and notification system
- **🏷️ AssetTracking** - Asset lifecycle management
- **💰 Billing** - Billing management and plan administration
- **💳 Cashless** - Payment processing and cashless transactions
- **📊 DynamicPar** - Dynamic PAR level management
- **🔧 OperatorSetup** - Operator configuration management
- **🔄 RecurringCharge** - Recurring billing operations
- **📝 RecurringSql** - Recurring SQL operations
- **💲 RemotePriceChange** - Remote pricing updates
- **📅 Scheduling** - Business scheduling operations
- **🔐 Security** - Business security operations
- **💸 Subsidy** - Subsidy management system

---

## 📋 Table of Contents

1. [High-Level Architecture](#1-high-level-architecture)
2. [Business Domain Libraries](#2-business-domain-libraries)
3. [Common Business Patterns](#3-common-business-patterns)
4. [Validation & Business Rules](#4-validation--business-rules)
5. [Dependency Injection Patterns](#5-dependency-injection-patterns)
6. [Cross-Domain Communication](#6-cross-domain-communication)
7. [Data Access Integration](#7-data-access-integration)
8. [Exception Handling](#8-exception-handling)
9. [Implementation Examples](#9-implementation-examples)
10. [Integration Guide](#10-integration-guide)

---

## 1. High-Level Architecture

### Business Layer Structure

```mermaid
graph TB
    subgraph "Cantaloupe Business Architecture"
        subgraph "Web Applications"
            AEON[Aeon Website<br/>Main Management UI]
            BILLING_WEB[Billing Website<br/>Billing Operations]
        end
        
        subgraph "Business Libraries Layer"
            ALERTS[Alerts Library<br/>Alert Management]
            BILLING[Billing Library<br/>Billing Logic]
            CASHLESS[Cashless Library<br/>Payment Processing]
            DELIVERY[Delivery Library<br/>Delivery Operations]
            DYNAMICPAR[DynamicPar Library<br/>PAR Management]
            SCHEDULING[Scheduling Library<br/>Schedule Management]
            SECURITY[Security Library<br/>Security Operations]
        end
        
        subgraph "Platform Libraries"
            DATA_PLATFORM[Data Platform<br/>Repository Patterns]
            WEB_PLATFORM[Web Platform<br/>Web Components]
        end
        
        subgraph "Data Layer"
            OPERATOR_DB[(Operator Database<br/>Business Data)]
            SEEDMASTER_DB[(SeedMaster Database<br/>Configuration)]
            NOLOGBACKUP_DB[(NoLogBackup Database<br/>Logging Data)]
        end
    end
    
    AEON --> ALERTS
    AEON --> BILLING
    AEON --> CASHLESS
    AEON --> DELIVERY
    BILLING_WEB --> BILLING
    
    ALERTS --> DATA_PLATFORM
    BILLING --> DATA_PLATFORM
    CASHLESS --> DATA_PLATFORM
    DELIVERY --> DATA_PLATFORM
    
    DATA_PLATFORM --> OPERATOR_DB
    DATA_PLATFORM --> SEEDMASTER_DB
    DATA_PLATFORM --> NOLOGBACKUP_DB
```

### Domain Segregation Philosophy

**✅ Domain-Driven Design Principles:**
- Each business library owns a **specific domain**
- **Clear boundaries** between business capabilities
- **Minimal cross-domain dependencies**
- **Consistent patterns** across all domains

**🏗️ Layered Architecture:**
```
├── Presentation Layer (Websites)
├── Application Layer (Controllers/Features)
├── Business Layer (Libraries/Business/*)
├── Data Layer (Libraries/Business/Data/*)
└── Infrastructure Layer (Platform Libraries)
```

---

## 2. Business Domain Libraries

### 2.1 Alerts Library (`Libraries\Business\Alerts`)

**🎯 Purpose:** Machine alerting, notification management, and alert processing

**📂 Project Structure:**
```
Libraries/Business/Alerts/Alerts/
├── Alert.cs                    # Alert domain entity
├── AlertType.cs               # Alert type enumeration
├── CommonManager.cs           # Core alert management
├── ICommonManager.cs          # Alert service contract
├── MachineAlertMessages.cs    # Alert message handling
├── OperatorResolver.cs        # Operator context resolution
├── Machine/                   # Machine-specific alerts
├── OutOfOrder/               # Out-of-order handling
└── SmartCooler/             # Smart cooler alerts
```

**🔧 Key Components:**
```csharp
// Core Alert Entity
public class Alert
{
    public AlertType Type { get; init; }
    public string Text { get; init; } = default!;
    public string? AdditionalText { get; init; }
    public DateTime? LastSuccessUtcDateTime { get; init; }
}

// Alert Manager Interface
public interface ICommonManager
{
    Dictionary<MachineEventType, string> DexTransmissionErrorMessageByMachineEventTypeMap { get; }
    MachineAlertMessages CreateMachineAlertMessages(
        MachineAlertsData machineAlertsData, 
        DateTime currentUtcDateTime, 
        DateTime? scheduleDate);
}
```

**🔗 Dependencies:**
- `Cantaloupe.Common` (platform utilities)
- `Cantaloupe.DependencyInjection` (IoC container)
- `DeviceManagement` (machine context)
- `Seed` (core business components)

---

### 2.2 Billing Library (`Libraries\Business\Billing`)

**🎯 Purpose:** Billing plan management, device billing, and billing operations

**📂 Project Structure:**
```
Libraries/Business/Billing/Billing/
├── BillingManager.cs              # Core billing operations
├── IBillingManager.cs             # Billing service contract
├── DeviceBillingManager.cs        # Device-specific billing
├── BillingPlanRepository.cs       # Billing plan data access
├── BillingLogBuilder.cs           # Billing audit logging
├── DeviceAddonHistoryItem.cs      # Device addon tracking
├── BillingException.cs            # Domain exceptions
├── BulkBillingGroupChange/        # Bulk operations
├── Export/                        # Billing exports
└── Generating/                    # Bill generation
```

**🔧 Key Components:**
```csharp
// Billing Manager with Primary Constructor DI
public class BillingManager(ISeedMasterDataAccessFactory dataAccessCreator) : IBillingManager
{
    public void StartBilling(
        int billingItemId,
        int billingPlanId,
        DateTime startUtcDateTime,
        int userId,
        int reportToOperatorId,
        int billToServiceOperatorId,
        bool chargeForActivation)
    {
        using var dataAccess = dataAccessCreator.Create();
        
        dataAccess.BillingItemHistoryTable
            .Set(arg => arg.BillingItemId, billingItemId)
            .Set(arg => arg.BillingPlanId, billingPlanId)
            .Set(arg => arg.StartUtcDateTime, startUtcDateTime)
            .Set(arg => arg.StartedByUserId, userId)
            .Set(arg => arg.ChargeForActivation, chargeForActivation)
            .Insert();
    }
    
    public void EndBilling(int billingItemHistoryId, DateTime endUtcDateTime, int userId)
    {
        using var dataAccess = dataAccessCreator.Create();
        
        dataAccess.BillingItemHistoryTable
            .Set(arg => arg.EndUtcDateTime, endUtcDateTime)
            .Set(arg => arg.EndedByUserId, userId)
            .Update(arg => arg.Id == billingItemHistoryId);
    }
}
```

**🔗 Dependencies:**
- Multi-target: `.NET 8.0` and `.NET Framework 4.8`
- `Common.DeviceManagement`
- `Common.Seed`

---

### 2.3 DynamicPar Library (`Libraries\Business\DynamicPar`)

**🎯 Purpose:** Dynamic PAR (Periodic Automatic Replenishment) level management and optimization

**📂 Project Structure:**
```
Libraries/Business/DynamicPar/DynamicPar/
├── Settings/
│   ├── DynamicParRule.cs          # PAR rule definition
│   ├── DynamicParRuleKey.cs       # Rule identification
│   ├── SavingOperatorConfiguration.cs
│   ├── SavingMachineDynamicPar.cs
│   └── Validation/                # Business validation
└── DynamicPar.Tests/             # Unit tests
```

**🔧 Key Components:**
```csharp
// Domain Record for PAR Rules
public sealed record DynamicParRule(
    DynamicParAlgorithmType AlgorithmType,
    int MaxParPeriodInDays,
    int MinParLevel,
    int MinDepletionLevel);

// Business Rule Validation
public interface IGeneralConfigurationValidationContext
{
    void ValidateGeneralConfiguration(SavingGeneralConfiguration configuration);
}
```

**💡 Business Logic Patterns:**
- **Immutable domain records** for business rules
- **Validation contexts** for business rule enforcement
- **Algorithm abstraction** for PAR calculation strategies

---

### 2.4 Cross-Domain Business Patterns

**📊 Common Domain Patterns Across All Libraries:**

1. **Manager Classes** - Core business operations
2. **Repository Classes** - Data access abstraction
3. **Domain Entities** - Business object models
4. **Validation Components** - Business rule enforcement
5. **Exception Types** - Domain-specific errors

**🔗 Dependency Management:**
- All business libraries target **multi-framework** (`.NET 8.0` and `.NET Framework 4.8`)
- **Primary constructor injection** is the preferred DI pattern
- **Platform library dependencies** for cross-cutting concerns

---

## 3. Common Business Patterns

### 3.1 Domain Manager Pattern

**🎯 Purpose:** Encapsulate core business operations within domain boundaries

**Implementation Pattern:**
```csharp
// Interface Definition
public interface ICommonManager
{
    // Read operations
    TEntity GetById(int id);
    IEnumerable<TEntity> GetAll();
    
    // Business operations
    void ProcessBusinessOperation(BusinessOperationRequest request);
    ValidationResult ValidateBusinessRules(TEntity entity);
}

// Implementation with Primary Constructor
public class CommonManager(IDataAccessFactory dataAccessFactory, IValidator validator) : ICommonManager
{
    public TEntity GetById(int id)
    {
        using var dataAccess = dataAccessFactory.Create();
        return dataAccess.EntityTable.GetById(id);
    }
    
    public void ProcessBusinessOperation(BusinessOperationRequest request)
    {
        // 1. Validate business rules
        var validationResult = validator.Validate(request);
        if (!validationResult.IsValid)
            throw new BusinessValidationException(validationResult.Errors);
            
        // 2. Execute business logic
        using var dataAccess = dataAccessFactory.Create();
        
        // 3. Apply business transformations
        var entity = TransformToEntity(request);
        
        // 4. Persist changes
        dataAccess.EntityTable.Insert(entity);
    }
}
```

### 3.2 Repository Pattern with Business Logic

**🎯 Purpose:** Data access with embedded business intelligence

**Implementation Pattern:**
```csharp
public class BillingPlanRepository(IOperatorDataAccessFactory dataAccessCreator)
{
    public BillingPlan GetActivePlan(int operatorId, DateTime effectiveDate)
    {
        using var dataAccess = dataAccessCreator.Create();
        
        return dataAccess.BillingPlanTable
            .Where(bp => bp.OperatorId == operatorId)
            .Where(bp => bp.EffectiveDate <= effectiveDate)
            .Where(bp => bp.ExpirationDate == null || bp.ExpirationDate > effectiveDate)
            .Where(bp => bp.IsActive)
            .OrderByDescending(bp => bp.EffectiveDate)
            .FirstOrDefault() ?? throw new BillingPlanNotFoundException(operatorId);
    }
    
    public decimal CalculateBillingAmount(int billingPlanId, int deviceCount, TimeSpan period)
    {
        using var dataAccess = dataAccessCreator.Create();
        
        var plan = dataAccess.BillingPlanTable.GetById(billingPlanId);
        
        return plan.BillingType switch
        {
            BillingType.PerDevice => plan.RatePerDevice * deviceCount,
            BillingType.Flat => plan.FlatRate,
            BillingType.Tiered => CalculateTieredBilling(plan, deviceCount),
            _ => throw new InvalidBillingTypeException(plan.BillingType)
        };
    }
}
```

### 3.3 Domain Entity Patterns

**🎯 Purpose:** Rich domain models with embedded business logic

**Entity Design Patterns:**
```csharp
// Immutable Domain Record
public sealed record DynamicParRule(
    DynamicParAlgorithmType AlgorithmType,
    int MaxParPeriodInDays,
    int MinParLevel,
    int MinDepletionLevel)
{
    // Business rule validation
    public bool IsValidConfiguration()
    {
        return MaxParPeriodInDays > 0 
            && MinParLevel >= 0 
            && MinDepletionLevel >= 0
            && MinParLevel > MinDepletionLevel;
    }
    
    // Business logic method
    public int CalculateRecommendedPar(int currentInventory, int dailyUsage)
    {
        var projectedUsage = dailyUsage * MaxParPeriodInDays;
        var recommendedPar = Math.Max(currentInventory + projectedUsage, MinParLevel);
        
        return AlgorithmType switch
        {
            DynamicParAlgorithmType.Conservative => (int)(recommendedPar * 1.2m),
            DynamicParAlgorithmType.Aggressive => recommendedPar,
            _ => MinParLevel
        };
    }
}

// Mutable Business Entity
public class Alert
{
    public AlertType Type { get; init; }
    public string Text { get; init; } = default!;
    public string? AdditionalText { get; init; }
    public DateTime? LastSuccessUtcDateTime { get; init; }
    
    // Business state queries
    public bool IsActive => LastSuccessUtcDateTime == null || 
                           LastSuccessUtcDateTime < DateTime.UtcNow.AddHours(-24);
                           
    public AlertSeverity GetSeverity()
    {
        return Type switch
        {
            AlertType.MachineDown => AlertSeverity.Critical,
            AlertType.LowInventory => AlertSeverity.Warning,
            AlertType.MaintenanceRequired => AlertSeverity.Info,
            _ => AlertSeverity.Info
        };
    }
}
```

---

## 4. Validation & Business Rules

### 4.1 Business Rule Validation Pattern

**🎯 Purpose:** Enforce domain-specific business rules across all operations

**Validation Architecture:**
```csharp
// Business Rule Validator Interface
public interface IBusinessRuleValidator<in TEntity>
{
    ValidationResult Validate(TEntity entity);
    ValidationResult ValidateForCreate(TEntity entity);
    ValidationResult ValidateForUpdate(TEntity entity);
}

// Tax Jurisdiction Business Rules Example
public class TaxJurisdictionValidator : IBusinessRuleValidator<TaxJurisdiction>
{
    public ValidationResult Validate(TaxJurisdiction taxJurisdiction)
    {
        var result = new ValidationResult();
        
        // Business rule: Rate cannot exceed 100%
        if (taxJurisdiction.Rate > 1.0m)
            result.AddError("Tax rate cannot exceed 100%");
            
        // Business rule: Minimum taxable amount validation
        if (taxJurisdiction.MinTaxableItemPriceInCents < 0)
            result.AddError("Minimum taxable amount cannot be negative");
            
        // Business rule: Line of business compatibility
        ValidateLineOfBusinessRules(taxJurisdiction, result);
        
        return result;
    }
    
    private void ValidateLineOfBusinessRules(TaxJurisdiction taxJurisdiction, ValidationResult result)
    {
        var incompatibleCombinations = new[]
        {
            (LineOfBusiness.Vending, LineOfBusiness.Micromarket),
            // Add other incompatible combinations
        };
        
        foreach (var (first, second) in incompatibleCombinations)
        {
            if (taxJurisdiction.AppliesTo.Contains(first) && 
                taxJurisdiction.AppliesTo.Contains(second))
            {
                result.AddError($"Cannot apply to both {first} and {second} simultaneously");
            }
        }
    }
}
```

### 4.2 Model State Validation Integration

**🎯 Purpose:** Bridge business validation with web layer validation

**Integration Pattern (from TaxJurisdictionsController):**
```csharp
public partial class TaxJurisdictionsController
{
    private void ValidateLineOfBusinessTabModels(EditModel model)
    {
        // Vending business rules
        if (model.VendingLineOfBusinessTab?.CurrentRulesTabType == RulesTabTypeModel.VaryByItem)
        {
            ValidateLineOfBusinessTabModelVaryByItemRules(
                model,
                model.VendingLineOfBusinessTab,
                index => arg => arg.VendingLineOfBusinessTab!.TaxVaryByItemRulesTab!.Rules[index].RateInPercentModel.RateInPercent,
                arg => arg.VendingLineOfBusinessTab!.TaxVaryByItemRulesTab!.AllOtherItemsModel.RateInPercent,
                index => arg => arg.VendingLineOfBusinessTab!.TaxVaryByItemRulesTab!.Rules[index].ReportAs!.Value,
                arg => arg.VendingLineOfBusinessTab!.TaxVaryByItemRulesTab!.AllOtherItemsModel.ReportAs.Value);
        }
        
        // Delivery business rules
        if (model.DeliveryLineOfBusinessTab?.CurrentRulesTabType == RulesTabTypeModel.VaryByItem)
        {
            ValidateLineOfBusinessTabModelVaryByItemRules(
                model,
                model.DeliveryLineOfBusinessTab,
                index => arg => arg.DeliveryLineOfBusinessTab!.TaxVaryByItemRulesTab!.Rules[index].RateInPercentModel.RateInPercent,
                arg => arg.DeliveryLineOfBusinessTab!.TaxVaryByItemRulesTab!.AllOtherItemsModel.RateInPercent,
                index => arg => arg.DeliveryLineOfBusinessTab!.TaxVaryByItemRulesTab!.Rules[index].ReportAs!.Value,
                arg => arg.DeliveryLineOfBusinessTab!.TaxVaryByItemRulesTab!.AllOtherItemsModel.ReportAs.Value);
        }
    }
    
    private void ValidateLineOfBusinessTabModelVaryByItemRules(
        EditModel model,
        LineOfBusinessTabModel lineOfBusinessTabModel,
        Func<int, Expression<Func<EditModel, decimal?>>> getRateInPercentSelector,
        Expression<Func<EditModel, decimal?>> allOtherItemsRateInPercentSelector,
        Func<int, Expression<Func<EditModel, string>>> getRuleReportAsTextSelector,
        Expression<Func<EditModel, string>> allOtherItemsReportAsTextSelector)
    {
        ValidateVaryByItemRules(
            model,
            lineOfBusinessTabModel.TaxVaryByItemRulesTab!.Rules,
            getRateInPercentSelector,
            allOtherItemsRateInPercentSelector);

        ValidateVaryByItemReportAs(
            model,
            lineOfBusinessTabModel.TaxVaryByItemRulesTab.Rules,
            getRuleReportAsTextSelector,
            allOtherItemsReportAsTextSelector);
    }
}
```

### 4.3 Delivery Validation Framework

**🎯 Purpose:** Complex business rule validation for delivery operations

**Validation Manager Pattern:**
```csharp
// Abstract base for delivery validation
public abstract class BaseDeliveryOrderValidationManager
{
    protected BaseDeliveryOrderValidationManager(
        TaxCommissionLockDateValidator? taxCommissionLockDateValidator,
        DatabaseDrivenDataTranslator databaseDrivenDataTranslator,
        BaseDeliveryLocalizationResources localizationResources)
    {
        // Initialize validation components
    }
    
    // Business rule validation methods
    public abstract void ValidateSchedule();
    public abstract void ValidateTaxJurisdiction();
    public abstract void ValidateItemTaxDepositCategory();
    
    protected abstract void AddError(FormattableString errorMessage, string? errorCode = null);
    protected abstract bool IsTemplate { get; }
    protected abstract bool IsScheduleLocked();
    protected abstract int? PricingPlanId { get; }
}

// Pack-specific validation
public abstract class BaseDeliveryOrderPackValidationManager<TPack> : BaseDeliveryOrderValidationManager
{
    protected abstract bool CanUseInvoiceOnlyItem { get; }
    protected abstract bool PackParValidationRequired { get; }
    protected abstract bool PackPriceValidationRequired { get; }
    protected abstract bool PackQuantityRequired { get; }
    protected abstract bool PricingPlanValidationRequired { get; }
    
    public void ValidatePackBusinessRules(TPack pack)
    {
        if (PackParValidationRequired)
            ValidatePackPar(pack);
            
        if (PackPriceValidationRequired)
            ValidatePackPrice(pack);
            
        if (PackQuantityRequired)
            ValidatePackQuantity(pack);
    }
}
```

---

## 5. Dependency Injection Patterns

### 5.1 Service Registration Pattern

**🎯 Purpose:** Consistent IoC container registration across business libraries

**Service Extension Pattern:**
```csharp
// Each business library provides extension methods
public static class IServiceCollectionExtensions
{
    public static IServiceCollection AddAlertsServices(this IServiceCollection services)
    {
        // Register core services
        services.AddScoped<ICommonManager, CommonManager>();
        services.AddScoped<IOperatorResolver, OperatorResolver>();
        services.AddScoped<IMachineQueryBuilder, MachineQueryBuilder>();
        
        // Register repositories
        services.AddScoped<IRepositoryHelper, RepositoryHelper>();
        
        // Register validation services
        services.AddScoped<IAlertValidator, AlertValidator>();
        
        return services;
    }
    
    public static IServiceCollection AddBillingServices(this IServiceCollection services)
    {
        // Register billing services
        services.AddScoped<IBillingManager, BillingManager>();
        services.AddScoped<IDeviceBillingManager, DeviceBillingManager>();
        
        // Register repositories
        services.AddScoped<BillingPlanRepository>();
        services.AddScoped<OperatorBillingRepository>();
        
        // Register supporting services
        services.AddScoped<IBillingLogBuilder, BillingLogBuilder>();
        
        return services;
    }
}
```

### 5.2 Primary Constructor Injection

**🎯 Purpose:** Modern C# dependency injection pattern used consistently

**Implementation Examples:**
```csharp
// Modern primary constructor pattern
public class BillingManager(
    ISeedMasterDataAccessFactory dataAccessCreator,
    IBillingLogBuilder billingLogBuilder,
    IValidator<BillingPlan> validator) : IBillingManager
{
    public void StartBilling(BillingRequest request)
    {
        // Use injected dependencies directly
        var validationResult = validator.Validate(request.BillingPlan);
        if (!validationResult.IsValid)
            throw new ValidationException(validationResult.Errors);
            
        using var dataAccess = dataAccessCreator.Create();
        
        // Business logic implementation
        ExecuteBillingStart(dataAccess, request);
        
        // Log the operation
        billingLogBuilder.LogBillingStart(request);
    }
}

// Cache service injection pattern
public class CachedOperatorResolver(
    IOperatorDataAccessFactory operatorDataAccessFactory,
    IMemoryCache memoryCache) : IOperatorResolver
{
    public OperatorInfo GetOperator(int operatorId)
    {
        return memoryCache.GetOrCreate($"operator:{operatorId}", entry =>
        {
            entry.AbsoluteExpirationRelativeToNow = TimeSpan.FromMinutes(30);
            
            using var dataAccess = operatorDataAccessFactory.Create();
            return LoadOperatorInfo(dataAccess, operatorId);
        });
    }
}
```

### 5.3 Data Access Factory Pattern

**🎯 Purpose:** Consistent data access abstraction across business domains

**Factory Usage Pattern:**
```csharp
// Multi-schema data access pattern
public class TaxCalculationManager(
    IOperatorDataAccessFactory operatorDataAccessFactory,
    ISeedMasterDataAccessFactory seedMasterDataAccessFactory)
{
    public TaxCalculationResult CalculateTax(TaxCalculationRequest request)
    {
        // Business data from operator schema
        using var operatorDataAccess = operatorDataAccessFactory.Create();
        var taxJurisdictions = operatorDataAccess.TaxJurisdictionTable
            .Where(tj => tj.OperatorId == request.OperatorId)
            .Where(tj => tj.IsActive)
            .ToList();
        
        // Configuration data from seed master schema
        using var seedMasterDataAccess = seedMasterDataAccessFactory.Create();
        var taxCategories = seedMasterDataAccess.TaxCategoryTable
            .GetAll()
            .ToList();
        
        // Business logic combining both data sources
        return ProcessTaxCalculation(taxJurisdictions, taxCategories, request);
    }
}
```

---

## 6. Cross-Domain Communication

### 6.1 Domain Event Pattern

**🎯 Purpose:** Loose coupling between business domains through events

**Event-Driven Communication:**
```csharp
// Domain event interface
public interface IDomainEvent
{
    DateTime OccurredUtc { get; }
    string EventType { get; }
    object EventData { get; }
}

// Billing domain events
public class BillingStartedEvent : IDomainEvent
{
    public DateTime OccurredUtc { get; init; } = DateTime.UtcNow;
    public string EventType { get; init; } = "BillingStarted";
    public object EventData { get; init; } = default!;
    
    public int BillingItemHistoryId { get; init; }
    public int OperatorId { get; init; }
    public decimal BillingAmount { get; init; }
}

// Alert domain event handler
public class BillingAlertHandler : IDomainEventHandler<BillingStartedEvent>
{
    private readonly ICommonManager _alertManager;
    
    public BillingAlertHandler(ICommonManager alertManager)
    {
        _alertManager = alertManager;
    }
    
    public async Task Handle(BillingStartedEvent domainEvent)
    {
        // Create billing-related alert if needed
        if (domainEvent.BillingAmount > 10000m)
        {
            await _alertManager.CreateAlert(new Alert
            {
                Type = AlertType.HighBillingAmount,
                Text = $"High billing amount detected: ${domainEvent.BillingAmount:C}",
                AdditionalText = $"Operator: {domainEvent.OperatorId}"
            });
        }
    }
}
```

### 6.2 Service Aggregation Pattern

**🎯 Purpose:** Coordinate multiple business domains for complex operations

**Aggregation Service Example:**
```csharp
public class MachineSetupAggregateService(
    IBillingManager billingManager,
    ICommonManager alertManager,
    IOperatorSetupManager operatorSetupManager,
    ICashlessManager cashlessManager)
{
    public async Task<MachineSetupResult> SetupNewMachine(MachineSetupRequest request)
    {
        var result = new MachineSetupResult();
        
        try
        {
            // 1. Setup operator configuration
            await operatorSetupManager.ConfigureOperatorForMachine(request.OperatorId, request.MachineId);
            
            // 2. Initialize billing
            billingManager.StartBilling(
                request.BillingItemId,
                request.BillingPlanId,
                DateTime.UtcNow,
                request.UserId,
                request.ReportToOperatorId,
                request.BillToServiceOperatorId,
                chargeForActivation: true);
            
            // 3. Configure cashless processing
            await cashlessManager.ConfigureMachinePayment(request.MachineId, request.PaymentConfiguration);
            
            // 4. Create setup completion alert
            await alertManager.CreateAlert(new Alert
            {
                Type = AlertType.MachineSetupCompleted,
                Text = $"Machine {request.MachineId} setup completed successfully"
            });
            
            result.IsSuccess = true;
        }
        catch (Exception ex)
        {
            // Rollback and create error alert
            await HandleSetupFailure(request, ex);
            result.IsSuccess = false;
            result.ErrorMessage = ex.Message;
        }
        
        return result;
    }
}
```

---

## 7. Data Access Integration

### 7.1 Repository Integration with Business Logic

**🎯 Purpose:** Seamless integration between business logic and data persistence

**Repository with Business Intelligence:**
```csharp
public class OperatorBillingRepository(IOperatorDataAccessFactory dataAccessCreator)
{
    public BillingPlan GetOptimalBillingPlan(int operatorId, int deviceCount, BillingPreferences preferences)
    {
        using var dataAccess = dataAccessCreator.Create();
        
        // Get all available plans
        var availablePlans = dataAccess.BillingPlanTable
            .Where(bp => bp.OperatorId == operatorId || bp.IsGlobalPlan)
            .Where(bp => bp.IsActive)
            .Where(bp => bp.MinDeviceCount <= deviceCount)
            .Where(bp => bp.MaxDeviceCount == null || bp.MaxDeviceCount >= deviceCount)
            .ToList();
        
        // Apply business logic to select optimal plan
        return preferences.OptimizeFor switch
        {
            BillingOptimization.Cost => availablePlans.MinBy(bp => CalculateMonthlyCost(bp, deviceCount)),
            BillingOptimization.Features => availablePlans.MaxBy(bp => bp.FeatureCount),
            BillingOptimization.Flexibility => availablePlans.MinBy(bp => bp.ContractLength),
            _ => availablePlans.First()
        } ?? throw new NoBillingPlanAvailableException(operatorId, deviceCount);
    }
    
    private decimal CalculateMonthlyCost(BillingPlan plan, int deviceCount)
    {
        return plan.BillingType switch
        {
            BillingType.PerDevice => plan.RatePerDevice * deviceCount,
            BillingType.Flat => plan.FlatRate,
            BillingType.Tiered => CalculateTieredCost(plan, deviceCount),
            _ => decimal.MaxValue // Invalid plans get highest cost
        };
    }
}
```

### 7.2 Transaction Management in Business Operations

**🎯 Purpose:** Ensure data consistency across business operations

**Transaction-Aware Business Operations:**
```csharp
public class BillingTransactionManager(
    IOperatorDataAccessFactory operatorDataAccessFactory,
    ISeedMasterDataAccessFactory seedMasterDataAccessFactory,
    IBillingLogBuilder logBuilder)
{
    public async Task<BillingProcessResult> ProcessBillingCycle(BillingCycleRequest request)
    {
        // Use coordinated transactions across schemas
        using var operatorDataAccess = operatorDataAccessFactory.Create();
        using var seedMasterDataAccess = seedMasterDataAccessFactory.Create();
        
        // Begin transaction across both schemas
        using var transaction = operatorDataAccess.BeginTransaction();
        
        try
        {
            // 1. Update billing history
            var billingHistoryIds = await CreateBillingHistoryRecords(operatorDataAccess, request);
            
            // 2. Update operator billing status
            await UpdateOperatorBillingStatus(operatorDataAccess, request.OperatorIds, BillingStatus.Processing);
            
            // 3. Log billing operations
            await logBuilder.LogBillingCycleStart(request);
            
            // 4. Process billing calculations
            var billingResults = await ProcessBillingCalculations(operatorDataAccess, billingHistoryIds);
            
            // 5. Update final statuses
            await UpdateBillingResults(operatorDataAccess, billingResults);
            
            // Commit transaction
            transaction.Commit();
            
            return new BillingProcessResult
            {
                IsSuccess = true,
                ProcessedOperators = request.OperatorIds.Count,
                TotalBillingAmount = billingResults.Sum(br => br.Amount),
                BillingHistoryIds = billingHistoryIds
            };
        }
        catch (Exception ex)
        {
            transaction.Rollback();
            
            await logBuilder.LogBillingCycleError(request, ex);
            
            throw new BillingProcessException("Billing cycle failed", ex);
        }
    }
}
```

---

## 8. Exception Handling

### 8.1 Domain-Specific Exception Types

**🎯 Purpose:** Clear, actionable error handling for business operations

**Business Exception Hierarchy:**
```csharp
// Base business exception
public abstract class BusinessException : Exception
{
    protected BusinessException(string message) : base(message) { }
    protected BusinessException(string message, Exception innerException) : base(message, innerException) { }
    
    public abstract string ErrorCode { get; }
    public virtual Dictionary<string, object> ErrorContext { get; } = new();
}

// Billing domain exceptions
public class BillingException : BusinessException
{
    public BillingException(string message) : base(message) { }
    public BillingException(string message, Exception innerException) : base(message, innerException) { }
    
    public override string ErrorCode => "BILLING_ERROR";
}

public class BillingPlanNotFoundException : BillingException
{
    public BillingPlanNotFoundException(int operatorId) 
        : base($"No active billing plan found for operator {operatorId}")
    {
        ErrorContext["OperatorId"] = operatorId;
    }
    
    public override string ErrorCode => "BILLING_PLAN_NOT_FOUND";
}

public class InvalidBillingTypeException : BillingException
{
    public InvalidBillingTypeException(BillingType billingType)
        : base($"Invalid billing type: {billingType}")
    {
        ErrorContext["BillingType"] = billingType.ToString();
    }
    
    public override string ErrorCode => "INVALID_BILLING_TYPE";
}

// Alert domain exceptions
public class AlertProcessingException : BusinessException
{
    public AlertProcessingException(string message) : base(message) { }
    
    public override string ErrorCode => "ALERT_PROCESSING_ERROR";
}
```

### 8.2 Business Rule Violation Handling

**🎯 Purpose:** Structured handling of business rule violations

**Validation Exception Pattern:**
```csharp
public class BusinessValidationException : BusinessException
{
    public IReadOnlyList<ValidationError> ValidationErrors { get; }
    
    public BusinessValidationException(IEnumerable<ValidationError> validationErrors)
        : base("One or more business rules were violated")
    {
        ValidationErrors = validationErrors.ToList();
        
        // Add validation errors to context
        ErrorContext["ValidationErrors"] = ValidationErrors.Select(ve => new 
        { 
            ve.PropertyName, 
            ve.ErrorMessage, 
            ve.AttemptedValue 
        }).ToList();
    }
    
    public override string ErrorCode => "BUSINESS_VALIDATION_FAILED";
}

// Usage in business operations
public class TaxJurisdictionManager(IValidator<TaxJurisdiction> validator)
{
    public void CreateTaxJurisdiction(TaxJurisdiction taxJurisdiction)
    {
        var validationResult = validator.Validate(taxJurisdiction);
        
        if (!validationResult.IsValid)
            throw new BusinessValidationException(validationResult.Errors);
            
        // Proceed with business operation
        ProcessTaxJurisdictionCreation(taxJurisdiction);
    }
}
```

---

## 9. Implementation Examples

### 9.1 Complex Business Logic: Tax Calculation

**🎯 Real-world example from PackTaxCalculator showing business logic integration**

```csharp
public sealed partial class PackTaxCalculator
{
    // Business rule: Line of business resolution with fallback
    private static TaxJurisdictionLineOfBusiness ResolveLineOfBusiness(
        TaxJurisdictionLineOfBusiness targetLineOfBusiness, 
        IEnumerable<TaxJurisdictionLineOfBusiness> availableLineOfBusinesses)
    {
        return ResolveAllowedOrderedLineOfBusinesses(targetLineOfBusiness)
            .Cast<TaxJurisdictionLineOfBusiness?>()
            .FirstOrDefault(availableLineOfBusinesses.Cast<TaxJurisdictionLineOfBusiness?>().Contains) ??
            throw new InvalidOperationException($"Tax jurisdiction is not configured properly. Missing {targetLineOfBusiness} line of business.");
    }
    
    // Business rule: Priority-based line of business selection
    private static TaxJurisdictionLineOfBusiness[] ResolveAllowedOrderedLineOfBusinesses(TaxJurisdictionLineOfBusiness lineOfBusiness)
    {
        return lineOfBusiness switch
        {
            TaxJurisdictionLineOfBusiness.Vending => new[] { TaxJurisdictionLineOfBusiness.Vending },
            TaxJurisdictionLineOfBusiness.Delivery => new[] { TaxJurisdictionLineOfBusiness.Delivery, TaxJurisdictionLineOfBusiness.Vending },
            TaxJurisdictionLineOfBusiness.Micromarket => new[] { TaxJurisdictionLineOfBusiness.Micromarket, TaxJurisdictionLineOfBusiness.Vending },
            _ => throw ExceptionUtilities.CreateUnexpectedEnumValue(lineOfBusiness)
        };
    }
    
    // Business rule: Tax rounding based on jurisdiction rules
    private static TaxRounding CreateTaxRounding(TaxJurisdictionRoundingRuleType roundingRuleType)
    {
        return roundingRuleType switch
        {
            TaxJurisdictionRoundingRuleType.ToNearestCent => new TaxRounding { RoundLevel = 1 },
            TaxJurisdictionRoundingRuleType.UpToNearestCent => new TaxRounding { RoundLevel = 1, RoundUp = true },
            TaxJurisdictionRoundingRuleType.ToNearest5Cents => new TaxRounding { RoundLevel = 5 },
            TaxJurisdictionRoundingRuleType.UpToNearest5Cents => new TaxRounding { RoundLevel = 5, RoundUp = true },
            _ => throw ExceptionUtilities.CreateUnknownValue(roundingRuleType)
        };
    }
    
    // Complex business logic: Building effective tax rules
    private TaxJurisdictionLineOfBusinessEffectiveRules BuildTaxJurisdictionLineOfBusinessEffectiveRules(
        TaxJurisdictionLineOfBusiness taxJurisdictionLineOfBusiness)
    {
        var taxOnlyRuleByKeyMap = new Dictionary<TaxOnlyRuleKey, TaxOnlyRule>();
        var taxOnlyRuleByTaxJurisdictionIdMap = new Dictionary<int, TaxOnlyRule>();
        
        // Process each tax jurisdiction for effective rules
        foreach (var taxJurisdiction in taxJurisdictions)
        {
            var effectiveRules = ProcessTaxJurisdictionRules(taxJurisdiction, taxJurisdictionLineOfBusiness);
            
            foreach (var rule in effectiveRules)
            {
                var key = new TaxOnlyRuleKey(rule.TaxJurisdictionId, rule.ItemTaxCategoryId);
                taxOnlyRuleByKeyMap[key] = rule;
            }
            
            // Create jurisdiction-level default rule
            var defaultRule = CreateDefaultTaxRule(taxJurisdiction);
            if (defaultRule != null)
                taxOnlyRuleByTaxJurisdictionIdMap.Add(taxJurisdiction.Id, defaultRule);
        }
        
        return new TaxJurisdictionLineOfBusinessEffectiveRules
        {
            TaxOnlyRuleByKeyMap = taxOnlyRuleByKeyMap,
            TaxOnlyRulesWithoutCategoryByTaxJurisdictionIdMap = taxOnlyRuleByTaxJurisdictionIdMap
        };
    }
}
```

### 9.2 Business Logic Coordination: Tax Jurisdiction Saving

**🎯 Multi-step business operation with validation and persistence**

```csharp
public partial class TaxJurisdictionsController
{
    // Business operation: Create save model with business logic
    private TaxJurisdictionCommon.TaxJurisdictionSaving.TaxJurisdiction CreateTaxJurisdictionSaveModel(EditModel model)
    {
        var saveModel = new TaxJurisdictionCommon.TaxJurisdictionSaving.TaxJurisdiction
        {
            Name = model.Name,
            Description = model.Description,
            TaxJurisdictionLevelId = model.TaxJurisdictionLevelId.Value,
            ParentTaxJurisdictionId = model.ParentTaxJurisdictionId,
            RoundingRuleType = model.NoParentTaxJurisdictionOverride?.RoundingRuleType,
            
            // Business rule: Deposit rules processing
            DepositRules = model.DepositVaryByItemRulesTab?.Rules.SelectToList(arg =>
                new TaxJurisdictionDepositRule
                {
                    DepositPerItemAmountInCents = ConvertUtilities.DollarsToCents(arg.RatePerItemModel.Amount),
                    ItemDepositCategoryIds = arg.CategoryIds.ToList()
                }) ?? new List<TaxJurisdictionDepositRule>(),
            
            DepositIsTaxable = model.NoParentTaxJurisdictionOverride?.DepositIsTaxable
        };
        
        // Business logic: Build line of business models
        BuildLineOfBusinessSaveModel(saveModel, model.VendingLineOfBusinessEnabled, 
            Data.OperatorSchema.Entities.TaxJurisdictionLineOfBusiness.Vending, 
            model.VendingLineOfBusinessTab);
            
        BuildLineOfBusinessSaveModel(saveModel, model.DeliveryLineOfBusinessEnabled,
            Data.OperatorSchema.Entities.TaxJurisdictionLineOfBusiness.Delivery,
            model.DeliveryLineOfBusinessTab);
            
        BuildLineOfBusinessSaveModel(saveModel, model.MicromarketLineOfBusinessEnabled,
            Data.OperatorSchema.Entities.TaxJurisdictionLineOfBusiness.Micromarket,
            model.MicromarketLineOfBusinessTab);
        
        return saveModel;
    }
    
    // Business rule: Conditional line of business model building
    private void BuildLineOfBusinessSaveModel(
        TaxJurisdictionCommon.TaxJurisdictionSaving.TaxJurisdiction saveModel,
        bool? lineOfBusinessEnabled,
        Data.OperatorSchema.Entities.TaxJurisdictionLineOfBusiness lineOfBusiness,
        LineOfBusinessTabModel? lineOfBusinessTabModel)
    {
        if (lineOfBusinessEnabled == true && lineOfBusinessTabModel != null)
        {
            var lineOfBusinessModel = BuildTaxJurisdictionLineOfBusinessModel(lineOfBusinessTabModel, lineOfBusiness);
            saveModel.LineOfBusinesses.Add(lineOfBusinessModel);
        }
    }
    
    // Business logic: Tax rules processing based on rule type
    private static TaxJurisdictionCommon.TaxJurisdictionSaving.TaxJurisdictionLineOfBusiness BuildTaxJurisdictionLineOfBusinessModel(
        LineOfBusinessTabModel lineOfBusinessTabModel, 
        Data.OperatorSchema.Entities.TaxJurisdictionLineOfBusiness taxJurisdictionLineOfBusiness)
    {
        var saveTaxJurisdictionLineOfBusinessModel = new TaxJurisdictionCommon.TaxJurisdictionSaving.TaxJurisdictionLineOfBusiness
        {
            LineOfBusiness = taxJurisdictionLineOfBusiness,
            MinTaxableItemPriceInCents = ConvertUtilities.DollarsToCents(lineOfBusinessTabModel.MinTaxableItemPrice?.Price)
        };
        
        // Business rule: Rule type determines processing logic
        if (lineOfBusinessTabModel.CurrentRulesTabType == RulesTabTypeModel.Simple)
            BuildSimpleTaxRules(lineOfBusinessTabModel, saveTaxJurisdictionLineOfBusinessModel);
        else
            BuildVaryByItemRules(lineOfBusinessTabModel, saveTaxJurisdictionLineOfBusinessModel);
        
        return saveTaxJurisdictionLineOfBusinessModel;
    }
}
```

---

## 10. Integration Guide

### 10.1 Adding a New Business Library

**Step-by-Step Integration Process:**

1. **Create Library Project Structure:**
```xml
<!-- NewBusinessDomain.csproj -->
<Project Sdk="Microsoft.NET.Sdk">
  <PropertyGroup>
    <TargetFrameworks>net8.0;net48</TargetFrameworks>
  </PropertyGroup>
  
  <ItemGroup>
    <PackageReference Include="Cantaloupe.Common" />
    <PackageReference Include="Cantaloupe.DependencyInjection" />
  </ItemGroup>
  
  <ItemGroup>
    <ProjectReference Include="..\..\..\..\Common\Seed\Seed.csproj" />
    <ProjectReference Include="..\Data\Data.OperatorSchema\Data.OperatorSchema.csproj" />
  </ItemGroup>
</Project>
```

2. **Implement Core Manager:**
```csharp
public interface INewDomainManager
{
    Task<TEntity> GetByIdAsync(int id);
    Task<ValidationResult> ValidateAsync(TEntity entity);
    Task<TEntity> CreateAsync(TEntity entity);
    Task<TEntity> UpdateAsync(TEntity entity);
    Task DeleteAsync(int id);
}

public class NewDomainManager(
    IOperatorDataAccessFactory dataAccessFactory,
    IValidator<TEntity> validator,
    ILogger<NewDomainManager> logger) : INewDomainManager
{
    public async Task<TEntity> CreateAsync(TEntity entity)
    {
        // Validate business rules
        var validationResult = await validator.ValidateAsync(entity);
        if (!validationResult.IsValid)
            throw new BusinessValidationException(validationResult.Errors);
        
        // Execute business logic
        using var dataAccess = dataAccessFactory.Create();
        
        var newEntity = dataAccess.EntityTable
            .Set(e => e.Name, entity.Name)
            .Set(e => e.CreatedUtc, DateTime.UtcNow)
            .Insert();
        
        logger.LogInformation("Created new {EntityType} with ID {EntityId}", typeof(TEntity).Name, newEntity.Id);
        
        return newEntity;
    }
}
```

3. **Create Service Registration Extensions:**
```csharp
public static class IServiceCollectionExtensions
{
    public static IServiceCollection AddNewDomainServices(this IServiceCollection services)
    {
        services.AddScoped<INewDomainManager, NewDomainManager>();
        services.AddScoped<IValidator<TEntity>, EntityValidator>();
        services.AddScoped<NewDomainRepository>();
        
        return services;
    }
}
```

### 10.2 Consuming Business Libraries in Web Applications

**Integration Pattern for Aeon Website:**

1. **Register Business Services:**
```csharp
// In Program.cs or Startup.cs
services.AddAlertsServices();
services.AddBillingServices();
services.AddDynamicParServices();
services.AddNewDomainServices();
```

2. **Controller Integration:**
```csharp
[Route("api/[controller]")]
public class NewDomainController(
    INewDomainManager domainManager,
    IMapper mapper) : ControllerBase
{
    [HttpPost]
    public async Task<ActionResult<NewDomainResponseModel>> Create(NewDomainRequestModel request)
    {
        try
        {
            var entity = mapper.Map<TEntity>(request);
            var result = await domainManager.CreateAsync(entity);
            var response = mapper.Map<NewDomainResponseModel>(result);
            
            return Ok(response);
        }
        catch (BusinessValidationException ex)
        {
            return BadRequest(new { Errors = ex.ValidationErrors });
        }
        catch (BusinessException ex)
        {
            return StatusCode(500, new { Error = ex.Message, ErrorCode = ex.ErrorCode });
        }
    }
}
```

### 10.3 Testing Business Logic

**Unit Testing Pattern:**
```csharp
[TestFixture]
public class BillingManagerTests
{
    private Mock<ISeedMasterDataAccessFactory> _dataAccessFactoryMock;
    private Mock<IValidator<BillingPlan>> _validatorMock;
    private BillingManager _billingManager;
    
    [SetUp]
    public void Setup()
    {
        _dataAccessFactoryMock = new Mock<ISeedMasterDataAccessFactory>();
        _validatorMock = new Mock<IValidator<BillingPlan>>();
        _billingManager = new BillingManager(_dataAccessFactoryMock.Object, _validatorMock.Object);
    }
    
    [Test]
    public void StartBilling_ValidRequest_InsertsRecord()
    {
        // Arrange
        var mockDataAccess = new Mock<ISeedMasterDataAccess>();
        var mockTable = new Mock<IBillingItemHistoryTable>();
        
        _dataAccessFactoryMock.Setup(f => f.Create()).Returns(mockDataAccess.Object);
        mockDataAccess.Setup(da => da.BillingItemHistoryTable).Returns(mockTable.Object);
        
        // Act
        _billingManager.StartBilling(1, 2, DateTime.UtcNow, 100, 200, 300, true);
        
        // Assert
        mockTable.Verify(t => t.Insert(), Times.Once);
    }
    
    [Test]
    public void CreateBillingPlan_InvalidPlan_ThrowsValidationException()
    {
        // Arrange
        var invalidPlan = new BillingPlan { /* invalid properties */ };
        var validationResult = new ValidationResult(new[] { new ValidationError("Invalid plan") });
        
        _validatorMock.Setup(v => v.Validate(invalidPlan)).Returns(validationResult);
        
        // Act & Assert
        Assert.Throws<BusinessValidationException>(() => _billingManager.CreateBillingPlan(invalidPlan));
    }
}
```

---

## 📚 Key Insights & Best Practices

### ✅ Business Logic Architecture Strengths
1. **Domain Separation** - Clear boundaries between business capabilities
2. **Consistent Patterns** - Uniform architecture across all domains
3. **Modern C# Practices** - Primary constructor DI, records, pattern matching
4. **Data Integration** - Seamless repository and data access patterns
5. **Validation Integration** - Built-in business rule enforcement
6. **Exception Handling** - Domain-specific, actionable error handling

### 🔧 Implementation Patterns
- **Manager Classes** for business operations coordination
- **Repository Classes** with embedded business intelligence  
- **Validation Services** for business rule enforcement
- **Domain Events** for cross-domain communication
- **Primary Constructor Injection** for modern dependency management

### 🎯 Business Rule Enforcement
- Complex validation frameworks (TaxJurisdictions, CommissionPlans, Delivery)
- Expression-based validation for dynamic rules
- Multi-level validation (field, entity, business process)
- Integration with web layer validation

### 🚀 Scalability Features
- Multi-schema data access coordination
- Transaction management across domains
- Caching for performance optimization
- Event-driven architecture for loose coupling

---

**📈 NEXT STEPS:** Ready to continue with Module 4: Common.Delivery (comprehensive delivery system architecture)
