# Common Questions FAQ

## Invoice & Billing Questions

**Q: What's the difference between master invoice and standalone invoice?**
A: Master invoices consolidate multiple deliveries for periodic billing (weekly/monthly), while standalone invoices bill individual delivery orders immediately. Master invoices are used for customers with multiple locations or high delivery volume. [Full details](../Business-Domains/delivery-system-overview.md#invoice-types-comparison)

**Q: How do I convert a delivery order to an invoice?**
A: Set the `DeliveredUtcDateTime` field to mark the order as delivered. This requires `DeliveryOrderMarkAsDelivered` permission and automatically transitions the order to invoice status. [Process details](../Business-Domains/delivery-system-overview.md#order--invoice-transition)

**Q: Can I revert an invoice back to an order?**
A: Yes, users with `DeliveryInvoiceMarkAsUndelivered` permission can revert unpaid invoices back to order status by clearing the `DeliveredUtcDateTime` field.

**Q: How are payments allocated across multiple invoices?**
A: Payments can be automatically distributed by the system across unpaid invoices, or manually allocated by specifying exact amounts per invoice. Overpayments create credit balances. [Payment rules](../Business-Domains/delivery-system-overview.md#payment-allocation-logic)

## Money & Pricing Questions

**Q: How should I handle money values in code?**
A: Always store money as integers with `*InCents` suffix (e.g., `PriceInCents`). Use `ConvertUtilities.DollarsToCents()` and `ConvertUtilities.CentsToDollars()` for conversions. Never store decimal currency directly in database. [Technical details](../Technical-Patterns/code-usage-patterns.md#money-conventions)

**Q: How does the pricing plan system work?**
A: Pricing follows hierarchy: Pack Rules (specific item-pack combos) → Category Rules → Cost Plus Pricing. Plans can be inherited through parent-child relationships and filtered by include/exclude rules. [Pricing details](../Business-Domains/delivery-system-overview.md#pricing-plan-hierarchy)

**Q: What decimal precision should I use for financial fields?**
A: Use `[DecimalPrecision(19,4)]` for money amounts, `[DecimalPrecision(8,5)]` for rates/percentages, and `[DecimalPrecision(18,6)]` for quantities. [Precision patterns](../Technical-Patterns/code-usage-patterns.md#decimal-precision)

## Database & Entity Questions

**Q: How are enums stored in the database?**
A: Enums are stored as strings using `.MapToString()` for saving and `.MapTo<T>()` or `.MapToNullable<T>()` for loading. Never use EF Core enum converters. [Enum patterns](../Technical-Patterns/code-usage-patterns.md#enum-end-to-end-implementation)

**Q: What's the relationship between Branch, Machine, and DeliveryPoint?**
A: Branch contains multiple Machines. DeliveryPoints are Machines with `AssetType = 'DeliveryPoint'` instead of traditional vending machines. Each Machine can have multiple Coils for inventory. [Entity relationships](../DB-Entities/operator-schema-entities.md)

**Q: How do I write a new database script?**
A: Follow strict naming conventions: `YYYY.MM.DD.HH.MM.SS-{Description}-{InitialsDev}.sql`. Include transaction management, backup requirements, and proper PascalCase naming. Scripts are validated automatically. [Script guide](../Technical-Patterns/database-script-patterns.md)

## Permission & Security Questions

**Q: How does the AEON permission system work?**
A: RBAC system with Permissions → Permission Bundles → Groups → Users hierarchy. Use specific permissions like `AeonDeliveryOrderEditPage` for features. [Permission system](../Feature-Deep-Dives/aeon-permissions-system.md)

**Q: What permissions do I need for delivery features?**
A: Key permissions include `AeonDeliveryOrderEditPage` (create orders), `DeliveryOrderMarkAsDelivered` (convert to invoice), `DeliveryPaymentEdit` (payments), `AeonDeliveryMasterInvoiceEditPage` (master invoices). [Full permission matrix](../Business-Domains/delivery-system-overview.md#key-permission-matrix)

## Code Pattern Questions

**Q: Should I use static or instance repositories?**
A: Prefer instance repositories with primary constructor dependency injection (modern pattern). Static repositories are legacy pattern still used in some areas. [Repository patterns](../Technical-Patterns/code-usage-patterns.md#repository-architecture-patterns)

**Q: How should I handle errors in the codebase?**
A: Use exception-based error handling with standard patterns: `ArgumentNullException` for null parameters, `ArgumentException` for invalid values, `InvalidOperationException` for business rule violations. No Result<T> pattern used. [Error patterns](../Technical-Patterns/code-usage-patterns.md#error-handling--validation)

**Q: What's the standard format for API controllers?**
A: Controllers follow feature-based organization with clear REST endpoints. Use primary constructor injection, proper authorization attributes, and consistent request/response patterns. [API patterns](../Technical-Patterns/api-controller-patterns.md)

## Frontend Integration Questions

**Q: How does the Vue.js frontend integrate with .NET APIs?**
A: Vue.js components make HTTP calls to ASP.NET Core controllers. TypeScript provides type safety. Components are organized by feature matching backend structure. [Frontend patterns](../Technical-Patterns/frontend-integration-patterns.md)

**Q: How are user workflows handled in the delivery system?**
A: Complex workflows like order approval, master invoice creation, and payment processing are managed through state transitions with proper permission checks at each step. [User workflows](../Quick-Reference/delivery-user-workflows.md)

## Search & Navigation Questions

**Q: How do I find information about a specific feature?**
A: Start with [0-SEARCH-INDEX.md](../0-SEARCH-INDEX.md), then check Feature-Deep-Dives for implementation details, Business-Domains for user workflows, and DB-Entities for data structure.

**Q: Where can I find code examples for common patterns?**
A: Check [code-snippets-recipes.md](code-snippets-recipes.md) for copy-paste examples, or [code-usage-patterns.md](../Technical-Patterns/code-usage-patterns.md) for detailed implementation patterns with real codebase examples.

**Q: How do I troubleshoot common issues?**
A: See [troubleshooting-guide.md](troubleshooting-guide.md) for solutions to frequent problems with database scripts, API integration, permission issues, and deployment problems.

---

## Quick Links by Category

### 🏢 Business Understanding
- [Delivery System Overview](../Business-Domains/delivery-system-overview.md)
- [Core Business Relationships](../Business-Domains/core-business-relationships.md)
- [User Workflows](delivery-user-workflows.md)

### ⚙️ Technical Implementation  
- [Code Usage Patterns](../Technical-Patterns/code-usage-patterns.md)
- [Database Script Patterns](../Technical-Patterns/database-script-patterns.md)
- [API Controller Patterns](../Technical-Patterns/api-controller-patterns.md)

### 🗄️ Database & Entities
- [Operator Schema Entities](../DB-Entities/operator-schema-entities.md)
- [SeedMaster Entities](../DB-Entities/seedmaster-core-entities.md)
- [Entity Relationships](../DB-Entities/entity-relationship-overview.md)

### 🔍 Feature Deep Dives
- [AEON Permissions](../Feature-Deep-Dives/aeon-permissions-system.md)
- [Delivery Pricing Plans](../Feature-Deep-Dives/delivery-pricing-plan-editing.md)
- [Warehouse Sync](../Feature-Deep-Dives/delivery-warehouse-sync.md)
