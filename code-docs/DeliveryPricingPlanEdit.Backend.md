# DeliveryPricingPlanEdit Backend - Complete Functionality Documentation

## Overview

The DeliveryPricingPlanEditFeature is a comprehensive backend system for managing delivery pricing plans in the Cantaloupe Aeon platform. This feature provides a complete CRUD (Create, Read, Update, Delete) interface for managing complex pricing structures with hierarchical inheritance, pack-specific rules, item category rules, and bulk import/export capabilities.

## Table of Contents

1. [Architecture Overview](#architecture-overview)
2. [Core Components](#core-components)
3. [Data Model](#data-model)
4. [Functional Workflows](#functional-workflows)
5. [API Endpoints](#api-endpoints)
6. [Security & Authorization](#security--authorization)
7. [Business Rules & Validation](#business-rules--validation)
8. [Import/Export System](#importexport-system)
9. [Integration Points](#integration-points)
10. [Error Handling](#error-handling)
11. [Performance Considerations](#performance-considerations)

---

## Architecture Overview

### System Architecture
The DeliveryPricingPlanEditFeature follows a layered architecture pattern:

```
┌─────────────────────────────────────────────────────────────┐
│                    Presentation Layer                       │
│  ┌─────────────────┐  ┌─────────────────┐  ┌──────────────┐ │
│  │   Controllers   │  │     Views       │  │   Models     │ │
│  └─────────────────┘  └─────────────────┘  └──────────────┘ │
├─────────────────────────────────────────────────────────────┤
│                    Business Logic Layer                     │
│  ┌─────────────────┐  ┌─────────────────┐  ┌──────────────┐ │
│  │   Validation    │  │   Repositories  │  │   Managers   │ │
│  └─────────────────┘  └─────────────────┘  └──────────────┘ │
├─────────────────────────────────────────────────────────────┤
│                     Data Access Layer                       │
│  ┌─────────────────┐  ┌─────────────────┐  ┌──────────────┐ │
│  │    Entities     │  │   Data Access   │  │   Database   │ │
│  └─────────────────┘  └─────────────────┘  └──────────────┘ │
└─────────────────────────────────────────────────────────────┘
```

### Directory Structure
```
DeliveryPricingPlanEditFeature/
├── Controllers/
│   ├── DeliveryPricingPlanEditController.cs (Main Controller)
│   ├── DeliveryPricingPlanEditController.ImportExport.cs (Import/Export Logic)
│   └── DeliveryPricingPlanEditController.Validation.cs (Validation Logic)
├── Models/
│   ├── Core Models/
│   │   ├── EditInitialDataModel.cs
│   │   ├── SavePricingPlanRequestModel.cs
│   │   └── EditRoutingModel.cs
│   ├── Rule Models/
│   │   ├── BaseRuleModel.cs
│   │   ├── BaseSaveRuleModel.cs
│   │   ├── PackRuleModel.cs
│   │   ├── SavePackRuleModel.cs
│   │   ├── ItemCategoryRuleModel.cs
│   │   └── SaveItemCategoryRuleModel.cs
│   ├── Hierarchy Models/
│   │   ├── BaseInheritedPricingPlanModel.cs
│   │   ├── ParentPricingPlanModel.cs
│   │   └── DescendantPricingPlanModel.cs
│   ├── Import/Export Models/
│   │   ├── ExcelImportRequestModel.cs
│   │   ├── ExcelImportResponse.cs
│   │   ├── ExcelExportRequestModel.cs
│   │   └── ExcelExportPackRuleModel.cs
│   └── Supporting Models/
│       ├── ItemModel.cs
│       ├── PackModel.cs
│       ├── SearchItemRow.cs
│       └── BranchCostModel.cs
├── Views/
│   ├── Index.cshtml (Main Edit View)
│   ├── DeleteDialog.cshtml
│   └── ExcelImportDialog.cshtml
├── Data/
│   └── Repository.cs (Data Access Layer)
└── Resources/
    ├── DeliveryPricingPlanLocalizedResources.cs
    └── DeliveryPricingPlanEditServerLocalizedResources.cs
```

---

## Core Components

### 1. DeliveryPricingPlanEditController

**Purpose**: Main controller handling all CRUD operations and UI interactions

**Key Responsibilities**:
- Pricing plan creation, editing, and deletion
- Data validation and business rule enforcement
- UI state management and routing
- Integration with import/export functionality

**Main Actions**:

#### Edit Action
```csharp
[Authorize(Roles = PermissionNames.AeonDeliveryPricingPlanEditPage)]
public ActionResult Edit(EditRoutingModel routingModel)
```
- **Purpose**: Displays the edit form for existing pricing plans or creation form for new plans
- **Security**: Requires edit permissions
- **Validation**: Checks creation permissions for new plans
- **Flow**: 
  1. Validates user permissions
  2. Determines if creating new or editing existing
  3. Routes to appropriate edit view

#### Detail Action
```csharp
public ViewResult Detail(EditRoutingModel routingModel)
```
- **Purpose**: Read-only view of pricing plan details
- **Security**: Requires detail view permissions
- **Flow**: Renders pricing plan in read-only mode

#### History Action
```csharp
public ViewResult History(HistoryRoutingModel routingModel)
```
- **Purpose**: View historical versions of pricing plans
- **Security**: Read-only access
- **Flow**: Displays specific historical version based on history ID

#### EditInitialData Action
```csharp
[HttpPost]
public JsonResult EditInitialData(EditInitialDataRoutingModel routingModel)
```
- **Purpose**: Provides initial data for the edit form
- **Returns**: JSON object containing all necessary data for UI
- **Components Loaded**:
  - Current pricing plan data
  - Parent pricing plan options
  - Pack and item category data
  - Permission-based UI elements
  - Historical information

### 2. Repository Pattern

**Purpose**: Centralized data access for all pricing plan operations

**Key Methods**:
- `LoadItemByIdMap()`: Item lookup optimization
- `LoadPacks()`: Available pack configurations
- `LoadItemCategoryByIdMap()`: Item category mappings
- `LoadParentPricingPlans()`: Hierarchical plan data
- `LoadDescendantPricingPlans()`: Child plan relationships
- `LoadHistories()`: Historical version tracking

### 3. Model Architecture

#### Core Models

**EditInitialDataModel**: Central model for edit operations
```csharp
public class EditInitialDataModel
{
    public int? DeliveryPricingPlanId { get; set; }
    public string Name { get; set; }
    public int? ParentDeliveryPricingPlanId { get; set; }
    public string Description { get; set; }
    public decimal CostPlusInPercentage { get; set; }
    public DeliveryPricingPlanPricingRuleType PricingRuleType { get; set; }
    public decimal ParentPlusInPercentage { get; set; }
    public decimal? ParentPlusPrice { get; set; }
    public bool IsReadOnly { get; set; }
    // ... additional properties
}
```

**SavePricingPlanRequestModel**: Request model for save operations
```csharp
public class SavePricingPlanRequestModel
{
    public int? DeliveryPricingPlanId { get; set; }
    public ValidatableValue<string> Name { get; set; }
    public ValidatableValue<int?> ParentDeliveryPricingPlanId { get; set; }
    public string Description { get; set; }
    public decimal CostPlusInPercentage { get; set; }
    public List<SavePackRuleModel> PackRules { get; set; }
    public List<SaveItemCategoryRuleModel> ItemCategoryRules { get; set; }
    // ... additional properties
}
```

---

## Data Model

### Database Entities

#### DeliveryPricingPlan (Main Entity)
```sql
Table: DeliveryPricingPlan
- DeliveryPricingPlanId (PK, Identity)
- Name (NVARCHAR, Unique)
- Description (NVARCHAR)
- ParentDeliveryPricingPlanId (FK, Self-Reference)
- CostPlusRate (DECIMAL)
- PricingRuleType (INT, Enum)
- ParentPlusRate (DECIMAL)
- ParentPlusPrice (DECIMAL)
- PackFilterType (INT, Enum)
- CreatedUtcDateTime (DATETIME2)
- CreatedByUserId (INT, FK)
```

#### DeliveryPricingPlanHistory (Versioning)
```sql
Table: DeliveryPricingPlanHistory
- DeliveryPricingPlanHistoryId (PK, Identity)
- DeliveryPricingPlanId (FK)
- StartUtcDateTime (DATETIME2)
- EndUtcDateTime (DATETIME2)
- Name (NVARCHAR)
- Description (NVARCHAR)
- ParentPricingPlanId (FK)
- CostPlusRate (DECIMAL)
- PricingRuleType (INT)
- ParentPlusRate (DECIMAL)
- ParentPlusPrice (DECIMAL)
- PackFilterType (INT)
- Level (INT) -- Inheritance depth
- CreatedUtcDateTime (DATETIME2)
- CreatedByUserId (INT, FK)
```

#### DeliveryPricingPlanPackRuleHistory (Pack-Specific Rules)
```sql
Table: DeliveryPricingPlanPackRuleHistory
- DeliveryPricingPlanPackRuleHistoryId (PK, Identity)
- DeliveryPricingPlanId (FK)
- PackId (FK)
- ItemId (FK)
- Price (DECIMAL, Optional)
- CostPlusInPercentage (DECIMAL, Optional)
- StartUtcDateTime (DATETIME2)
- EndUtcDateTime (DATETIME2)
- CreatedUtcDateTime (DATETIME2)
- CreatedByUserId (INT, FK)
```

#### DeliveryPricingPlanItemCategoryRuleHistory (Category Rules)
```sql
Table: DeliveryPricingPlanItemCategoryRuleHistory
- DeliveryPricingPlanItemCategoryRuleHistoryId (PK, Identity)
- DeliveryPricingPlanId (FK)
- ItemCategoryId (FK)
- ItemCategoryRulePackType (INT, Enum)
- DefaultPackTypeId (FK, Optional)
- Price (DECIMAL, Optional)
- CostPlusInPercentage (DECIMAL, Optional)
- StartUtcDateTime (DATETIME2)
- EndUtcDateTime (DATETIME2)
- CreatedUtcDateTime (DATETIME2)
- CreatedByUserId (INT, FK)
```

### Entity Relationships

```
DeliveryPricingPlan (1) ←→ (0..1) DeliveryPricingPlan (Parent-Child)
DeliveryPricingPlan (1) ←→ (0..*) DeliveryPricingPlanHistory
DeliveryPricingPlan (1) ←→ (0..*) DeliveryPricingPlanPackRuleHistory
DeliveryPricingPlan (1) ←→ (0..*) DeliveryPricingPlanItemCategoryRuleHistory
DeliveryPricingPlan (1) ←→ (0..*) Customer (Assignment)
DeliveryPricingPlan (1) ←→ (0..*) Location (Assignment)
DeliveryPricingPlan (1) ←→ (0..*) Machine (Assignment)
```

---

## Functional Workflows

### 1. Create New Pricing Plan Workflow

```mermaid
sequenceDiagram
    participant U as User
    participant C as Controller
    participant V as Validation
    participant R as Repository
    participant DB as Database

    U->>C: Request new pricing plan form
    C->>C: Check create permissions
    C->>R: Load parent plan options
    C->>R: Load pack and category data
    C->>U: Return edit form with defaults
    
    U->>C: Submit new pricing plan data
    C->>V: Validate business rules
    V->>V: Check name uniqueness
    V->>V: Validate hierarchy rules
    V->>C: Return validation results
    
    alt Validation Success
        C->>DB: Save pricing plan
        C->>DB: Create history record
        C->>U: Redirect to detail view
    else Validation Failure
        C->>U: Return validation errors
    end
```

### 2. Edit Existing Pricing Plan Workflow

```mermaid
sequenceDiagram
    participant U as User
    participant C as Controller
    participant R as Repository
    participant DB as Database

    U->>C: Request edit for plan ID
    C->>C: Check edit permissions
    C->>R: Load pricing plan data
    C->>R: Load effective rules at timestamp
    C->>R: Load inheritance hierarchy
    C->>R: Load assigned entities
    C->>U: Return populated edit form
    
    U->>C: Submit changes
    C->>C: Validate concurrency (timestamp check)
    C->>C: Validate business rules
    
    alt Valid Changes
        C->>DB: Update pricing plan
        C->>DB: End current history record
        C->>DB: Create new history record
        C->>DB: Update rule histories
        C->>U: Success response
    else Validation Errors
        C->>U: Return error details
    end
```

### 3. Pricing Plan Deletion Workflow

```mermaid
sequenceDiagram
    participant U as User
    participant C as Controller
    participant V as Validation
    participant DB as Database

    U->>C: Request delete plan
    C->>C: Check delete permissions
    C->>V: Check for dependencies
    V->>DB: Query assigned customers
    V->>DB: Query assigned locations
    V->>DB: Query assigned machines
    V->>DB: Query child plans
    
    alt Has Dependencies
        V->>C: Return dependency error
        C->>U: Show dependency warning
    else No Dependencies
        C->>U: Show confirmation dialog
        U->>C: Confirm deletion
        C->>DB: Soft delete pricing plan
        C->>DB: End all active histories
        C->>U: Redirect to list view
    end
```

### 4. Hierarchical Inheritance Workflow

```mermaid
flowchart TD
    A[Load Pricing Plan] --> B{Has Parent?}
    B -->|Yes| C[Load Parent Plan]
    B -->|No| D[Use Direct Rules Only]
    
    C --> E{Parent Has Rules?}
    E -->|Yes| F[Inherit Parent Rules]
    E -->|No| G[Check Grandparent]
    
    F --> H[Apply Local Overrides]
    G --> I{Has Grandparent?}
    I -->|Yes| J[Continue Up Chain]
    I -->|No| K[Use Defaults]
    
    H --> L[Calculate Final Prices]
    J --> F
    K --> L
    D --> L
    
    L --> M[Return Effective Rules]
```

---

## API Endpoints

### Core Pricing Plan Operations

#### GET /DeliveryPricingPlan/Edit/{id?}
- **Purpose**: Display edit form for pricing plan
- **Parameters**: 
  - `id` (optional): Pricing plan ID (null for new)
- **Returns**: HTML view with edit form
- **Permissions**: `AeonDeliveryPricingPlanEditPage` or `AeonDeliveryPricingPlanCreate`

#### POST /DeliveryPricingPlan/EditInitialData
- **Purpose**: Load initial data for edit form
- **Request**: `EditInitialDataRoutingModel`
- **Returns**: JSON with complete form data
- **Includes**:
  - Pricing plan details
  - Parent plan options
  - Pack and category data
  - Permission flags
  - Historical information

#### POST /DeliveryPricingPlan/SavePricingPlan
- **Purpose**: Save pricing plan changes
- **Request**: `SavePricingPlanRequestModel`
- **Returns**: JSON result with validation status
- **Permissions**: `AeonDeliveryPricingPlanEditPage`

#### GET /DeliveryPricingPlan/Detail/{id}
- **Purpose**: Display read-only pricing plan details
- **Parameters**: `id`: Pricing plan ID
- **Returns**: HTML view with plan details
- **Permissions**: `AeonDeliveryPricingPlanDetailPage`

#### GET /DeliveryPricingPlan/History/{historyId}
- **Purpose**: Display historical version of pricing plan
- **Parameters**: `historyId`: History record ID
- **Returns**: HTML view with historical data
- **Permissions**: `AeonDeliveryPricingPlanDetailPage`

### Search and Lookup Operations

#### POST /DeliveryPricingPlan/SearchItems
- **Purpose**: Search for items to add pack rules
- **Request**: Search criteria
- **Returns**: JSON array of matching items
- **Used By**: Pack rule creation interface

#### POST /DeliveryPricingPlan/SearchItemCategories
- **Purpose**: Search for item categories
- **Request**: Search criteria
- **Returns**: JSON array of matching categories
- **Used By**: Category rule creation interface

#### POST /DeliveryPricingPlan/ParentPricingPlan
- **Purpose**: Get available parent pricing plans
- **Returns**: JSON array of valid parent options
- **Excludes**: Current plan and descendants (prevents cycles)

### Import/Export Operations

#### POST /DeliveryPricingPlan/ExcelImport
- **Purpose**: Import pricing plans from Excel file
- **Request**: `ExcelImportRequestModel` with file data
- **Returns**: `ExcelImportResponse` with results
- **Permissions**: `AeonDeliveryPricingPlanEditPage`

#### GET /DeliveryPricingPlan/InitializeExcelExport
- **Purpose**: Initialize Excel export process
- **Request**: `ExcelExportRequestModel`
- **Returns**: Export token for download
- **Permissions**: `AeonDeliveryPricingPlanDetailPage`

#### GET /DeliveryPricingPlan/ExcelExport/{token}
- **Purpose**: Download Excel export file
- **Parameters**: `token`: Export token from initialization
- **Returns**: Excel file download
- **Permissions**: `AeonDeliveryPricingPlanDetailPage`

#### GET /DeliveryPricingPlan/DownloadExcelImportTemplate
- **Purpose**: Download template for Excel import
- **Returns**: Excel template file
- **Permissions**: `AeonDeliveryPricingPlanEditPage`

### Delete Operations

#### POST /DeliveryPricingPlan/Delete
- **Purpose**: Delete pricing plan
- **Request**: `DeleteRequestModel`
- **Returns**: JSON result with success/error status
- **Permissions**: `AeonDeliveryPricingPlanDelete`

---

## Security & Authorization

### Permission Levels

#### AeonDeliveryPricingPlanDetailPage
- **Scope**: Read-only access to pricing plan details
- **Allows**:
  - View pricing plan details
  - View historical versions
  - Export to Excel

#### AeonDeliveryPricingPlanEditPage
- **Scope**: Full edit access to pricing plans
- **Allows**:
  - Create new pricing plans
  - Edit existing pricing plans
  - Import from Excel
  - All detail page permissions

#### AeonDeliveryPricingPlanCreate
- **Scope**: Create new pricing plans only
- **Allows**:
  - Create new pricing plans
  - Does not include edit or delete permissions

#### AeonDeliveryPricingPlanDelete
- **Scope**: Delete pricing plans
- **Allows**:
  - Delete pricing plans (with dependency checks)
  - Requires separate permission for safety

#### AeonDeliveryPricingPlanListPage
- **Scope**: Access to pricing plan list view
- **Allows**:
  - View list of all pricing plans
  - Navigation to detail/edit pages

### Data Access Security

#### Operator Isolation
- All data operations are scoped to the current user's operator
- Cross-operator data access is prevented at the database level
- Connection strings are operator-specific

#### User Context
- All operations track the creating/modifying user
- Audit trail includes user identification
- User permissions are validated on every request

### Input Validation Security

#### SQL Injection Prevention
- All database operations use parameterized queries
- Input sanitization at the model binding level
- No dynamic SQL generation

#### Cross-Site Scripting (XSS) Protection
- HTML encoding of all user input in views
- JSON responses properly formatted
- Content Security Policy headers

#### Cross-Site Request Forgery (CSRF) Protection
- Anti-forgery tokens on all state-changing operations
- Secure token validation
- SameSite cookie attributes

---

## Business Rules & Validation

### Core Business Rules

#### 1. Pricing Plan Name Uniqueness
```csharp
Rule: Each pricing plan name must be unique within an operator
Validation: Database unique constraint + application-level check
Error: "A pricing plan with this name already exists"
Implementation: Constraint violation handling in SavePricingPlan
```

#### 2. Inheritance Hierarchy Rules
```csharp
Rule: Maximum inheritance depth of 10 levels
Validation: Recursive depth calculation during save
Error: "Maximum inheritance level exceeded"
Prevention: Parent options filtered by current depth
```

#### 3. Circular Reference Prevention
```csharp
Rule: A pricing plan cannot be its own ancestor
Validation: Graph traversal during parent assignment
Error: "This would create a circular inheritance"
Implementation: Recursive parent chain validation
```

#### 4. Dependency Management
```csharp
Rule: Cannot delete pricing plan with active assignments
Validation: Check customers, locations, machines, and child plans
Error: "This pricing plan is currently in use"
Dependencies: 
- Customer assignments
- Location assignments  
- Machine assignments
- Child pricing plans
```

### Pricing Rule Validation

#### Pack Rules
```csharp
Rule: Either Price OR CostPlusInPercentage must be specified (not both)
Validation: Model-level validation
Error: "Specify either fixed price or cost-plus percentage"

Rule: Pack must exist and be available to operator
Validation: Foreign key constraint + business rule
Error: "Selected pack is not available"

Rule: One rule per pack per pricing plan
Validation: Unique constraint enforcement
Error: "A rule for this pack already exists"
```

#### Item Category Rules
```csharp
Rule: Either Price OR CostPlusInPercentage must be specified
Validation: Model-level validation
Error: "Specify either fixed price or cost-plus percentage"

Rule: Category must exist and be available to operator
Validation: Foreign key constraint
Error: "Selected category is not available"

Rule: One rule per category per pack type per pricing plan
Validation: Unique constraint enforcement
Error: "A rule for this category and pack type already exists"
```

#### Inheritance Rules
```csharp
Rule: Child plans inherit parent rules when no override exists
Calculation: Runtime resolution with precedence hierarchy
Priority Order:
1. Direct pack/category rule
2. Parent pack/category rule (recursive)
3. Default pricing plan rule
4. System default
```

### Validation Flow

```mermaid
flowchart TD
    A[User Input] --> B[Model Binding]
    B --> C[Data Annotations]
    C --> D{Basic Validation OK?}
    D -->|No| E[Return Field Errors]
    D -->|Yes| F[Business Rule Validation]
    
    F --> G[Name Uniqueness Check]
    G --> H[Inheritance Validation]
    H --> I[Dependency Check]
    I --> J[Rule Consistency Check]
    
    J --> K{All Rules Pass?}
    K -->|No| L[Return Business Errors]
    K -->|Yes| M[Database Save]
    
    M --> N{Save Successful?}
    N -->|No| O[Handle Constraints]
    N -->|Yes| P[Success Response]
    
    O --> Q[Return Database Errors]
```

---

## Import/Export System

### Excel Import Functionality

#### Import Process Flow
```mermaid
sequenceDiagram
    participant U as User
    participant C as Controller
    participant P as Parser
    participant V as Validator
    participant DB as Database

    U->>C: Upload Excel file
    C->>P: Parse Excel content
    P->>P: Extract pricing plan data
    P->>P: Extract pack rules
    P->>P: Extract category rules
    P->>C: Return parsed data
    
    C->>V: Validate all data
    V->>V: Check business rules
    V->>V: Validate references
    V->>C: Return validation results
    
    alt Validation Success
        C->>DB: Begin transaction
        C->>DB: Save pricing plans
        C->>DB: Save rules
        C->>DB: Commit transaction
        C->>U: Return success report
    else Validation Failure
        C->>U: Return error report
    end
```

#### Import File Structure
```excel
Sheet 1: Pricing Plans
- Name (Required)
- Description
- Parent Plan Name
- Cost Plus Percentage
- Pricing Rule Type

Sheet 2: Pack Rules
- Pricing Plan Name (Required)
- Item Code (Required)
- Pack Name (Required)
- Price OR Cost Plus Percentage

Sheet 3: Category Rules
- Pricing Plan Name (Required)
- Category Name (Required)
- Pack Filter Type
- Price OR Cost Plus Percentage
```

#### Import Validation Rules
```csharp
File Validation:
- Excel format (.xlsx or .xls)
- Maximum file size: 10MB
- Required sheets present
- Column headers match template

Data Validation:
- Required fields populated
- Data types correct
- Foreign key references valid
- Business rules satisfied

Error Handling:
- Row-level error reporting
- Rollback on any error
- Detailed error messages
- Line number references
```

### Excel Export Functionality

#### Export Process Flow
```mermaid
sequenceDiagram
    participant U as User
    participant C as Controller
    participant E as Exporter
    participant DB as Database
    participant F as FileSystem

    U->>C: Request export
    C->>C: Validate permissions
    C->>DB: Load pricing plan data
    C->>DB: Load associated rules
    C->>E: Generate Excel file
    E->>E: Create worksheets
    E->>E: Populate data
    E->>F: Save file with token
    E->>C: Return download token
    C->>U: Provide download link
    
    U->>C: Download file with token
    C->>F: Retrieve file
    C->>U: Stream Excel file
```

#### Export File Structure
```excel
Sheet 1: Pricing Plan Details
- Basic information
- Inheritance hierarchy
- Effective dates
- Audit information

Sheet 2: Pack Rules
- All pack-specific rules
- Inherited vs. direct rules
- Effective pricing calculations

Sheet 3: Category Rules  
- All category-specific rules
- Pack filter configurations
- Inheritance chain details

Sheet 4: Assignments
- Customer assignments
- Location assignments
- Machine assignments

Sheet 5: History
- Change history summary
- User who made changes
- Timestamps
```

### Template Generation

#### Template Structure
```csharp
Template Purpose: Provide structure for bulk import
Includes:
- Sample data rows
- Data validation rules
- Dropdown lists for references
- Help text and instructions
- Column formatting

Validation Features:
- Required field highlighting
- Data type enforcement
- Reference value dropdowns
- Format examples
```

---

## Integration Points

### Customer Management Integration

#### Assignment Hierarchy
```csharp
Priority Order (Highest to Lowest):
1. Machine-specific pricing plan
2. Location-specific pricing plan  
3. Customer-specific pricing plan
4. Operator default pricing plan

Resolution Logic:
- Check machine assignment first
- Fall back to location if no machine assignment
- Fall back to customer if no location assignment
- Use operator default if no customer assignment
```

#### Assignment Tracking
```csharp
Entities Tracked:
- Customer.DeliveryPricingPlanId
- Location.DeliveryPricingPlanId  
- Machine.DeliveryPricingPlanId

Change Management:
- History tracking for all assignments
- Effective date management
- Audit trail for changes
- Impact analysis for pricing plan changes
```

### Delivery Processing Integration

#### Real-time Pricing Calculation
```csharp
Integration Points:
- Order processing system
- Delivery scheduling
- Invoice generation
- Cost analysis reporting

Calculation Flow:
1. Identify applicable pricing plan
2. Resolve inheritance chain
3. Apply pack-specific rules
4. Apply category rules
5. Calculate final prices
6. Log pricing decisions
```

#### Caching Strategy
```csharp
Cache Levels:
- Pricing plan definitions (30 minutes)
- Effective rules (15 minutes)
- Assignment mappings (5 minutes)
- Price calculations (1 minute)

Invalidation Triggers:
- Pricing plan saves
- Assignment changes
- Rule modifications
- Time-based expiration
```

### Mobile Application Integration

#### SeedMobile Integration
```csharp
Data Synchronization:
- Pricing plan downloads
- Rule synchronization
- Offline pricing calculations
- Change notifications

Sync Process:
1. Check for pricing plan updates
2. Download modified plans
3. Update local cache
4. Recalculate affected orders
5. Notify of pricing changes
```

#### API Endpoints for Mobile
```csharp
GET /api/mobile/pricing-plans/{operatorId}
- Returns: Active pricing plans for operator
- Includes: Basic plan information only

GET /api/mobile/pricing-rules/{planId}
- Returns: All rules for specific plan
- Includes: Resolved inheritance chain

POST /api/mobile/calculate-prices
- Request: Items and quantities
- Returns: Calculated prices with plan details
```

### Reporting Integration

#### Standard Reports
```csharp
Available Reports:
- Pricing Plan Utilization
- Price Change Impact Analysis
- Inheritance Chain Reports
- Assignment Coverage Reports
- Revenue Impact Analysis

Report Data Sources:
- Current pricing plans
- Historical data
- Assignment mappings
- Delivery transactions
- Cost analysis data
```

#### Custom Report Integration
```csharp
Data Access:
- View-based data exposure
- Stored procedure interfaces
- Direct table access (read-only)
- API endpoints for external tools

Export Formats:
- Excel worksheets
- CSV files
- PDF reports
- JSON data feeds
```

---

## Error Handling

### Error Categories

#### Validation Errors
```csharp
Client-Side Validation:
- Required field validation
- Data type validation  
- Format validation
- Range validation

Server-Side Validation:
- Business rule validation
- Database constraint validation
- Security validation
- Cross-field validation

Error Response Format:
{
  "isValid": false,
  "errors": [
    {
      "field": "Name",
      "message": "Name is required",
      "code": "REQUIRED_FIELD"
    }
  ]
}
```

#### Business Logic Errors
```csharp
Inheritance Errors:
- Circular reference detection
- Maximum depth exceeded
- Invalid parent selection

Dependency Errors:
- Cannot delete plan in use
- Cannot modify plan with children
- Cannot remove required rules

Concurrency Errors:
- Plan modified by another user
- Stale data detection
- Conflicting changes
```

#### System Errors
```csharp
Database Errors:
- Connection failures
- Timeout errors
- Constraint violations
- Transaction rollbacks

Integration Errors:
- External service failures
- File system errors
- Cache service errors
- Message queue failures

Error Logging:
- Structured logging format
- Error correlation IDs
- User context information
- Performance metrics
```

### Error Recovery

#### Automatic Recovery
```csharp
Retry Mechanisms:
- Database connection retries
- File operation retries
- External service retries
- Cache refresh retries

Circuit Breaker Pattern:
- Monitor failure rates
- Temporary service degradation
- Graceful fallback options
- Automatic recovery testing
```

#### User-Initiated Recovery
```csharp
Recovery Options:
- Refresh page to reload data
- Re-submit with corrections
- Cancel and start over
- Contact support

Data Recovery:
- Auto-save draft data
- Restore from history
- Import from backup
- Manual data entry
```

---

## Performance Considerations

### Database Optimization

#### Query Optimization
```sql
Indexing Strategy:
- Primary keys (clustered indexes)
- Foreign keys (non-clustered indexes)
- Name uniqueness (unique index)
- Effective date ranges (composite indexes)
- Search fields (full-text indexes)

Query Patterns:
- Pricing plan lookups by ID
- Name-based searches
- Hierarchy traversal queries
- Assignment resolution queries
- Historical data queries
```

#### Data Archiving
```csharp
Archiving Strategy:
- Archive inactive pricing plans
- Compress historical data
- Partition large tables
- Purge obsolete records

Retention Policies:
- Active plans: Indefinite
- Historical versions: 7 years
- Change logs: 3 years
- Error logs: 1 year
```

### Caching Strategy

#### Application-Level Caching
```csharp
Cache Implementations:
- In-memory caching for frequently accessed data
- Distributed caching for multi-server deployments
- Browser caching for static resources
- CDN caching for public assets

Cache Keys:
- "pricing-plan:{operatorId}:{planId}"
- "parent-plans:{operatorId}"
- "item-categories:{operatorId}"
- "pack-definitions:{operatorId}"

Expiration Policies:
- Pricing plans: 30 minutes
- Lookup data: 1 hour
- User preferences: 24 hours
- Static resources: 1 week
```

#### Database Caching
```csharp
SQL Server Features:
- Plan cache optimization
- Buffer pool management
- Columnstore indexes for analytics
- In-memory OLTP for hot data

Monitoring:
- Cache hit ratios
- Query execution plans
- Wait statistics
- Resource utilization
```

### Scalability Planning

#### Horizontal Scaling
```csharp
Load Balancing:
- Multiple web servers
- Session state externalization
- Database read replicas
- CDN for static content

Partitioning Strategy:
- Operator-based data partitioning
- Geographic distribution
- Functional decomposition
- Microservice architecture
```

#### Vertical Scaling
```csharp
Resource Optimization:
- Memory allocation tuning
- CPU utilization optimization
- Disk I/O optimization
- Network bandwidth management

Capacity Planning:
- User growth projections
- Data volume estimates
- Peak usage analysis
- Resource requirement modeling
```

---

## Monitoring and Diagnostics

### Application Monitoring

#### Key Performance Indicators (KPIs)
```csharp
Response Time Metrics:
- Page load times
- API response times
- Database query times
- File operation times

Throughput Metrics:
- Requests per second
- Concurrent users
- Data processing rates
- Transaction volumes

Error Metrics:
- Error rates by type
- Failed request percentages
- Exception frequencies
- User error patterns
```

#### Health Checks
```csharp
System Health:
- Database connectivity
- File system access
- External service availability
- Memory usage levels

Application Health:
- Service dependencies
- Cache availability
- Queue processing
- Background jobs
```

### Logging Strategy

#### Structured Logging
```csharp
Log Levels:
- ERROR: System errors and exceptions
- WARN: Business rule violations
- INFO: User actions and state changes
- DEBUG: Detailed execution flow

Log Format:
{
  "timestamp": "2025-08-03T10:15:30Z",
  "level": "INFO",
  "message": "Pricing plan saved",
  "operatorId": 123,
  "userId": 456,
  "planId": 789,
  "correlationId": "abc-123-def"
}
```

#### Audit Logging
```csharp
Audit Events:
- Pricing plan creation
- Pricing plan modifications
- Rule changes
- Assignment updates
- Permission changes

Audit Data:
- User identification
- Timestamp information
- Before/after values
- Action description
- IP address and user agent
```

### Performance Monitoring

#### Database Performance
```sql
Monitoring Queries:
- Long-running queries
- Blocked processes
- Index usage statistics
- Wait time analysis
- Resource consumption

Alerts:
- Query timeout exceeded
- Deadlock detection
- High CPU utilization
- Memory pressure
- Disk space warnings
```

#### Application Performance
```csharp
Metrics Collection:
- Custom performance counters
- Application Insights integration
- Memory leak detection
- CPU profiling data
- Request tracing

Alerting Rules:
- Response time thresholds
- Error rate limits
- Memory usage caps
- Disk space warnings
- Service availability
```

---

## Deployment and Configuration

### Environment Configuration

#### Development Environment
```csharp
Configuration:
- Local SQL Server instance
- In-memory caching
- Detailed logging enabled
- Debug mode active
- File uploads to local storage

Security:
- Development certificates
- Relaxed CORS policies
- Test user accounts
- Mock external services
```

#### Production Environment
```csharp
Configuration:
- Clustered SQL Server
- Redis distributed cache
- Structured logging to central system
- Release mode optimization
- Cloud storage for files

Security:
- Production certificates
- Strict CORS policies
- Active Directory integration
- External service authentication
```

### Deployment Process

#### Continuous Integration/Continuous Deployment (CI/CD)
```yaml
Build Pipeline:
1. Source code checkout
2. Dependency restoration
3. Code compilation
4. Unit test execution
5. Integration test execution
6. Security scanning
7. Package creation

Deployment Pipeline:
1. Environment preparation
2. Database migration
3. Application deployment
4. Configuration update
5. Health check verification
6. Traffic routing
7. Monitoring setup
```

#### Database Migrations
```sql
Migration Strategy:
- Version-controlled schemas
- Backward compatibility
- Data preservation
- Rollback procedures
- Performance impact assessment

Migration Steps:
1. Schema backup
2. Migration script execution
3. Data validation
4. Index rebuilding
5. Statistics update
6. Performance verification
```

---

## Future Enhancements

### Planned Features

#### Advanced Pricing Algorithms
```csharp
Dynamic Pricing:
- Market-based pricing
- Demand-based adjustments
- Competitor price monitoring
- Seasonal pricing models
- Promotional pricing rules

Machine Learning Integration:
- Price optimization algorithms
- Demand forecasting
- Customer behavior analysis
- Revenue optimization
- Anomaly detection
```

#### Enhanced User Experience
```csharp
UI Improvements:
- Drag-and-drop rule management
- Visual inheritance mapping
- Real-time price calculations
- Bulk editing capabilities
- Advanced search and filtering

Mobile Optimization:
- Responsive design improvements
- Touch-friendly interfaces
- Offline editing capabilities
- Progressive web app features
- Native mobile applications
```

#### Integration Expansions
```csharp
External Systems:
- ERP system integration
- Financial system connectivity
- Third-party pricing services
- Market data feeds
- Business intelligence tools

API Enhancements:
- GraphQL endpoint
- Webhook notifications
- Real-time data streaming
- Bulk operation APIs
- External partner APIs
```

### Technical Improvements

#### Architecture Evolution
```csharp
Microservices Migration:
- Service decomposition
- API gateway implementation
- Service mesh adoption
- Event-driven architecture
- Container orchestration

Cloud-Native Features:
- Auto-scaling capabilities
- Serverless functions
- Cloud storage integration
- Managed database services
- Content delivery networks
```

#### Performance Enhancements
```csharp
Optimization Areas:
- Query performance tuning
- Caching strategy refinement
- Memory usage optimization
- Network latency reduction
- Background processing improvements

Scalability Improvements:
- Database sharding
- Read replica implementation
- Load balancing optimization
- Resource pooling
- Asynchronous processing
```

---

## Conclusion

The DeliveryPricingPlanEditFeature represents a comprehensive and sophisticated backend system for managing complex delivery pricing structures. Built with enterprise-grade architecture patterns, it provides:

### Key Strengths
1. **Hierarchical Pricing Management**: Supports complex inheritance chains with override capabilities
2. **Flexible Rule System**: Accommodates pack-specific and category-specific pricing rules
3. **Comprehensive Validation**: Implements robust business rules and data validation
4. **Import/Export Capabilities**: Enables bulk operations through Excel integration
5. **Strong Security Model**: Implements role-based access control and data isolation
6. **Audit Trail**: Maintains complete historical tracking of all changes
7. **Integration Ready**: Designed for seamless integration with existing systems

### Architecture Benefits
1. **Modular Design**: Clear separation of concerns enables maintainability
2. **Scalable Foundation**: Built to handle enterprise-level data volumes
3. **Extensible Framework**: Designed for future enhancements and features
4. **Performance Optimized**: Implements caching and query optimization strategies
5. **Error Resilient**: Comprehensive error handling and recovery mechanisms

### Business Value
1. **Operational Efficiency**: Streamlines pricing plan management processes
2. **Data Integrity**: Ensures consistent and accurate pricing across the platform
3. **User Productivity**: Provides intuitive interfaces for complex operations
4. **Compliance Ready**: Maintains audit trails for regulatory requirements
5. **Future Proof**: Architecture supports business growth and evolution

This system serves as a cornerstone component of the Cantaloupe delivery management ecosystem, providing the foundational pricing capabilities that support the entire delivery operation workflow.

---

*This documentation covers all aspects of the DeliveryPricingPlanEditFeature backend functionality, from basic CRUD operations to advanced integration scenarios. It serves as a comprehensive guide for developers, system administrators, and business stakeholders working with this critical component of the Cantaloupe platform.*
