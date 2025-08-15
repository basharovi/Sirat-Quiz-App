# Delivery Feature: High-Level Workflow

This document provides a comprehensive overview of the Cantaloupe Delivery Feature workflow, covering all major processes from order creation to payment reconciliation and statements.

## Table of Contents
1. [**System Overview**](#1-system-overview)
2. [**Core Components**](#2-core-components)
3. [**Delivery Workflow States**](#3-delivery-workflow-states)
4. [**High-Level Process Flow**](#4-high-level-process-flow)
5. [**Invoice Types & Master Invoice Concept**](#5-invoice-types--master-invoice-concept)
6. [**Pricing & Payment System**](#6-pricing--payment-system)
7. [**Permission & Authorization Matrix**](#7-permission--authorization-matrix)

---

## 1. System Overview

The Cantaloupe Delivery Feature manages the entire lifecycle of product deliveries to customer locations. It handles ordering, pricing, invoicing, payments, and financial reconciliation for Office Coffee Service (OCS), pantry services, and similar delivery-based operations.

### Key Business Concepts:
- **Delivery Points**: Locations where products are delivered (not traditional vending machines)
- **Orders vs. Invoices**: Orders become invoices when marked as "delivered"
- **Standalone vs. Master Invoices**: Individual delivery invoices can be grouped into master invoices for consolidated billing
- **Pricing Plans**: Complex rule-based pricing that can vary by item, pack size, customer, and location
- **Web Ordering**: Customers can place orders through a web interface that require approval

---

## 2. Core Components

### Primary Entities
- **DeliveryOrder**: Core entity representing a single delivery (order → invoice transition)
- **DeliveryPoint**: A Machine entity with AssetType = "DeliveryPoint"
- **DeliveryMasterInvoice**: Groups multiple delivery orders for consolidated billing
- **DeliveryPayment**: Payment records that can be applied to multiple invoices
- **DeliveryPricingPlan**: Rules engine for calculating item prices
- **DeliveryStatement**: Periodic financial statements for customers

### Supporting Features
- **Order Templates**: Pre-configured orders for quick creation
- **Recurring Orders**: Automatically generated orders on schedules
- **Pack History**: Tracking of delivered quantities vs. ordered quantities
- **Surcharges**: Additional fees applied at delivery time
- **Tax Calculation**: Automated tax computation based on location
- **Email/PDF Generation**: Automated invoice and statement delivery

---

## 3. Delivery Workflow States

### Order States (Pre-Delivery)
1. **Draft**: Order is being created/edited
2. **Web Ordering - Unapproved**: Customer-submitted order awaiting approval
3. **Web Ordering - Approved**: Approved order ready for delivery
4. **Scheduled**: Order assigned to delivery route

### Invoice States (Post-Delivery)
5. **Delivered (Invoice)**: Order marked as delivered, becomes an invoice
6. **Standalone Invoice**: Individual invoice ready for payment
7. **Master Invoice Child**: Invoice grouped under a master invoice
8. **Paid**: Invoice with full payment received
9. **Partially Paid**: Invoice with partial payment received

### Payment States
- **Unpaid**: No payments received
- **Partially Paid**: Some payment received
- **Overpaid**: Payment exceeds invoice amount
- **Paid in Full**: Complete payment received

---

## 4. High-Level Process Flow

```mermaid
graph TD
    A[Create Order] --> B{Order Source}
    B -->|Manual Creation| C[Direct Order]
    B -->|Web Ordering| D[Customer Submission]
    B -->|Recurring| E[Auto-Generated]
    B -->|Template| F[Template-Based]
    
    C --> G[Schedule Order]
    D --> H{Approval Required?}
    H -->|Yes| I[Awaiting Approval]
    H -->|No| J[Auto-Approved]
    I -->|Approved| G
    I -->|Rejected| K[Order Cancelled]
    J --> G
    E --> G
    F --> G
    
    G --> L[Delivery Execution]
    L --> M[Mark as Delivered]
    M --> N[Becomes Invoice]
    
    N --> O{Master Invoice Required?}
    O -->|Yes| P[Add to Master Invoice]
    O -->|No| Q[Standalone Invoice]
    
    P --> R[Master Invoice Processing]
    Q --> S[Individual Payment Processing]
    R --> T[Consolidated Payment Processing]
    
    S --> U[Payment Reconciliation]
    T --> U
    U --> V[Statement Generation]
    V --> W[Customer Communication]
```

---

## 5. Invoice Types & Master Invoice Concept

### Standalone Invoices
- **When Used**: Single delivery point, daily billing cycles
- **Characteristics**: Each delivery creates its own invoice
- **Payment**: Direct payment against individual invoice
- **Use Case**: Simple delivery scenarios, immediate billing

### Master Invoices
- **When Used**: Multiple delivery points, consolidated billing periods
- **Characteristics**: Groups multiple delivery orders by customer/location/timeframe
- **Payment**: Single payment covers all child invoices
- **Periods**: Daily, Weekly, Bi-weekly, Monthly
- **Grouping**: By Customer, Location, or Delivery Point

### Master Invoice Creation Rules
- **Customer Level**: All deliveries for a customer in a period
- **Location Level**: All deliveries for a specific location in a period
- **Delivery Point Level**: All deliveries for a specific point in a period

---

## 6. Pricing & Payment System

### Pricing Plan Structure
1. **Hierarchical Pricing**: Parent-child relationships for pricing inheritance
2. **Pack Rules**: Specific prices for item-pack combinations
3. **Category Rules**: Default pricing for item categories
4. **Cost Plus Pricing**: Markup percentage over item cost
5. **Filter Types**: Include/Exclude specific items or packs

### Payment Processing
1. **Payment Creation**: Can be applied to multiple invoices
2. **Payment Allocation**: Automatic or manual distribution across invoices
3. **Payment Methods**: Cash, Check, Credit Card, Electronic, Invoice Credit
4. **Checkout Integration**: Online payment processing via Cantaloupe Checkout
5. **Payment Terms**: Discount for early payment, net payment periods

### Tax & Surcharge Handling
- **Tax Calculation**: Location-based tax computation
- **Surcharges**: Delivery fees, fuel surcharges, special handling fees
- **Deposit Handling**: Container deposits and returns

---

## 7. Permission & Authorization Matrix

### Order Management Permissions
- `AeonDeliveryOrderEditPage`: Create/edit orders
- `AeonDeliveryOrderDetailPage`: View order details
- `DeliveryDeleteOrder`: Delete orders
- `DeliveryOrderMarkAsDelivered`: Mark orders as delivered
- `DeliveryOrderPackPriceEdit`: Modify individual item prices

### Invoice Management Permissions
- `AeonDeliveryInvoiceDetailPage`: View invoice details
- `AeonDeliveryInvoiceEditPage`: Edit invoices
- `DeliveryDeleteInvoice`: Delete invoices
- `DeliveryInvoiceMarkAsUndelivered`: Revert invoices to orders

### Master Invoice Permissions
- `AeonDeliveryMasterInvoiceDetailPage`: View master invoices
- `AeonDeliveryMasterInvoiceEditPage`: Create/edit master invoices
- `AeonDeliveryMasterInvoiceListPage`: List all master invoices

### Payment & Financial Permissions
- `DeliveryPayment`: View payments
- `DeliveryPaymentEdit`: Create/edit payments
- `AeonDeliveryCheckoutPaymentsEdit`: Edit checkout payments
- `AeonDeliveryStatementListPage`: Access statement features

### Web Ordering Permissions
- `DeliveryWebOrdering`: Customer web ordering interface
- `AeonDeliveryWebOrderingApproval`: Approve/reject web orders

### Administrative Permissions
- `AeonImportExportDeliveryOrderPacks`: Import/export functionality
- `AeonDeliveryPricingPlanDetailPage`: View pricing plans
- `AeonDeliveryPricingPlanEditPage`: Edit pricing plans
- `AeonDeliverySurcharge`: Manage delivery surcharges

---

## Key Decision Points

### When Does an Order Become an Invoice?
- **Trigger**: When `DeliveredUtcDateTime` field is populated
- **Who Can Do**: Users with `DeliveryOrderMarkAsDelivered` permission
- **Effect**: Order transitions to invoice state, becomes payable
- **Reversal**: Users with `DeliveryInvoiceMarkAsUndelivered` can reverse

### Master Invoice vs. Standalone Invoice Decision
- **Configuration-Driven**: Based on `DeliveryMasterInvoiceConfiguration` for each delivery point
- **Factors**: Group type (Customer/Location/DeliveryPoint), Period type (Daily/Weekly/Monthly)
- **Default**: If not configured for master invoices, remains standalone

### Payment Allocation Logic
1. **Automatic Allocation**: System automatically distributes payment across unpaid invoices
2. **Manual Allocation**: User can specify exact amounts per invoice
3. **Overpayment Handling**: Excess amounts create credit balances
4. **Underpayment Handling**: Invoices remain partially paid

This high-level overview provides the foundation for understanding the complete delivery workflow. The detailed low-level documentation will cover specific user interactions, API endpoints, and technical implementation details.
