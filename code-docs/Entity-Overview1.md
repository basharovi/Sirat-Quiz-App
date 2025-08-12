# SeedMasterSchema Entity Relationship Overview

This document summarizes the key entity relationships in the SeedMasterSchema, focusing on how business objects are connected. It is designed to help new developers and analysts quickly understand the business domain and data model.

---

## Major Business Entities & Relationships

### 1. Operator, Customer, and Location
- **Operator**: Central to most relationships. Operators can own/manage many business objects.
- **Customer**: A customer can have multiple locations (branches), and each location can have multiple machines.
- **Branch/Location**: Represents a physical site. Each branch is linked to a customer and can have many machines, routes, and users.

**Example:**
- One Customer → Many Branches (Locations)
- One Branch → Many Machines
- One Operator → Many Branches, Machines, Users

#### Additional Details & Relationships
- Many entities reference `OperatorId`, `CustomerId`, and `BranchId` as foreign keys, including billing, device, and reporting tables.
- Hierarchical relationships exist (e.g., `SupplierParentId`, `PayerOperatorId`, `ReceiverOperatorId`) for parent-child operator structures and billing flows.
- Entities like `CentralBranch`, `CentralMachine`, and `ContractualObligation` link branches, machines, and contracts to operators and customers.
- Optional relationships (nullable foreign keys) allow for historical or partial data (e.g., `OldOperatorId`, `NewOperatorId`).
- Address and contact entities are often linked to branches and customers for business communication.

---

### 2. Machine, Device, and Route
- **Machine**: Represents a vending machine or similar asset. Linked to a branch/location and operator.
- **Device**: Hardware installed in a machine. Devices are linked to operators and can have firmware, status, and configuration entities.
- **Route**: Represents a delivery or service route. Routes are linked to branches and operators.

**Example:**
- One Branch → Many Machines
- One Machine → One Device
- One Operator → Many Routes

#### Additional Details & Relationships
- Entities like `CentralMachine`, `Device`, `DexDevice`, and `ThirdPartyDevice` all reference `MachineId` or similar keys.
- Devices can have multiple firmware and configuration relationships (e.g., `FirmwareId`, `ConfigurationId`).
- Movement and event history entities (e.g., `DeviceMovementHistory`, `CentralDeviceEventHistory`) track changes and events for machines and devices.
- Routes (`CentralRoute`) are linked to both branches and catalogs, supporting logistics and inventory planning.

---

### 3. User, Role, and Permissions
- **User**: System user, can be assigned to multiple branches, machines, or roles.
- **Role/Permission**: Users are assigned roles, which grant permissions to perform actions on various entities.

**Example:**
- One User → Many Roles
- One Role → Many Permissions

#### Additional Details & Relationships
- User IDs are referenced in many entities for auditing (e.g., `CreatedByUserId`, `LastUpdatedByUserId`, `OwnerUserId`).
- Group and permission entities (e.g., `Group`, `GroupPermissionData`, `PackagePermissionData`) manage access control and feature visibility.
- Roles and permissions are often linked to business objects for fine-grained security.

---

### 4. Financial & Billing Entities
- **BillingPlan, BillingPeriod, BillingItem**: Operators and customers are linked to billing plans and periods. Billing items track charges and adjustments.
- **ContractualObligation**: Connects operators to billing plans/contracts.

**Example:**
- One Operator → Many BillingPlans
- One BillingPlan → Many BillingPeriods
- One BillingPeriod → Many BillingItems

#### Additional Details & Relationships
- Billing entities reference each other via keys like `BillingPlanId`, `BillingPeriodId`, `BillingItemId`, and `ContractualObligationId`.
- Adjustments, fees, and plan integration entities provide flexibility for complex billing scenarios.
- Billing is tightly integrated with operators, customers, and sometimes devices (e.g., device-level billing plans).

---

### 5. Product, Catalog, and Inventory
- **Catalog**: Represents a collection of products/items.
- **Product**: Linked to catalogs and can be associated with machines or branches.
- **Inventory**: Tracks product quantities at locations or in machines.

**Example:**
- One Catalog → Many Products
- One Product → Many Inventory Records

#### Additional Details & Relationships
- Entities like `Catalog`, `CantaloupeProduct`, and `CentralItem` define the product structure.
- Catalogs are referenced by machines, routes, and operators for inventory and pricing.
- Product and inventory entities are linked to business objects for real-time stock and sales tracking.

---

### 6. Service & Support
- **ServiceTicket, ApplicationEvent, Alert**: Machines and devices can generate service tickets, events, and alerts, all linked to operators and users.

**Example:**
- One Machine → Many ServiceTickets
- One Operator → Many ApplicationEvents

#### Additional Details & Relationships
- Entities like `ApplicationEvent`, `ApplicationAlert`, and `OpenAlert` track operational and support events.
- Alerts and events are linked to machines, devices, and users for monitoring and escalation.

---

## Business Relationship Summary (User-Friendly)
...existing code...

### 2. Machine, Device, and Route
- **Machine**: Represents a vending machine or similar asset. Linked to a branch/location and operator.
- **Device**: Hardware installed in a machine. Devices are linked to operators and can have firmware, status, and configuration entities.
- **Route**: Represents a delivery or service route. Routes are linked to branches and operators.

**Example:**
- One Branch → Many Machines
- One Machine → One Device
- One Operator → Many Routes

### 3. User, Role, and Permissions
- **User**: System user, can be assigned to multiple branches, machines, or roles.
- **Role/Permission**: Users are assigned roles, which grant permissions to perform actions on various entities.

**Example:**
- One User → Many Roles
- One Role → Many Permissions

### 4. Financial & Billing Entities
- **BillingPlan, BillingPeriod, BillingItem**: Operators and customers are linked to billing plans and periods. Billing items track charges and adjustments.
- **ContractualObligation**: Connects operators to billing plans/contracts.

**Example:**
- One Operator → Many BillingPlans
- One BillingPlan → Many BillingPeriods
- One BillingPeriod → Many BillingItems

### 5. Product, Catalog, and Inventory
- **Catalog**: Represents a collection of products/items.
- **Product**: Linked to catalogs and can be associated with machines or branches.
- **Inventory**: Tracks product quantities at locations or in machines.

**Example:**
- One Catalog → Many Products
- One Product → Many Inventory Records

### 6. Service & Support
- **ServiceTicket, ApplicationEvent, Alert**: Machines and devices can generate service tickets, events, and alerts, all linked to operators and users.

**Example:**
- One Machine → Many ServiceTickets
- One Operator → Many ApplicationEvents

---

## Business Relationship Summary (User-Friendly)
- A single customer can operate across many locations, each with its own set of machines and users.
- Operators are the backbone, managing locations, machines, routes, and financial contracts.
- Machines are deployed at locations and are managed by operators; each machine can have a device, generate service tickets, and be part of a route.
- Users are assigned to roles and locations, controlling access and responsibilities.
- Billing and contracts are tightly integrated, with operators linked to plans, periods, and items.
- Products are organized in catalogs and tracked in inventory at each location or machine.
- Service and support are handled through tickets and events, ensuring operational continuity.

---

## How to Read This Model
- Focus on the relationships: most business logic flows from Operator → Branch/Location → Machine → Device/Product.
- Use this overview to trace how a change in one entity (e.g., a new machine at a branch) affects related business objects (inventory, billing, service).
- For detailed entity definitions, see the corresponding C# files in `Data.SeedMasterSchema/Entities/`.

---

*This document is auto-generated for onboarding and business analysis. Update as the schema evolves.*
