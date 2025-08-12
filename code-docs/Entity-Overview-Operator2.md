# OperatorSchema Entity Relationship Overview

This document provides a user-friendly, business-focused summary of all major entities in the `OperatorSchema`, their table mappings, relationships, and real-world examples. It is designed to help new developers and analysts quickly understand the business domain and data model.

---

## 1. Entity Names and Table Mappings

Below are some of the most important entities and their corresponding database tables:

- **Branch** (`Branch`): Represents a physical location or site managed by an operator.
- **Machine** (`Machine`): Represents a vending machine or similar asset at a branch.
- **Coil** (`Coil`): Represents a product slot within a machine.
- **Item** (`Item`): Represents a product that can be sold or tracked in inventory.
- **CashlessSale** (`CashlessSale`): Represents a cashless transaction at a machine.
- **CanteenLocation** (`CanteenLocation`): Represents a special type of location for canteen operations.
- **CanteenMachine** (`CanteenMachine`): Represents a machine in a canteen location.
- **User** (`User`): Represents a system user (operator, technician, etc.).
- **ServiceTicket** (`ServiceTicket`): Represents a support or maintenance request for a machine.
- **CommissionPlan** (`CommissionPlan`): Represents a commission structure for sales.

---

## 2. Relationships (with Business Examples)

- **One Branch → Many Machines**
  - Each branch can have multiple machines installed.
  - *Example: A hospital branch may have 10 vending machines in different departments.*

- **One Machine → Many Coils**
  - Each machine contains multiple coils (product slots).
  - *Example: A snack machine has 40 coils, each holding a different snack.*

- **One Coil → One Item**
  - Each coil is assigned to a specific item/product.
  - *Example: Coil 1 contains bottled water, Coil 2 contains chips.*

- **One Machine → Many CashlessSales**
  - Each machine records many cashless sales transactions.
  - *Example: Every time a customer pays with a card, a CashlessSale is recorded for that machine.*

- **One CanteenLocation → Many CanteenMachines**
  - Each canteen location can have multiple machines.
  - *Example: A corporate cafeteria has 3 coffee machines and 2 snack machines.*

- **One User → Many ServiceTickets**
  - Each user (technician) may be assigned to multiple service tickets.
  - *Example: A technician resolves 5 service tickets in a day.*

- **One CommissionPlan → Many Branches/Machines**
  - A commission plan can apply to multiple branches or machines.
  - *Example: A summer promotion plan applies to all machines in a city.*

---

## 3. User-Friendly Summary

- **Branch**: The core business unit, representing a physical site. Branches are where machines are installed and sales occur.
- **Machine**: The asset generating revenue. Machines are linked to branches and contain coils for products.
- **Coil**: The product slot in a machine. Each coil is mapped to a specific item.
- **Item**: The product being sold. Items are tracked for inventory and sales.
- **CashlessSale**: Every card or mobile payment at a machine is a CashlessSale. These are linked to machines and items.
- **CanteenLocation/CanteenMachine**: Specialized entities for canteen operations, supporting multiple machines per location.
- **User**: Anyone who interacts with the system—operators, technicians, managers. Users are linked to service tickets and other activities.
- **ServiceTicket**: Tracks maintenance and support. Linked to machines and users.
- **CommissionPlan**: Defines how sales commissions are calculated. Can be linked to branches, machines, or users.

### Why These Relationships Exist
- To model real-world business operations: locations, assets, products, sales, and support.
- To enable reporting, inventory management, and financial tracking.
- To support business growth by allowing flexible assignment of products, machines, and people.

---

*This document is auto-generated for onboarding and business analysis. Update as the schema evolves.*
