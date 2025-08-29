# Cantaloupe CSHTML Component Architecture Guide
*A Complete Technical Flow Guide for Delivery Invoice & Order Management System*

## 🎯 Overview

This guide explains how Cantaloupe's reusable CSHTML components work together to create complex delivery management pages like **DeliveryInvoiceList**, **DeliveryOrderList**, and **DeliveryOrderEdit**. It's designed for beginner-level web developers to understand the component flow, data binding patterns, and grid system architecture.

## 📁 File Structure & Organization

### Core Directory Structure
```
Versioned/main/Src/Aeon/Seed.Aeon.Website/
├── App_Code/                                    # Reusable CSHTML Components
│   ├── DeliveryInvoiceList/                    # Invoice List Page Components
│   │   ├── Index.cshtml                        # Main page template
│   │   ├── Shared.cshtml                       # ViewModels & data binders
│   │   ├── HeadSection.cshtml                  # CSS/JS includes
│   │   ├── ReadyToSendInvoicesMessage.cshtml   # Warning message component
│   │   └── InvoiceGrid/                        # Grid-specific components
│   │       ├── Index.cshtml                    # Grid definition
│   │       ├── ActionButtonsCell.cshtml        # Grid action buttons
│   │       ├── InvoiceTitleCell.cshtml         # Title cell template
│   │       ├── CustomerCell.cshtml             # Customer cell template
│   │       └── [20+ other cell templates]
│   │
│   └── DeliveryOrderList/                      # Order List Page Components
│       ├── Index.cshtml                        # Main page template
│       ├── Shared.cshtml                       # ViewModels & data binders
│       └── OrderGrid/                          # Grid components
│
├── DeliveryFeatures/                           # Feature-specific controllers & views
│   ├── DeliveryOrderEditFeature/               # Single order edit feature
│   │   ├── Index.cshtml                        # Entry point
│   │   ├── OrderEdit.cshtml                    # Main edit form
│   │   ├── DeliveryOrderEditController.cs      # MVC Controller
│   │   ├── Repository.cs                       # Data access layer
│   │   └── [50+ models and dialogs]
│   │
│   └── DeliveryOrderListFeature/               # Order list feature
│       ├── Index.cshtml                        # Entry point
│       ├── DeliveryOrderListController.cs      # MVC Controller
│       └── Repository.cs                       # Data access
│
└── Scripts/Cantaloupe.Seed.Aeon/              # Client-side JavaScript
    ├── DeliveryInvoiceListScripts/
    │   ├── RootViewModel.js                    # Main page logic
    │   ├── GroupedInvoice.js                   # Invoice models
    │   └── F.Program.js                        # Page initialization
    └── DeliveryOrderEditScripts/
        ├── OrderRootViewModel.js               # Order edit logic
        └── [other JS files]
```

## 🔄 Component Flow Architecture

### High-Level Component Interaction Flow

```mermaid
graph TD
    A[Browser Request] --> B[MVC Controller]
    B --> C[Repository Layer]
    C --> D[Database]
    B --> E[Feature Index.cshtml]
    E --> F[App_Code Components]
    F --> G[Grid Components]
    F --> H[Shared ViewModels]
    I[JavaScript ViewModels] --> J[AJAX Calls]
    J --> B
    G --> K[Cell Templates]
    K --> L[Knockout.js Bindings]
    L --> I
```

## 🏗️ Step-by-Step Technical Flow

### 1. DeliveryInvoiceList Page Flow

#### Step 1: Initial Request & Controller
```csharp
// URL: /DeliveryInvoiceList
// Routes to DeliveryInvoiceListController (inferred from routing)

public ViewResult Index()
{
    return View("Index", model: initialDataUrl);
}
```

#### Step 2: Main Page Template
**File**: `App_Code/DeliveryInvoiceList/Index.cshtml`
```razor
@helper Render()
{
    using (AppCodeShared.Html.BeginInitialViewTemplateContainer())
    {
        <div class="panelContainer">
            // Page header with title
            @Mvvm.PageHeader(AppCodeShared.Html, useDefaultBox: false, 
                Shared.RootViewModelBinder(arg => arg.initialData.PageTitle))
            
            // Permission-based customize button
            @if (Thread.CurrentPrincipal.IsInRole(PermissionNames.DeliveryInvoiceCustomFields))
            {
                <div class="buttonsContainer">
                    <a data-bind="attr: { href: customizeUrl }" 
                       class="button testCustomizeInvoiceSummaryButton">
                        Customize Invoice Summary
                    </a>
                </div>
            }
            
            // Validation error messages
            <div class="warningTextContainer">
                @AppCodeShared.Html.ValidationErrorMessagesMvvm(
                    Shared.RootViewModelBinder(arg => arg.validation.errorMessages))
            </div>
            
            // Warning message for ready-to-send invoices
            @ReadyToSendInvoicesMessage.Render()
            
            // Main data grid
            @InvoiceGrid.Index.Render()
        </div>
    }

    // Grid templates (rendered once, used multiple times)
    @InvoiceGrid.DeliveryInvoiceListInvoiceGridDetailTemplate.Render()
    @InvoiceGrid.DeliveryInvoiceListInvoiceGridFilterTemplate.Render()
    @InvoiceGrid.DeliveryInvoiceListInvoiceGridInvoiceTitleCellTemplate.Render()
    // ... 10+ other cell templates
}
```

#### Step 3: Grid Definition
**File**: `App_Code/DeliveryInvoiceList/InvoiceGrid/Index.cshtml`
```razor
@helper Render()
{
    // Kendo Grid with Knockout.js data binding
    <div class="deliveryInvoiceGrid"
         data-bind="kendoGrid: {
            rows: @Shared.RootViewModelBinder(arg => arg.groupedInvoices),
            columns: @nameof(DeliveryInvoiceListColumns),
            gridFilterTemplate: '@nameof(DeliveryInvoiceListInvoiceGridFilterTemplate)',
            detailTemplate: '@nameof(DeliveryInvoiceListInvoiceGridDetailTemplate)',
            expander: '@Shared.GroupedInvoiceBinder(arg => arg.expanded)',
            options: { scrollable: false, pageable: true }
         }">
    </div>
}

@functions
{
    // Column definitions with data binding paths
    public static KendoGridColumn[] DeliveryInvoiceListColumns =>
        new[]
        {
            // Invoice title column with custom cell template
            new KendoGridColumn { 
                Title = "Invoice", 
                RowTemplate = nameof(DeliveryInvoiceListInvoiceGridInvoiceTitleCellTemplate) 
            }
            .SetField(Shared.GroupedInvoiceBinder(arg => arg.model.Title), KendoGridFieldType.String)
            .SetCssClassNames("small", "small"),
            
            // Branch column (conditional visibility)
            new KendoGridColumn { 
                Title = CommonLoc.Branch, 
                Visible = Shared.RootViewModelBinder(arg => arg.initialData.IsMultiBranchOperator) 
            }
            .SetField(Shared.GroupedInvoiceBinder(arg => arg.model.BranchName), KendoGridFieldType.String),
            
            // Route, Asset, Customer, Location columns...
            // Each with custom cell templates and sorting fields
            
            // Action buttons column
            new KendoGridColumn { 
                RowTemplate = nameof(DeliveryInvoiceListInvoiceGridActionButtonsCellTemplate) 
            }
            .SetCssClassNames("medium", "medium buttonsContainer")
        };
}
```

#### Step 4: Cell Templates
**File**: `App_Code/DeliveryInvoiceList/InvoiceGrid/InvoiceTitleCell.cshtml`
```razor
@helper Render()
{
    // Creates a link using Knockout.js data binding
    @Mvvm.Link(
        Shared.BaseInvoiceModelBinder(arg => arg.DetailUrl),     // href binding
        Shared.BaseInvoiceModelBinder(arg => arg.Title)          // text binding
    )
}
```

**File**: `App_Code/DeliveryInvoiceList/InvoiceGrid/ActionButtonsCell.cshtml`
```razor
@helper StandaloneInvoiceRender()
{
    // Print packing slip button
    <a data-bind="attr: { href: @Shared.InvoiceModelBinder(arg => arg.PdfPackingSlipExportUrl) }" 
       class="button testPrintPackingSlipButton">print packing slip</a>
    
    // Print invoice button
    <a data-bind="attr: { href: @Shared.InvoiceModelBinder(arg => arg.PdfInvoiceExportUrl) }" 
       class="button printButton">print invoice</a>
    
    // Conditional pay button
    <!-- ko if: @Shared.InvoiceModelBinder.Unwrap(arg => arg.CreatePaymentUrl) != null -->
    <a data-bind="attr: { href: @Shared.InvoiceModelBinder(arg => arg.CreatePaymentUrl) }" 
       class="button payButton" target="_blank">pay</a>
    <!-- /ko -->
    
    // Edit button
    @EditButtonInternal()
    
    // Conditional photo audit button
    <!-- ko if: @Shared.InvoiceModelBinder.Unwrap(arg => arg.PhotoAuditImageUrl) != null -->
    <a data-bind="attr: { href: @Shared.InvoiceModelBinder(arg => arg.PhotoAuditImageUrl) }" 
       class="button photoButton" target="_blank">photo</a>
    <!-- /ko -->
}
```

#### Step 5: Data Binding Layer
**File**: `App_Code/DeliveryInvoiceList/Shared.cshtml`
```razor
@functions
{
    // Type-safe data binding helpers
    public static ModelPropertyPathBinder<RootViewModel> RootViewModelBinder { get; } = 
        ViewHelper.ModelPropertyPathAsStringBinder<RootViewModel>();

    public static ModelPropertyPathBinder<IBaseInvoiceModel> BaseInvoiceModelBinder { get; } = 
        ViewHelper.ModelPropertyPathAsStringBinder<IBaseInvoiceModel>();

    public static ModelPropertyPathBinder<GroupedInvoice> GroupedInvoiceBinder { get; } = 
        ViewHelper.ModelPropertyPathAsStringBinder<GroupedInvoice>();
}
```

#### Step 6: JavaScript ViewModel
**File**: `Scripts/Cantaloupe.Seed.Aeon/DeliveryInvoiceListScripts/RootViewModel.js`
```javascript
var RootViewModel = function() {
    var _this = this;
    
    // Observable properties
    this.validation = new Cantaloupe.Validation.ValidationContext(this);
    this.initialData = DeliveryInvoiceListScripts.ViewModelLocator.getInstance().initialData;
    this.textFilter = ko.observable(null);
    this.invoiceStatus = ko.observable(null);
    this.groupedInvoices = ko.observableArray([]);
    this.startDate = ko.observable(Cantaloupe.Utilities.convertToDate(this.initialData.StartDate));
    this.endDate = ko.observable(Cantaloupe.Utilities.convertToDate(this.initialData.EndDate));
    
    // Computed properties
    this.readyToReviewInvoiceCount = ko.pureComputed(function() {
        return _this.groupedInvoices().filter(function(arg) { 
            return arg.invoiceStatus() === InvoiceStatus.ReadyToReview; 
        }).length;
    });
    
    // Validation rules
    this.validation.client(this.startDate, this.initialData.ServerLocalizedResources.StartDateDisplayName).required();
    this.validation.client(this.endDate, this.initialData.ServerLocalizedResources.EndDateDisplayName).required();
    this.validation.client(this.textFilter, this.initialData.ServerLocalizedResources.TextFilterDisplayName).maxLength(100);
    
    // Initialize data
    this.loadInvoices();
};

// Load data via AJAX
RootViewModel.prototype.loadInvoices = function() {
    var _this = this;
    if (!this.validation.isValid()) return;
    
    Cantaloupe.Utilities.RemoteServices.sendAjaxJson(
        this.initialData.LoadInvoicesUrl,
        this.createLoadInvoicesRequestModel(),
        function(responseModel) {
            _this.validation.processServerValidationResult(responseModel);
            _this.groupedInvoices(responseModel.GroupedInvoices.map(function(arg) { 
                return new DeliveryInvoiceListScripts.GroupedInvoice(arg, _this.initialData.MasterInvoiceDetailsEnabled); 
            }));
        }
    );
};
```

## 🔍 How to Find Code Components

### Finding Pattern Guide

#### 1. **Page Entry Point**
- **Pattern**: `DeliveryFeatures/{FeatureName}Feature/Index.cshtml`
- **Example**: `DeliveryOrderEditFeature/Index.cshtml`
- **What it does**: Routes to the actual page template

#### 2. **Main Page Template**
- **Pattern**: `App_Code/{FeatureName}/Index.cshtml`
- **Example**: `App_Code/DeliveryInvoiceList/Index.cshtml`
- **What it does**: Defines page structure and includes sub-components

#### 3. **Data Binding Helpers**
- **Pattern**: `App_Code/{FeatureName}/Shared.cshtml`
- **Example**: `App_Code/DeliveryInvoiceList/Shared.cshtml`
- **What it does**: Defines type-safe property path binders for Knockout.js

#### 4. **Grid Definition**
- **Pattern**: `App_Code/{FeatureName}/Grid/Index.cshtml`
- **Example**: `App_Code/DeliveryInvoiceList/InvoiceGrid/Index.cshtml`
- **What it does**: Defines Kendo Grid columns, templates, and data binding

#### 5. **Cell Templates**
- **Pattern**: `App_Code/{FeatureName}/Grid/{CellName}Cell.cshtml`
- **Example**: `App_Code/DeliveryInvoiceList/InvoiceGrid/ActionButtonsCell.cshtml`
- **What it does**: Defines how individual grid cells render and behave

#### 6. **JavaScript ViewModels**
- **Pattern**: `Scripts/Cantaloupe.Seed.Aeon/{FeatureName}Scripts/RootViewModel.js`
- **Example**: `Scripts/Cantaloupe.Seed.Aeon/DeliveryInvoiceListScripts/RootViewModel.js`
- **What it does**: Client-side data management and AJAX calls

#### 7. **Controllers**
- **Pattern**: `DeliveryFeatures/{FeatureName}Feature/{FeatureName}Controller.cs`
- **Example**: `DeliveryOrderEditFeature/DeliveryOrderEditController.cs`
- **What it does**: Server-side request handling and data processing

#### 8. **CSS/JS Bundle Configuration**
- **File**: `Combres.config`
- **Search for**: `{featureName}Js` or `{featureName}Css`
- **What it does**: Defines which CSS/JS files are bundled together

## 🎛️ Grid System Deep Dive

### Grid Architecture Components

#### 1. **Grid Container**
```razor
<div class="deliveryInvoiceGrid"
     data-bind="kendoGrid: {
        rows: observableArray,
        columns: columnDefinition,
        gridFilterTemplate: 'filterTemplate',
        detailTemplate: 'detailTemplate',
        options: { scrollable: false, pageable: true }
     }">
</div>
```

#### 2. **Column Definitions**
```csharp
public static KendoGridColumn[] DeliveryInvoiceListColumns =>
    new[]
    {
        new KendoGridColumn { 
            Title = "Display Title",                    // Column header
            RowTemplate = nameof(CellTemplateName),     // CSHTML template name
            HeaderTemplate = nameof(HeaderTemplate),    // Optional header template
            Visible = bindingExpression                 // Conditional visibility
        }
        .SetField(dataBinding, fieldType)              // Data source binding
        .SetCssClassNames("column-css", "cell-css")    // Styling classes
    };
```

#### 3. **Cell Template Structure**
```razor
@helper Render()
{
    // Simple text display
    <span data-bind="text: @DataBinder(arg => arg.PropertyName)"></span>
    
    // Link with conditional visibility
    <!-- ko if: @DataBinder.Unwrap(arg => arg.Url) != null -->
    <a data-bind="attr: { href: @DataBinder(arg => arg.Url) }, 
                  text: @DataBinder(arg => arg.Text)"></a>
    <!-- /ko -->
    
    // Button with click handler
    <button data-bind="click: @DataBinder(arg => arg.clickHandler)">Action</button>
}
```

#### 4. **Detail Templates (Expandable Rows)**
```razor
@helper Render()
{
    using (AppCodeShared.Html.BeginTemplateContainer(nameof(DetailTemplateName)))
    {
        <div data-bind="foreach: @GroupedBinder(arg => arg.source.ChildItems)">
            <div class="childRow">
                // Render child item cells using same cell templates
                @ChildCellTemplate.Render()
            </div>
        </div>
    }
}
```

## 🔧 Single Edit Page Architecture

### DeliveryOrderEdit Flow

#### 1. **Entry Point**
**File**: `DeliveryOrderEditFeature/Index.cshtml`
```razor
@model string
@Html.Partial("~/DeliveryOrderEditFeature/OrderEdit.cshtml", 
              new DeliveryOrderEdit.OrderEditModel { InitialDataUrl = Model })
```

#### 2. **Main Edit Form**
**File**: `DeliveryOrderEditFeature/OrderEdit.cshtml`
```razor
@using (Model.TabViewTemplateId != null ? 
        Html.BeginTemplateContainer(Model.TabViewTemplateId) : 
        Html.BeginInitialViewTemplateContainer())
{
    <div class="panelContainer">
        // Page header
        @Mvvm.PageHeader(Html, false, rootViewModelBinder(arg => arg.source.PageTitle))
        
        // Validation messages
        @Html.ValidationErrorMessagesMvvm(rootViewModelBinder(arg => arg.validation.errorMessages))
        
        // Conditional warnings for recurring orders
        @if (Model.OrderType == DeliveryOrderType.RecurringOrder)
        {
            <!-- ko if: @recurringOrderBinder(arg => arg.isRecurringOrderExpired) -->
            <div class="warningText">This recurring order is expired.</div>
            <!-- /ko -->
        }
        
        // Action buttons based on order type and permissions
        <div class="buttonsContainer">
            <!-- ko if: @rootViewModelBinder(arg => arg.source.IsReadOnly) -->
                // Read-only buttons (Print, View, etc.)
            <!-- /ko -->
            <!-- ko if: !@rootViewModelBinder(arg => arg.source.IsReadOnly) -->
                // Edit mode buttons (Save, Delete, etc.)
            <!-- /ko -->
        </div>
        
        // Order form sections
        @OrderSettings.Render()
        @OrderPacksTable.Render()
        @Sidebar.Render()
    </div>
}

// Modal dialogs
@OrderCreditAllocatedDialog.Render()
@OrderOverpaidDialog.Render()
@ViewInvoiceUnsavedChangesDialog.Render()
```

#### 3. **Controller Pattern**
```csharp
[Authorize(Roles = PermissionNames.AeonDeliveryOrderEditPage)]
public sealed partial class DeliveryOrderEditController : BaseController
{
    // Dependency injection constructor
    public DeliveryOrderEditController(
        IDeliveryManager deliveryManager,
        IDeliveryOrderSaveManager deliveryOrderSaveManager,
        // ... 20+ dependencies
    ) : base() { }

    // AJAX endpoints
    [HttpPost]
    public JsonResult SearchItems(SearchItemsRequestModel requestModel)
    {
        // Business logic for item search
        var pricingPlanId = Repository.LoadPricingPlanId(requestModel.MachineId);
        var pricingPlan = PricingPlan.Load(User.GetIdentity().Operator.ConnectionInfo, pricingPlanId.Value);
        
        // Return JSON result
        return Json(searchResults);
    }

    [HttpPost]
    public JsonResult LoadItem(LoadItemRequestModel requestModel)
    {
        // Load single item details
        return Json(itemModel);
    }

    [HttpPost]
    public JsonResult SaveOrder(SaveOrderRequestModel requestModel)
    {
        // Validate and save order
        var result = deliveryOrderSaveManager.SaveOrder(requestModel);
        return ValidationJsonResult(result);
    }
}
```

## 💡 Key Design Patterns

### 1. **MVVM Pattern with Knockout.js**
- **Server-side**: C# ViewModels with property path binders
- **Client-side**: JavaScript ViewModels with observable properties
- **Data binding**: Type-safe property paths between server and client

### 2. **Template Component System**
- **Reusable components**: `@helper` methods in `.cshtml` files
- **Template containers**: Scoped data contexts for components
- **Template references**: Named templates for grid cells and modals

### 3. **Repository Pattern**
- **Data access**: Repository classes handle database operations
- **Business logic**: Controllers orchestrate repository calls
- **Model mapping**: Separate models for requests, responses, and database entities

### 4. **Dependency Injection**
- **Constructor injection**: Controllers receive all dependencies via constructor
- **Service locator**: ViewModelLocator pattern on client-side
- **Factory pattern**: Managers and handlers created via factories

### 5. **Permission-Based UI**
- **Role checks**: `Thread.CurrentPrincipal.IsInRole(PermissionNames.XYZ)`
- **Conditional rendering**: Show/hide UI elements based on permissions
- **Controller authorization**: `[Authorize(Roles = "...")]` attributes

## 🚀 Development Workflow

### Adding a New Grid Column

#### Step 1: Add Column Definition
```csharp
// In Grid/Index.cshtml @functions section
new KendoGridColumn { 
    Title = "New Column", 
    RowTemplate = nameof(NewColumnCellTemplate) 
}
.SetField(Shared.DataBinder(arg => arg.NewProperty), KendoGridFieldType.String)
```

#### Step 2: Create Cell Template
```razor
// Create Grid/NewColumnCell.cshtml
@helper Render()
{
    <span data-bind="text: @Shared.DataBinder(arg => arg.NewProperty)"></span>
}
```

#### Step 3: Register Template
```razor
// In main Index.cshtml
@Grid.NewColumnCellTemplate.Render()
```

#### Step 4: Update Data Model
```csharp
// Add property to server-side model
public string NewProperty { get; set; }

// Add property to client-side JavaScript model
this.newProperty = ko.observable(source.NewProperty);
```

### Adding a New Action Button

#### Step 1: Add to Cell Template
```razor
// In ActionButtonsCell.cshtml
<!-- ko if: @DataBinder.Unwrap(arg => arg.NewActionUrl) != null -->
<a data-bind="attr: { href: @DataBinder(arg => arg.NewActionUrl) }" 
   class="button newActionButton">New Action</a>
<!-- /ko -->
```

#### Step 2: Add Controller Action
```csharp
[HttpPost]
public JsonResult NewAction(NewActionRequestModel requestModel)
{
    // Business logic
    var result = businessService.PerformNewAction(requestModel);
    return ValidationJsonResult(result);
}
```

#### Step 3: Update Permission Checks
```csharp
// Add permission constant
public const string NewActionPermission = "Aeon.NewAction";

// Add role check
[Authorize(Roles = PermissionNames.NewActionPermission)]
```

## 🔍 Debugging & Troubleshooting

### Common Issues & Solutions

#### 1. **Grid Not Loading Data**
- **Check**: Controller action returns correct JSON structure
- **Check**: JavaScript ViewModel property names match server model
- **Check**: Data binding expressions are correct in grid column definitions

#### 2. **Cell Template Not Rendering**
- **Check**: Template is registered in main Index.cshtml file
- **Check**: Template name matches exactly (case-sensitive)
- **Check**: Data binding path exists in the model

#### 3. **JavaScript Errors**
- **Check**: Combres.config includes all required JavaScript files
- **Check**: ViewModelLocator is properly initialized
- **Check**: AJAX URLs are correct and controllers are accessible

#### 4. **Permission Issues**
- **Check**: User has required roles in database
- **Check**: Controller has correct `[Authorize]` attributes
- **Check**: UI permission checks match controller permissions

### Development Tools

#### 1. **Find Template Usage**
```powershell
# Search for template references
grep -r "TemplateName" --include="*.cshtml" .
```

#### 2. **Find Data Binding Usage**
```powershell
# Search for property bindings
grep -r "PropertyName" --include="*.cshtml" --include="*.js" .
```

#### 3. **Trace AJAX Calls**
- Use browser DevTools Network tab
- Look for POST requests to controller actions
- Check request/response JSON structures

## 📚 Learning Resources

### Key Files to Study
1. **`App_Code/DeliveryInvoiceList/Index.cshtml`** - Complete page structure
2. **`App_Code/DeliveryInvoiceList/InvoiceGrid/Index.cshtml`** - Grid definition patterns
3. **`DeliveryOrderEditFeature/DeliveryOrderEditController.cs`** - Controller patterns
4. **`Scripts/.../RootViewModel.js`** - Client-side MVVM patterns

### Related Documentation
- **Knockout.js**: Client-side MVVM framework
- **Kendo Grid**: UI grid component
- **ASP.NET MVC**: Server-side framework
- **Cantaloupe ViewHelper**: Custom data binding utilities

This architecture provides a powerful, maintainable system for building complex data-driven web applications with reusable components, type-safe data binding, and clear separation of concerns.
