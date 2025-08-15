# SeedMasterSchema Entity Visual Diagram

Below is a visual diagram (in markdown format) showing the main entities and their relationships in the SeedMasterSchema. This is designed to help new developers quickly grasp the business domain and how the core tables are connected.

---

```mermaid
graph TD
  Operator[Operator]
  Customer[Customer]
  Branch[Branch/Location]
  Machine[Machine]
  Device[Device]
  Route[Route]
  User[User]
  Role[Role]
  Permission[Permission]
  BillingPlan[BillingPlan]
  BillingPeriod[BillingPeriod]
  BillingItem[BillingItem]
  Catalog[Catalog]
  Product[Product1]
  Inventory[Inventory]
  ServiceTicket[ServiceTicket]
  ApplicationEvent[ApplicationEvent]
  Alert[Alert]

  Customer --|owns| Branch
  Branch --|has| Machine
  Machine --|contains| Device
  Branch --|serviced by| Route
  Operator --|manages| Branch
  Operator --|manages| Machine
  Operator --|manages| User
  Operator --|has| BillingPlan
  BillingPlan --|includes| BillingPeriod
  BillingPeriod --|includes| BillingItem
  Catalog --|contains| Product
  Product --|tracked in| Inventory
  Machine --|has| Inventory
  Machine --|generates| ServiceTicket
  Machine --|generates| ApplicationEvent
  Device --|generates| Alert
  User --|assigned| Role
  Role --|grants| Permission
```

---

**Legend:**
- Arrows indicate the direction of the relationship (e.g., "Customer owns Branch").
- Entities in brackets are tables/classes in the SeedMasterSchema.

*For more details, see the full entity overviews in `Entity-Overview1.md` and `Entity-Overview2.md`.*
