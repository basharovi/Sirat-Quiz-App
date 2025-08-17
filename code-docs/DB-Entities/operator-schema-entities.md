# OperatorSchema Entity Overview

## Purpose & Relationships
Core business entities for vending operations, asset management, and financial tracking. Links physical assets (Branch → Machine → Coil) to business operations (sales, inventory, service). Related to [SeedMaster entities](seedmaster-core-entities.md) for user management and configuration.

## Fields

### Branch Entity
| Field | Type | Nullable | Default | Constraints | Notes |
|-------|------|----------|---------|-------------|-------|
| `Id` | `int` | No | Identity | PK | BranchId primary key |
| `Name` | `nvarchar(255)` | No | - | Required, unique per operator | Business location name |
| `Address` | `nvarchar(500)` | Yes | NULL | - | Physical address |
| `City` | `nvarchar(100)` | Yes | NULL | - | City name |
| `State` | `nvarchar(50)` | Yes | NULL | - | State/province |
| `ZipCode` | `nvarchar(20)` | Yes | NULL | - | Postal code |
| `ContactName` | `nvarchar(255)` | Yes | NULL | - | Primary contact |
| `ContactEmail` | `nvarchar(255)` | Yes | NULL | - | Contact email |
| `OperatorId` | `int` | No | - | FK | Links to operator ownership |

### Machine Entity  
| Field | Type | Nullable | Default | Constraints | Notes |
|-------|------|----------|---------|-------------|-------|
| `Id` | `int` | No | Identity | PK | MachineId primary key |
| `SerialNumber` | `nvarchar(100)` | No | - | Unique | Physical machine identifier |
| `AssetType` | `nvarchar(50)` | No | 'VendingMachine' | - | 'VendingMachine', 'DeliveryPoint', etc. |
| `BranchId` | `int` | No | - | FK | Links to Branch |
| `MachineModel` | `nvarchar(100)` | Yes | NULL | - | Hardware model |
| `InstallDate` | `datetime2` | Yes | NULL | - | Installation date |
| `IsActive` | `bit` | No | 1 | - | Active status |

### Coil Entity
| Field | Type | Nullable | Default | Constraints | Notes |
|-------|------|----------|---------|-------------|-------|
| `Id` | `int` | No | Identity | PK | CoilId primary key |
| `MachineId` | `int` | No | - | FK | Links to Machine |
| `CoilNumber` | `nvarchar(10)` | No | - | - | Physical coil identifier (A1, B2, etc.) |
| `ItemId` | `int` | Yes | NULL | FK | Current item assignment |
| `PriceInCents` | `int` | Yes | NULL | - | Item price in cents |
| `Capacity` | `int` | Yes | NULL | - | Maximum item capacity |
| `CurrentCount` | `int` | Yes | 0 | - | Current inventory count |

### CashlessSale Entity
| Field | Type | Nullable | Default | Constraints | Notes |
|-------|------|----------|---------|-------------|-------|
| `Id` | `bigint` | No | Identity | PK | Transaction identifier |
| `MachineId` | `int` | No | - | FK | Machine where sale occurred |
| `CoilId` | `int` | Yes | NULL | FK | Coil/product sold |
| `AmountInCents` | `int` | No | - | > 0 | Sale amount in cents |
| `SaleDateTime` | `datetime2` | No | - | - | Transaction timestamp |
| `PaymentMethod` | `nvarchar(50)` | No | - | - | 'CreditCard', 'DebitCard', 'Mobile', etc. |

## Used By

### Services/Repositories
- `BranchRepository` - Branch CRUD operations
- `MachineRepository` - Machine management and status tracking
- `CoilRepository` - Inventory management and product assignment
- `SalesReportingService` - Financial reporting and analytics
- `ServiceTicketRepository` - Maintenance and support operations

### Controllers/Endpoints
- `BranchController` - Branch management APIs
- `MachineController` - Machine configuration and status
- `InventoryController` - Coil and item management
- `SalesController` - Transaction reporting
- `DeliveryOrderController` - Uses Machine entities with AssetType='DeliveryPoint'

## ER

```mermaid
erDiagram
    Branch ||--o{ Machine : "has many"
    Machine ||--o{ Coil : "contains"
    Machine ||--o{ CashlessSale : "processes"
    Coil }o--|| Item : "assigned to"
    Coil ||--o{ CashlessSale : "generates"
    Branch }o--|| Operator : "owned by"
    
    Branch {
        int Id PK
        string Name
        string Address
        int OperatorId FK
    }
    
    Machine {
        int Id PK
        string SerialNumber
        string AssetType
        int BranchId FK
        bit IsActive
    }
    
    Coil {
        int Id PK
        int MachineId FK
        string CoilNumber
        int ItemId FK
        int PriceInCents
        int CurrentCount
    }
    
    CashlessSale {
        bigint Id PK
        int MachineId FK
        int CoilId FK
        int AmountInCents
        datetime SaleDateTime
    }
    
    Item {
        int Id PK
        string Name
        string UPC
    }
```

## Business Examples

### Typical Relationships
- **Hospital Branch** → 10 vending machines across departments
- **Snack Machine** → 40 coils with different products  
- **Coffee Machine** → 8 coils for different beverages
- **Daily Sales** → Hundreds of CashlessSale records per machine

### Asset Types
- `VendingMachine` - Traditional vending machines
- `DeliveryPoint` - Locations for delivery services (used by Delivery system)
- `CanteenMachine` - Specialized canteen/cafeteria equipment
- `MicroMarket` - Self-service retail kiosks

### Real-World Data Flow
1. **Branch created** for new business location
2. **Machines installed** and linked to branch
3. **Coils configured** with products and pricing
4. **Sales occur** creating CashlessSale records
5. **Inventory tracked** through coil count updates
6. **Reports generated** from sales and inventory data
