# Delivery User Workflow Diagrams - Part 5: Advanced Workflows

## 1. Recurring Order Setup Workflow

```mermaid
flowchart TD
    A[User Selects Create Recurring Order] --> B{Check Permission: DeliveryRecurringOrderEdit}
    B -->|No Permission| C[Show Access Denied]
    B -->|Has Permission| D[Show Recurring Order Creation]
    
    D --> E[Select Base Order Template]
    E --> F{Template Selection}
    F -->|Use Existing Order| G[Select Previous Order as Template]
    F -->|Use Order Template| H[Select Predefined Template]
    F -->|Create from Scratch| I[Start with Empty Template]
    
    G --> J[Load Selected Order Details]
    J --> K[Copy Order Items and Settings]
    K --> L[Modify Template for Recurring Use]
    
    H --> M[Load Template Details]
    M --> N[Apply Template Settings]
    N --> L
    
    I --> O[Enter Order Details Manually]
    O --> L
    
    L --> P[Configure Recurring Schedule]
    P --> Q{Schedule Type}
    Q -->|Daily| R[Set Daily Recurrence Options]
    Q -->|Weekly| S[Set Weekly Recurrence Options]
    Q -->|Monthly| T[Set Monthly Recurrence Options]
    Q -->|Custom Pattern| U[Set Custom Recurrence Pattern]
    
    R --> V{Daily Options}
    V -->|Every N Days| W[Specify Day Interval]
    V -->|Weekdays Only| X[Set Monday-Friday Pattern]
    V -->|Business Days Only| Y[Exclude Holidays and Weekends]
    
    S --> Z{Weekly Options}
    Z -->|Every N Weeks| AA[Specify Week Interval]
    Z -->|Specific Weekdays| BB[Select Days of Week]
    Z -->|Alternating Weeks| CC[Set Alternating Pattern]
    
    T --> DD{Monthly Options}
    DD -->|Same Date Each Month| EE[Specify Monthly Date]
    DD -->|Last Day of Month| FF[Set End of Month Pattern]
    DD -->|Specific Week/Day| GG[Set Week and Day Pattern]
    DD -->|Business Day Adjustment| HH[Adjust for Business Days]
    
    U --> II[Custom Pattern Configuration]
    II --> JJ[Define Irregular Schedule]
    
    W --> KK[Set Recurrence Parameters]
    X --> KK
    Y --> KK
    AA --> KK
    BB --> KK
    CC --> KK
    EE --> KK
    FF --> KK
    GG --> KK
    HH --> KK
    JJ --> KK
    
    KK --> LL[Configure Recurrence Limits]
    LL --> MM{Limit Type}
    MM -->|End Date| NN[Set Final Occurrence Date]
    MM -->|Number of Occurrences| OO[Set Maximum Occurrences]
    MM -->|Run Indefinitely| PP[Set No End Limit]
    
    NN --> QQ[Validate End Date]
    QQ --> RR{Date Validation}
    RR -->|End Date in Past| SS[Show Error: End date must be future]
    RR -->|End Date Valid| TT[Accept End Date]
    
    OO --> UU[Validate Occurrence Count]
    UU --> VV{Count Validation}
    VV -->|Count <= 0| WW[Show Error: Must be positive number]
    VV -->|Count Valid| XX[Accept Occurrence Count]
    
    PP --> YY[Set Unlimited Recurrence]
    
    TT --> ZZ[Configure Order Details for Recurrence]
    XX --> ZZ
    YY --> ZZ
    
    ZZ --> AAA[Set Customer Information]
    AAA --> BBB[Configure Product/Pack Items]
    BBB --> CCC[Set Pricing and Quantities]
    CCC --> DDD[Configure Delivery Settings]
    DDD --> EEE[Set Special Instructions]
    
    EEE --> FFF{Validation Check}
    FFF -->|Customer Invalid| GGG[Show Error: Invalid customer]
    FFF -->|Products Invalid| HHH[Show Error: Invalid products]
    FFF -->|Schedule Conflict| III[Show Error: Schedule conflicts with existing]
    FFF -->|All Valid| JJJ[Show Recurring Order Preview]
    
    JJJ --> KKK[Display Schedule Preview]
    KKK --> LLL[Show Next 10 Planned Orders]
    LLL --> MMM{User Action}
    MMM -->|Modify Schedule| NNN[Return to Schedule Configuration]
    MMM -->|Modify Template| OOO[Return to Order Template]
    MMM -->|Save Recurring Order| PPP[Create Recurring Order]
    MMM -->|Cancel| QQQ[Return to Previous Screen]
    
    NNN --> P
    OOO --> L
    
    PPP --> RRR{Save Operation}
    RRR -->|Save Error| SSS[Show Error: Cannot create recurring order]
    RRR -->|Save Success| TTT[Create Initial Planned Orders]
    
    TTT --> UUU[Generate Next Month's Orders]
    UUU --> VVV[Show Success & Schedule Summary]
    
    SS --> LL
    WW --> LL
    GGG --> AAA
    HHH --> BBB
    III --> P
    SSS --> WWW[Allow Retry]
    WWW --> PPP
```

## 2. Order Template Management Workflow

```mermaid
flowchart TD
    A[User Accesses Order Templates] --> B{Check Permission: DeliveryTemplateManage}
    B -->|No Permission| C[Show Access Denied]
    B -->|Has Permission| D[Show Template Management Screen]
    
    D --> E[Display Available Templates]
    E --> F{Template Actions}
    F -->|Create New Template| G[Create Template Wizard]
    F -->|Edit Template| H[Edit Existing Template]
    F -->|Copy Template| I[Copy Template to New]
    F -->|Delete Template| J[Delete Template]
    F -->|Use Template| K[Apply Template to Order]
    
    G --> L[Template Creation Wizard]
    L --> M[Enter Template Basic Information]
    M --> N[Set Template Name and Description]
    N --> O[Choose Template Category]
    O --> P{Template Category}
    P -->|Customer Specific| Q[Associate with Customer]
    P -->|Product Category| R[Associate with Product Type]
    P -->|General Purpose| S[Set as General Template]
    P -->|Recurring Order| T[Set as Recurring Template]
    
    Q --> U[Select Target Customer]
    R --> V[Select Product Categories]
    S --> W[Set General Template Properties]
    T --> X[Set Recurring Template Properties]
    
    U --> Y[Configure Customer-Specific Settings]
    V --> Z[Configure Product Category Settings]
    W --> AA[Configure General Settings]
    X --> BB[Configure Recurring Settings]
    
    Y --> CC[Add Template Items]
    Z --> CC
    AA --> CC
    BB --> CC
    
    CC --> DD[Product/Pack Selection]
    DD --> EE{Add Items Method}
    EE -->|Browse Products| FF[Browse Product Catalog]
    EE -->|Search Products| GG[Search by Product Name/Code]
    EE -->|Import from Order| HH[Copy Items from Existing Order]
    EE -->|Manual Entry| II[Enter Items Manually]
    
    FF --> JJ[Select Products from Catalog]
    GG --> KK[Search and Select Products]
    HH --> LL[Choose Source Order]
    II --> MM[Enter Product Details Manually]
    
    JJ --> NN[Set Product Quantities and Prices]
    KK --> NN
    LL --> OO[Copy Order Items]
    OO --> PP[Review and Modify Copied Items]
    PP --> NN
    MM --> NN
    
    NN --> QQ[Configure Item Properties]
    QQ --> RR{Item Configuration}
    RR -->|Default Quantities| SS[Set Standard Quantities]
    RR -->|Price Overrides| TT[Set Custom Pricing]
    RR -->|Substitution Rules| UU[Configure Product Substitutions]
    RR -->|Special Instructions| VV[Add Item-Specific Instructions]
    
    SS --> WW[Save Item Configuration]
    TT --> WW
    UU --> WW
    VV --> WW
    
    WW --> XX{More Items to Add?}
    XX -->|Yes| DD
    XX -->|No| YY[Configure Template Settings]
    
    YY --> ZZ[Set Default Delivery Settings]
    ZZ --> AAA[Set Default Payment Terms]
    AAA --> BBB[Set Template Permissions]
    BBB --> CCC[Set Template Sharing Options]
    
    CCC --> DDD{Template Sharing}
    DDD -->|Private Template| EEE[Restrict to Current User]
    DDD -->|Team Template| FFF[Share with User's Team]
    DDD -->|Company Template| GGG[Share with All Company Users]
    DDD -->|Public Template| HHH[Make Available to All Users]
    
    EEE --> III[Save Template]
    FFF --> III
    GGG --> III
    HHH --> III
    
    III --> JJJ{Save Result}
    JJJ -->|Save Error| KKK[Show Error: Cannot save template]
    JJJ -->|Save Success| LLL[Show Success & Template Summary]
    
    H --> MMM[Load Existing Template]
    MMM --> NNN[Show Current Template Details]
    NNN --> OOO{Template Editing Options}
    OOO -->|Edit Basic Info| PPP[Modify Name/Description/Category]
    OOO -->|Edit Items| QQQ[Modify Template Items]
    OOO -->|Edit Settings| RRR[Modify Template Settings]
    OOO -->|Edit Permissions| SSS[Modify Sharing/Permissions]
    
    PPP --> TTT[Update Basic Information]
    QQQ --> UUU[Modify Item List]
    RRR --> VVV[Update Template Settings]
    SSS --> WWW[Update Permissions]
    
    UUU --> XXX{Item Modification Type}
    XXX -->|Add Items| YYY[Add New Items to Template]
    XXX -->|Remove Items| ZZZ[Remove Items from Template]
    XXX -->|Modify Items| AAAA[Change Existing Item Properties]
    
    YYY --> BBBB[Select Additional Items]
    ZZZ --> CCCC[Select Items to Remove]
    AAAA --> DDDD[Modify Item Quantities/Prices]
    
    BBBB --> EEEE[Add Items to Template]
    CCCC --> FFFF[Remove Selected Items]
    DDDD --> EEEE
    FFFF --> EEEE
    
    TTT --> GGGG[Save Template Changes]
    VVV --> GGGG
    WWW --> GGGG
    EEEE --> GGGG
    
    GGGG --> HHHH{Save Result}
    HHHH -->|Save Error| IIII[Show Error: Cannot save changes]
    HHHH -->|Save Success| JJJJ[Show Success Message]
    
    I --> KKKK[Select Template to Copy]
    KKKK --> LLLL[Create Copy with New Name]
    LLLL --> MMMM[Allow Modifications to Copy]
    MMMM --> G
    
    J --> NNNN[Show Delete Confirmation]
    NNNN --> OOOO{User Confirmation}
    OOOO -->|Cancel| D
    OOOO -->|Confirm Delete| PPPP[Check Template Usage]
    
    PPPP --> QQQQ{Template In Use?}
    QQQQ -->|Used in Recurring Orders| RRRR[Show Warning: Template in use]
    QQQQ -->|Used in Recent Orders| SSSS[Show Warning: Template recently used]
    QQQQ -->|Not in Use| TTTT[Delete Template]
    
    RRRR --> UUUU{User Choice}
    SSSS --> UUUU
    UUUU -->|Cancel Delete| D
    UUUU -->|Force Delete| VVVV[Delete Template and Update References]
    
    TTTT --> WWWW{Delete Result}
    VVVV --> WWWW
    WWWW -->|Delete Error| XXXX[Show Error: Cannot delete template]
    WWWW -->|Delete Success| YYYY[Show Success & Refresh List]
    
    K --> ZZZZ[Select Template to Apply]
    ZZZZ --> AAAAA[Apply Template to New Order]
    AAAAA --> BBBBB[Allow Order Customization]
    BBBBB --> CCCCC[Proceed with Order Creation]
    
    KKK --> MMM
    IIII --> NNN
    XXXX --> D
```

## 3. Multi-Level Approval Workflow

```mermaid
flowchart TD
    A[Order Requires Approval] --> B[Determine Approval Requirements]
    B --> C{Approval Trigger Analysis}
    C -->|Order Amount > Limit| D[Amount-Based Approval Required]
    C -->|Customer Credit Hold| E[Credit Approval Required]
    C -->|Special Product| F[Product Approval Required]
    C -->|New Customer| G[New Customer Approval Required]
    C -->|Custom Pricing| H[Pricing Approval Required]
    C -->|Delivery Exception| I[Delivery Approval Required]
    
    D --> J[Calculate Amount Approval Level]
    J --> K{Amount Threshold Check}
    K -->|< $1000| L[Supervisor Approval Only]
    K -->|$1000-$5000| M[Manager Approval Required]
    K -->|$5000-$25000| N[Director Approval Required]
    K -->|> $25000| O[Executive Approval Required]
    
    E --> P[Check Customer Credit Status]
    P --> Q{Credit Status Analysis}
    Q -->|Temporary Hold| R[Sales Manager Approval]
    Q -->|Credit Limit Exceeded| S[Credit Manager Approval]
    Q -->|Payment History Issues| T[Finance Director Approval]
    
    F --> U[Identify Special Products]
    U --> V{Product Category Check}
    V -->|Controlled Substances| W[Compliance Manager Approval]
    V -->|High-Value Items| X[Operations Manager Approval]
    V -->|Custom Products| Y[Product Manager Approval]
    
    G --> Z[New Customer Validation]
    Z --> AA{Customer Status Check}
    AA -->|No Credit Check| BB[Sales Manager Approval]
    AA -->|Failed Credit Check| CC[Finance Manager Approval]
    AA -->|Incomplete Documentation| DD[Customer Service Manager Approval]
    
    H --> EE[Analyze Pricing Deviation]
    EE --> FF{Pricing Analysis}
    FF -->|< 10% Discount| GG[Sales Rep Manager Approval]
    FF -->|10-25% Discount| HH[Regional Sales Manager Approval]
    FF -->|> 25% Discount| II[Sales Director Approval]
    
    I --> JJ[Check Delivery Exception Type]
    JJ --> KK{Delivery Exception Analysis}
    KK -->|Rush Delivery| LL[Operations Supervisor Approval]
    KK -->|Special Location| MM[Delivery Manager Approval]
    KK -->|After Hours Delivery| NN[Operations Manager Approval]
    
    L --> OO[Route to Supervisor Queue]
    M --> PP[Route to Manager Queue]
    N --> QQ[Route to Director Queue]
    O --> RR[Route to Executive Queue]
    R --> PP
    S --> SS[Route to Credit Manager Queue]
    T --> TT[Route to Finance Director Queue]
    W --> UU[Route to Compliance Manager Queue]
    X --> VV[Route to Operations Manager Queue]
    Y --> WW[Route to Product Manager Queue]
    BB --> PP
    CC --> XX[Route to Finance Manager Queue]
    DD --> YY[Route to Customer Service Manager Queue]
    GG --> ZZ[Route to Sales Rep Manager Queue]
    HH --> AAA[Route to Regional Sales Manager Queue]
    II --> BBB[Route to Sales Director Queue]
    LL --> CCC[Route to Operations Supervisor Queue]
    MM --> DDD[Route to Delivery Manager Queue]
    NN --> VV
    
    OO --> EEE[Supervisor Reviews Order]
    PP --> FFF[Manager Reviews Order]
    QQ --> GGG[Director Reviews Order]
    RR --> HHH[Executive Reviews Order]
    SS --> III[Credit Manager Reviews Order]
    TT --> JJJ[Finance Director Reviews Order]
    UU --> KKK[Compliance Manager Reviews Order]
    VV --> LLL[Operations Manager Reviews Order]
    WW --> MMM[Product Manager Reviews Order]
    XX --> NNN[Finance Manager Reviews Order]
    YY --> OOO[Customer Service Manager Reviews Order]
    ZZ --> PPP[Sales Rep Manager Reviews Order]
    AAA --> QQQ[Regional Sales Manager Reviews Order]
    BBB --> RRR[Sales Director Reviews Order]
    CCC --> SSS[Operations Supervisor Reviews Order]
    DDD --> TTT[Delivery Manager Reviews Order]
    
    EEE --> UUU{Supervisor Decision}
    FFF --> VVV{Manager Decision}
    GGG --> WWW{Director Decision}
    HHH --> XXX{Executive Decision}
    III --> YYY{Credit Manager Decision}
    JJJ --> ZZZ{Finance Director Decision}
    KKK --> AAAA{Compliance Manager Decision}
    LLL --> BBBB{Operations Manager Decision}
    MMM --> CCCC{Product Manager Decision}
    NNN --> DDDD{Finance Manager Decision}
    OOO --> EEEE{Customer Service Manager Decision}
    PPP --> FFFF{Sales Rep Manager Decision}
    QQQ --> GGGG{Regional Sales Manager Decision}
    RRR --> HHHH{Sales Director Decision}
    SSS --> IIII{Operations Supervisor Decision}
    TTT --> JJJJ{Delivery Manager Decision}
    
    UUU -->|Approve| KKKK[Order Approved at Supervisor Level]
    UUU -->|Reject| LLLL[Order Rejected by Supervisor]
    UUU -->|Escalate| MMMM[Escalate to Manager Level]
    
    VVV -->|Approve| NNNN[Order Approved at Manager Level]
    VVV -->|Reject| OOOO[Order Rejected by Manager]
    VVV -->|Escalate| PPPP[Escalate to Director Level]
    
    WWW -->|Approve| QQQQ[Order Approved at Director Level]
    WWW -->|Reject| RRRR[Order Rejected by Director]
    WWW -->|Escalate| SSSS[Escalate to Executive Level]
    
    XXX -->|Approve| TTTT[Order Approved at Executive Level]
    XXX -->|Reject| UUUU[Order Rejected by Executive]
    
    YYY -->|Approve| VVVV[Credit Approval Granted]
    YYY -->|Reject| WWWW[Credit Approval Denied]
    YYY -->|Request More Info| XXXX[Request Additional Credit Information]
    
    ZZZ -->|Approve| YYYY[Finance Director Approval Granted]
    ZZZ -->|Reject| ZZZZ[Finance Director Approval Denied]
    
    AAAA -->|Approve| AAAAA[Compliance Approval Granted]
    AAAA -->|Reject| BBBBB[Compliance Approval Denied]
    
    BBBB -->|Approve| CCCCC[Operations Approval Granted]
    BBBB -->|Reject| DDDDD[Operations Approval Denied]
    
    CCCC -->|Approve| EEEEE[Product Approval Granted]
    CCCC -->|Reject| FFFFF[Product Approval Denied]
    
    DDDD -->|Approve| GGGGG[Finance Approval Granted]
    DDDD -->|Reject| HHHHH[Finance Approval Denied]
    
    EEEE -->|Approve| IIIII[Customer Service Approval Granted]
    EEEE -->|Reject| JJJJJ[Customer Service Approval Denied]
    
    FFFF -->|Approve| KKKKK[Sales Rep Manager Approval Granted]
    FFFF -->|Reject| LLLLL[Sales Rep Manager Approval Denied]
    
    GGGG -->|Approve| MMMMM[Regional Sales Approval Granted]
    GGGG -->|Reject| NNNNN[Regional Sales Approval Denied]
    
    HHHH -->|Approve| OOOOO[Sales Director Approval Granted]
    HHHH -->|Reject| PPPPP[Sales Director Approval Denied]
    
    IIII -->|Approve| QQQQQ[Operations Supervisor Approval Granted]
    IIII -->|Reject| RRRRR[Operations Supervisor Approval Denied]
    
    JJJJ -->|Approve| SSSSS[Delivery Manager Approval Granted]
    JJJJ -->|Reject| TTTTT[Delivery Manager Approval Denied]
    
    MMMM --> FFF
    PPPP --> GGG
    SSSS --> HHH
    
    KKKK --> UUUUU[Check for Additional Approvals Needed]
    NNNN --> UUUUU
    QQQQ --> UUUUU
    TTTT --> UUUUU
    VVVV --> UUUUU
    YYYY --> UUUUU
    AAAAA --> UUUUU
    CCCCC --> UUUUU
    EEEEE --> UUUUU
    GGGGG --> UUUUU
    IIIII --> UUUUU
    KKKKK --> UUUUU
    MMMMM --> UUUUU
    OOOOO --> UUUUU
    QQQQQ --> UUUUU
    SSSSS --> UUUUU
    
    UUUUU --> VVVVV{All Required Approvals Obtained?}
    VVVVV -->|Yes| WWWWW[Order Fully Approved - Release for Processing]
    VVVVV -->|No| XXXXX[Wait for Additional Approvals]
    
    XXXXX --> YYYYY[Continue Approval Process]
    YYYYY --> B
    
    LLLL --> ZZZZZ[Notify Order Rejection to Submitter]
    OOOO --> ZZZZZ
    RRRR --> ZZZZZ
    UUUU --> ZZZZZ
    WWWW --> ZZZZZ
    ZZZZ --> ZZZZZ
    BBBBB --> ZZZZZ
    DDDDD --> ZZZZZ
    FFFFF --> ZZZZZ
    HHHHH --> ZZZZZ
    JJJJJ --> ZZZZZ
    LLLLL --> ZZZZZ
    NNNNN --> ZZZZZ
    PPPPP --> ZZZZZ
    RRRRR --> ZZZZZ
    TTTTT --> ZZZZZ
    
    ZZZZZ --> AAAAAA[Log Rejection Reason]
    AAAAAA --> BBBBBB[Update Order Status to 'Rejected']
    
    XXXX --> CCCCCC[Request Additional Documentation]
    CCCCCC --> DDDDDD[Wait for Customer Response]
    DDDDDD --> EEEEEE[Review Additional Information]
    EEEEEE --> III
```

## 4. Batch Order Processing Workflow

```mermaid
flowchart TD
    A[User Initiates Batch Processing] --> B{Check Permission: DeliveryBatchProcess}
    B -->|No Permission| C[Show Access Denied]
    B -->|Has Permission| D[Show Batch Processing Options]
    
    D --> E{Batch Processing Type}
    E -->|Order Status Updates| F[Batch Order Status Updates]
    E -->|Delivery Confirmations| G[Batch Delivery Confirmations]
    E -->|Invoice Generation| H[Batch Invoice Generation]
    E -->|Payment Processing| I[Batch Payment Processing]
    E -->|Order Cancellations| J[Batch Order Cancellations]
    
    F --> K[Select Orders for Status Update]
    K --> L{Order Selection Method}
    L -->|Manual Selection| M[User Selects Individual Orders]
    L -->|Filter-Based| N[Apply Filters to Select Orders]
    L -->|Import from File| O[Upload Order List File]
    
    M --> P[Display Order Selection Grid]
    P --> Q[User Checks Orders to Update]
    Q --> R[Select New Status for Selected Orders]
    
    N --> S[Configure Selection Filters]
    S --> T{Filter Criteria}
    T -->|Date Range| U[Set Order Date Range]
    T -->|Customer| V[Select Specific Customers]
    T -->|Current Status| W[Filter by Current Order Status]
    T -->|Order Type| X[Filter by Order Type]
    
    U --> Y[Apply Date Filters]
    V --> Y
    W --> Y
    X --> Y
    Y --> Z[Display Filtered Orders]
    Z --> R
    
    O --> AA[Process Order List File]
    AA --> BB{File Processing}
    BB -->|File Invalid| CC[Show Error: Invalid file format]
    BB -->|Orders Not Found| DD[Show Error: Orders not found in system]
    BB -->|File Valid| EE[Load Orders from File]
    EE --> R
    
    R --> FF[Select Target Status]
    FF --> GG{Status Validation}
    GG -->|Invalid Status Transition| HH[Show Error: Invalid status change]
    GG -->|Valid Status Transition| II[Preview Status Changes]
    
    II --> JJ[Show Batch Update Preview]
    JJ --> KK{User Action}
    KK -->|Cancel Batch| LL[Return to Batch Options]
    KK -->|Modify Selection| MM[Return to Order Selection]
    KK -->|Execute Batch Update| NN[Process Status Updates]
    
    NN --> OO[Update Order Statuses]
    OO --> PP{Update Results}
    PP -->|Some Failures| QQ[Show Partial Success Results]
    PP -->|All Success| RR[Show Complete Success Results]
    PP -->|All Failures| SS[Show Batch Failure Results]
    
    G --> TT[Select Orders for Delivery Confirmation]
    TT --> UU[Apply Delivery Filters]
    UU --> VV[Show Orders Ready for Delivery Confirmation]
    VV --> WW[User Confirms Deliveries]
    WW --> XX[Batch Update to Delivered Status]
    XX --> YY[Update Delivery Dates and Times]
    YY --> ZZ[Generate Delivery Confirmations]
    
    H --> AAA[Select Orders for Invoice Generation]
    AAA --> BBB[Filter Orders Ready for Invoicing]
    BBB --> CCC[Group Orders by Customer]
    CCC --> DDD[Preview Invoice Generation]
    DDD --> EEE{User Action}
    EEE -->|Generate Individual Invoices| FFF[Create Separate Invoice per Order]
    EEE -->|Generate Combined Invoices| GGG[Create Combined Invoices per Customer]
    EEE -->|Cancel| LL
    
    FFF --> HHH[Process Individual Invoice Creation]
    GGG --> III[Process Combined Invoice Creation]
    HHH --> JJJ[Generate Invoice PDFs]
    III --> JJJ
    JJJ --> KKK[Show Invoice Generation Results]
    
    I --> LLL[Select Payments for Batch Processing]
    LLL --> MMM[Configure Payment Processing Options]
    MMM --> NNN{Payment Processing Type}
    NNN -->|Payment Allocation| OOO[Batch Allocate Payments to Invoices]
    NNN -->|Payment Import| PPP[Batch Import Payment Data]
    NNN -->|Payment Export| QQQ[Batch Export Payment Data]
    
    OOO --> RRR[Show Available Payments and Invoices]
    RRR --> SSS[Auto-Match Payments to Invoices]
    SSS --> TTT[Show Allocation Preview]
    TTT --> UUU[Process Payment Allocations]
    
    J --> VVV[Select Orders for Cancellation]
    VVV --> WWW[Show Cancellation Confirmation]
    WWW --> XXX{Cancellation Validation}
    XXX -->|Orders Already Delivered| YYY[Show Error: Cannot cancel delivered orders]
    XXX -->|Orders Being Processed| ZZZ[Show Warning: Orders in process]
    XXX -->|Orders Can Be Cancelled| AAAA[Process Cancellations]
    
    ZZZ --> BBBB{User Choice}
    BBBB -->|Cancel Anyway| CCCC[Force Cancel Processing Orders]
    BBBB -->|Skip Processing Orders| DDDD[Cancel Only Non-Processing Orders]
    
    AAAA --> EEEE[Update Order Statuses to Cancelled]
    CCCC --> EEEE
    DDDD --> EEEE
    EEEE --> FFFF[Release Allocated Inventory]
    FFFF --> GGGG[Update Customer Notifications]
    GGGG --> HHHH[Generate Cancellation Reports]
    
    QQ --> IIII[Show Detailed Results with Errors]
    RR --> JJJJ[Show Success Summary]
    SS --> KKKK[Show Error Details and Retry Options]
    KKK --> LLLL[Show Invoice Summary]
    UUU --> MMMM[Show Payment Allocation Results]
    HHHH --> NNNN[Show Cancellation Summary]
    
    CC --> O
    DD --> O
    HH --> FF
    MM --> K
    YYY --> OOOO[Allow Selection Modification]
    OOOO --> VVV
    
    IIII --> PPPP[Allow Retry Failed Items]
    KKKK --> PPPP
    PPPP --> QQQQ{User Retry Action}
    QQQQ -->|Retry All Failed| RRRR[Retry Failed Operations]
    QQQQ -->|Retry Selected| SSSS[Select Items to Retry]
    QQQQ -->|Cancel Retry| TTTT[Accept Partial Results]
    
    RRRR --> UUUU[Re-process Failed Items]
    SSSS --> VVVV[Re-process Selected Items]
    UUUU --> WWWW[Show Retry Results]
    VVVV --> WWWW
```

## 5. Order Workflow Automation Rules

```mermaid
flowchart TD
    A[Order Status Change Trigger] --> B[Evaluate Automation Rules]
    B --> C{Rule Type Analysis}
    C -->|Status-Based Rule| D[Process Status Change Rules]
    C -->|Time-Based Rule| E[Process Scheduled Rules]
    C -->|Condition-Based Rule| F[Process Conditional Rules]
    C -->|Event-Based Rule| G[Process Event-Driven Rules]
    
    D --> H{Status Change Analysis}
    H -->|Order Created| I[Apply New Order Rules]
    H -->|Order Approved| J[Apply Approval Rules]
    H -->|Order In Process| K[Apply Processing Rules]
    H -->|Order Delivered| L[Apply Delivery Rules]
    H -->|Order Invoiced| M[Apply Invoice Rules]
    H -->|Order Paid| N[Apply Payment Rules]
    
    E --> O{Time-Based Rule Types}
    O -->|Daily Rules| P[Process Daily Automation]
    O -->|Weekly Rules| Q[Process Weekly Automation]
    O -->|Monthly Rules| R[Process Monthly Automation]
    O -->|Recurring Rules| S[Process Recurring Automation]
    
    F --> T{Condition Evaluation}
    T -->|Customer Conditions| U[Evaluate Customer-Based Rules]
    T -->|Product Conditions| V[Evaluate Product-Based Rules]
    T -->|Amount Conditions| W[Evaluate Amount-Based Rules]
    T -->|Date Conditions| X[Evaluate Date-Based Rules]
    
    G --> Y{Event Type Analysis}
    Y -->|External System Event| Z[Process External Integration Rules]
    Y -->|User Action Event| AA[Process User-Triggered Rules]
    Y -->|System Event| BB[Process System-Generated Rules]
    
    I --> CC[Execute New Order Actions]
    CC --> DD{New Order Actions}
    DD -->|Auto-Assign Sales Rep| EE[Assign Sales Representative]
    DD -->|Auto-Set Priority| FF[Set Order Priority Based on Customer]
    DD -->|Auto-Apply Pricing| GG[Apply Customer-Specific Pricing]
    DD -->|Auto-Schedule Delivery| HH[Schedule Delivery Based on Location]
    DD -->|Auto-Send Notifications| II[Send Order Confirmation Notifications]
    
    J --> JJ[Execute Approval Actions]
    JJ --> KK{Approval Actions}
    KK -->|Auto-Release to Processing| LL[Release Order for Processing]
    KK -->|Auto-Allocate Inventory| MM[Allocate Required Inventory]
    KK -->|Auto-Schedule Production| NN[Schedule Production if Needed]
    KK -->|Auto-Update Customer| OO[Notify Customer of Approval]
    
    K --> PP[Execute Processing Actions]
    PP --> QQ{Processing Actions}
    QQ -->|Auto-Create Pick Lists| RR[Generate Picking Documents]
    QQ -->|Auto-Update Inventory| SS[Update Inventory Reservations]
    QQ -->|Auto-Schedule Shipping| TT[Schedule Shipping/Delivery]
    QQ -->|Auto-Generate Labels| UU[Create Shipping Labels]
    
    L --> VV[Execute Delivery Actions]
    VV --> WW{Delivery Actions}
    WW -->|Auto-Update Status| XX[Update Order to Delivered]
    WW -->|Auto-Capture Signatures| YY[Process Delivery Confirmations]
    WW -->|Auto-Release Inventory| ZZ[Release Allocated Inventory]
    WW -->|Auto-Trigger Invoicing| AAA[Initiate Invoice Generation]
    WW -->|Auto-Send Confirmations| BBB[Send Delivery Confirmations]
    
    M --> CCC[Execute Invoice Actions]
    CCC --> DDD{Invoice Actions}
    DDD -->|Auto-Send Invoice| EEE[Email Invoice to Customer]
    DDD -->|Auto-Update Accounting| FFF[Post to Accounting System]
    DDD -->|Auto-Set Payment Terms| GGG[Apply Payment Terms]
    DDD -->|Auto-Schedule Follow-up| HHH[Schedule Payment Follow-up]
    
    N --> III[Execute Payment Actions]
    III --> JJJ{Payment Actions}
    JJJ -->|Auto-Allocate Payment| KKK[Allocate Payment to Invoices]
    JJJ -->|Auto-Update Customer Account| LLL[Update Customer Credit Status]
    JJJ -->|Auto-Generate Receipt| MMM[Generate Payment Receipt]
    JJJ -->|Auto-Close Orders| NNN[Close Fully Paid Orders]
    
    P --> OOO[Execute Daily Automation]
    OOO --> PPP{Daily Automation Tasks}
    PPP -->|Overdue Order Review| QQQ[Review and Flag Overdue Orders]
    PPP -->|Inventory Check| RRR[Check Inventory for Pending Orders]
    PPP -->|Payment Reminder| SSS[Send Payment Reminders]
    PPP -->|Delivery Scheduling| TTT[Auto-Schedule Next Day Deliveries]
    
    Q --> UUU[Execute Weekly Automation]
    UUU --> VVV{Weekly Automation Tasks}
    VVV -->|Recurring Order Processing| WWW[Process Weekly Recurring Orders]
    VVV -->|Customer Statement Generation| XXX[Generate Weekly Statements]
    VVV -->|Performance Reporting| YYY[Generate Performance Reports]
    
    R --> ZZZ[Execute Monthly Automation]
    ZZZ --> AAAA{Monthly Automation Tasks}
    AAAA -->|Commission Processing| BBBB[Calculate Sales Commissions]
    AAAA -->|Customer Aging Reports| CCCC[Generate Aging Reports]
    AAAA -->|Inventory Reconciliation| DDDD[Reconcile Inventory Levels]
    
    U --> EEEE[Evaluate Customer Rules]
    EEEE --> FFFF{Customer-Based Conditions}
    FFFF -->|VIP Customer| GGGG[Apply VIP Processing Rules]
    FFFF -->|New Customer| HHHH[Apply New Customer Rules]
    FFFF -->|Credit Hold Customer| IIII[Apply Credit Hold Rules]
    FFFF -->|High-Value Customer| JJJJ[Apply High-Value Customer Rules]
    
    V --> KKKK[Evaluate Product Rules]
    KKKK --> LLLL{Product-Based Conditions}
    LLLL -->|Controlled Products| MMMM[Apply Regulatory Compliance Rules]
    LLLL -->|High-Value Products| NNNN[Apply Security Rules]
    LLLL -->|Perishable Products| OOOO[Apply Expedited Processing Rules]
    LLLL -->|Custom Products| PPPP[Apply Custom Processing Rules]
    
    W --> QQQQ[Evaluate Amount Rules]
    QQQQ --> RRRR{Amount-Based Conditions}
    RRRR -->|High-Value Orders| SSSS[Apply High-Value Processing Rules]
    RRRR -->|Small Orders| TTTT[Apply Minimum Order Rules]
    RRRR -->|Bulk Orders| UUUU[Apply Bulk Processing Rules]
    
    X --> VVVV[Evaluate Date Rules]
    VVVV --> WWWW{Date-Based Conditions}
    WWWW -->|Rush Orders| XXXX[Apply Expedited Processing Rules]
    WWWW -->|Future Orders| YYYY[Apply Scheduled Processing Rules]
    WWWW -->|Seasonal Orders| ZZZZ[Apply Seasonal Processing Rules]
    
    EE --> AAAAA[Complete Automation Action]
    FF --> AAAAA
    GG --> AAAAA
    HH --> AAAAA
    II --> AAAAA
    LL --> AAAAA
    MM --> AAAAA
    NN --> AAAAA
    OO --> AAAAA
    RR --> AAAAA
    SS --> AAAAA
    TT --> AAAAA
    UU --> AAAAA
    XX --> AAAAA
    YY --> AAAAA
    ZZ --> AAAAA
    AAA --> AAAAA
    BBB --> AAAAA
    EEE --> AAAAA
    FFF --> AAAAA
    GGG --> AAAAA
    HHH --> AAAAA
    KKK --> AAAAA
    LLL --> AAAAA
    MMM --> AAAAA
    NNN --> AAAAA
    QQQ --> AAAAA
    RRR --> AAAAA
    SSS --> AAAAA
    TTT --> AAAAA
    WWW --> AAAAA
    XXX --> AAAAA
    YYY --> AAAAA
    BBBB --> AAAAA
    CCCC --> AAAAA
    DDDD --> AAAAA
    GGGG --> AAAAA
    HHHH --> AAAAA
    IIII --> AAAAA
    JJJJ --> AAAAA
    MMMM --> AAAAA
    NNNN --> AAAAA
    OOOO --> AAAAA
    PPPP --> AAAAA
    SSSS --> AAAAA
    TTTT --> AAAAA
    UUUU --> AAAAA
    XXXX --> AAAAA
    YYYY --> AAAAA
    ZZZZ --> AAAAA
    
    AAAAA --> BBBBB[Log Automation Action]
    BBBBB --> CCCCC[Update Audit Trail]
    CCCCC --> DDDDD[Send Notifications if Required]
    DDDDD --> EEEEE[Complete Automation Cycle]
```

## 6. Advanced Workflow Business Rules Summary

### Recurring Order Rules
- **Schedule Validation**: Recurrence patterns must be logical and achievable
- **Template Requirements**: Base template must contain all required order elements
- **Approval Inheritance**: Recurring orders inherit approval requirements from template
- **Modification Rights**: Only authorized users can modify recurring schedules
- **End Date Management**: System enforces end dates and occurrence limits

### Template Management Rules
- **Ownership**: Templates have owners and sharing permissions
- **Version Control**: Template changes create new versions, old versions retained
- **Usage Tracking**: System tracks template usage for performance analysis
- **Validation**: Templates must pass validation before they can be used
- **Sharing Restrictions**: Sharing permissions controlled by user roles

### Approval Process Rules
- **Hierarchical Structure**: Approvals follow organizational hierarchy
- **Threshold Management**: Approval levels determined by configurable thresholds
- **Escalation Timeouts**: Automatic escalation after configured time periods
- **Override Capabilities**: Higher-level users can override lower-level rejections
- **Audit Requirements**: All approval decisions logged with reasoning

### Batch Processing Rules
- **Size Limitations**: Batch operations limited to prevent system overload
- **Permission Validation**: Users must have permissions for all items in batch
- **Transaction Safety**: Batch operations use database transactions for safety
- **Error Handling**: Individual failures don't stop entire batch processing
- **Recovery Options**: Failed items can be retried individually or in groups

### Automation Rules
- **Trigger Events**: Rules triggered by status changes, time events, or conditions
- **Action Chaining**: Actions can trigger additional automation rules
- **Condition Logic**: Complex conditional logic supported (AND, OR, NOT operations)
- **Exception Handling**: Failed automation actions logged and can be retried
- **Override Controls**: Users can disable automation for specific orders when needed

### Permission Requirements
- **Recurring Orders**: DeliveryRecurringOrderEdit for creation and modification
- **Templates**: DeliveryTemplateManage for template creation and editing
- **Approvals**: Role-based permissions determine approval authority levels
- **Batch Processing**: DeliveryBatchProcess for all batch operations
- **Automation**: DeliveryAutomationManage for rule configuration and management

---

**Next**: Part 6 will cover Admin & Configuration Workflows (Pricing Plans, Settings, User Management)
