# Delivery User Workflow Diagrams - Part 4: Import/Export Workflows

## 1. Order Import Workflow

```mermaid
flowchart TD
    A[User Selects Import Orders] --> B{Check Permission: DeliveryOrderImportExport}
    B -->|No Permission| C[Show Access Denied]
    B -->|Has Permission| D[Show Import File Selection]
    
    D --> E[Select Import Type]
    E --> F{Import Type Options}
    F -->|Excel File| G[Upload Excel File (.xlsx, .xls)]
    F -->|CSV File| H[Upload CSV File (.csv)]
    F -->|Template Download| I[Download Import Template]
    
    I --> J[User Downloads Template]
    J --> K[User Fills Template & Returns to Upload]
    K --> D
    
    G --> L[Process Excel File]
    H --> L
    L --> M{File Validation}
    M -->|File Too Large| N[Show Error: File exceeds size limit]
    M -->|Invalid Format| O[Show Error: Unsupported file format]
    M -->|Cannot Read| P[Show Error: File corrupted or protected]
    M -->|File Valid| Q[Parse File Contents]
    
    Q --> R{Parse Results}
    R -->|Parse Error| S[Show Error: Cannot read file structure]
    R -->|Missing Headers| T[Show Error: Required columns missing]
    R -->|Parse Success| U[Validate Import Data]
    
    U --> V[Process Each Row]
    V --> W{Row Validation}
    W -->|Customer Missing/Invalid| X[Mark Row Error: Invalid customer]
    W -->|Order Date Invalid| Y[Mark Row Error: Invalid date]
    W -->|Product Not Found| Z[Mark Row Error: Product not found]
    W -->|Quantity Invalid| AA[Mark Row Error: Invalid quantity]
    W -->|Price Invalid| BB[Mark Row Error: Invalid price]
    W -->|Required Fields Missing| CC[Mark Row Error: Missing required data]
    W -->|Duplicate Order| DD[Mark Row Warning: Potential duplicate]
    W -->|Row Valid| EE[Mark Row Ready for Import]
    
    X --> FF[Continue to Next Row]
    Y --> FF
    Z --> FF
    AA --> FF
    BB --> FF
    CC --> FF
    DD --> FF
    EE --> FF
    
    FF --> GG{More Rows?}
    GG -->|Yes| V
    GG -->|No| HH[Show Import Preview]
    
    HH --> II[Display Row-by-Row Status]
    II --> JJ[Show Summary: Valid/Invalid/Warning Counts]
    JJ --> KK{User Action}
    KK -->|Cancel Import| LL[Return to File Selection]
    KK -->|Fix Errors| MM[Allow Inline Row Editing]
    KK -->|Import Valid Rows| NN[Proceed with Import]
    KK -->|Download Error Report| OO[Generate Error Report]
    
    MM --> PP[Edit Invalid Row Data]
    PP --> QQ{Re-validate Edited Row}
    QQ -->|Still Invalid| RR[Show Validation Errors]
    QQ -->|Now Valid| SS[Update Row Status]
    SS --> TT{More Errors to Fix?}
    TT -->|Yes| MM
    TT -->|No| HH
    
    OO --> UU[Generate Excel/CSV with Error Details]
    UU --> VV[Allow Download of Error Report]
    VV --> KK
    
    NN --> WW[Begin Import Process]
    WW --> XX[Create Orders from Valid Rows]
    XX --> YY{Order Creation Loop}
    
    YY --> ZZ{Create Individual Order}
    ZZ -->|Customer Validation Failed| AAA[Skip Row - Log Error]
    ZZ -->|Product Validation Failed| BBB[Skip Row - Log Error]
    ZZ -->|Price Calculation Error| CCC[Skip Row - Log Error]
    ZZ -->|Order Creation Error| DDD[Skip Row - Log Error]
    ZZ -->|Order Created Successfully| EEE[Log Success & Continue]
    
    AAA --> FFF[Continue to Next Row]
    BBB --> FFF
    CCC --> FFF
    DDD --> FFF
    EEE --> FFF
    
    FFF --> GGG{More Rows to Process?}
    GGG -->|Yes| YY
    GGG -->|No| HHH[Generate Import Summary]
    
    HHH --> III[Show Final Results]
    III --> JJJ[Display Success/Error Counts]
    JJJ --> KKK[Show Detailed Import Log]
    KKK --> LLL[Allow Download of Import Results]
    
    N --> D
    O --> D
    P --> D
    S --> D
    T --> D
    LL --> D
    RR --> PP
```

## 2. Pack Import Workflow

```mermaid
flowchart TD
    A[User Selects Import Packs] --> B{Check Permission: DeliveryPackImportExport}
    B -->|No Permission| C[Show Access Denied]
    B -->|Has Permission| D[Show Pack Import Options]
    
    D --> E{Pack Import Type}
    E -->|Individual Packs| F[Upload Pack Data File]
    E -->|Pack Templates| G[Upload Pack Template File]
    E -->|Inventory Sync| H[Import from Inventory System]
    
    F --> I[Select Pack Data File]
    I --> J{File Validation}
    J -->|Invalid Format| K[Show Error: Unsupported file format]
    J -->|File Valid| L[Parse Pack Data]
    
    L --> M[Validate Pack Information]
    M --> N{Pack Data Validation}
    N -->|Pack Code Missing| O[Mark Error: Pack code required]
    N -->|Pack Code Duplicate| P[Mark Warning: Pack already exists]
    N -->|Product Mapping Invalid| Q[Mark Error: Product not found]
    N -->|Quantity Invalid| R[Mark Error: Invalid quantity]
    N -->|Price Invalid| S[Mark Error: Invalid price]
    N -->|Customer Assignment Invalid| T[Mark Error: Invalid customer]
    N -->|Valid Pack Data| U[Mark Pack Ready for Import]
    
    G --> V[Process Pack Templates]
    V --> W{Template Validation}
    W -->|Template Structure Invalid| X[Show Error: Invalid template format]
    W -->|Missing Template Data| Y[Show Error: Required template fields missing]
    W -->|Template Valid| Z[Create Pack Definitions from Template]
    
    H --> AA[Connect to Inventory System]
    AA --> BB{Inventory Connection}
    BB -->|Connection Failed| CC[Show Error: Cannot connect to inventory]
    BB -->|Connection Success| DD[Retrieve Inventory Pack Data]
    
    DD --> EE{Inventory Data Retrieval}
    EE -->|No Data Found| FF[Show Message: No pack data in inventory]
    EE -->|Data Retrieved| GG[Process Inventory Pack Data]
    
    GG --> HH[Map Inventory Data to Delivery Packs]
    HH --> II{Mapping Validation}
    II -->|Mapping Errors| JJ[Show Mapping Issues]
    II -->|Mapping Success| U
    
    O --> KK[Continue Processing Next Pack]
    P --> KK
    Q --> KK
    R --> KK
    S --> KK
    T --> KK
    U --> KK
    Z --> KK
    
    KK --> LL{More Packs to Process?}
    LL -->|Yes| M
    LL -->|No| MM[Show Pack Import Preview]
    
    MM --> NN[Display Pack Import Summary]
    NN --> OO{User Action}
    OO -->|Cancel Import| PP[Return to Import Options]
    OO -->|Edit Pack Data| QQ[Allow Pack Editing]
    OO -->|Import Valid Packs| RR[Proceed with Pack Import]
    
    QQ --> SS[Edit Pack Information Inline]
    SS --> TT{Re-validate Pack}
    TT -->|Still Invalid| UU[Show Pack Errors]
    TT -->|Now Valid| VV[Update Pack Status]
    VV --> WW{More Packs to Edit?}
    WW -->|Yes| QQ
    WW -->|No| MM
    
    RR --> XX[Begin Pack Creation Process]
    XX --> YY[Create Pack Records]
    YY --> ZZ{Pack Creation Loop}
    
    ZZ --> AAA{Create Individual Pack}
    AAA -->|Pack Code Conflict| BBB[Skip Pack - Log Conflict]
    AAA -->|Product Assignment Error| CCC[Skip Pack - Log Error]
    AAA -->|Customer Assignment Error| DDD[Skip Pack - Log Error]
    AAA -->|Pack Creation Error| EEE[Skip Pack - Log Error]
    AAA -->|Pack Created Successfully| FFF[Log Success]
    
    BBB --> GGG[Continue to Next Pack]
    CCC --> GGG
    DDD --> GGG
    EEE --> GGG
    FFF --> GGG
    
    GGG --> HHH{More Packs to Create?}
    HHH -->|Yes| ZZ
    HHH -->|No| III[Update Pack Inventory Counts]
    
    III --> JJJ[Generate Pack Import Results]
    JJJ --> KKK[Show Import Summary]
    KKK --> LLL[Display Success/Error Details]
    
    K --> D
    X --> D
    Y --> D
    CC --> D
    FF --> D
    JJ --> MMM[Allow Mapping Correction]
    MMM --> HH
    PP --> D
    UU --> SS
```

## 3. Payment Import Advanced Workflow

```mermaid
flowchart TD
    A[User Selects Advanced Payment Import] --> B{Check Permission: DeliveryPaymentImportExport}
    B -->|No Permission| C[Show Access Denied]
    B -->|Has Permission| D[Show Advanced Import Options]
    
    D --> E{Import Method}
    E -->|File Upload| F[Upload Payment File]
    E -->|Bank Integration| G[Connect to Bank System]
    E -->|ERP Integration| H[Connect to ERP System]
    E -->|Manual Entry Batch| I[Manual Batch Entry Mode]
    
    F --> J[Process Payment File]
    J --> K{File Processing}
    K -->|Standard Format| L[Parse Standard Payment Format]
    K -->|Bank Statement Format| M[Parse Bank Statement]
    K -->|Custom Format| N[Use Custom Parser]
    
    G --> O[Authenticate Bank Connection]
    O --> P{Bank Authentication}
    P -->|Auth Failed| Q[Show Error: Cannot connect to bank]
    P -->|Auth Success| R[Download Bank Transactions]
    
    R --> S[Filter Bank Transactions]
    S --> T{Transaction Filtering}
    T -->|By Date Range| U[Apply Date Filters]
    T -->|By Amount Range| V[Apply Amount Filters]
    T -->|By Reference| W[Apply Reference Filters]
    T -->|All Transactions| X[Process All Available]
    
    H --> Y[Connect to ERP System]
    Y --> Z{ERP Connection}
    Z -->|Connection Failed| AA[Show Error: Cannot connect to ERP]
    Z -->|Connection Success| BB[Retrieve ERP Payment Data]
    
    I --> CC[Show Batch Entry Interface]
    CC --> DD[User Enters Multiple Payments]
    DD --> EE[Validate Each Payment Entry]
    
    L --> FF[Standard Payment Validation]
    M --> GG[Bank Statement Validation]
    N --> HH[Custom Format Validation]
    U --> II[Bank Transaction Validation]
    V --> II
    W --> II
    X --> II
    BB --> JJ[ERP Data Validation]
    EE --> KK[Manual Entry Validation]
    
    FF --> LL[Common Payment Validation Process]
    GG --> LL
    HH --> LL
    II --> LL
    JJ --> LL
    KK --> LL
    
    LL --> MM{Payment Validation Rules}
    MM -->|Customer Matching| NN[Validate Customer Information]
    MM -->|Amount Validation| OO[Validate Payment Amounts]
    MM -->|Date Validation| PP[Validate Payment Dates]
    MM -->|Reference Validation| QQ[Validate Payment References]
    MM -->|Duplicate Detection| RR[Check for Duplicate Payments]
    
    NN --> SS{Customer Match Result}
    SS -->|No Match Found| TT[Mark Error: Customer not found]
    SS -->|Multiple Matches| UU[Mark Warning: Multiple customers found]
    SS -->|Single Match| VV[Accept Customer Match]
    
    OO --> WW{Amount Validation Result}
    WW -->|Amount Zero/Negative| XX[Mark Error: Invalid amount]
    WW -->|Amount Too Large| YY[Mark Warning: Unusually large amount]
    WW -->|Amount Valid| ZZ[Accept Payment Amount]
    
    PP --> AAA{Date Validation Result}
    AAA -->|Date Invalid Format| BBB[Mark Error: Invalid date format]
    AAA -->|Date in Locked Period| CCC[Mark Error: Date in closed period]
    AAA -->|Future Date| DDD[Mark Warning: Future payment date]
    AAA -->|Date Valid| EEE[Accept Payment Date]
    
    QQ --> FFF{Reference Validation}
    FFF -->|Reference Missing| GGG[Mark Warning: Missing reference]
    FFF -->|Reference Format Invalid| HHH[Mark Warning: Invalid reference format]
    FFF -->|Reference Valid| III[Accept Payment Reference]
    
    RR --> JJJ{Duplicate Check Result}
    JJJ -->|Exact Duplicate Found| KKK[Mark Error: Duplicate payment exists]
    JJJ -->|Similar Payment Found| LLL[Mark Warning: Similar payment exists]
    JJJ -->|No Duplicate| MMM[Accept as Unique Payment]
    
    TT --> NNN[Continue to Next Payment]
    UU --> NNN
    VV --> NNN
    XX --> NNN
    YY --> NNN
    ZZ --> NNN
    BBB --> NNN
    CCC --> NNN
    DDD --> NNN
    EEE --> NNN
    GGG --> NNN
    HHH --> NNN
    III --> NNN
    KKK --> NNN
    LLL --> NNN
    MMM --> NNN
    
    NNN --> OOO{More Payments to Validate?}
    OOO -->|Yes| MM
    OOO -->|No| PPP[Show Import Validation Summary]
    
    PPP --> QQQ[Display Payment Import Preview]
    QQQ --> RRR{User Action}
    RRR -->|Cancel Import| SSS[Return to Import Options]
    RRR -->|Fix Validation Issues| TTT[Edit Invalid Payments]
    RRR -->|Import Valid Payments| UUU[Proceed with Import]
    RRR -->|Auto-Fix Where Possible| VVV[Apply Automatic Fixes]
    
    TTT --> WWW[Edit Payment Data Inline]
    WWW --> XXX{Re-validate Edited Payment}
    XXX -->|Still Invalid| YYY[Show Remaining Errors]
    XXX -->|Now Valid| ZZZ[Update Payment Status]
    
    VVV --> AAAA[Apply Customer Name Matching]
    AAAA --> BBBB[Apply Date Format Corrections]
    BBBB --> CCCC[Apply Amount Format Corrections]
    CCCC --> DDDD[Re-validate After Auto-Fix]
    DDDD --> PPP
    
    UUU --> EEEE[Begin Payment Import Process]
    EEEE --> FFFF[Create Payment Records with Invoice Allocation]
    
    Q --> D
    AA --> D
    SSS --> D
    YYY --> WWW
```

## 4. Delivery Data Export Workflow

```mermaid
flowchart TD
    A[User Selects Data Export] --> B{Check Permission: DeliveryExport}
    B -->|No Permission| C[Show Access Denied]
    B -->|Has Permission| D[Show Export Type Selection]
    
    D --> E{Export Type}
    E -->|Orders Export| F[Configure Order Export]
    E -->|Payments Export| G[Configure Payment Export]
    E -->|Invoices Export| H[Configure Invoice Export]
    E -->|Packs Export| I[Configure Pack Export]
    E -->|Customers Export| J[Configure Customer Export]
    E -->|Comprehensive Report| K[Configure Full Data Export]
    
    F --> L[Set Order Export Filters]
    L --> M{Order Filter Options}
    M -->|Date Range| N[Select Order Date Range]
    M -->|Customer Selection| O[Select Specific Customers]
    M -->|Order Status| P[Select Order Statuses]
    M -->|Order Type| Q[Select Order Types]
    M -->|Amount Range| R[Set Order Amount Range]
    
    G --> S[Set Payment Export Filters]
    S --> T{Payment Filter Options}
    T -->|Payment Date Range| U[Select Payment Date Range]
    T -->|Customer Selection| V[Select Specific Customers]
    T -->|Payment Status| W[Select Payment Statuses]
    T -->|Payment Method| X[Select Payment Methods]
    T -->|Amount Range| Y[Set Payment Amount Range]
    
    H --> Z[Set Invoice Export Filters]
    Z --> AA{Invoice Filter Options}
    AA -->|Invoice Date Range| BB[Select Invoice Date Range]
    AA -->|Customer Selection| CC[Select Specific Customers]
    AA -->|Invoice Status| DD[Select Invoice Statuses]
    AA -->|Invoice Type| EE[Select Invoice Types]
    
    I --> FF[Set Pack Export Filters]
    J --> GG[Set Customer Export Filters]
    K --> HH[Set Comprehensive Export Options]
    
    N --> II[Apply Order Filters]
    O --> II
    P --> II
    Q --> II
    R --> II
    
    U --> JJ[Apply Payment Filters]
    V --> JJ
    W --> JJ
    X --> JJ
    Y --> JJ
    
    BB --> KK[Apply Invoice Filters]
    CC --> KK
    DD --> KK
    EE --> KK
    
    FF --> LL[Apply Pack Filters]
    GG --> MM[Apply Customer Filters]
    HH --> NN[Apply Comprehensive Filters]
    
    II --> OO[Query Order Data]
    JJ --> PP[Query Payment Data]
    KK --> QQ[Query Invoice Data]
    LL --> RR[Query Pack Data]
    MM --> SS[Query Customer Data]
    NN --> TT[Query All Data Types]
    
    OO --> UU{Order Data Results}
    PP --> VV{Payment Data Results}
    QQ --> WW{Invoice Data Results}
    RR --> XX{Pack Data Results}
    SS --> YY{Customer Data Results}
    TT --> ZZ{Comprehensive Data Results}
    
    UU -->|No Data| AAA[Show Message: No orders match criteria]
    UU -->|Data Found| BBB[Prepare Order Export]
    
    VV -->|No Data| CCC[Show Message: No payments match criteria]
    VV -->|Data Found| DDD[Prepare Payment Export]
    
    WW -->|No Data| EEE[Show Message: No invoices match criteria]
    WW -->|Data Found| FFF[Prepare Invoice Export]
    
    XX -->|No Data| GGG[Show Message: No packs match criteria]
    XX -->|Data Found| HHH[Prepare Pack Export]
    
    YY -->|No Data| III[Show Message: No customers match criteria]
    YY -->|Data Found| JJJ[Prepare Customer Export]
    
    ZZ -->|No Data| KKK[Show Message: No data matches criteria]
    ZZ -->|Data Found| LLL[Prepare Comprehensive Export]
    
    BBB --> MMM[Generate Order Export File]
    DDD --> NNN[Generate Payment Export File]
    FFF --> OOO[Generate Invoice Export File]
    HHH --> PPP[Generate Pack Export File]
    JJJ --> QQQ[Generate Customer Export File]
    LLL --> RRR[Generate Comprehensive Export File]
    
    MMM --> SSS{Order Export Generation}
    NNN --> TTT{Payment Export Generation}
    OOO --> UUU{Invoice Export Generation}
    PPP --> VVV{Pack Export Generation}
    QQQ --> WWW{Customer Export Generation}
    RRR --> XXX{Comprehensive Export Generation}
    
    SSS -->|Generation Error| YYY[Show Error: Cannot create order export]
    SSS -->|Generation Success| ZZZ[Order Export Ready]
    
    TTT -->|Generation Error| AAAA[Show Error: Cannot create payment export]
    TTT -->|Generation Success| BBBB[Payment Export Ready]
    
    UUU -->|Generation Error| CCCC[Show Error: Cannot create invoice export]
    UUU -->|Generation Success| DDDD[Invoice Export Ready]
    
    VVV -->|Generation Error| EEEE[Show Error: Cannot create pack export]
    VVV -->|Generation Success| FFFF[Pack Export Ready]
    
    WWW -->|Generation Error| GGGG[Show Error: Cannot create customer export]
    WWW -->|Generation Success| HHHH[Customer Export Ready]
    
    XXX -->|Generation Error| IIII[Show Error: Cannot create comprehensive export]
    XXX -->|Generation Success| JJJJ[Comprehensive Export Ready]
    
    ZZZ --> KKKK[Offer Export Download]
    BBBB --> KKKK
    DDDD --> KKKK
    FFFF --> KKKK
    HHHH --> KKKK
    JJJJ --> KKKK
    
    KKKK --> LLLL{User Download Action}
    LLLL -->|Download| MMMM[Start File Download]
    LLLL -->|Cancel| NNNN[Return to Export Options]
    LLLL -->|Email Export| OOOO[Email Export File to User]
    
    MMMM --> PPPP{Download Result}
    PPPP -->|Download Success| QQQQ[Show Download Success]
    PPPP -->|Download Error| RRRR[Show Download Error]
    
    OOOO --> SSSS{Email Result}
    SSSS -->|Email Success| TTTT[Show Email Success]
    SSSS -->|Email Error| UUUU[Show Email Error]
    
    AAA --> VVVV[Allow Filter Adjustment]
    CCC --> VVVV
    EEE --> VVVV
    GGG --> VVVV
    III --> VVVV
    KKK --> VVVV
    VVVV --> D
    
    YYY --> WWWW[Allow Retry]
    AAAA --> WWWW
    CCCC --> WWWW
    EEEE --> WWWW
    GGGG --> WWWW
    IIII --> WWWW
    WWWW --> D
    
    NNNN --> D
    RRRR --> XXXX[Allow Retry Download]
    UUUU --> XXXX
    XXXX --> KKKK
```

## 5. Import Template Management Workflow

```mermaid
flowchart TD
    A[User Accesses Import Templates] --> B{Check Permission: DeliveryTemplateManage}
    B -->|No Permission| C[Show Access Denied]
    B -->|Has Permission| D[Show Template Management Screen]
    
    D --> E[Display Available Templates]
    E --> F{Template Actions}
    F -->|Download Template| G[Select Template Type]
    F -->|Create Template| H[Create New Template]
    F -->|Modify Template| I[Edit Existing Template]
    F -->|Delete Template| J[Delete Template]
    
    G --> K{Template Type Selection}
    K -->|Order Import Template| L[Generate Order Template]
    K -->|Payment Import Template| M[Generate Payment Template]
    K -->|Pack Import Template| N[Generate Pack Template]
    K -->|Customer Import Template| O[Generate Customer Template]
    
    L --> P[Create Excel Template with Order Fields]
    M --> Q[Create Excel Template with Payment Fields]
    N --> R[Create Excel Template with Pack Fields]
    O --> S[Create Excel Template with Customer Fields]
    
    P --> T[Add Data Validation Rules]
    Q --> T
    R --> T
    S --> T
    
    T --> U[Add Example Data Rows]
    U --> V[Add Field Descriptions]
    V --> W[Generate Template File]
    W --> X[Offer Template Download]
    
    H --> Y[Template Creation Wizard]
    Y --> Z[Select Base Template Type]
    Z --> AA[Customize Template Fields]
    AA --> BB{Field Customization}
    BB -->|Add Fields| CC[Add Custom Fields]
    BB -->|Remove Fields| DD[Remove Unwanted Fields]
    BB -->|Modify Validation| EE[Modify Field Validation Rules]
    BB -->|Reorder Fields| FF[Change Field Order]
    
    CC --> GG[Configure New Field Properties]
    GG --> HH{Field Type}
    HH -->|Text Field| II[Set Text Validation Rules]
    HH -->|Numeric Field| JJ[Set Numeric Validation Rules]
    HH -->|Date Field| KK[Set Date Validation Rules]
    HH -->|Lookup Field| LL[Set Lookup Validation Rules]
    
    II --> MM[Save Field Configuration]
    JJ --> MM
    KK --> MM
    LL --> MM
    
    DD --> NN[Remove Selected Fields]
    EE --> OO[Update Field Validation]
    FF --> PP[Reorder Field Sequence]
    
    MM --> QQ[Update Template Definition]
    NN --> QQ
    OO --> QQ
    PP --> QQ
    
    QQ --> RR{More Customization?}
    RR -->|Yes| BB
    RR -->|No| SS[Finalize Template]
    
    SS --> TT[Generate Custom Template]
    TT --> UU[Save Template Configuration]
    UU --> VV[Offer Template Download]
    
    I --> WW[Load Existing Template]
    WW --> XX[Show Current Template Structure]
    XX --> YY{Template Modification}
    YY -->|Edit Field Properties| ZZ[Modify Field Settings]
    YY -->|Add/Remove Fields| AAA[Change Template Structure]
    YY -->|Update Validation| BBB[Update Validation Rules]
    YY -->|Change Examples| CCC[Update Example Data]
    
    ZZ --> DDD[Apply Field Changes]
    AAA --> EEE[Apply Structure Changes]
    BBB --> FFF[Apply Validation Changes]
    CCC --> GGG[Apply Example Changes]
    
    DDD --> HHH[Save Template Updates]
    EEE --> HHH
    FFF --> HHH
    GGG --> HHH
    
    HHH --> III{Save Result}
    III -->|Save Error| JJJ[Show Error: Cannot save template]
    III -->|Save Success| KKK[Show Success & Offer Download]
    
    J --> LLL[Show Delete Confirmation]
    LLL --> MMM{User Confirmation}
    MMM -->|Cancel Delete| D
    MMM -->|Confirm Delete| NNN[Delete Template]
    
    NNN --> OOO{Delete Result}
    OOO -->|Delete Error| PPP[Show Error: Cannot delete template]
    OOO -->|Delete Success| QQQ[Show Success & Refresh List]
    
    X --> RRR{Download Action}
    VV --> RRR
    KKK --> RRR
    RRR -->|Download| SSS[Start Template Download]
    RRR -->|Cancel| D
    
    SSS --> TTT{Download Result}
    TTT -->|Success| UUU[Show Download Success]
    TTT -->|Error| VVV[Show Download Error]
    
    JJJ --> WW
    PPP --> D
    VVV --> WWW[Allow Retry Download]
    WWW --> RRR
```

## 6. Import/Export Business Rules Summary

### File Processing Rules
- **File Size Limits**: Maximum file size enforced to prevent system overload
- **Format Support**: Excel (.xlsx, .xls), CSV (.csv) formats supported
- **Encoding**: UTF-8 encoding preferred, automatic detection attempted
- **Header Requirements**: Column headers must match expected field names

### Data Validation Rules
- **Required Fields**: Customer, dates, amounts typically required
- **Data Types**: Strict type checking (dates, numbers, text)
- **Business Logic**: Customer existence, product availability, date ranges
- **Duplicate Detection**: Multiple algorithms for duplicate identification

### Import Processing Rules
- **Batch Processing**: Large imports processed in batches to prevent timeouts
- **Transaction Safety**: Failed rows don't affect successful rows
- **Rollback Capability**: Critical errors can trigger full import rollback
- **Audit Trail**: All import activities logged with user and timestamp

### Export Rules
- **Data Security**: Only authorized data included based on user permissions
- **Format Options**: Multiple export formats available (Excel, CSV, PDF)
- **Size Limitations**: Large exports may be split into multiple files
- **Historical Data**: Export capability includes historical/archived data

### Template Management Rules
- **Standard Templates**: System-provided templates with required fields
- **Custom Templates**: User-customizable templates with validation rules
- **Version Control**: Template changes tracked and versioned
- **Sharing**: Templates can be shared across users with appropriate permissions

### Permission Requirements
- **Import**: Specific permissions for each import type (Order, Payment, Pack)
- **Export**: DeliveryExport permission with data type restrictions
- **Template Management**: DeliveryTemplateManage for template creation/editing
- **Admin Functions**: Enhanced permissions for system-wide import/export settings

---

**Next**: Part 5 will cover Advanced Workflows (Recurring Orders, Templates, Approval Processes)
