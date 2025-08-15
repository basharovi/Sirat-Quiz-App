# Delivery User Workflow Diagrams - Part 3: Master Invoice Workflows

## 1. Create Master Invoice Workflow

```mermaid
flowchart TD
    A[User clicks 'Create Master Invoice'] --> B{Check Permission: DeliveryMasterInvoiceEdit}
    B -->|No Permission| C[Show Access Denied]
    B -->|Has Permission| D[Navigate to Master Invoice Creation]
    
    D --> E[Select Customer]
    E --> F{Validate Customer Selection}
    F -->|Invalid Customer| G[Show Error: Customer required]
    F -->|Valid Customer| H[Load Customer Details & Settings]
    
    H --> I[Set Invoice Details]
    I --> J[Enter Invoice Date]
    J --> K[Enter Description/Notes]
    K --> L[Select Invoice Template/Format]
    
    L --> M{Validate Master Invoice Data}
    M -->|Date Invalid| N[Show Error: Invalid invoice date]
    M -->|Date in Past Period| O[Show Warning: Invoice date in closed period]
    M -->|Valid Data| P[Show Order Assignment Screen]
    
    P --> Q[Display Available Orders for Customer]
    Q --> R{Filter Orders}
    R -->|All Orders| S[Show All Unassigned Orders]
    R -->|By Date Range| T[Filter by Date Range]
    R -->|By Status| U[Filter by Order Status]
    R -->|By Amount| V[Filter by Amount Range]
    
    S --> W[Display Order Selection Grid]
    T --> W
    U --> W
    V --> W
    
    W --> X[User Selects Orders to Include]
    X --> Y{Order Selection Validation}
    Y -->|No Orders Selected| Z[Show Warning: No orders selected]
    Y -->|Orders Selected| AA[Calculate Invoice Totals]
    
    AA --> BB[Show Invoice Summary]
    BB --> CC{User Action}
    CC -->|Modify Orders| DD[Return to Order Selection]
    CC -->|Add More Orders| EE[Continue Order Selection]
    CC -->|Save Invoice| FF[Proceed to Save]
    
    DD --> X
    EE --> X
    
    FF --> GG{Final Validation}
    GG -->|Orders Already Invoiced| HH[Show Error: Orders already on other invoice]
    GG -->|Order Status Invalid| II[Show Error: Orders not ready for invoicing]
    GG -->|Validation Pass| JJ[Create Master Invoice Record]
    
    JJ --> KK{Invoice Creation}
    KK -->|Creation Error| LL[Show Error: Cannot create invoice]
    KK -->|Creation Success| MM[Assign Orders to Invoice]
    
    MM --> NN{Order Assignment}
    NN -->|Assignment Error| OO[Show Error: Cannot assign orders]
    NN -->|Assignment Success| PP[Update Order Statuses]
    
    PP --> QQ[Generate Invoice PDF]
    QQ --> RR{PDF Generation}
    RR -->|Generation Error| SS[Log Error but Continue]
    RR -->|Generation Success| TT[Store PDF Reference]
    
    SS --> UU[Redirect to Invoice Detail]
    TT --> UU
    
    N --> I
    Z --> X
    HH --> X
    II --> X
    LL --> VV[Allow Retry]
    VV --> JJ
    OO --> WW[Allow Retry]
    WW --> MM
```

## 2. Edit Master Invoice Workflow

```mermaid
flowchart TD
    A[User clicks Edit Master Invoice] --> B{Check Permission: DeliveryMasterInvoiceEdit}
    B -->|No Permission| C[Show Access Denied]
    B -->|Has Permission| D{Check Invoice Status}
    
    D -->|Invoice Closed| E[Show Error: Cannot edit closed invoice]
    D -->|Invoice Sent| F{Check Edit Rules}
    D -->|Invoice Draft| G[Allow Full Edit]
    
    F -->|Sent Recently| H[Allow Limited Edit]
    F -->|Sent Long Ago| I[Show Warning: Invoice already sent]
    
    G --> J[Load Invoice Edit Screen]
    H --> J
    
    I --> K{User Action}
    K -->|Cancel| L[Return to Invoice View]
    K -->|Continue Anyway| J
    
    J --> M[Display Current Invoice Details]
    M --> N[User Makes Changes]
    N --> O{What Changed?}
    
    O -->|Invoice Details| P[Update Date/Description/Notes]
    O -->|Order Assignment| Q[Modify Assigned Orders]
    O -->|Invoice Settings| R[Update Template/Format]
    
    P --> S{Validate Invoice Details}
    S -->|Invalid Date| T[Show Error: Invalid date]
    S -->|Date Locked| U[Show Error: Date in closed period]
    S -->|Valid Changes| V[Accept Detail Changes]
    
    Q --> W[Show Order Modification Screen]
    W --> X{Order Modification Type}
    X -->|Add Orders| Y[Show Available Orders to Add]
    X -->|Remove Orders| Z[Show Current Orders to Remove]
    X -->|Replace Orders| AA[Show Order Replacement Options]
    
    Y --> BB[User Selects Additional Orders]
    BB --> CC{Validate New Orders}
    CC -->|Orders Already Invoiced| DD[Show Error: Orders on other invoice]
    CC -->|Orders Not Ready| EE[Show Error: Orders not ready]
    CC -->|Valid Orders| FF[Add Orders to Invoice]
    
    Z --> GG[User Selects Orders to Remove]
    GG --> HH{Validate Removal}
    HH -->|Would Leave Empty Invoice| II[Show Warning: No orders remaining]
    HH -->|Orders Have Payments| JJ[Show Warning: Orders have payments]
    HH -->|Can Remove| KK[Remove Orders from Invoice]
    
    AA --> LL[Show Current and Available Orders]
    LL --> MM[User Makes Order Replacements]
    MM --> NN[Validate Replacement Selection]
    NN --> FF
    
    R --> OO[Update Invoice Template/Settings]
    
    V --> PP[Recalculate Invoice Totals]
    FF --> PP
    KK --> PP
    OO --> PP
    
    PP --> QQ[Show Updated Invoice Summary]
    QQ --> RR{User Action}
    RR -->|Save Changes| SS[Proceed to Save]
    RR -->|Cancel Changes| TT[Revert to Original]
    RR -->|Make More Changes| UU[Continue Editing]
    
    UU --> N
    
    SS --> VV{Final Save Validation}
    VV -->|Validation Error| WW[Show Errors & Allow Fix]
    VV -->|Validation Pass| XX[Save Invoice Changes]
    
    XX --> YY{Save Result}
    YY -->|Save Error| ZZ[Show Error: Cannot save changes]
    YY -->|Save Success| AAA[Regenerate Invoice PDF if Needed]
    
    AAA --> BBB[Show Success & Redirect to Detail]
    
    T --> N
    U --> N
    DD --> BB
    EE --> BB
    II --> CCC{User Choice}
    CCC -->|Cancel Removal| GG
    CCC -->|Continue Anyway| KK
    JJ --> DDD{User Choice}
    DDD -->|Cancel Removal| GG
    DDD -->|Continue Anyway| KK
    WW --> N
    ZZ --> N
```

## 3. Assign Orders to Master Invoice Workflow

```mermaid
flowchart TD
    A[User Opens Order Assignment] --> B[Display Current Invoice Details]
    B --> C[Show Currently Assigned Orders]
    C --> D[Show Available Orders Panel]
    
    D --> E{Filter Available Orders}
    E -->|All Available| F[Show All Unassigned Orders]
    E -->|By Date Range| G[Filter by Order Date]
    E -->|By Status| H[Filter by Order Status]
    E -->|By Customer| I[Filter by Customer Orders]
    E -->|By Amount| J[Filter by Order Amount]
    
    F --> K[Display Filtered Order List]
    G --> K
    H --> K
    I --> K
    J --> K
    
    K --> L[User Selects Orders to Assign]
    L --> M{Order Selection Validation}
    M -->|Order Already Invoiced| N[Show Error: Order on different invoice]
    M -->|Order Wrong Status| O[Show Error: Order not ready for invoicing]
    M -->|Order Wrong Customer| P[Show Error: Order belongs to different customer]
    M -->|Valid Selection| Q[Add to Assignment List]
    
    Q --> R[Update Assignment Preview]
    R --> S[Show Updated Totals]
    S --> T{User Action}
    T -->|Add More Orders| U[Continue Order Selection]
    T -->|Remove Assignment| V[Remove Order from Assignment]
    T -->|Modify Quantities| W[Edit Order Quantities/Amounts]
    T -->|Save Assignments| X[Proceed to Save]
    
    U --> L
    
    V --> Y[Select Order to Remove]
    Y --> Z[Remove from Assignment List]
    Z --> AA[Update Totals]
    AA --> T
    
    W --> BB[Show Quantity Edit Options]
    BB --> CC{Quantity Modification Type}
    CC -->|Partial Order| DD[Split Order for Partial Invoice]
    CC -->|Adjust Amount| EE[Adjust Order Amount Only]
    CC -->|Full Order| FF[Keep Order As-Is]
    
    DD --> GG[Create Partial Order Split]
    GG --> HH{Split Validation}
    HH -->|Invalid Split| II[Show Error: Cannot split order]
    HH -->|Valid Split| JJ[Create New Order Records]
    
    EE --> KK[Update Order Amount]
    KK --> LL{Amount Validation}
    LL -->|Invalid Amount| MM[Show Error: Invalid amount]
    LL -->|Valid Amount| NN[Accept Amount Change]
    
    FF --> OO[Keep Original Order]
    JJ --> OO
    NN --> OO
    OO --> R
    
    X --> PP{Final Assignment Validation}
    PP -->|No Orders Selected| QQ[Show Error: Must select orders]
    PP -->|Duplicate Assignments| RR[Show Error: Orders already assigned elsewhere]
    PP -->|Status Conflicts| SS[Show Error: Order status conflicts]
    PP -->|Valid Assignments| TT[Save Order Assignments]
    
    TT --> UU{Save Result}
    UU -->|Save Error| VV[Show Error: Cannot save assignments]
    UU -->|Save Success| WW[Update Invoice Status]
    
    WW --> XX[Recalculate Invoice Totals]
    XX --> YY[Update Order Statuses to 'Invoiced']
    YY --> ZZ[Regenerate Invoice PDF]
    ZZ --> AAA[Show Success & Redirect]
    
    N --> L
    O --> L
    P --> L
    II --> BB
    MM --> BB
    QQ --> T
    RR --> T
    SS --> T
    VV --> BBB[Allow Retry]
    BBB --> TT
```

## 4. Close Master Invoice Workflow

```mermaid
flowchart TD
    A[User clicks 'Close Invoice'] --> B{Check Permission: DeliveryMasterInvoiceEdit}
    B -->|No Permission| C[Show Access Denied]
    B -->|Has Permission| D{Check Invoice Status}
    
    D -->|Already Closed| E[Show Message: Invoice already closed]
    D -->|Can Close| F{Pre-Close Validation}
    
    F -->|No Orders Assigned| G[Show Error: Cannot close empty invoice]
    F -->|Orders Not Delivered| H[Show Warning: Some orders not delivered]
    F -->|Missing Required Data| I[Show Error: Missing required information]
    F -->|Ready to Close| J[Show Close Confirmation Dialog]
    
    H --> K{User Choice}
    K -->|Cancel Close| L[Return to Invoice View]
    K -->|Close Anyway| M[Proceed with Warning]
    
    J --> N{User Action}
    N -->|Cancel| L
    N -->|Confirm Close| O[Begin Close Process]
    
    M --> O
    O --> P[Lock Invoice for Editing]
    P --> Q[Update Invoice Status to 'Closed']
    Q --> R[Update Assigned Order Statuses]
    
    R --> S[Calculate Final Invoice Totals]
    S --> T[Apply Any Final Adjustments]
    T --> U[Generate Final Invoice PDF]
    
    U --> V{PDF Generation}
    V -->|Generation Failed| W[Show Warning: PDF generation failed]
    V -->|Generation Success| X[Store Final PDF]
    
    W --> Y{User Choice}
    Y -->|Retry PDF| Z[Retry PDF Generation]
    Y -->|Continue Anyway| AA[Proceed Without PDF]
    
    Z --> U
    X --> BB[Update Close Timestamp]
    AA --> BB
    
    BB --> CC[Log Invoice Close Event]
    CC --> DD{Auto-Send Enabled?}
    DD -->|Auto-Send Yes| EE[Trigger Automatic Send]
    DD -->|Auto-Send No| FF[Invoice Closed - Ready to Send]
    
    EE --> GG{Auto-Send Result}
    GG -->|Send Failed| HH[Log Send Error - Invoice Still Closed]
    GG -->|Send Success| II[Invoice Closed and Sent]
    
    FF --> JJ[Show Close Success Message]
    HH --> JJ
    II --> JJ
    JJ --> KK[Redirect to Invoice Detail View]
    
    G --> LL[Allow Order Assignment First]
    I --> MM[Show Required Fields to Complete]
    LL --> NN[Return to Assignment Screen]
    MM --> OO[Return to Edit Screen]
```

## 5. Send Master Invoice Workflow

```mermaid
flowchart TD
    A[User clicks 'Send Invoice'] --> B{Check Permission: DeliveryMasterInvoiceSend}
    B -->|No Permission| C[Show Access Denied]
    B -->|Has Permission| D{Check Invoice Status}
    
    D -->|Invoice Not Closed| E[Show Error: Must close invoice first]
    D -->|Already Sent| F[Show Send History & Options]
    D -->|Ready to Send| G[Load Send Options Screen]
    
    F --> H{User Action}
    H -->|View Send History| I[Show Previous Send Attempts]
    H -->|Resend Invoice| J[Proceed to Send Options]
    H -->|Cancel| K[Return to Invoice View]
    
    G --> L[Display Send Configuration]
    J --> L
    
    L --> M[Show Email Settings]
    M --> N[Pre-populate Customer Email Addresses]
    N --> O{Email Address Validation}
    O -->|No Email Addresses| P[Show Error: No customer email found]
    O -->|Invalid Addresses| Q[Show Error: Invalid email format]
    O -->|Valid Addresses| R[Allow Email Customization]
    
    R --> S[User Reviews/Edits Email Recipients]
    S --> T[Set Email Subject Line]
    T --> U[Set Email Body Message]
    U --> V[Select PDF Attachment Options]
    
    V --> W{PDF Attachment Options}
    W -->|Detailed Invoice| X[Include Full Invoice PDF]
    W -->|Summary Only| Y[Include Summary PDF]
    W -->|No Attachment| Z[Email Only - No PDF]
    
    X --> AA[Verify Invoice PDF Exists]
    AA --> BB{PDF Status}
    BB -->|PDF Missing| CC[Generate Invoice PDF First]
    BB -->|PDF Available| DD[Prepare Email with PDF]
    
    CC --> EE{PDF Generation}
    EE -->|Generation Failed| FF[Show Error: Cannot generate PDF]
    EE -->|Generation Success| DD
    
    Y --> GG[Generate Summary PDF]
    GG --> HH{Summary PDF Result}
    HH -->|Generation Failed| II[Show Warning: Summary unavailable]
    HH -->|Generation Success| JJ[Prepare Email with Summary]
    
    Z --> KK[Prepare Text-Only Email]
    
    DD --> LL[Show Send Preview]
    JJ --> LL
    KK --> LL
    
    LL --> MM{User Action}
    MM -->|Edit Email| NN[Return to Email Editing]
    MM -->|Cancel Send| OO[Cancel Send Process]
    MM -->|Send Now| PP[Execute Send]
    
    NN --> S
    
    PP --> QQ[Begin Email Send Process]
    QQ --> RR{Email Send Result}
    RR -->|Send Failed| SS[Log Error & Show Send Failure]
    RR -->|Send Success| TT[Log Send Success]
    
    TT --> UU[Update Invoice Send Status]
    UU --> VV[Record Send Timestamp]
    VV --> WW[Update Send History]
    WW --> XX[Show Send Success Message]
    
    SS --> YY[Show Send Error Details]
    YY --> ZZ{User Action}
    ZZ -->|Retry Send| AAA[Return to Send Options]
    ZZ -->|Cancel| BBB[Return to Invoice View]
    
    AAA --> L
    
    P --> CCC[Allow Manual Email Entry]
    Q --> CCC
    CCC --> R
    FF --> DDD[Allow Continue Without PDF]
    DDD --> EEE{User Choice}
    EEE -->|Continue| KK
    EEE -->|Cancel| OOO
    II --> FFF[Offer Text-Only Option]
    FFF --> KK
```

## 6. Master Invoice Business Rules Summary

### Creation Rules
- **Customer Required**: Must have valid customer selected
- **Date Validation**: Invoice date cannot be in closed periods
- **Order Assignment**: At least one order must be assigned before closing
- **Status Progression**: Draft → Open → Closed → Sent

### Order Assignment Rules
- **Single Assignment**: Orders can only be on one invoice at a time
- **Status Requirements**: Orders must be in 'Delivered' or 'Ready to Invoice' status
- **Customer Matching**: All assigned orders must belong to same customer
- **Quantity Splits**: Orders can be partially assigned with quantity splits

### Close Rules
- **Validation Required**: All assigned orders must meet closing criteria
- **PDF Generation**: Invoice PDF should be generated during close
- **Status Lock**: Once closed, invoice editing is restricted
- **Audit Trail**: All close actions are logged with timestamp

### Send Rules
- **Close Prerequisite**: Invoice must be closed before sending
- **Email Validation**: Valid customer email addresses required
- **PDF Attachment**: System attempts to include PDF with email
- **Send History**: All send attempts tracked with success/failure status
- **Resend Capability**: Previously sent invoices can be resent

### Permission Requirements
- **Create/Edit**: DeliveryMasterInvoiceEdit permission
- **Close**: DeliveryMasterInvoiceEdit permission
- **Send**: DeliveryMasterInvoiceSend permission
- **View**: Basic delivery viewing permissions

---

**Next**: Part 4 will cover Import/Export Workflows (Order/Pack/Payment Import with Validation)
