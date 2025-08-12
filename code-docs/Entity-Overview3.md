# Entity Relationship and Business Overview

This document provides a user-friendly summary of the main entities and their relationships in the SeedMasterSchema. It is designed to help new team members quickly understand the business domain and how the core tables are connected.

---

## Key Entities and Their Relationships

### 1. **Operator**
- **Table:** `Operator`
- **Description:** Represents a business operator (company or franchisee) in the system. Operators are central to most business processes.
- **Key Fields:** `Id`, `Name`, `Code`, `ContactName`, `Address`, `CountryId`, `Email`, `Active`, etc.
- **Relationships:**
  - Operators can own multiple machines, devices, and locations.
  - Operators are referenced by many other entities (e.g., `Device`, `CentralMachine`, `CanteenOperator`).

### 2. **CanteenOperator**
- **Table:** `CanteenCustomer`
- **Description:** Represents a canteen customer, mapped to an operator.
- **Key Fields:** `Id`, `OperatorId`, `CostCenterNumber`
- **Relationships:**
  - Each canteen customer is linked to one operator.

### 3. **CentralMachine**
- **Table:** `CentralMachine`
- **Description:** Represents a vending machine or similar asset.
- **Key Fields:** `Id`, `OperatorId`, `MachineId`, `CatalogId`, `Active`, etc.
- **Relationships:**
  - Each machine is owned by an operator (`OperatorId`).
  - Machines can be linked to configurations, micromarkets, and more.

### 4. **Device**
- **Table:** `Devices`
- **Description:** Represents a physical device (e.g., telemetry unit) installed in a machine.
- **Key Fields:** `SerialNumber`, `OperatorId`, `MachineId`, `ModelNumber`, etc.
- **Relationships:**
  - Devices are assigned to operators and machines.
  - Devices can be billed to different operators (hardware/service).

### 5. **BillingOperatorTree**
- **Table:** `BillingOperatorTree`
- **Description:** Represents billing relationships between operators.
- **Key Fields:** `Id`, `PayerOperatorId`, `ReceiverOperatorId`
- **Relationships:**
  - Defines which operator pays or receives billing for services/devices.

### 6. **CashlessCustomerCardBlockingRule**
- **Table:** `CashlessCustomerCardBlockingRule`
- **Description:** Links customers to card blocking rules for cashless transactions.
- **Key Fields:** `Id`, `CustomerId`, `CashlessCardBlockingRuleId`

### 7. **CashlessSale**
- **Table:** `CashlessSale`
- **Description:** Represents a cashless transaction.
- **Key Fields:** `Id`, `OperatorId`, `MachineId`, `CreatedUtcDateTime`
- **Relationships:**
  - Each sale is linked to an operator and a machine.

### 8. **CentralCompany**
- **Table:** `CentralCompany`
- **Description:** Represents a company entity (e.g., manufacturer, owner).
- **Key Fields:** `Id`, `Name`, `SupportEmail`

### 9. **CanteenOneOperator**
- **Table:** `CanteenOneOperator`
- **Description:** Represents a special type of operator with franchise and parent relationships.
- **Key Fields:** `OperatorId`, `SupplierParentId`, `FranchiseName`

### 10. **BannerOperator / BannerUser**
- **Tables:** `BannerOperator`, `BannerUser`
- **Description:** Link banners (e.g., marketing messages) to operators and users.
- **Key Fields:** `BannerId`, `OperatorId` / `UserId`

### 11. **BillingItem / BillingItemHistory / BillingTrail**
- **Tables:** `BillingItem`, `BillingItemHistory`, `BillingTrail`
- **Description:** Track billing items, their history, and billing trails (invoices, hardware billing).
- **Key Fields:** `Id`, `DeviceSerialNumber`, `CentralMachineId`, `UserId`, etc.
- **Relationships:**
  - Billing items are linked to devices, machines, and users.
  - Billing trails track which operator is billed for hardware/services.

### 12. **CashlessDeviceStats**
- **Table:** `CashlessDeviceStats`
- **Description:** Tracks statistics for cashless devices, including errors and usage.
- **Key Fields:** `Id`, `DeviceSerialNumber`, `CustomerId`, `MachineId`

### 13. **CanteenMachineModel / Manufacturer**
- **Tables:** `CanteenMachineModel`, `CanteenMachineManufacturer`
- **Description:** Define machine models and their manufacturers.
- **Key Fields:** `Id`, `Name`, `CanteenMachineManufacturerId`

### 14. **CantaloupeProduct**
- **Table:** `CantaloupeProduct`
- **Description:** Represents products sold or managed in the system.
- **Key Fields:** `Id`, `Name`

---

## Example Business Relationships

- **One Operator can have multiple Machines and Devices.**
- **One Device is installed in one Machine, but can be billed to different Operators (hardware/service).**
- **One Operator can be a parent or child in billing relationships (BillingOperatorTree).**
- **One Customer (Operator) can have multiple Card Blocking Rules.**
- **One Machine Model is made by one Manufacturer, but a Manufacturer can have many Models.**
- **One Banner can be shown to multiple Operators and Users.**
- **One Billing Trail can be linked to multiple Billing Items.**

---

## Summary for Newcomers

- **Operators** are the backbone of the business, representing companies or franchisees who own and manage machines, devices, and locations.
- **Machines** and **Devices** are the physical assets, always linked to an operator.
- **Billing** is flexible: operators can pay for their own or others' devices/services, and billing history is tracked in detail.
- **Cashless transactions** and **device stats** are tracked per operator and machine, supporting modern vending and telemetry.
- **Products, models, and manufacturers** are all linked, supporting inventory and asset management.
- **Banners and users** allow for targeted marketing and communication.

This overview should help you quickly understand how the main business entities are structured and related in the SeedMasterSchema.
