# Entity Model Relationships - Seed.Aeon.Website

## Overview

This document outlines the key entity models and their relationships in the Seed.Aeon.Website application. The system uses a complex relational database structure with Entity Framework for data access.

## Core Entity Models

### 1. Machine Management

#### Machine Entity
```csharp
public class Machine
{
    public int Id { get; set; }
    public string AssetId { get; set; }
    public int LocationId { get; set; }
    public int? DeviceSerialNumber { get; set; }
    public int? ThirdPartyDeviceId { get; set; }
    public string Place { get; set; }
    public int RouteId { get; set; }
    public int? MachineClassId { get; set; }
    public int? MachineMakeId { get; set; }
    public int? MachineModelId { get; set; }
    public bool Deployed { get; set; }
    public DateTime? PulledUtcDateTime { get; set; }
    public bool IsDeliveryPoint { get; set; }
    public int? MicromarketId { get; set; }
    public string Barcode { get; set; }
    public int CashDiscountInCents { get; set; }
    public bool HasCashless { get; set; }
    public int? TaxJurisdictionId { get; set; }
    public int? CommissionPlanId { get; set; }
    public string ExternalSystemId { get; set; }
    public string ManagementCode { get; set; }
    public int? PrepickGroupId { get; set; }
    public bool HasTemperatureSensor { get; set; }
    public int? DeliveryPricingPlanId { get; set; }
    public bool AllowRemotePriceChange { get; set; }
    public bool ShoppingCartEnabled { get; set; }
    public AssetType AssetType { get; set; }
}
```

**Relationships:**
- `LocationId` → `Location.Id`
- `RouteId` → `Route.Id`
- `MachineClassId` → `MachineClass.Id`
- `MachineMakeId` → `MachineMake.Id`
- `MachineModelId` → `MachineModel.Id`
- `MicromarketId` → `Micromarket.Id`
- `TaxJurisdictionId` → `TaxJurisdiction.Id`
- `CommissionPlanId` → `CommissionPlan.Id`
- `PrepickGroupId` → `PrepickGroup.Id`
- `DeliveryPricingPlanId` → `DeliveryPricingPlan.Id`

#### Machine Configuration Entity
```csharp
public class MachineConfiguration
{
    public int Id { get; set; }
    public int MachineId { get; set; }
    public string ConfigurationData { get; set; }
    public DateTime CreatedDateTime { get; set; }
    public DateTime? UpdatedDateTime { get; set; }
}
```

**Relationships:**
- `MachineId` → `Machine.Id`

#### Machine Class Entity
```csharp
public class MachineClass
{
    public int Id { get; set; }
    public string Code { get; set; }
    public string Name { get; set; }
    public string Description { get; set; }
}
```

#### Machine Make Entity
```csharp
public class MachineMake
{
    public int Id { get; set; }
    public string Name { get; set; }
    public string Description { get; set; }
}
```

#### Machine Model Entity
```csharp
public class MachineModel
{
    public int Id { get; set; }
    public int MachineMakeId { get; set; }
    public string Name { get; set; }
    public string Description { get; set; }
}
```

**Relationships:**
- `MachineMakeId` → `MachineMake.Id`

### 2. Customer and Location Management

#### Customer Entity
```csharp
public class Customer
{
    public int Id { get; set; }
    public int OperatorId { get; set; }
    public int BranchId { get; set; }
    public string Name { get; set; }
    public string Code { get; set; }
    public string Address { get; set; }
    public string Address2 { get; set; }
    public string City { get; set; }
    public string StateCode { get; set; }
    public string ZipCode { get; set; }
    public string CountryAlpha3Code { get; set; }
    public string PhoneNumber { get; set; }
    public string FaxNumber { get; set; }
    public string Email { get; set; }
    public string ManagementCode { get; set; }
    public int? SalespersonUserId { get; set; }
    public int? AccountManagerUserId { get; set; }
    public DateTime? StartDate { get; set; }
    public DateTime? EndDate { get; set; }
    public string GroupName { get; set; }
    public string Description { get; set; }
}
```

**Relationships:**
- `OperatorId` → `Operator.Id`
- `BranchId` → `Branch.Id`
- `SalespersonUserId` → `User.Id`
- `AccountManagerUserId` → `User.Id`

#### Location Entity
```csharp
public class Location
{
    public int Id { get; set; }
    public int CustomerId { get; set; }
    public string Name { get; set; }
    public string Address { get; set; }
    public string City { get; set; }
    public string StateCode { get; set; }
    public string ZipCode { get; set; }
    public string PhoneNumber { get; set; }
    public int? TaxJurisdictionId { get; set; }
    public int? CommissionPlanId { get; set; }
    public bool IsActive { get; set; }
}
```

**Relationships:**
- `CustomerId` → `Customer.Id`
- `TaxJurisdictionId` → `TaxJurisdiction.Id`
- `CommissionPlanId` → `CommissionPlan.Id`

### 3. Route and Branch Management

#### Route Entity
```csharp
public class Route
{
    public int Id { get; set; }
    public int BranchId { get; set; }
    public string Name { get; set; }
    public string Description { get; set; }
    public bool IsActive { get; set; }
}
```

**Relationships:**
- `BranchId` → `Branch.Id`

#### Branch Entity
```csharp
public class Branch
{
    public int Id { get; set; }
    public int OperatorId { get; set; }
    public string Name { get; set; }
    public int TimeZoneId { get; set; }
    public bool IsSeedSyncEnabled { get; set; }
    public int? PulledMachineBranchId { get; set; }
}
```

**Relationships:**
- `OperatorId` → `Operator.Id`
- `TimeZoneId` → `TimeZone.Id`
- `PulledMachineBranchId` → `Branch.Id` (self-reference)

#### Subroute Entity
```csharp
public class Subroute
{
    public int Id { get; set; }
    public int RouteId { get; set; }
    public string Name { get; set; }
    public string Description { get; set; }
    public int Sequence { get; set; }
}
```

**Relationships:**
- `RouteId` → `Route.Id`

### 4. Delivery Management

#### Delivery Point Entity
```csharp
public class DeliveryPoint
{
    public int Id { get; set; }
    public int MachineId { get; set; }
    public string ReferenceNumber { get; set; }
    public string Equipment { get; set; }
    public int? TaxJurisdictionId { get; set; }
    public bool IsActive { get; set; }
}
```

**Relationships:**
- `MachineId` → `Machine.Id`
- `TaxJurisdictionId` → `TaxJurisdiction.Id`

#### Delivery Order Entity
```csharp
public class DeliveryOrder
{
    public int Id { get; set; }
    public int CustomerId { get; set; }
    public int LocationId { get; set; }
    public DateTime OrderDate { get; set; }
    public DateTime? DeliveryDate { get; set; }
    public string Status { get; set; }
    public decimal TotalAmount { get; set; }
    public int? AssignedDriverUserId { get; set; }
}
```

**Relationships:**
- `CustomerId` → `Customer.Id`
- `LocationId` → `Location.Id`
- `AssignedDriverUserId` → `User.Id`

#### Delivery Order Item Entity
```csharp
public class DeliveryOrderItem
{
    public int Id { get; set; }
    public int DeliveryOrderId { get; set; }
    public int ItemId { get; set; }
    public int Quantity { get; set; }
    public decimal UnitPrice { get; set; }
    public decimal TotalPrice { get; set; }
}
```

**Relationships:**
- `DeliveryOrderId` → `DeliveryOrder.Id`
- `ItemId` → `Item.Id`

### 5. Financial Management

#### Tax Jurisdiction Entity
```csharp
public class TaxJurisdiction
{
    public int Id { get; set; }
    public string Name { get; set; }
    public string Code { get; set; }
    public decimal TaxRate { get; set; }
    public bool IsActive { get; set; }
}
```

#### Commission Plan Entity
```csharp
public class CommissionPlan
{
    public int Id { get; set; }
    public string Name { get; set; }
    public string Description { get; set; }
    public decimal CommissionRate { get; set; }
    public bool IsActive { get; set; }
}
```

#### Subsidy Plan Entity
```csharp
public class SubsidyPlan
{
    public int Id { get; set; }
    public string Name { get; set; }
    public string Description { get; set; }
    public decimal SubsidyRate { get; set; }
    public bool IsActive { get; set; }
}
```

### 6. Warehouse Management

#### Warehouse Entity
```csharp
public class Warehouse
{
    public int Id { get; set; }
    public int BranchId { get; set; }
    public string Name { get; set; }
    public string Address { get; set; }
    public bool IsActive { get; set; }
}
```

**Relationships:**
- `BranchId` → `Branch.Id`

#### Warehouse Inventory Entity
```csharp
public class WarehouseInventory
{
    public int Id { get; set; }
    public int WarehouseId { get; set; }
    public int ItemId { get; set; }
    public int Quantity { get; set; }
    public decimal UnitCost { get; set; }
    public DateTime LastUpdated { get; set; }
}
```

**Relationships:**
- `WarehouseId` → `Warehouse.Id`
- `ItemId` → `Item.Id`

#### Warehouse Transaction Entity
```csharp
public class WarehouseTransaction
{
    public int Id { get; set; }
    public int WarehouseId { get; set; }
    public int ItemId { get; set; }
    public string TransactionType { get; set; }
    public int Quantity { get; set; }
    public decimal UnitCost { get; set; }
    public DateTime TransactionDate { get; set; }
    public string Reference { get; set; }
}
```

**Relationships:**
- `WarehouseId` → `Warehouse.Id`
- `ItemId` → `Item.Id`

### 7. Item Management

#### Item Entity
```csharp
public class Item
{
    public int Id { get; set; }
    public string Name { get; set; }
    public string Description { get; set; }
    public string SKU { get; set; }
    public decimal Price { get; set; }
    public int CategoryId { get; set; }
    public bool IsActive { get; set; }
}
```

**Relationships:**
- `CategoryId` → `ItemCategory.Id`

#### Item Category Entity
```csharp
public class ItemCategory
{
    public int Id { get; set; }
    public string Name { get; set; }
    public string Description { get; set; }
    public int? ParentCategoryId { get; set; }
}
```

**Relationships:**
- `ParentCategoryId` → `ItemCategory.Id` (self-reference)

### 8. User Management

#### User Entity
```csharp
public class User
{
    public int Id { get; set; }
    public string Username { get; set; }
    public string Email { get; set; }
    public string FirstName { get; set; }
    public string LastName { get; set; }
    public bool IsActive { get; set; }
    public DateTime CreatedDateTime { get; set; }
    public DateTime? LastLoginDateTime { get; set; }
}
```

#### User Role Entity
```csharp
public class UserRole
{
    public int Id { get; set; }
    public int UserId { get; set; }
    public int RoleId { get; set; }
}
```

**Relationships:**
- `UserId` → `User.Id`
- `RoleId` → `Role.Id`

### 9. Cashless Management

#### Cashless Transaction Entity
```csharp
public class CashlessTransaction
{
    public int Id { get; set; }
    public int MachineId { get; set; }
    public string TransactionId { get; set; }
    public decimal Amount { get; set; }
    public string PaymentMethod { get; set; }
    public DateTime TransactionDateTime { get; set; }
    public string Status { get; set; }
}
```

**Relationships:**
- `MachineId` → `Machine.Id`

### 10. Service Management

#### Service Ticket Entity
```csharp
public class ServiceTicket
{
    public int Id { get; set; }
    public int LocationId { get; set; }
    public int? MachineId { get; set; }
    public string Description { get; set; }
    public int? AssignedToUserId { get; set; }
    public bool Closed { get; set; }
    public DateTime CreatedDateTime { get; set; }
    public int CreatedByUserId { get; set; }
    public ProblemSeverity Severity { get; set; }
}
```

**Relationships:**
- `LocationId` → `Location.Id`
- `MachineId` → `Machine.Id`
- `AssignedToUserId` → `User.Id`
- `CreatedByUserId` → `User.Id`

## Entity Relationship Diagram

### Core Relationships

```
Operator (1) ←→ (N) Branch
Branch (1) ←→ (N) Route
Route (1) ←→ (N) Subroute
Branch (1) ←→ (N) Customer
Customer (1) ←→ (N) Location
Location (1) ←→ (N) Machine
Machine (1) ←→ (1) MachineConfiguration
Machine (N) ←→ (1) MachineClass
Machine (N) ←→ (1) MachineMake
Machine (N) ←→ (1) MachineModel
Machine (N) ←→ (1) Route
Machine (N) ←→ (1) TaxJurisdiction
Machine (N) ←→ (1) CommissionPlan
Machine (1) ←→ (N) DeliveryPoint
Machine (1) ←→ (N) CashlessTransaction
Machine (1) ←→ (N) ServiceTicket
Location (1) ←→ (N) ServiceTicket
Customer (1) ←→ (N) DeliveryOrder
Location (1) ←→ (N) DeliveryOrder
DeliveryOrder (1) ←→ (N) DeliveryOrderItem
Item (1) ←→ (N) DeliveryOrderItem
Item (1) ←→ (N) WarehouseInventory
Item (1) ←→ (N) WarehouseTransaction
Item (N) ←→ (1) ItemCategory
Warehouse (1) ←→ (N) WarehouseInventory
Warehouse (1) ←→ (N) WarehouseTransaction
User (1) ←→ (N) UserRole
User (1) ←→ (N) ServiceTicket (as AssignedTo)
User (1) ←→ (N) ServiceTicket (as CreatedBy)
User (1) ←→ (N) DeliveryOrder (as AssignedDriver)
```

### Key Business Rules

1. **Machine Assignment**: Each machine must be assigned to a location and route
2. **Delivery Points**: Only machines can be delivery points
3. **Cashless Transactions**: Only machines with cashless capability can have cashless transactions
4. **Service Tickets**: Can be assigned to locations or specific machines
5. **Warehouse Operations**: All warehouse transactions must reference a warehouse and item
6. **User Permissions**: Users have roles that determine their access to features
7. **Tax and Commission**: Machines inherit tax and commission settings from their location or have overrides

### Data Access Patterns

The application uses the Repository pattern with Entity Framework for data access:

1. **Repository Classes**: Each feature module has its own repository classes
2. **Query Objects**: Complex queries are built using LINQ
3. **Transaction Management**: Database transactions are managed at the repository level
4. **Caching**: Application-level caching is used for frequently accessed data
5. **Audit Trails**: Key entities maintain audit information (created/updated timestamps)

### Performance Considerations

1. **Indexing**: Foreign key relationships are properly indexed
2. **Query Optimization**: Complex queries use includes and joins efficiently
3. **Pagination**: Large result sets are paginated
4. **Caching**: Frequently accessed data is cached at multiple levels
5. **Connection Pooling**: Database connections are pooled for performance 