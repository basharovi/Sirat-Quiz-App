# Delivery Feature: Complete Technical Implementation Guide

This document provides the absolute maximum level of detail for every aspect of the Cantaloupe Delivery Feature. Every code snippet, API endpoint, validation rule, permission check, database operation, and user interaction is documented with complete technical implementation details.

## Table of Contents
1. [**Complete Order Creation Workflows**](#1-complete-order-creation-workflows)
2. [**Complete Order Management & Status Transitions**](#2-complete-order-management--status-transitions)  
3. [**Complete Invoice Generation & Management**](#3-complete-invoice-generation--management)
4. [**Complete Master Invoice Processing**](#4-complete-master-invoice-processing)
5. [**Complete Payment Processing System**](#5-complete-payment-processing-system)
6. [**Complete Pricing Plan Implementation**](#6-complete-pricing-plan-implementation)
7. [**Complete Statement Generation System**](#7-complete-statement-generation-system)
8. [**Complete Web Ordering Workflow**](#8-complete-web-ordering-workflow)
9. [**Complete Import/Export Operations**](#9-complete-importexport-operations)
10. [**Complete Validation & Error Handling**](#10-complete-validation--error-handling)
11. [**Complete Permission & Security System**](#11-complete-permission--security-system)
12. [**Complete Database Operations & Transactions**](#12-complete-database-operations--transactions)

---

## 1. Order Creation Workflows

### 1.1 Manual Order Creation

#### User Journey
1. **Access Control Check**
   - **Permission Required**: `AeonDeliveryOrderEditPage`
   - **Navigation**: From Delivery Points list → "Create Order" button
   - **URL**: `/DeliveryOrder/Create?MachineId={deliveryPointId}`

2. **Initial Data Loading**
   - **Controller**: `DeliveryOrderEditController.OrderInitialData()`
   - **Validation**: 
     - Delivery point must exist
     - User must have access to the delivery point's branch
     - Pricing plan must be configured for the delivery point

3. **Order Form Initialization**
   ```csharp
   // Key validation in DeliveryOrderEditController.cs
   if (!Repository.DeliveryPointExists(requestModel.MachineId))
       return JsonEmptyResult();
   
   var pricingPlanId = Repository.LoadPricingPlanId(requestModel.MachineId);
   if (!pricingPlanId.HasValue)
       return JsonEmptyResult();
   ```

4. **Item Search & Selection**
   - **API**: `POST /DeliveryOrderEdit/SearchItems`
   - **Permission Check**: `CanOrderInvoiceOnlyItem()` determines if user can order invoice-only items
   - **Pricing Application**: Real-time price calculation using `PricingPlan.Load()`
   - **Pack Validation**: Only enabled packs that match pricing rules are selectable

5. **Order Saving Process**
   - **API**: `POST /DeliveryOrderEdit/SaveOrder`
   - **Validation Chain**:
     - Pack quantities must be positive
     - Total amount calculations verified
     - Surcharge calculations validated
     - Tax calculations performed if required
   - **Database Transaction**: 
     ```csharp
     // DeliveryOrderSaveManager.SaveDeliveryOrder()
     using var dataAccess = dataAccessCreator.CreateOperatorEntityDataAccess(connectionInfo);
     using var transaction = dataAccess.BeginRepeatableReadTransaction();
     ```

#### Key Technical Points
- **Concurrent User Handling**: Repeatable read transactions prevent data inconsistency
- **Price Refresh**: Prices are recalculated on every save to ensure accuracy
- **Audit Trail**: All order creation events are logged with user ID and timestamp

### 1.2 Template-Based Order Creation

#### User Journey
1. **Template Selection**
   - **Permission Required**: `AeonDeliveryOrderEditPage`
   - **Navigation**: Delivery Point Details → "Order Templates" → Select template
   - **Load Template Data**: Pre-populated items and quantities from `DeliveryOrderTemplate`

2. **Template Application**
   - **Price Refresh**: Template prices are recalculated at current rates
   - **Availability Check**: Items/packs verified as still available
   - **User Modifications**: User can modify quantities and add/remove items

3. **Save as Order**
   - **Same validation** as manual order creation
   - **Template Reference**: `DeliveryOrderTemplateId` stored for tracking

### 1.3 Recurring Order Generation

#### Automated Process
1. **Schedule Trigger**
   - **Background Service**: `DeliveryOrderCreationScheduledTask`
   - **Frequency**: Runs every 15 minutes checking for due recurring orders
   - **Selection Criteria**: 
     ```sql
     WHERE NextOrderDate <= @CurrentDate 
     AND Active = 1 
     AND EndDate IS NULL OR EndDate >= @CurrentDate
     ```

2. **Order Generation**
   - **Template Application**: Uses saved `DeliveryRecurringOrder` configuration
   - **Validation**: Same business rules as manual orders
   - **Error Handling**: Failed orders are logged but don't stop the process

3. **Status Updates**
   - **Success**: `NextOrderDate` advanced to next occurrence
   - **Failure**: Error logged, `NextOrderDate` unchanged for retry

---

## 2. Order Management & Status Changes

### 2.1 Web Ordering Approval Workflow

#### Customer Submission (External System)
1. **Order Submission**
   - **Source**: Customer web portal or mobile app
   - **Initial Status**: `WebOrderingStatus = 'U'` (Unapproved)
   - **Creator Type**: `CreatorType = 'WEB'`

2. **Approval Queue**
   - **Permission Required**: `AeonDeliveryWebOrderingApproval`
   - **Filter**: Orders with `WebOrderingStatus = 'U'`
   - **Display**: Special UI showing customer-submitted orders

#### Approval Process
1. **Review Interface**
   - **API**: `GET /DeliveryOrderEdit/OrderDetail/{orderId}`
   - **Display**: Customer-submitted items, quantities, requested delivery date
   - **Validation**: System checks if items are still available at submitted prices

2. **Approval Actions**
   ```csharp
   // Approve Order
   [HttpPost]
   public JsonResult MarkOrderAsApproved(int deliveryOrderId)
   {
       // Permission check
       if (!DeliveryManager.CanMarkOrderAsApproved(webOrderingStatus))
           throw new UnauthorizedAccessException();
       
       // Update status
       Repository.UpdateWebOrderingStatus(deliveryOrderId, 'A', userId);
   }
   ```

3. **Rejection Process**
   ```csharp
   // Reject Order
   [HttpPost] 
   public JsonResult MarkOrderAsUnapproved(int deliveryOrderId)
   {
       // Sets WebOrderingStatus back to 'U'
       // Customer is notified via email
   }
   ```

#### Auto-Approval Feature
- **Configuration**: Per-customer setting `IsAutoApprovalEnabled`
- **Behavior**: New web orders automatically get `WebOrderingStatus = 'A'`
- **Bypass**: Manual approval process is skipped

### 2.2 Order to Invoice Transition

#### Mark as Delivered Process
1. **Permission Check**
   ```csharp
   public static bool CanMarkOrderAsDelivered(bool isInvoice, DeliveryWebOrderingStatus webOrderingStatus)
   {
       return webOrderingStatus != DeliveryWebOrderingStatus.Unapproved && 
              !isInvoice && 
              User.IsInRole(PermissionNames.DeliveryOrderMarkAsDelivered);
   }
   ```

2. **Delivery Marking Interface**
   - **Access Points**: Order list, order detail, scheduling interface
   - **Bulk Operations**: Multiple orders can be marked simultaneously
   - **Validation**: Ensures order is approved and not already delivered

3. **System Changes on Delivery**
   ```csharp
   // DeliveryOrderSaveManager.SaveDeliveryOrder()
   deliveryOrder.DeliveredUtcDateTime = DateTime.UtcNow;
   deliveryOrder.DeliveredByUserId = userId;
   deliveryOrder.InvoiceDate = ResolveInvoiceDate(dataAccess, deliveryOrder, isNewInvoice, isChildInvoice);
   ```

4. **Master Invoice Decision**
   - **Configuration Lookup**: `DeliveryMasterInvoiceConfiguration` for the delivery point
   - **Decision Logic**: 
     ```csharp
     public static bool MasterInvoiceRequired(
         DeliveryMasterInvoiceGroupType groupType, 
         DeliveryMasterInvoicePeriodType periodType)
     {
         return groupType != DeliveryMasterInvoiceGroupType.DeliveryPoint ||
                periodType != DeliveryMasterInvoicePeriodType.DayOfService;
     }
     ```

#### Invoice Data Population
1. **Financial Calculations**
   - **Subtotal**: Sum of all pack prices × quantities
   - **Tax Calculation**: Location-based tax rates applied
   - **Surcharges**: Applied based on delivery point configuration
   - **Deposits**: Container deposits calculated and applied

2. **Document Generation**
   - **Invoice Number**: Auto-generated with operator-specific prefix
   - **PDF Creation**: Immediate invoice PDF generation
   - **Email Preparation**: Invoice ready for email delivery

---

## 3. Invoice Generation & Management

### 3.1 Standalone Invoice Processing

#### Invoice Creation
1. **Immediate Processing**
   - **Trigger**: Order marked as delivered
   - **Status**: Becomes immediately payable
   - **Invoice Date**: Automatically set to delivery date

2. **Invoice Details Population**
   ```csharp
   // Repository pattern for invoice data
   var invoice = new InvoiceModel
   {
       InvoiceId = deliveryOrderId,
       InvoiceDate = deliveryOrder.InvoiceDate,
       TotalAmount = deliveryOrder.TotalAmountInCents,
       PaidAmount = deliveryOrder.PaidAmountInCents,
       InvoiceStatus = CalculateInvoiceStatus(...)
   };
   ```

3. **Payment Availability**
   - **Immediate**: Invoice can receive payments immediately
   - **Payment Methods**: All configured payment methods available
   - **Online Payments**: Checkout URLs generated for customer self-service

#### Invoice Status Calculation
```csharp
// DeliveryCommon.DeliveryManager.CalculateInvoiceStatus()
public static InvoiceStatus CalculateInvoiceStatus(
    DateTime? invoiceDate,
    DateTime todayDate, 
    int totalAmountInCents,
    int paidAmountInCents,
    bool emailSentSuccessfully)
{
    if (!invoiceDate.HasValue) return InvoiceStatus.Draft;
    if (paidAmountInCents >= totalAmountInCents) return InvoiceStatus.Paid;
    if (paidAmountInCents > 0) return InvoiceStatus.PartiallyPaid;
    
    // Payment term calculations for overdue status
    // ...
}
```

### 3.2 Invoice Modification & Reversal

#### Mark as Undelivered
1. **Permission Check**
   ```csharp
   public static bool CanMarkOrderAsUndelivered(bool isInvoice)
   {
       return isInvoice && User.IsInRole(PermissionNames.DeliveryInvoiceMarkAsUndelivered);
   }
   ```

2. **Reversal Process**
   - **Payment Check**: Cannot reverse if payments have been made
   - **Master Invoice Check**: Cannot reverse if part of a closed master invoice
   - **Status Reset**: `DeliveredUtcDateTime` set to NULL
   - **Invoice Date Reset**: `InvoiceDate` set to NULL

3. **Cascade Effects**
   - **Payment Reversal**: Any allocated payments are deallocated
   - **Master Invoice Update**: Removed from master invoice if not yet closed
   - **Email Status Reset**: Email sending status cleared

---

## 4. Master Invoice Processing

### 4.1 Master Invoice Creation Logic

#### Automatic Grouping
1. **Configuration-Based Grouping**
   ```csharp
   // DeliveryMasterInvoiceManager.cs
   var configuration = Repository.LoadDeliveryMasterInvoiceConfiguration(connectionInfo, machineId);
   
   // Grouping criteria determination
   switch (configuration.DeliveryMasterInvoiceGroupType)
   {
       case DeliveryMasterInvoiceGroupType.Customer:
           // Group all delivery points for customer
       case DeliveryMasterInvoiceGroupType.Location:
           // Group all delivery points at location  
       case DeliveryMasterInvoiceGroupType.DeliveryPoint:
           // Individual delivery point grouping
   }
   ```

2. **Period Calculation**
   ```csharp
   // Period boundaries calculated based on schedule date
   var startDate = DeliveryMasterInvoiceManager.CalculateStartDate(periodType, scheduleDate);
   var endDate = DeliveryMasterInvoiceManager.CalculateEndDate(periodType, scheduleDate);
   ```

3. **Automatic Creation Trigger**
   - **First Delivered Order**: Creates master invoice automatically
   - **Subsequent Orders**: Added to existing master invoice for the period
   - **Period Boundaries**: Strict adherence to configured periods

#### Manual Master Invoice Creation
1. **User Interface**
   - **Permission Required**: `AeonDeliveryMasterInvoiceEditPage`
   - **Navigation**: Invoice list → "Create Master Invoice"
   - **Selection Criteria**: Choose customer, location, date range

2. **Order Selection Process**
   ```csharp
   // DeliveryMasterInvoiceEditController.cs
   var eligibleOrders = Repository.LoadEligibleStandaloneInvoices(
       customerId, locationId, machineId, startDate, endDate);
   ```

3. **Validation Rules**
   - **No Existing Master Invoice**: Orders cannot already be part of another master invoice
   - **Same Billing Entity**: All orders must be for the same customer/location
   - **Date Range Compliance**: All orders must fall within the specified period

### 4.2 Master Invoice Management

#### Master Invoice Status Workflow
1. **Draft State**: Master invoice created but not finalized
2. **Open State**: Master invoice with assigned invoice date
3. **Closed State**: Master invoice locked, no further modifications

#### Child Invoice Management
```csharp
// Loading child invoices for master invoice
public Dictionary<DeliveryOrder, ChildInvoiceModel> LoadChildInvoiceByDeliveryOrderMap()
{
    var deliveryOrders = Repository.LoadDeliveryOrders(DeliveryMasterInvoiceId);
    var childInvoices = new Dictionary<DeliveryOrder, ChildInvoiceModel>();
    
    foreach (var deliveryOrder in deliveryOrders)
    {
        var childInvoice = CreateChildInvoiceModel(deliveryOrder);
        childInvoices.Add(deliveryOrder, childInvoice);
    }
    
    return childInvoices;
}
```

#### Invoice Date Assignment
1. **Precalculated Date**: Defaults to end date of the billing period
2. **User Override**: User can manually set invoice date
3. **Validation**: Invoice date cannot be before any child order's schedule date

---

## 5. Payment Processing Workflows

### 5.1 Payment Creation & Allocation

#### Manual Payment Entry
1. **Payment Form Interface**
   - **Permission Required**: `DeliveryPaymentEdit`
   - **Payment Methods**: Cash, Check, Credit Card, Electronic Transfer, Invoice Credit
   - **Amount Validation**: Must be positive, reasonable limits enforced

2. **Automatic Invoice Selection**
   ```csharp
   // Repository.LoadUnpaidStandaloneInvoices()
   var unpaidInvoices = Repository.LoadUnpaidStandaloneInvoices(
       customerId, locationId, machineId, deliveryPaymentIdToIgnore);
   ```

3. **Payment Allocation Logic**
   - **FIFO by Default**: Oldest invoices paid first
   - **Manual Override**: User can specify exact allocation amounts
   - **Overpayment Handling**: Creates credit balance for future use

#### Cantaloupe Checkout Integration
1. **Online Payment Processing**
   - **Permission Check**: `AeonDeliveryCheckoutPaymentsEdit` for modifications
   - **Payment URL Generation**: Secure checkout URLs with QR codes
   - **Webhook Processing**: Automatic payment recording from checkout system

2. **Payment Status Tracking**
   ```csharp
   // CheckoutReferenceManager handles payment status
   public class CheckoutReferenceInfo
   {
       public string CheckoutUrl { get; set; }
       public string QrCodeImageUrl { get; set; }
       public PaymentStatus Status { get; set; }
   }
   ```

### 5.2 Payment Terms & Discounts

#### Early Payment Discounts
1. **Configuration Sources**
   - **Customer Level**: `Customer.DeliveryPaymentDiscountTermInDays`
   - **Location Level**: `Location.DeliveryPaymentDiscountTermInDays` (overrides customer)
   - **Discount Rates**: Percentage discounts for early payment

2. **Discount Calculation**
   ```csharp
   // DeliveryPaymentTermDescriptionBuilder.cs
   public CalculatedDeliveryPaymentTerm Build(DeliveryPaymentTermRow paymentTerm, bool hasDiscountableAmount)
   {
       var discountDate = invoiceDate.AddDays(paymentTerm.DiscountTermInDays);
       var netDate = invoiceDate.AddDays(paymentTerm.NetTermInDays);
       
       if (paymentDate <= discountDate && hasDiscountableAmount)
       {
           var discountAmount = totalAmount * paymentTerm.DiscountRate;
           return new CalculatedDeliveryPaymentTerm { DiscountAmount = discountAmount };
       }
   }
   ```

#### Payment Term Types
- **Net Terms**: Standard payment period (e.g., Net 30)
- **Discount Terms**: Early payment discounts (e.g., 2% 10 Net 30)
- **Due on Receipt**: Payment expected immediately
- **Custom Terms**: Configurable payment schedules

---

## 6. Pricing Plan Application

### 6.1 Hierarchical Pricing System

#### Pricing Plan Structure
```csharp
// PricingPlan.cs - Complex inheritance system
public sealed class PricingPlan : SharedPricingPlans.PricingPlan
{
    public IList<int> HierarchyIds { get; } // Parent → Child chain
    
    // Price resolution order:
    // 1. Pack-specific rules (exact item/pack combination)
    // 2. Item category rules  
    // 3. Parent pricing plan rules
    // 4. Cost-plus calculation
}
```

#### Price Calculation Process
1. **Pack Rule Lookup**
   ```csharp
   // Repository.LoadPackRules() - Most specific pricing
   var packRule = packRulesByPackIdMap[packId];
   if (packRule != null)
       return packRule.GetPrice(quantity);
   ```

2. **Category Rule Fallback**
   ```csharp
   // Item category-based pricing
   var categoryRule = hierarchicallyOrderedItemCategoryRules
       .FirstOrDefault(r => r.ItemCategoryId == item.ItemCategoryId);
   ```

3. **Cost-Plus Calculation**
   ```csharp
   // Final fallback to cost + markup
   var finalPrice = item.Cost * (1 + pricingPlan.CostPlusRate);
   ```

### 6.2 Real-Time Price Calculation

#### Order Entry Pricing
1. **Dynamic Calculation**: Prices calculated at order entry time, not saved order creation time
2. **Pack Size Impact**: Different pack sizes have different price rules
3. **Quantity Breaks**: Volume discounts can apply based on quantity ordered

#### Price Refresh Scenarios
- **Order Modification**: Prices recalculated when quantities change
- **Pricing Plan Updates**: Existing draft orders get new pricing
- **Save Operation**: Final price validation before order save

---

## 7. Statement Generation & Communication

### 7.1 Statement Creation Process

#### Statement Period Configuration
1. **Customer-Specific Periods**: Monthly, quarterly, or custom periods
2. **Cutoff Dates**: Configurable statement cutoff dates
3. **Inclusion Criteria**: Which invoices/payments to include

#### Statement Generation
```csharp
// DeliveryStatementController.cs
public JsonResult GenerateStatements(StatementPeriodRoutingModel routingModel)
{
    var statements = LoadStatements(routingModel.StatementPeriodId);
    
    foreach (var statement in statements)
    {
        // Build invoice list
        statement.Invoices = BuildPrintStatementInvoices(
            deliveryStatementOrders, 
            deliveryStatementOrderPayments, 
            statement);
        
        // Calculate totals
        statement.TotalInvoiceAmount = statement.Invoices.Sum(i => i.TotalAmountInCents);
        statement.TotalPaymentAmount = statement.Invoices.Sum(i => i.InvoicePayments.Sum(p => p.PaidAmountInCents));
    }
}
```

### 7.2 Statement Communication

#### Email Delivery
1. **Email Template System**: Customizable email templates per operator
2. **PDF Attachment**: Statement PDF automatically generated and attached
3. **Recipient Configuration**: Primary contact, additional recipients, CC/BCC options

#### Print/Export Options
1. **PDF Export**: Batch PDF generation for multiple statements
2. **Excel Export**: Statement data export for accounting systems
3. **Print Queue**: Automatic printing to configured printers

---

## 8. Web Ordering Customer Workflow

### 8.1 Customer Order Submission

#### Customer Interface (External)
1. **Authentication**: Customer login via separate web portal
2. **Delivery Point Selection**: Customer selects from their authorized delivery points
3. **Item Catalog**: Filtered catalog based on delivery point's pricing plan
4. **Cart Management**: Standard e-commerce cart functionality

#### Order Submission Process
```csharp
// Webhook or API integration from customer portal
[HttpPost]
public JsonResult SubmitWebOrder(WebOrderSubmissionModel model)
{
    // Create order with special status
    var deliveryOrder = new DeliveryOrder
    {
        CreatorType = "WEB",
        WebOrderingStatus = "U", // Unapproved
        CreatedByUserId = model.CustomerId, // Customer user ID
        // ... other properties
    };
    
    // Save order for approval queue
    var result = deliveryOrderSaveManager.SaveDeliveryOrder(connectionInfo, deliveryOrder, context);
}
```

### 8.2 Approval Workflow Integration

#### Approval Queue Interface
1. **Dedicated View**: Special interface for web-submitted orders
2. **Customer Context**: Shows customer information, delivery history
3. **Bulk Operations**: Approve/reject multiple orders simultaneously

#### Notification System
1. **Customer Notifications**: Email notifications for approval/rejection
2. **Internal Notifications**: Staff alerts for new orders requiring approval
3. **Escalation**: Overdue approval notifications to managers

---

## 9. Import/Export Operations

### 9.1 Order Pack Import/Export

#### Excel Import Process
1. **Template Download**: Standardized Excel template with validation rules
2. **Data Validation**: Client-side and server-side validation
3. **Batch Processing**: Multiple orders can be created/updated simultaneously

#### Import Validation Rules
```csharp
// DeliveryOrderPackImportExportFeature validation
private void ValidateImportRow(ImportRow row)
{
    // Delivery point must exist
    if (!Repository.DeliveryPointExists(row.MachineId))
        AddError("Delivery point not found");
    
    // Item must exist and be active
    if (!Repository.ItemExists(row.ItemId))
        AddError("Item not found");
    
    // Pack must exist and be enabled
    if (!Repository.PackExists(row.PackId))
        AddError("Pack not found");
    
    // Pricing validation
    var pricingPlan = PricingPlan.Load(connectionInfo, row.PricingPlanId);
    if (!pricingPlan.CheckPackAllowed(pack, item))
        AddError("Item/pack combination not allowed in pricing plan");
}
```

### 9.2 Export Operations

#### Data Export Formats
1. **Excel Export**: Formatted spreadsheets with formulas and styling
2. **CSV Export**: Raw data export for integration systems
3. **PDF Export**: Formatted reports for printing/archiving

#### Export Scope Options
- **Date Range Filtering**: Specify start/end dates
- **Customer/Location Filtering**: Scope to specific entities
- **Status Filtering**: Include/exclude based on order/invoice status
- **Column Selection**: Choose which data columns to include

---

## 10. Error Handling & Recovery

### 10.1 Validation Error Handling

#### Client-Side Validation
```javascript
// TypeScript models for client validation
interface IDeliveryOrderValidation {
    validateQuantity(quantity: number): boolean;
    validatePriceOverride(price: number): boolean;
    validateScheduleDate(date: Date): boolean;
}
```

#### Server-Side Validation
```csharp
// Comprehensive validation in DeliveryOrderSaveManager
public virtual SaveDeliveryOrderResult SaveDeliveryOrder(...)
{
    var errors = new List<ValidationError>();
    
    // Business rule validation
    errors.AddRange(ValidateDeliveryOrder(deliveryOrder));
    
    // Pricing validation
    errors.AddRange(ValidatePricing(deliveryOrder, pricingPlan));
    
    // Lock date validation
    errors.AddRange(ValidateLockDates(deliveryOrder));
    
    if (errors.Any())
        return new SaveDeliveryOrderResult { ValidationErrors = errors };
}
```

### 10.2 Recovery Operations

#### Order Recovery
1. **Draft Recovery**: Auto-save functionality prevents data loss
2. **Version History**: Track changes to orders for audit/recovery
3. **Rollback Capability**: Ability to revert to previous versions

#### Payment Recovery
1. **Payment Reversal**: Ability to reverse incorrect payments
2. **Reallocation**: Move payments between invoices
3. **Credit Management**: Handle overpayments and credits

#### Data Integrity Checks
1. **Reconciliation Reports**: Regular checks for data consistency
2. **Orphan Detection**: Find and fix orphaned records
3. **Balance Verification**: Ensure payment totals match invoice totals

---

This comprehensive low-level documentation covers every aspect of the Delivery Feature workflow. Each section provides the technical depth needed for developers to understand, maintain, and extend the system while ensuring all user scenarios are properly handled.
