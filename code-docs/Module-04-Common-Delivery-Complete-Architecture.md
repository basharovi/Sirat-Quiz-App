# Module 04: Common.Delivery - Complete Architecture Documentation

## 1. Overview and Purpose

The **Common.Delivery** module serves as the comprehensive business logic engine for Cantaloupe's delivery system, orchestrating the complete order lifecycle from creation through fulfillment. This module handles complex delivery workflows including order persistence, surcharge calculations, validation frameworks, invoice generation, payment processing, and delivery execution management.

**Key Responsibilities:**
- **Order Management**: Complete delivery order lifecycle with sophisticated persistence patterns
- **Business Logic Integration**: Coordinate between delivery, finance, tax, and payment systems  
- **Surcharge Management**: Dynamic surcharge calculation based on configurable business rules
- **Validation Framework**: Comprehensive validation engine with pluggable validation managers
- **Invoice Processing**: Complete invoice generation, printing, and master invoice coordination
- **Payment Integration**: Payment validation, processing, and checkout reference management
- **Multi-Framework Support**: .NET 8.0 and .NET 4.8 compatibility for diverse deployment environments

**Business Context:**
This module operates at the heart of Cantaloupe's delivery ecosystem, managing the complex business workflows that enable automated vending delivery operations. It coordinates between multiple business domains (finance, scheduling, inventory) while maintaining data integrity and business rule enforcement.

## 2. Technical Architecture

### 2.1 Project Structure and Configuration

```xml
<!-- Delivery.csproj - Multi-framework targeting with extensive dependencies -->
<Project Sdk="Microsoft.NET.Sdk">
  <PropertyGroup>
    <TargetFrameworks>net8.0;net48</TargetFrameworks>
    <AssemblyName>Cantaloupe.Delivery</AssemblyName>
    <RootNamespace>Cantaloupe.Delivery</RootNamespace>
    <Nullable>enable</Nullable>
  </PropertyGroup>

  <ItemGroup>
    <PackageReference Include="QrCode.Net" Version="0.4.0.0" />
  </ItemGroup>

  <ItemGroup>
    <ProjectReference Include="../Finance/Finance.csproj" />
    <ProjectReference Include="../Seed/Seed.csproj" />
    <ProjectReference Include="../SharedDelivery/SharedDelivery.csproj" />
  </ItemGroup>
</Project>
```

**Key Dependencies:**
- **Finance**: Tax calculation, financial processing integration
- **Seed**: Core business entities, container infrastructure  
- **SharedDelivery**: Shared surcharging logic, common delivery entities
- **QrCode.Net**: QR code generation for delivery tracking

### 2.2 Module Organization

```
Common/Delivery/
├── DeliveryManager.cs                    # Primary business logic coordinator (403 lines)
├── IDeliveryManager.cs                  # Service contract interface
├── CheckoutReferenceManager.cs          # Payment checkout reference management
├── DeliveryMasterInvoiceManager.cs      # Master invoice coordination
├── DeliveryOrderPackHistoryManager.cs   # Pack history tracking
├── DeliveryOrderSaving/                 # Order persistence subsystem (18 components)
│   ├── DeliveryOrderSaveManager.cs      # Main persistence engine (600+ lines)
│   ├── DeliveryOrderSaveContext.cs      # Context for save operations
│   ├── DeliveryOrder.cs                 # Core domain entity (119 lines)
│   ├── Repository.cs                    # Data access layer
│   └── InternalRepository.cs            # Internal data operations
├── Validation/                          # Validation framework (8 components)
│   ├── BaseDeliveryOrderValidationManager.cs    # Abstract validation base
│   └── BaseDeliveryOrderPackValidationManager.cs # Pack validation
├── InvoicePrinting/                     # Invoice generation subsystem (25+ components)
│   ├── PrintManager.cs                 # Invoice/packing slip generation
│   ├── Various Models/                  # Invoice data models
│   └── Templates/                       # Razor templates for PDF generation
├── Payments/                            # Payment processing subsystem (14 components)
│   ├── ValidationSaveManager.cs        # Payment validation and persistence
│   └── Various Support Classes/        # Payment processing infrastructure
└── DeliveryOrderDeletion/               # Order deletion subsystem (3 components)
    └── DeliveryOrderDeletionManager.cs  # Safe order deletion
```

### 2.3 Core Architecture Patterns

**Primary Constructor Dependency Injection:**
```csharp
internal class DeliveryOrderSaveManager(
    IDeliveryManager deliveryManager,
    DeliveryOrderSurchargeManager surchargeManager,
    TaxManager taxManager,
    IDataAccessCreator dataAccessCreator,
    Repository repository,
    InternalRepository internalRepository,
    MachineNoteManager machineNoteManager,
    IVisitSaleManager visitSaleManager)
    : IDeliveryOrderSaveManager
```

**ValueHolder Pattern for Change Tracking:**
```csharp
public sealed class DeliveryOrder : ValueHolder<int>
{
    // Factory methods for different order types
    public static DeliveryOrder CreateNewOrder(int machineId, DateTime scheduleDate) => /* ... */
    public static DeliveryOrder CreateFromExisting(DeliveryOrderRow existingOrder) => /* ... */
}
```

## 3. Core Components Deep Dive

### 3.1 DeliveryManager - Business Logic Coordinator

**Primary Responsibilities:**
- Invoice sending with payment checkout integration
- Packing slip generation and delivery
- Invoice PDF creation and management
- Business workflow coordination

```csharp
public sealed class DeliveryManager(
    PrintManagerFactory printManagerFactory,
    IPaymentCheckoutManager paymentCheckoutManager,
    BlobManagerFactory blobManagerFactory,
    TemplatePdfExporter templatePdfExporter,
    INotificationManager notificationManager,
    IDataAccessCreator dataAccessCreator) : IDeliveryManager
{
    // Core business operations
    public async Task<SendInvoiceResult> SendInvoice(ConnectionInfo connectionInfo, SendInvoiceRequest request);
    public byte[] CreateInvoicePdf(ConnectionInfo connectionInfo, CreateInvoicePdfRequest request);
    public SendPackingSlipResult SendPackingSlip(ConnectionInfo connectionInfo, SendPackingSlipRequest request);
}
```

**Key Integration Points:**
- **Payment Checkout**: Direct integration with payment processing systems
- **Notification System**: Email/SMS notifications for delivery events
- **PDF Generation**: Template-based PDF creation for invoices and packing slips
- **Blob Storage**: Document storage and retrieval for delivery artifacts

### 3.2 DeliveryOrderSaveManager - Order Persistence Engine

This 600+ line class serves as the core order persistence engine, handling complex business workflows:

**Core Save Operation Flow:**
```csharp
public virtual SaveDeliveryOrderResult SaveDeliveryOrder(
    ConnectionInfo connectionInfo,
    DeliveryOrder deliveryOrder,
    DeliveryOrderSaveContext deliveryOrderSaveContext)
{
    // 1. Transaction setup and existing order loading
    // 2. Invoice type resolution (new/existing/child)
    // 3. Surcharge calculation and validation
    // 4. Order persistence with business rule enforcement
    // 5. Pack management and history tracking
    // 6. Visit target handling and scheduling integration
}
```

**Surcharge Calculation Integration:**
```csharp
private CalculatedSurcharge? CalculateSurcharge(
    DeliveryOrderSaveContext deliveryOrderSaveContext,
    ConnectionInfo connectionInfo,
    DeliveryOrder deliveryOrder,
    DeliveryOrderRow? existingDeliveryOrder)
{
    // Trust mobile client calculations
    if (deliveryOrder.CreatorType == DeliveryOrderCreatorType.SeedMobile || 
        deliveryOrderSaveContext.CalculatedSurcharge != null)
        return deliveryOrderSaveContext.CalculatedSurcharge;

    // Server-side calculation
    var deliveryOrderSurcharge = repository.LoadDeliveryOrderSurcharge(connectionInfo, deliveryOrder.MachineId);
    return surchargeManager.CalculateSurcharge(
        deliveryOrderSurcharge,
        existingDeliveryOrder?.CreatorType ?? deliveryOrder.CreatorType,
        CalculateDeliveryOrderTotal(deliveryOrder));
}
```

### 3.3 Surcharge Management System

**DeliveryOrderSurchargeManager - Business Rule Engine:**
```csharp
public sealed class DeliveryOrderSurchargeManager
{
    public CalculatedSurcharge CalculateSurcharge(
        DeliveryOrderSurcharge? deliveryOrderSurcharge,
        DeliveryOrderCreatorType? deliveryOrderCreatorType,
        decimal totalAmountInCents)
    {
        // Rule-based surcharge calculation
        if (!IsChargeableDeliveryOrder(deliveryOrderSurcharge.SurchargeType, deliveryOrderCreatorType))
            return CalculatedSurcharge.Empty();

        if (!IsChargeableAmount(totalAmountInCents, deliveryOrderSurcharge))
            return CalculatedSurcharge.Empty();

        // Amount or percentage-based calculation
        var surchargeAmount = deliveryOrderSurcharge.FeeAmount ??
            Math.Round(deliveryOrderSurcharge.FeeRate!.Value * ConvertUtilities.CentsToDollars(totalAmountInCents), 2);

        return new CalculatedSurcharge(surchargeAmount, deliveryOrderSurcharge.SurchargeName);
    }
}
```

**Surcharge Configuration Types:**
```csharp
public enum DeliveryOrderSurchargeType
{
    None,                    // No surcharge applied
    All,                    // All orders subject to surcharge  
    ThirdPartyWebOrders,    // Only 3rd party web orders
}

public enum DeliveryOrderSurchargeRuleType  
{
    All,                    // All orders regardless of amount
    DependsOnAmount,        // Amount-based rules with comparison operators
}
```

### 3.4 Validation Framework

**BaseDeliveryOrderValidationManager - Abstract Validation Engine:**
```csharp
public abstract class BaseDeliveryOrderValidationManager<TDeliveryOrderValidationContext>
    where TDeliveryOrderValidationContext : IDeliveryOrderValidationContext
{
    // Template method pattern for validation pipeline
    public virtual void Validate(TDeliveryOrderValidationContext validationContext)
    {
        ValidateOrderBasics(validationContext);
        ValidateScheduleConstraints(validationContext);
        ValidateBusinessRules(validationContext);
        ValidatePacks(validationContext);
    }

    // Extensible validation points
    protected abstract void ValidateBusinessRules(TDeliveryOrderValidationContext validationContext);
    protected virtual void ValidateOrderBasics(TDeliveryOrderValidationContext validationContext) { }
    protected virtual void ValidateScheduleConstraints(TDeliveryOrderValidationContext validationContext) { }
}
```

**Pack-Level Validation:**
```csharp
public abstract class BaseDeliveryOrderPackValidationManager<TValidationContext, TPack>
    where TValidationContext : IDeliveryOrderValidationContext
{
    protected abstract void ValidatePackBusinessRules(TValidationContext validationContext, TPack pack);
}
```

## 4. Integration Architecture

### 4.1 External System Dependencies

**Finance Integration:**
- **TaxManager**: Automated tax calculation for delivery orders
- **Finance.PackTaxCalculation**: Detailed pack-level tax computation
- **Financial workflows**: Invoice generation and payment processing

**Seed Integration:**
- **Container.TimeManager**: Centralized time management for order dating
- **MachineManagement**: Machine configuration and delivery point resolution
- **Business entity access**: Customer, location, and operational data

**Data Access Integration:**
```csharp
public sealed class Repository(IDataAccessCreator dataAccessCreator)
{
    public DeliveryOrderSurcharge? LoadDeliveryOrderSurcharge(ConnectionInfo connectionInfo, int machineId)
    {
        using var dataAccess = dataAccessCreator.CreateOperatorEntityDataAccess(connectionInfo);
        using var transaction = dataAccess.BeginReadUncommittedTransaction();

        // Complex join query across delivery surcharge tables
        var deliverySurchargeHistoryRow = (
            from deliveryOrderSurchargeHistory in dataAccess.DeliveryOrderSurchargeHistoryTable.Query
            join customerLocationMachine in dataAccess.CreateRepository().CreateCustomerLocationMachineQuery() on
                deliveryOrderSurchargeHistory.DeliveryOrderSurchargeId equals /* ... */
            // Business rule application for active surcharge resolution
        ).SingleOrDefault();
    }
}
```

### 4.2 Database Schema Integration

**Multi-Schema Architecture:**
- **OperatorSchema**: Delivery orders, surcharge history, payment records
- **SeedMasterSchema**: Machine configuration, scheduling data
- **Cross-schema queries**: Complex business logic requiring data from multiple schemas

**Transaction Management:**
```csharp
using var transaction = dataAccess.BeginRepeatableReadTransaction();
// Complex multi-table updates with full ACID compliance
// Surcharge calculation, tax computation, order persistence
// Pack history updates, visit target management
transaction.Commit();
```

## 5. Business Workflows

### 5.1 Order Creation Workflow

```mermaid
graph TD
    A[Order Creation Request] --> B[Validation Framework]
    B --> C[Machine Configuration Lookup]
    C --> D[Surcharge Calculation]
    D --> E[Tax Calculation]
    E --> F[Order Persistence]
    F --> G[Pack History Creation]
    G --> H[Visit Target Setup]
    H --> I[Scheduling Integration]
    I --> J[Order Created]
    
    B --> K[Validation Failed]
    K --> L[Error Response]
```

### 5.2 Surcharge Calculation Workflow  

```mermaid
graph TD
    A[Order Total Calculation] --> B[Load Surcharge Configuration]
    B --> C[Check Order Type Eligibility]
    C --> D[Apply Amount-Based Rules]
    D --> E[Calculate Fee/Percentage]
    E --> F[Validate Against Expected]
    F --> G[Apply Surcharge]
    
    C --> H[Not Eligible - No Surcharge]
    D --> I[Amount Rules Not Met - No Surcharge]
    F --> J[Validation Failed - Error]
```

### 5.3 Invoice Generation Workflow

```mermaid
graph TD
    A[Invoice Request] --> B[Load Order Data]
    B --> C[Determine Invoice Type]
    C --> D[Generate PDF Content]
    D --> E[Apply Templates]
    E --> F[Calculate Totals]
    F --> G[Add Tax Details]
    G --> H[Store Generated PDF]
    H --> I[Send Notification]
    I --> J[Return Invoice Result]
```

## 6. Advanced Features

### 6.1 Multi-Framework Compatibility

**Conditional Compilation Support:**
- **.NET 8.0**: Modern async patterns, latest C# features, improved performance
- **.NET Framework 4.8**: Legacy system compatibility, existing infrastructure support

**Framework-Agnostic Design:**
```csharp
#if NET8_0_OR_GREATER
    // Modern async/await patterns
    public async Task<Result> ProcessAsync() => await /* ... */;
#else
    // Traditional synchronous patterns for .NET Framework
    public Result Process() => /* ... */;
#endif
```

### 6.2 Localization Infrastructure

**Multi-Language Support:**
```xml
<ItemGroup>
  <EmbeddedResource Include="Properties\Resources.resx" GenerateSource="True" />
  <EmbeddedResource Include="Properties\Resources.es.resx" DependentUpon="Resources.resx" />
  <EmbeddedResource Include="Properties\Resources.fr.resx" DependentUpon="Resources.resx" />
</ItemGroup>
```

**Localized Business Logic:**
- Invoice templates with language-specific formatting
- Error messages and validation text in multiple languages
- Cultural formatting for dates, currencies, and numbers

### 6.3 QR Code Integration

**Delivery Tracking Enhancement:**
```csharp
// QR code generation for delivery tracking and mobile integration
<PackageReference Include="QrCode.Net" Version="0.4.0.0" />
```

**Use Cases:**
- Mobile delivery confirmation
- Order tracking and status updates  
- Integration with mobile delivery applications

## 7. Performance and Scalability

### 7.1 Caching Strategies

**Memory Caching for Frequent Lookups:**
```csharp
private readonly MemoryCache<int, BranchRow> branchByIdMap;
private readonly MemoryCache<int, CustomerRow> customerByIdMap;
private readonly MemoryCache<int, LocationRow> locationByIdMap;
private readonly MemoryCache<int, DeliveryPointRow> deliveryPointByMachineIdMap;
```

**Benefits:**
- Reduced database round trips for reference data
- Improved response times for order processing
- Efficient resource utilization

### 7.2 Transaction Optimization

**Read Strategies:**
```csharp
using var transaction = dataAccess.BeginReadUncommittedTransaction();
// Fast read operations for reporting and lookups
```

**Write Strategies:**
```csharp  
using var transaction = dataAccess.BeginRepeatableReadTransaction();
// ACID-compliant writes with full consistency guarantees
```

### 7.3 Bulk Operations Support

**Efficient Pack Processing:**
- Bulk pack insertions and updates
- Batch history record creation
- Optimized for high-volume delivery operations

## 8. Implementation Patterns

### 8.1 Factory Pattern Usage

**PrintManagerFactory - Dynamic PDF Generation:**
```csharp
internal sealed class PrintManagerFactory
{
    public PrintManager Create(ConnectionInfo connectionInfo) =>
        new PrintManager(pdfExporter, blobManager, paymentTermBuilder, connectionInfo, logoManager);
}
```

### 8.2 Repository Pattern Implementation

**Separation of Concerns:**
- **Repository.cs**: Public data access operations
- **InternalRepository.cs**: Internal module-specific operations
- **Clear boundaries**: External vs internal data access patterns

### 8.3 Context Pattern for Operations

**DeliveryOrderSaveContext - Operation State Management:**
```csharp
public sealed class DeliveryOrderSaveContext
{
    public int UserId { get; init; }
    public int CentralCompanyId { get; init; }
    public bool DeliveryOrderEdited { get; init; }
    public CalculatedSurcharge? CalculatedSurcharge { get; init; }
    public DeliveryOrderPackUpdateType? PackUpdateType { get; init; }
    // Comprehensive context for complex operations
}
```

## 9. Error Handling and Validation

### 9.1 Comprehensive Error Framework

**Validation Error Types:**
```csharp
public static class ErrorCodes
{
    public const string ExpectedSurchargeNameMismatch = "EXPECTED_SURCHARGE_NAME_MISMATCH";
    public const string ExpectedSurchargeAmountMismatch = "EXPECTED_SURCHARGE_AMOUNT_MISMATCH";
    // Standardized error classification
}
```

**Validation Pipeline:**
```csharp
private static List<ValidationError> ValidateSurcharge(CalculatedSurcharge? expectedSurcharge, CalculatedSurcharge? surcharge)
{
    var surchargeValidationErrors = new List<ValidationError>();

    if (expectedSurcharge?.SurchargeName != surcharge?.SurchargeName)
        surchargeValidationErrors.Add(CreateValidationError(
            errorMessage: "Expected and actual surcharge name mismatched.", 
            errorCode: ErrorCodes.ExpectedSurchargeNameMismatch));

    return surchargeValidationErrors;
}
```

### 9.2 Business Rule Enforcement

**Order State Validation:**
- Schedule date constraints and business day validation
- Pack quantity and pricing validation
- Customer credit and payment term validation
- Machine configuration and delivery point validation

**Data Integrity Checks:**
- Foreign key constraint validation
- Business workflow state consistency
- Cross-system data synchronization validation

## 10. Development and Testing Guidelines

### 10.1 Module Integration Testing

**Key Test Scenarios:**
```csharp
[Test]
public void SaveDeliveryOrder_WithSurcharge_CalculatesCorrectTotal()
{
    // Setup: Create order with surcharge configuration
    // Execute: Save order with surcharge calculation
    // Verify: Total amount includes calculated surcharge
    // Verify: Surcharge history is properly recorded
}

[Test] 
public void ValidateDeliveryOrder_InvalidScheduleDate_ReturnsValidationError()
{
    // Setup: Order with invalid schedule date
    // Execute: Validation pipeline
    // Verify: Proper validation error returned
    // Verify: Order is not persisted
}
```

### 10.2 Performance Testing

**Load Testing Focus Areas:**
- Order creation under high concurrency
- Surcharge calculation performance with complex rules  
- Invoice generation for large batches
- Payment processing throughput

### 10.3 Integration Testing

**Cross-Module Integration:**
- Finance system integration for tax calculations
- Scheduling system integration for delivery planning
- Notification system integration for customer communications
- Payment system integration for checkout processing

**Database Integration:**
- Multi-schema transaction consistency
- Complex query performance under load
- Data migration and schema evolution testing

---

## Summary

The **Common.Delivery** module represents a sophisticated business logic engine that orchestrates the complete delivery workflow in the Cantaloupe ecosystem. With its 175+ files and comprehensive architecture, it provides:

**Core Capabilities:**
- **Complete Order Lifecycle Management**: From creation through fulfillment with sophisticated business rule enforcement
- **Dynamic Surcharge System**: Configurable business rules for delivery fees, fuel surcharges, and special handling
- **Comprehensive Validation Framework**: Extensible validation pipeline with pluggable business rule engines
- **Multi-System Integration**: Seamless coordination with finance, scheduling, payment, and notification systems
- **Performance Optimization**: Advanced caching, transaction management, and bulk operation support

**Business Value:**
- **Automated Delivery Operations**: Reduces manual intervention through sophisticated workflow automation
- **Flexible Business Rules**: Configurable surcharge and validation systems adapt to changing business requirements
- **Data Integrity**: Comprehensive validation and transaction management ensure operational reliability
- **Scalability**: Optimized patterns support high-volume delivery operations across diverse deployment environments

This module serves as the foundation for Cantaloupe's delivery automation capabilities, providing the business logic infrastructure that enables efficient, reliable, and scalable vending delivery operations.
