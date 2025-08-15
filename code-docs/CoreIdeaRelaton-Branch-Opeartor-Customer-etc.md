# Cantaloupe Core Business Entities: A Comprehensive Guide

This document provides a detailed, research-based overview of the core hierarchical entities within the Cantaloupe system. It explains the relationships between `Operator`, `Branch`, `Customer`, `Location`, and various asset types like `Machine`, `Delivery Point`, and `Micromarket`.

## Table of Contents
1.  [**Entity Hierarchy Overview**](#1-entity-hierarchy-overview)
    -   [Visualizing the Relationship](#visualizing-the-relationship)
2.  [**Detailed Entity Definitions**](#2-detailed-entity-definitions)
    -   [Operator](#operator)
    -   [Branch](#branch)
    -   [Customer](#customer)
    -   [Location](#location)
3.  [**Assets: The Physical Equipment**](#3-assets-the-physical-equipment)
    -   [The `Machine` Entity: A Universal Asset](#the-machine-entity-a-universal-asset)
    -   [Machine ID vs. Asset ID: A Critical Distinction](#machine-id-vs-asset-id-a-critical-distinction)
    -   [Asset Types: What a "Machine" Can Be](#asset-types-what-a-machine-can-be)
        -   [Vending Machine](#vending-machine)
        -   [Delivery Point](#delivery-point)
        -   [Micromarket](#micromarket)
4.  [**Code-Level Relationships (Evidence from Source)**](#4-code-level-relationships-evidence-from-source)
    -   [Customer -> Branch](#customer---branch)
    -   [Location -> Customer](#location---customer)
    -   [Machine -> Location](#machine---location)
    -   [Delivery Point as a Machine Type](#delivery-point-as-a-machine-type)
5.  [**Practical Summary & Checklist**](#5-practical-summary--checklist)

---

## 1. Entity Hierarchy Overview

The Cantaloupe platform organizes business data in a clear, multi-tenant hierarchy. This structure ensures that data is logically segmented and reflects real-world business operations. The primary hierarchy flows from the highest organizational level (`Operator`) down to the specific physical assets (`Machine`).

### Visualizing the Relationship

You can visualize the structure as a tree, where each level is a parent to the next:

```mermaid
graph TD
    A[Operator] --> B(Branch);
    B --> C(Customer);
    C --> D(Location);
    D --> E(Machine / Asset);
    E --> F{Types: Vending, Delivery Point, Micromarket};
```

-   An **Operator** owns one or more **Branches**.
-   A **Branch** serves one or more **Customers**.
-   A **Customer** has one or more **Locations**.
-   A **Location** contains one or more **Machines** (Assets).

---

## 2. Detailed Entity Definitions

### Operator
-   **Description**: The highest-level entity. This represents the company or enterprise that is a client of Cantaloupe. All other data in the system is scoped under a specific Operator.
-   **Key Attributes**: `OperatorId`, `Name`, `Address`.
-   **Relationship**: One-to-Many with `Branch`.

### Branch
-   **Description**: A subdivision of an Operator, often representing a geographic region, a specific line of business, or an operational warehouse.
-   **Key Attributes**: `BranchId`, `OperatorId`, `Name`, `TimeZoneId`.
-   **Relationship**: Belongs to one `Operator`. Has a one-to-many relationship with `Customer`.
-   **Code Evidence**: The `Branch.cs` entity contains an `OperatorId` property, linking it directly to an `Operator`.

### Customer
-   **Description**: Represents a client of the Operator. This is the entity that is being serviced. For example, "XYZ Corporation" would be a customer who has vending services at their offices.
-   **Key Attributes**: `CustomerId`, `BranchId`, `Name`, `Code`.
-   **Relationship**: Belongs to one `Branch`. Has a one-to-many relationship with `Location`.
-   **Code Evidence**: The `Customer.cs` entity contains a `BranchId`, linking it to a `Branch`.

### Location
-   **Description**: A specific physical address or site belonging to a `Customer` where assets are installed. For example, the "1st Floor Breakroom" at "XYZ Corporation's Main Office".
-   **Key Attributes**: `LocationId`, `CustomerId`, `Name`, `Address`.
-   **Relationship**: Belongs to one `Customer`. Has a one-to-many relationship with `Machine`.
-   **Code Evidence**: The `Location.cs` entity contains a `CustomerId`, linking it to a `Customer`.

---

## 3. Assets: The Physical Equipment

### The `Machine` Entity: A Universal Asset
The `Machine` entity is the cornerstone for tracking all physical assets in the Cantaloupe system. It is a generic concept that can represent anything from a standard vending machine to a coffee delivery station.

-   **Key Attributes**: `MachineId`, `LocationId`, `AssetId`, `AssetType`, `SerialNumber`.
-   **Relationship**: Belongs to one `Location`.

### Machine ID vs. Asset ID: A Critical Distinction

This is a frequent point of confusion. The codebase makes a clear distinction:

-   ✅ **`MachineId`**: This is the **internal primary key** in the database for the `Machine` table. It is a unique integer (`int`) automatically assigned by the system. It is used internally in code for joins and lookups.
-   ✅ **`AssetId`**: This is the **external, user-facing identifier**. It is often an alphanumeric string (`varchar` or `string`) that the Operator uses to label and identify the physical machine. This is the ID you would find on a sticker on the machine itself. It must be unique within an Operator's scope.

### Asset Types: What a "Machine" Can Be
The `AssetType.cs` entity (which is an enum) defines the different kinds of equipment a `Machine` record can represent. This allows the system to handle different business logic for different types of assets.

#### Vending Machine
-   **Description**: The most common asset type. A traditional machine that dispenses snacks, drinks, etc.
-   **System Logic**: It has specific logic related to inventory, cash collection (DEX), and planograms.

#### Delivery Point
-   **Description**: This is not a separate database entity but a **type of Machine**. It represents a location where products are delivered, common in Office Coffee Service (OCS) or pantry services. It's a destination for a `DeliveryOrder`.
-   **System Logic**: A `Machine` with `AssetType == "DeliveryPoint"` is treated as a delivery destination. It is primarily associated with delivery schedules, invoicing, and order fulfillment rather than real-time dispensing.
-   **Code Evidence**: Queries throughout the codebase, especially in `DeliveryFeatures`, filter for machines of this type. For example: `dataAccess.MachineTable.Query.Where(arg => arg.AssetType == "DeliveryPoint")`.

#### Micromarket
-   **Description**: A self-service retail space, like a small, unmanned convenience store within a `Location`.
-   **System Logic**: Like a Delivery Point, a Micromarket is often represented by a `Machine` record, possibly as a specific `AssetType` or linked via the `MicromarketId` field on the `Machine` entity. It groups multiple payment points and coolers under a single conceptual umbrella at a `Location`.
-   **Code Evidence**: The `LocationListFeature` contains logic to count the number of micromarkets at a location, indicating it's a key concept tied to `Location`.

---

## 4. Code-Level Relationships (Evidence from Source)

The hierarchical relationships are enforced by foreign key properties in the C# entity classes.

### Customer -> Branch
-   **File**: `Versioned/main/Src/Libraries/Business/Data/Data.OperatorSchema/Entities/Customer.cs`
-   **Property**: `public int BranchId { get; set; }`
-   **Explanation**: Every `Customer` entity instance has a `BranchId`, creating a direct link to its parent `Branch`.

### Location -> Customer
-   **File**: `Versioned/main/Src/Libraries/Business/Data/Data.OperatorSchema/Entities/Location.cs`
-   **Property**: `public int CustomerId { get; set; }`
-   **Explanation**: Every `Location` entity instance has a `CustomerId`, linking it to its parent `Customer`.

### Machine -> Location
-   **File**: `Versioned/main/Src/Libraries/Business/Data/Data.OperatorSchema/Entities/Machine.cs`
-   **Property**: `public int? LocationId { get; set; }`
-   **Explanation**: Every `Machine` is linked to a `Location` via `LocationId`. The property is nullable, suggesting a machine can exist in the system before being assigned to a physical location (e.g., while in a warehouse).

### Delivery Point as a Machine Type
-   **File**: `Versioned/main/Src/Aeon/Seed.Aeon.Website/SetupFeatures/Common/Repository.cs`
-   **Snippet**:
    ```csharp
    var deliveryPointQuery = dataAccess.MachineTable.Query.Where(arg => arg.AssetType == deliveryPointAssetTypeText);
    ```
-   **Explanation**: This LINQ query clearly shows that "Delivery Points" are found by filtering the `Machine` table for a specific `AssetType` text, proving they are not a distinct entity but a classification of `Machine`.

---

## 5. Practical Summary & Checklist

When working with these entities, remember the following rules:

-   **Top-Down Creation**: You must create entities from the top of the hierarchy down. You cannot create a `Customer` without first having a `Branch` to assign it to.
    1.  Create `Operator`
    2.  Create `Branch` (and assign to Operator)
    3.  Create `Customer` (and assign to Branch)
    4.  Create `Location` (and assign to Customer)
    5.  Create `Machine` (and assign to Location)
-   **Identify Assets Correctly**:
    -   Use `MachineId` for internal database operations.
    -   Use `AssetId` for user-facing displays, searches, and reports.
-   **Check the `AssetType`**: Before applying business logic to a `Machine`, always check its `AssetType` to know if you're dealing with a vending machine, delivery point, or another type of asset.
-   **Data is Segregated**: All data is ultimately tied to an `Operator`. Queries must be scoped to the current operator's context to ensure data security and tenancy.
