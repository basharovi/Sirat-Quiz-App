# Delivery User Workflow Diagrams - Part 2: Payment Workflows

## 1. Create New Payment Workflow

```mermaid
flowchart TD
    A[User clicks 'Create Payment'] --> B{Check Permission: DeliveryPaymentEdit}
    B -->|No Permission| C[Show Access Denied]
    B -->|Has Permission| D[Navigate to Payment Creation]
    
    D --> E[Select Customer]
    E --> F{Validate Customer Selection}
    F -->|Invalid Customer| G[Show Error: Customer not found]
    F -->|Valid Customer| H[Load Customer Details]
    
    H --> I[Enter Payment Details]
    I --> J[Set Payment Method]
    J --> K[Set Payment Date]
    K --> L[Enter Payment Amount]
    L --> M[Add Payment Description]
    
    M --> N{Validate Payment Data}
    N -->|Amount ≤ 0| O[Show Error: Amount must be positive]
    N -->|Date Invalid| P[Show Error: Invalid payment date]
    N -->|Date Locked| Q[Show Error: Payment date locked by commission period]
    N -->|Valid Data| R[Show Invoice Selection for Allocation]
    
    R --> S[Display Available Invoices]
    S --> T{User Action}
    T -->|Skip Allocation| U[Save Payment Without Allocation]
    T -->|Allocate to Invoices| V[Begin Invoice Allocation Process]
    
    V --> W[User Selects Invoices & Amounts]
    W --> X{Validate Allocation}
    X -->|Total > Payment Amount| Y[Show Error: Over-allocated]
    X -->|Allocation to Paid Invoice| Z[Show Error: Invoice already paid]
    X -->|Valid Allocation| AA[Calculate Discounts & Apply Business Rules]
    
    AA --> BB{Check Overpayment Rules}
    BB -->|Would Overpay| CC[Show Warning: Overpayment detected]
    BB -->|Within Limits| DD[Save Payment & Allocations]
    
    CC --> EE{User Action on Warning}
    EE -->|Cancel| FF[Return to Allocation]
    EE -->|Continue Anyway| DD
    
    U --> GG[Save Payment]
    DD --> GG
    GG --> HH{Save Successful?}
    HH -->|Error| II[Show Save Error]
    HH -->|Success| JJ[Redirect to Payment Detail]
    
    O --> I
    P --> I
    Q --> I
    Y --> W
    Z --> W
    FF --> W
    II --> KK[Allow Retry]
    KK --> GG
```

## 2. Edit Existing Payment Workflow

```mermaid
flowchart TD
    A[User clicks Edit Payment] --> B{Check Permission: DeliveryPaymentEdit}
    B -->|No Permission| C[Show Access Denied]
    B -->|Has Permission| D{Check Payment Status}
    
    D -->|Payment Date Locked| E[Show Error: Cannot edit - date locked]
    D -->|Can Edit| F[Load Payment Edit Page]
    
    F --> G[Display Current Payment Details]
    G --> H[User Makes Changes]
    H --> I{What Changed?}
    
    I -->|Payment Amount| J{Validate New Amount}
    I -->|Payment Date| K{Validate New Date}
    I -->|Payment Method| L[Update Method]
    I -->|Description| M[Update Description]
    I -->|Allocations| N[Go to Allocation Edit]
    
    J -->|Amount ≤ 0| O[Show Error: Invalid amount]
    J -->|Amount Valid| P{Check Allocation Impact}
    P -->|Would Over-allocate| Q[Show Warning: Allocation exceeds new amount]
    P -->|Allocation OK| R[Accept Amount Change]
    
    K -->|Date Invalid| S[Show Error: Invalid date]
    K -->|Date Locked| T[Show Error: Date locked]
    K -->|Date Valid| U[Accept Date Change]
    
    Q --> V{User Action}
    V -->|Cancel Change| H
    V -->|Adjust Allocations| W[Auto-adjust or Manual Reallocation]
    V -->|Keep Anyway| R
    
    W --> X[Show Allocation Adjustment Options]
    X --> Y{User Choice}
    Y -->|Proportional Reduce| Z[Auto-reduce Allocations Proportionally]
    Y -->|Manual Adjust| AA[Allow Manual Reallocation]
    Y -->|Remove Excess| BB[Remove Newest Allocations First]
    
    L --> CC[Save Changes]
    M --> CC
    R --> CC
    U --> CC
    Z --> CC
    AA --> CC
    BB --> CC
    
    CC --> DD{Save Successful?}
    DD -->|Error| EE[Show Save Error]
    DD -->|Success| FF[Show Success & Refresh]
    
    O --> H
    S --> H
    T --> H
    EE --> H
```

## 3. Payment Allocation Workflow

```mermaid
flowchart TD
    A[User Enters Allocation Screen] --> B[Display Payment Amount Available]
    B --> C[Show Eligible Invoices List]
    
    C --> D[Filter Invoices by Criteria]
    D --> E{Invoice Filter Options}
    E -->|All Invoices| F[Show All Unpaid Invoices]
    E -->|Customer Invoices| G[Show Customer-specific Invoices]
    E -->|Date Range| H[Show Invoices in Date Range]
    E -->|Amount Range| I[Show Invoices by Amount]
    
    F --> J[Display Invoice Grid]
    G --> J
    H --> J
    I --> J
    
    J --> K[User Selects Invoice Row]
    K --> L[Enter Allocation Amount]
    L --> M{Validate Allocation Amount}
    
    M -->|Amount ≤ 0| N[Show Error: Must be positive]
    M -->|Amount > Invoice Balance| O[Show Error: Exceeds invoice balance]
    M -->|Amount > Available Payment| P[Show Error: Exceeds available payment]
    M -->|Valid Amount| Q[Add to Allocation List]
    
    Q --> R[Update Running Totals]
    R --> S{User Action}
    S -->|Add More Allocations| T[Return to Invoice Selection]
    S -->|Remove Allocation| U[Remove Selected Allocation]
    S -->|Modify Allocation| V[Edit Allocation Amount]
    S -->|Save Allocations| W[Proceed to Save]
    
    T --> K
    U --> X[Update Allocation List]
    X --> R
    V --> Y[Edit Amount Field]
    Y --> M
    
    W --> Z{Final Validation}
    Z -->|Total Allocation > Payment| AA[Show Error: Over-allocated]
    Z -->|Allocations Valid| BB[Apply Discount Calculations]
    
    BB --> CC{Check Discount Eligibility}
    CC -->|Invoice Has Discount Terms| DD[Calculate Available Discount]
    CC -->|No Discount Available| EE[Proceed Without Discount]
    
    DD --> FF[Show Discount Options to User]
    FF --> GG{User Discount Choice}
    GG -->|Take Full Discount| HH[Apply Maximum Discount]
    GG -->|Partial Discount| II[Apply User-specified Discount]
    GG -->|No Discount| EE
    
    HH --> JJ[Save Allocations with Discounts]
    II --> JJ
    EE --> JJ
    
    JJ --> KK{Save Successful?}
    KK -->|Error| LL[Show Save Error & Allow Retry]
    KK -->|Success| MM[Update Invoice Statuses & Redirect]
    
    N --> L
    O --> L
    P --> L
    AA --> NN[Allow User to Adjust]
    NN --> S
    LL --> OO[Return to Allocation Screen]
    OO --> S
```

## 4. Payment Import Workflow

```mermaid
flowchart TD
    A[User Selects Import Payments] --> B{Check Permission: DeliveryPaymentImportExport}
    B -->|No Permission| C[Show Access Denied]
    B -->|Has Permission| D[Show Import File Selection]
    
    D --> E[User Selects Excel/CSV File]
    E --> F[Upload File]
    F --> G{File Validation}
    G -->|File Too Large| H[Show Error: File size limit exceeded]
    G -->|Invalid Format| I[Show Error: Invalid file format]
    G -->|Valid File| J[Parse File Contents]
    
    J --> K{Parse Results}
    K -->|Parse Error| L[Show Error: Cannot read file contents]
    K -->|Parse Success| M[Display Import Preview]
    
    M --> N[Show Row-by-Row Validation Status]
    N --> O[User Reviews Import Data]
    O --> P{User Action}
    P -->|Cancel Import| Q[Return to Previous Screen]
    P -->|Fix Errors| R[Allow Row-by-Row Editing]
    P -->|Import Valid Rows| S[Proceed with Import]
    
    R --> T[Edit Row Data Inline]
    T --> U{Re-validate Edited Row}
    U -->|Still Invalid| V[Show Validation Errors]
    U -->|Now Valid| W[Mark Row as Ready]
    W --> X{More Rows to Fix?}
    X -->|Yes| R
    X -->|No| O
    
    S --> Y[Begin Import Process]
    Y --> Z[Process Each Valid Row]
    Z --> AA{Row Processing}
    
    AA -->|Customer Not Found| BB[Skip Row - Log Error]
    AA -->|Invalid Payment Date| CC[Skip Row - Log Error]
    AA -->|Date Locked| DD[Skip Row - Log Error]
    AA -->|Amount Invalid| EE[Skip Row - Log Error]
    AA -->|Row Valid| FF[Create Payment Record]
    
    FF --> GG{Payment Creation}
    GG -->|Creation Error| HH[Skip Row - Log Error]
    GG -->|Creation Success| II[Process Invoice Allocations]
    
    II --> JJ{Allocation Processing}
    JJ -->|Invoice Not Found| KK[Create Payment Only - Log Warning]
    JJ -->|Allocation Error| KK
    JJ -->|Allocation Success| LL[Complete Row Processing]
    
    BB --> MM[Continue to Next Row]
    CC --> MM
    DD --> MM
    EE --> MM
    HH --> MM
    KK --> MM
    LL --> MM
    
    MM --> NN{More Rows?}
    NN -->|Yes| Z
    NN -->|No| OO[Generate Import Summary]
    
    OO --> PP[Show Import Results]
    PP --> QQ[Display Success/Error Counts]
    QQ --> RR[Show Error Log for Failed Rows]
    RR --> SS[Allow Download of Error Report]
    
    H --> D
    I --> D
    L --> D
    V --> T
```

## 5. Payment Export Workflow

```mermaid
flowchart TD
    A[User Selects Export Payments] --> B{Check Permission: DeliveryPaymentImportExport}
    B -->|No Permission| C[Show Access Denied]
    B -->|Has Permission| D[Show Export Filter Options]
    
    D --> E[User Sets Export Criteria]
    E --> F{Export Filters}
    F -->|Date Range| G[Set Start/End Dates]
    F -->|Customer Filter| H[Select Specific Customers]
    F -->|Payment Status| I[Select Payment Status]
    F -->|Amount Range| J[Set Min/Max Amounts]
    
    G --> K[Validate Date Range]
    K -->|Invalid Range| L[Show Error: End date before start date]
    K -->|Valid Range| M[Accept Date Filter]
    
    H --> N{Customer Selection}
    N -->|All Customers| O[Include All]
    N -->|Specific Customers| P[Validate Customer Selection]
    P -->|No Customers Selected| Q[Show Error: Must select customers]
    P -->|Valid Selection| R[Accept Customer Filter]
    
    I --> S[Accept Status Filter]
    J --> T[Validate Amount Range]
    T -->|Invalid Range| U[Show Error: Max less than min]
    T -->|Valid Range| V[Accept Amount Filter]
    
    M --> W[Apply Filters]
    O --> W
    R --> W
    S --> W
    V --> W
    
    W --> X[Query Payment Data]
    X --> Y{Data Results}
    Y -->|No Data Found| Z[Show Message: No payments match criteria]
    Y -->|Data Found| AA[Generate Export File]
    
    AA --> BB{File Generation}
    BB -->|Generation Error| CC[Show Error: Cannot create export file]
    BB -->|Generation Success| DD[Prepare Download]
    
    DD --> EE[Show Download Dialog]
    EE --> FF{User Action}
    FF -->|Cancel| GG[Return to Export Screen]
    FF -->|Download| HH[Start File Download]
    
    HH --> II{Download Status}
    II -->|Download Error| JJ[Show Error: Download failed]
    II -->|Download Success| KK[Show Success Message]
    
    L --> E
    Q --> E
    U --> E
    Z --> LL[Allow Filter Adjustment]
    LL --> E
    CC --> MM[Allow Retry]
    MM --> AA
    JJ --> NN[Allow Retry Download]
    NN --> HH
    GG --> E
```

## 6. Payment Business Rules Summary

### Payment Creation Rules
- **Amount**: Must be positive, cannot exceed reasonable limits
- **Date**: Cannot be in locked commission periods, cannot be too far in future
- **Customer**: Must exist and be active
- **Method**: Must be valid payment method for operator

### Allocation Rules
- **Total Allocation**: Cannot exceed payment amount
- **Invoice Eligibility**: Only unpaid or partially paid invoices
- **Overpayment**: System may warn but typically allows small overpayments
- **Discount Application**: Automatic calculation based on payment terms

### Import/Export Rules
- **File Size**: Limited to prevent system overload
- **Data Validation**: Each row validated independently
- **Error Handling**: Invalid rows skipped, valid rows processed
- **Batch Processing**: Large imports processed in batches

### Permission Requirements
- **Create/Edit**: DeliveryPaymentEdit permission
- **Import/Export**: DeliveryPaymentImportExport permission
- **Delete**: Special permissions, typically restricted

---

**Next**: Part 3 will cover Master Invoice Workflows (Create → Assign → Close → Send)
