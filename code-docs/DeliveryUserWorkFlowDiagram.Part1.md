# Delivery User Workflow Diagrams - Part 1: Core Order Lifecycle

## 1. Create New Delivery Order Workflow

```mermaid
flowchart TD
    A[User clicks 'Create New Order'] --> B{Check Permission: DeliveryOrderEdit}
    B -->|No Permission| C[Show Access Denied]
    B -->|Has Permission| D[Navigate to Order Creation Page]
    
    D --> E[Select Delivery Point/Machine]
    E --> F{Validate Machine Selection}
    F -->|Machine Not Found| G[Show Error: Invalid Machine]
    F -->|Machine Found| H[Load Machine Details & Pricing Plan]
    
    H --> I[Set Schedule Date]
    I --> J{Validate Schedule Date}
    J -->|Date in Past| K[Show Error: Cannot schedule in past]
    J -->|Date Too Far Future| L[Show Error: Beyond scheduling limit]
    J -->|Date Locked by Schedule| M[Show Error: Date locked - cannot modify]
    J -->|Valid Date| N[Check for Existing Order on Date]
    
    N --> O{Order Already Exists?}
    O -->|Yes| P[Show Error: Order exists - edit existing instead]
    O -->|No| Q[Continue to Pack Selection]
    
    Q --> R[Display Available Packs]
    R --> S[User Selects Packs & Quantities]
    S --> T{Validate Pack Selection}
    T -->|No Packs Selected| U[Show Error: Must select at least one pack]
    T -->|Invalid Quantity| V[Show Error: Quantity must be positive]
    T -->|Packs Valid| W[Calculate Order Total]
    
    W --> X[Set Order Type: Order/Invoice]
    X --> Y{User Selects Order Type}
    Y -->|Order| Z[Save as Order - Not Delivered]
    Y -->|Invoice| AA[Set Delivered Flag & Invoice Date]
    
    Z --> BB[Save Order]
    AA --> BB
    BB --> CC{Save Successful?}
    CC -->|Error| DD[Show Save Error Message]
    CC -->|Success| EE[Redirect to Order Detail Page]
    
    DD --> FF[Allow User to Retry]
    FF --> BB
```

## 2. Edit Existing Order Workflow

```mermaid
flowchart TD
    A[User clicks Edit Order] --> B{Check Order Edit Permissions}
    B -->|No Permission| C[Show Access Denied]
    B -->|Has Permission| D{Check Order Status}
    
    D -->|Order Processing Started| E[Show Error: Cannot edit - processing started]
    D -->|Order Locked by Master Invoice| F[Show Error: Locked by master invoice]
    D -->|Order Can Be Edited| G[Load Order Edit Page]
    
    G --> H[Display Current Order Details]
    H --> I[User Makes Changes]
    I --> J{What Did User Change?}
    
    J -->|Schedule Date| K{Validate New Date}
    J -->|Packs/Quantities| L{Validate Pack Changes}
    J -->|Order Type| M{Validate Type Change}
    J -->|Notes/Reference| N[Update Non-Critical Fields]
    
    K -->|Invalid Date| O[Show Date Error]
    K -->|Valid Date| P[Check Date Conflicts]
    P -->|Conflict Exists| Q[Show Conflict Error]
    P -->|No Conflict| R[Accept Date Change]
    
    L -->|Invalid Packs| S[Show Pack Error]
    L -->|Valid Packs| T[Recalculate Order Total]
    
    M -->|Order→Invoice| U{Check Can Convert to Invoice}
    M -->|Invoice→Order| V{Check Can Convert to Order}
    U -->|Cannot Convert| W[Show Conversion Error]
    U -->|Can Convert| X[Set Invoice Date & Delivered Flag]
    V -->|Cannot Convert| Y[Show Conversion Error]
    V -->|Can Convert| Z[Clear Invoice Date & Delivered Flag]
    
    R --> AA[Save Changes]
    T --> AA
    X --> AA
    Z --> AA
    N --> AA
    
    AA --> BB{Save Successful?}
    BB -->|Error| CC[Show Save Error]
    BB -->|Success| DD[Show Success Message & Refresh]
    
    O --> I
    Q --> I
    S --> I
    W --> I
    Y --> I
    CC --> I
```

## 3. Mark Order as Delivered Workflow

```mermaid
flowchart TD
    A[User clicks 'Mark as Delivered'] --> B{Check Permission: DeliveryOrderMarkAsDelivered}
    B -->|No Permission| C[Show Access Denied]
    B -->|Has Permission| D{Check Order Status}
    
    D -->|Already Delivered| E[Show: Already marked as delivered]
    D -->|Is Unapproved| F[Show Error: Cannot deliver unapproved order]
    D -->|Can Be Delivered| G[Show Delivery Confirmation Dialog]
    
    G --> H{User Confirms Delivery?}
    H -->|Cancel| I[Return to Order Detail]
    H -->|Confirm| J[Set Delivered Date & Time]
    
    J --> K[Calculate Invoice Date]
    K --> L{Invoice Date Calculation}
    L -->|Use Schedule Date| M[Set Invoice Date = Schedule Date]
    L -->|Use Delivery Date| N[Set Invoice Date = Today]
    
    M --> O[Save Order as Invoice]
    N --> O
    O --> P{Save Successful?}
    P -->|Error| Q[Show Save Error]
    P -->|Success| R[Show Success & Update Display]
    
    Q --> S[Allow Retry]
    S --> O
```

## 4. Order Approval Workflow (Web Ordering)

```mermaid
flowchart TD
    A[User Views Order Requiring Approval] --> B{Check User Role}
    B -->|Not Approver| C[Show Read-Only View]
    B -->|Is Approver| D[Show Approval Actions]
    
    D --> E{User Action}
    E -->|Approve| F{Validate Approval}
    E -->|Reject/Unapprove| G{Validate Rejection}
    E -->|No Action| H[Continue Viewing]
    
    F -->|Auto-Approval Enabled| I[Show Info: Auto-approval active]
    F -->|Can Approve| J[Change Status to Approved]
    
    G -->|Cannot Reject| K[Show Error: Cannot unapprove]
    G -->|Can Reject| L[Change Status to Unapproved]
    
    J --> M[Save Status Change]
    L --> M
    M --> N{Save Successful?}
    N -->|Error| O[Show Save Error]
    N -->|Success| P[Update Display & Show Success]
    
    O --> Q[Allow Retry]
    Q --> M
```

## 5. Delete Order Workflow

```mermaid
flowchart TD
    A[User clicks Delete Order] --> B{Check Permission: DeliveryOrderEdit}
    B -->|No Permission| C[Show Access Denied]
    B -->|Has Permission| D{Check Order Status}
    
    D -->|Has Payments| E[Show Error: Cannot delete - has payments]
    D -->|Part of Master Invoice| F[Show Error: Cannot delete - part of master invoice]
    D -->|Order Delivered| G{Check Delete Invoice Permission}
    D -->|Can Delete| H[Show Delete Confirmation]
    
    G -->|No Invoice Delete Permission| I[Show Error: Cannot delete delivered orders]
    G -->|Has Permission| H
    
    H --> J{User Confirms Delete?}
    J -->|Cancel| K[Return to Order]
    J -->|Confirm| L[Show Final Warning]
    
    L --> M{User Confirms Final Delete?}
    M -->|Cancel| K
    M -->|Confirm| N[Delete Order & Related Data]
    
    N --> O{Delete Successful?}
    O -->|Error| P[Show Delete Error]
    O -->|Success| Q[Redirect to Order List]
    
    P --> R[Allow Retry]
    R --> N
```

## 6. Order Status Business Rules

### Order Edit Permissions
- **Can Edit**: Order not delivered, not processing, not locked by master invoice
- **Cannot Edit**: Order delivered (without special permission), processing started, locked by commission period

### Schedule Date Validation
- **Must be**: Future date or today
- **Cannot be**: Past dates, locked schedule dates, dates beyond operator limits
- **Conflicts**: Only one order per delivery point per date

### Order Type Conversion
- **Order → Invoice**: Can convert if not already delivered, sets delivered date and invoice date
- **Invoice → Order**: Can convert if no payments exist, clears dates and delivered status

### Delivery Status Rules
- **Can Deliver**: Order approved (or approval not required), not already delivered
- **Cannot Deliver**: Unapproved orders, already delivered orders
- **Auto-Invoice**: Delivered orders automatically become invoices

---

**Next**: Part 2 will cover Payment Workflows (Create → Allocate → Import/Export)
