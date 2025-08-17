# Delivery System Overview

## Context
Comprehensive management of product deliveries to customer locations, handling the complete lifecycle from order creation through payment reconciliation for Office Coffee Service (OCS), pantry services, and similar delivery operations.

## Flow
```mermaid
graph TD
    A[Create Order] --> B{Order Source}
    B -->|Manual| C[Direct Order]
    B -->|Web Ordering| D[Customer Submission]
    B -->|Recurring| E[Auto-Generated]
    
    C --> F[Schedule Order]
    D --> G{Approval?}
    G -->|Required| H[Awaiting Approval] 
    G -->|Auto| F
    H -->|Approved| F
    E --> F
    
    F --> I[Delivery Execution]
    I --> J[Mark Delivered]
    J --> K{Invoice Type?}
    K -->|Standalone| L[Individual Invoice]
    K -->|Master| M[Group in Master Invoice]
    
    L --> N[Payment Processing]
    M --> O[Consolidated Payment]
    N --> P[Reconciliation]
    O --> P
```

## Data & Entities

### Core Delivery Entities
| Entity | Purpose | Key Fields | Storage Location |
|--------|---------|------------|------------------|
| `DeliveryOrder` | Core delivery record (order→invoice) | `DeliveredUtcDateTime`, `TotalInCents` | OperatorSchema |
| `DeliveryMasterInvoice` | Groups multiple orders for billing | `StartDate`, `EndDate`, `StatusType` | OperatorSchema |
| `DeliveryPoint` | Delivery location (Machine with AssetType) | `AssetType=DeliveryPoint` | OperatorSchema |
| `DeliveryPayment` | Payment records for invoices | `AmountInCents`, `PaymentMethod` | OperatorSchema |
| `DeliveryPricingPlan` | Pricing rules engine | Hierarchical rules, pack-specific pricing | OperatorSchema |

### Invoice Types Comparison
| Aspect | Standalone Invoice | Master Invoice |
|--------|-------------------|----------------|
| **Purpose** | Individual delivery billing | Consolidated periodic billing |
| **Creation** | Single delivery order | Multiple delivery orders grouped |
| **Payment** | Direct payment to one invoice | Single payment covers multiple orders |
| **Use Case** | Simple delivery scenarios | Multi-location, periodic billing |
| **States** | Direct: Unpaid → Paid | Open → ReadyToReview → Closed |

## Business Rules / Edge Cases

### Order → Invoice Transition
- **Trigger**: Setting `DeliveredUtcDateTime` field (non-null)
- **Who**: Users with `DeliveryOrderMarkAsDelivered` permission
- **Effect**: Order becomes payable, enters invoice workflow
- **Reversal**: `DeliveryInvoiceMarkAsUndelivered` permission can revert

### Master Invoice Creation Rules
- **Customer Level**: All deliveries for customer in period
- **Location Level**: All deliveries for specific location in period  
- **Delivery Point Level**: All deliveries for specific point in period
- **Configuration**: Based on `DeliveryMasterInvoiceConfiguration` per delivery point
- **Default Behavior**: If no master invoice config, remains standalone

### Payment Allocation Logic
- **Automatic**: System distributes payment across unpaid invoices
- **Manual**: User specifies exact amounts per invoice
- **Overpayment**: Creates credit balance for future use
- **Underpayment**: Invoices remain partially paid
- **Payment Methods**: Cash, Check, Credit Card, Electronic, Invoice Credit

### Pricing Plan Hierarchy
1. **Pack Rules**: Specific prices for item-pack combinations (highest priority)
2. **Category Rules**: Default pricing for item categories
3. **Cost Plus Pricing**: Markup percentage over item cost (lowest priority)
4. **Filter Types**: Include/Exclude rules for items or packs

## Files to Check

### Controllers & APIs
- `Versioned/main/Src/Aeon/Seed.Aeon.Website/DeliveryFeatures/DeliveryOrderEditFeature/DeliveryOrderEditController.cs`
- `Versioned/main/Src/Aeon/Seed.Aeon.Website/DeliveryFeatures/DeliveryMasterInvoiceEditFeature/DeliveryMasterInvoiceEditController.cs`
- `Versioned/main/Src/Aeon/Seed.Aeon.Website/DeliveryFeatures/DeliveryPaymentEditFeature/DeliveryPaymentEditController.cs`

### Entity Definitions
- `Versioned/main/Src/Libraries/Business/Data/Data.OperatorSchema/Entities/DeliveryOrder*.cs`
- `Versioned/main/Src/Libraries/Business/Data/Data.OperatorSchema/Entities/DeliveryMasterInvoice*.cs`
- `Versioned/main/Src/Libraries/Business/Data/Data.OperatorSchema/Entities/DeliveryPayment*.cs`

### Repository & Business Logic
- Repository files in each DeliveryFeature folder
- `Versioned/main/Src/Libraries/Business/Delivery/` for shared business logic

### Frontend Integration
- `Versioned/main/Src/Aeon/Seed.Aeon.Website/Scripts/Cantaloupe.Seed.Aeon/DeliveryFeatures/`
- Vue.js components for order management and invoicing

## Open Questions / TODO

- [ ] Document the automated recurring order generation logic and configuration
- [ ] Clarify relationship between delivery points and traditional machine locations
- [ ] Document the web ordering approval workflow and email notifications
- [ ] Detail the statement generation process and customer communication
- [ ] Specify tax calculation rules and location-based tax handling
- [ ] Document the warehouse sync integration and inventory management
- [ ] Clarify deposit handling for containers and returnable items

---

## Key Permission Matrix

### Order Management
- `AeonDeliveryOrderEditPage` - Create/edit orders
- `DeliveryOrderMarkAsDelivered` - Convert order to invoice
- `DeliveryOrderPackPriceEdit` - Modify individual item prices
- `DeliveryDeleteOrder` - Delete orders (pre-delivery)

### Invoice & Master Invoice Management  
- `AeonDeliveryInvoiceEditPage` - Edit invoices
- `AeonDeliveryMasterInvoiceEditPage` - Create/edit master invoices
- `DeliveryInvoiceMarkAsUndelivered` - Revert invoice to order
- `DeliveryDeleteInvoice` - Delete invoices

### Payment & Financial
- `DeliveryPaymentEdit` - Create/edit payments
- `AeonDeliveryCheckoutPaymentsEdit` - Online payment processing
- `AeonDeliveryStatementListPage` - Financial statements access

### Web Ordering & Customer Features
- `DeliveryWebOrdering` - Customer web ordering interface
- `AeonDeliveryWebOrderingApproval` - Approve/reject customer orders

### Pricing & Configuration
- `AeonDeliveryPricingPlanEditPage` - Edit pricing plans and rules
- `AeonDeliverySurcharge` - Manage delivery surcharges and fees
