# DeliveryPricingPlanEdit Frontend - Complete Functionality Documentation

## Overview

The DeliveryPricingPlanEditFeature frontend is a sophisticated web-based user interface built using ASP.NET MVC Razor views with Knockout.js MVVM pattern. It provides a comprehensive interface for managing delivery pricing plans with real-time data binding, dynamic form validation, hierarchical pricing management, and advanced user interactions.

## Table of Contents

1. [Architecture Overview](#architecture-overview)
2. [User Interface Components](#user-interface-components)
3. [MVVM Pattern Implementation](#mvvm-pattern-implementation)
4. [Form Controls and Data Binding](#form-controls-and-data-binding)
5. [User Interaction Workflows](#user-interaction-workflows)
6. [Templates and Dynamic Content](#templates-and-dynamic-content)
7. [Import/Export Interface](#importexport-interface)
8. [Validation and Error Handling](#validation-and-error-handling)
9. [Responsive Design and Accessibility](#responsive-design-and-accessibility)
10. [JavaScript Functionality](#javascript-functionality)

---

## Architecture Overview

### Frontend Technology Stack
```
┌─────────────────────────────────────────────────────────────┐
│                    Presentation Layer                       │
│  ┌─────────────────┐  ┌─────────────────┐  ┌──────────────┐ │
│  │   Razor Views   │  │   Knockout.js   │  │     CSS      │ │
│  │     (.cshtml)   │  │     (MVVM)      │  │   Styling    │ │
│  └─────────────────┘  └─────────────────┘  └──────────────┘ │
├─────────────────────────────────────────────────────────────┤
│                    Client-Side Logic                        │
│  ┌─────────────────┐  ┌─────────────────┐  ┌──────────────┐ │
│  │   View Models   │  │   Data Binding  │  │   Commands   │ │
│  │   (Observable)  │  │   (Two-way)     │  │  (Actions)   │ │
│  └─────────────────┘  └─────────────────┘  └──────────────┘ │
├─────────────────────────────────────────────────────────────┤
│                    Communication Layer                      │
│  ┌─────────────────┐  ┌─────────────────┐  ┌──────────────┐ │
│  │   AJAX Calls    │  │   JSON Data     │  │   REST API   │ │
│  │   (jQuery)      │  │   Exchange      │  │   Endpoints  │ │
│  └─────────────────┘  └─────────────────┘  └──────────────┘ │
└─────────────────────────────────────────────────────────────┘
```

### File Structure
```
DeliveryPricingPlanEditFeature/
├── Views/
│   ├── Index.cshtml (Main Interface - 800+ lines)
│   ├── ExcelImportDialog.cshtml (Import Dialog)
│   └── DeleteDialog.cshtml (Delete Confirmation)
├── CSS/
│   └── deliveryPricingPlanEditCss (Styling Bundle)
├── JavaScript/
│   └── deliveryPricingPlanEditJs (Script Bundle)
└── Localization/
    ├── DeliveryPricingPlanLocalizedResources.cs
    └── DeliveryPricingPlanEditServerLocalizedResources.cs
```

### MVVM Architecture Pattern
The frontend follows the Model-View-ViewModel (MVVM) pattern using Knockout.js:

```javascript
// View Model Structure
rootViewModel = {
    // Core Properties
    source: observable(EditInitialDataModel),
    name: observable(string),
    description: observable(string),
    parentDeliveryPricingPlanId: observable(number),
    
    // Collections
    packRules: observableArray(PackRuleModel[]),
    itemCategoryRules: observableArray(ItemCategoryRuleModel[]),
    parentPackRules: observableArray(ParentPackRuleModel[]),
    parentItemCategoryRules: observableArray(ParentItemCategoryRuleModel[]),
    
    // Commands
    save: command(function),
    deletePricingPlan: command(function),
    excelImport: command(function),
    excelExport: command(function),
    
    // UI State
    validation: observable(ValidationModel),
    isReadOnly: computed(boolean),
    parentPackRulesEnabled: observable(boolean),
    parentItemCategoryRulesEnabled: observable(boolean)
}
```

---

## User Interface Components

### 1. Main Form Layout

#### Header Section
```razor
@Mvvm.PageHeader(Html, false, rootViewModelBinder(arg => arg.source.PageTitle))
@Html.ValidationErrorMessagesMvvm(rootViewModelBinder(arg => arg.validation.errorMessages))
```
- **Dynamic Page Title**: Changes based on edit mode (New/Edit/Detail/History)
- **Validation Messages**: Real-time error display with field-specific messaging
- **Breadcrumb Navigation**: Context-aware navigation path

#### Action Buttons (Read-Only Mode)
```razor
<!-- ko if: @rootViewModelBinder(arg => arg.source.IsReadOnly) -->
<div class="buttonsContainer">
    <!-- Edit Button -->
    <!-- ko if: @rootViewModelBinder(arg => arg.source.EditUrl) != null -->
    <a class="button editButton" data-bind="attr: { href: @rootViewModelBinder(arg => arg.source.EditUrl)}">Edit</a>
    <!-- /ko -->
    
    <!-- Delete Button -->
    <!-- ko if: @rootViewModelBinder(arg => arg.source.DeleteUrl) != null -->
    <button class="button deletePricingPlanButton" data-bind="click: @rootViewModelBinder(arg => arg.deletePricingPlan)">Delete</button>
    <!-- /ko -->
</div>
<!-- /ko -->
```

### 2. Core Information Panel

#### Plan Name Field
```razor
<tr>
    <td>Plan Name:</td>
    <td translate="no">
        <!-- ko switch: @rootViewModelBinder(arg => arg.source.IsReadOnly) -->
        <!-- ko case: true -->@rootViewModelBinder.Text(arg => arg.name)<!-- /ko -->
        <!-- ko case: false --><input class="nameInput" type="text" data-bind="textInput: @rootViewModelBinder(arg => arg.name)" /><!-- /ko -->
        <!-- /ko -->
    </td>
</tr>
```
- **Conditional Rendering**: Shows text in read-only mode, input field in edit mode
- **Real-time Binding**: Two-way data binding with immediate updates
- **Validation**: Required field with uniqueness validation

#### Parent Pricing Plan Selector
```razor
<select class="parentPricingPlanChooser"
        data-bind="options: @rootViewModelBinder(arg => arg.source.ParentPricingPlans),
        optionsText: function(arg) { return new Array(arg.Level + 1).join('&#160&#160&#160') + arg.Name },
        optionsValue: 'PricingPlanId',
        optionsCaption: 'None (not inherited)',
        value: @rootViewModelBinder(arg => arg.parentDeliveryPricingPlanId)">
</select>
```
- **Hierarchical Display**: Visual indentation showing inheritance levels
- **Dynamic Filtering**: Prevents circular references by excluding descendants
- **None Option**: Allows plans without inheritance
- **Real-time Updates**: Changes affect pricing rule availability

#### Plan Description Field
```razor
<textarea class="descriptionInput" rows="3" cols="60" 
          data-bind="value: @rootViewModelBinder(arg => arg.description)">
</textarea>
```
- **Multi-line Input**: Rich text area for detailed descriptions
- **Auto-sizing**: Responsive to content length
- **Optional Field**: Not required for plan creation

### 3. Pricing Rule Configuration

#### Pricing Rule Type Selection
The system supports three types of pricing rules with dynamic UI:

##### Cost Plus Percentage
```razor
<tr>
    <td><input id="costPlusRadio" type="radio" data-bind="checked: pricingRuleType, checkedValue: CostPlusPercentage" /></td>
    <td><label for="costPlusRadio">Cost Plus:</label></td>
    <td>@Html.PercentTextBoxMvvm("percentInput: costPlusInPercentage, enabled: isCostPlusOverriden")</td>
</tr>
```
- **Radio Button Selection**: Mutually exclusive pricing rule types
- **Percentage Input**: Formatted percentage input with validation
- **Conditional Enabling**: Only enabled when selected

##### Same as Parent
```razor
<tr data-bind="enabled: parentDeliveryPricingPlanId">
    <td><input id="sameAsParentRadio" type="radio" data-bind="checked: pricingRuleType, checkedValue: SameAsParent" /></td>
    <td><label for="sameAsParentRadio">Same as Parent:</label></td>
    <td data-bind="percentText: parentCostPlusInPercentage, precision: 2"></td>
</tr>
```
- **Dependency**: Only available when parent plan is selected
- **Read-only Display**: Shows inherited percentage value
- **Dynamic Calculation**: Updates when parent changes

##### Parent Plan Plus
```razor
<tr data-bind="enabled: parentDeliveryPricingPlanId">
    <td><input id="parentPlanPlusRadio" type="radio" data-bind="checked: pricingRuleType, checkedValue: ParentPlanPlus" /></td>
    <td><label for="parentPlanPlusRadio">Parent Plan Plus:</label></td>
    <td data-bind="enabled: isParentPlusRuleSelected">
        <select class="parentPlanPlusUnitDropdown" data-bind="options: [{ text: '$', value: true }, { text: '%', value: false }], optionsText: 'text', optionsValue: 'value', value: isParentPlusPriceSelected">
        </select>
        
        <!-- ko switch: isParentPlusPriceSelected -->
        <!-- ko case: false -->
        <td>@Html.PercentTextBoxMvvm("percentInput: parentPlusInPercentage, enabled: isParentPlusRuleSelected")</td>
        <!-- /ko -->
        <!-- ko case: true -->
        <td>@Html.CurrencyTextBoxMvvm("currencyInput: parentPlusPrice, enabled: isParentPlusRuleSelected")</td>
        <!-- /ko -->
        <!-- /ko -->
    </td>
</tr>
```
- **Unit Selection**: Choose between percentage or fixed amount
- **Conditional Input**: Different input types based on unit selection
- **Dynamic Calculation**: Real-time pricing updates

#### Pack Filter Configuration
```razor
<select class="packFilterTypeChooser" 
        data-bind="options: availablePackFilterTypes, 
        optionsText: 'Description', 
        optionsValue: 'Value', 
        value: packFilterType">
</select>
```
- **Filter Options**: Controls which pack types can be ordered
- **Business Logic**: Affects rule inheritance and pricing calculations

### 4. Category Price Overrides Section

#### Parent Plan Category Rules (Collapsible)
```razor
<h3>Category Price Overrides - Parent Plan(s)&nbsp;
    <button class="button switchParentItemCategoryRulesButton" 
            data-bind="click: switchParentItemCategoryRules">
        <!-- ko switch: parentItemCategoryRulesEnabled -->
        <!-- ko case: true -->Hide<!-- /ko -->
        <!-- ko case: false -->Show<!-- /ko -->
        <!-- /ko -->
    </button>
</h3>

<!-- ko if: parentItemCategoryRulesEnabled -->
<div class="parentItemCategoryRulesContainer">
    <!-- Table with inherited category rules -->
</div>
<!-- /ko -->
```
- **Collapsible Section**: Toggle visibility to reduce interface complexity
- **Inherited Rules Display**: Shows rules from parent plans
- **Override Indicators**: Visual cues for overridden rules

#### Current Plan Category Rules
```razor
<div class="itemCategoryRulesContainer" data-bind="gridKeyboardNavigation: true">
    <table>
        <thead>
            <tr>
                <th>Category</th>
                <th>Type</th>
                <th>Pack</th>
                <th class="numericCell">Cost Plus</th>
                <th class="numericCell">Parent Plan Price</th>
                <th class="numericCell">Parent Plan (%)</th>
                <th class="numericCell">Parent Plan ($)</th>
                <th class="numericCell">Price</th>
                <th />
            </tr>
        </thead>
        <tbody data-bind="template: { name: templateName, foreach: itemCategoryRules }">
        </tbody>
    </table>
</div>
```
- **Grid Navigation**: Keyboard navigation support for accessibility
- **Dynamic Templates**: Different templates for read-only vs. edit modes
- **Column Organization**: Logical grouping of pricing information

### 5. Item Price Overrides Section

#### Parent Plan Pack Rules (Collapsible)
```razor
<h3>Item Price Overrides - Parent Plan(s)&nbsp;
    <button class="button switchParentPackRulesButton" 
            data-bind="click: switchParentPackRules">
        <!-- ko switch: parentPackRulesEnabled -->
        <!-- ko case: true -->Hide<!-- /ko -->
        <!-- ko case: false -->Show<!-- /ko -->
        <!-- /ko -->
    </button>
</h3>
```
- **Similar Structure**: Consistent with category rules section
- **Pack-Specific Rules**: More granular than category rules
- **Inheritance Visualization**: Shows inherited vs. overridden rules

#### Current Plan Pack Rules
```razor
<div class="packRulesContainer" data-bind="gridKeyboardNavigation: true">
    <table>
        <thead>
            <tr>
                <th>Product</th>
                <th>Pack</th>
                <th>Category</th>
                <th>Type</th>
                <th class="numericCell">Cost</th>
                <th class="numericCell">Cost Plus</th>
                <th class="numericCell">Parent Plan Price</th>
                <th class="numericCell">Parent Plan (%)</th>
                <th class="numericCell">Parent Plan ($)</th>
                <th class="numericCell">Price</th>
                <th />
            </tr>
        </thead>
        <tbody data-bind="template: { name: templateName, foreach: packRules }">
        </tbody>
    </table>
</div>
```
- **Comprehensive Columns**: All relevant pricing information displayed
- **Multi-branch Support**: Handles complex pricing scenarios
- **Real-time Calculations**: Prices update as rules change

---

## MVVM Pattern Implementation

### 1. Data Binding Patterns

#### Observable Properties
```javascript
// Simple observables for basic properties
name: ko.observable(string),
description: ko.observable(string),
costPlusInPercentage: ko.observable(number),

// Observable arrays for collections
packRules: ko.observableArray([]),
itemCategoryRules: ko.observableArray([]),

// Computed observables for derived values
effectivePrice: ko.computed(function() {
    return calculatePrice(this.cost(), this.costPlusInPercentage());
}),

// Two-way binding with validation
name: ko.observable().extend({
    required: true,
    maxLength: 100,
    unique: { url: '/api/validate-name' }
})
```

#### Template Binding
```razor
<!-- Dynamic template selection based on mode -->
<tbody data-bind="template: { 
    name: source.IsReadOnly ? 'readOnlyTemplate' : 'editTemplate', 
    foreach: packRules 
}">
</tbody>

<!-- Conditional template rendering -->
<!-- ko if: hasParentPlan -->
    <!-- ko template: 'parentRulesTemplate' --><!-- /ko -->
<!-- /ko -->
```

#### Switch Binding for Conditional UI
```razor
<!-- ko switch: priceCalculationType -->
<!-- ko case: CostPlus -->
    <div class="costPlusContainer">
        @Html.PercentTextBoxMvvm("percentInput: costPlusInPercentage")
    </div>
<!-- /ko -->
<!-- ko case: FixedPrice -->
    <div class="fixedPriceContainer">
        @Html.CurrencyTextBoxMvvm("currencyInput: price")
    </div>
<!-- /ko -->
<!-- ko case: ParentPlanPlus -->
    <div class="parentPlanPlusBadge">Parent Plan Plus</div>
<!-- /ko -->
<!-- /ko -->
```

### 2. Command Pattern Implementation

#### Save Command
```javascript
save: ko.command(function() {
    if (this.validation.isValid()) {
        var data = this.toJSON();
        $.ajax({
            url: savePricingPlanUrl,
            type: 'POST',
            data: data,
            success: function(result) {
                if (result.redirectUrl) {
                    window.location = result.redirectUrl;
                } else {
                    handleValidationErrors(result.errors);
                }
            }
        });
    }
})
```

#### Delete Command
```javascript
deletePricingPlan: ko.command(function() {
    showDeleteConfirmationDialog(function() {
        $.ajax({
            url: deleteUrl,
            type: 'POST',
            data: { id: deliveryPricingPlanId },
            success: function() {
                window.location = listUrl;
            }
        });
    });
})
```

#### Import/Export Commands
```javascript
excelImport: ko.command(function() {
    showImportDialog();
}),

excelExport: ko.command(function() {
    initiateExcelExport();
})
```

### 3. Validation Integration

#### Client-Side Validation
```javascript
// Field-level validation
name: ko.observable().extend({
    required: { message: 'Plan name is required' },
    maxLength: { params: 100, message: 'Name cannot exceed 100 characters' },
    pattern: { params: /^[a-zA-Z0-9\s]+$/, message: 'Invalid characters' }
}),

// Cross-field validation
validation: ko.validatedObservable({
    name: this.name,
    costPlusInPercentage: this.costPlusInPercentage,
    parentDeliveryPricingPlanId: this.parentDeliveryPricingPlanId
}).extend({
    required: true
})
```

#### Server-Side Validation Integration
```razor
@Html.ValidationErrorMessagesMvvm(rootViewModelBinder(arg => arg.validation.errorMessages))

<!-- Field-specific validation messages -->
<span class="field-validation-error" 
      data-bind="validationMessage: name"></span>
```

---

## Form Controls and Data Binding

### 1. Specialized Input Controls

#### Percentage Input
```razor
@Html.PercentTextBoxMvvm("percentInput: " + rootViewModelBinder(arg => arg.costPlusInPercentage))
```
- **Formatted Display**: Shows percentage symbol automatically
- **Validation**: Range validation (0-999%)
- **Precision**: Configurable decimal places
- **Localization**: Respects user's locale settings

#### Currency Input
```razor
@Html.CurrencyTextBoxMvvm("currencyInput: " + rootViewModelBinder(arg => arg.price))
```
- **Currency Formatting**: Shows appropriate currency symbol
- **Decimal Handling**: Automatic decimal place management
- **Validation**: Positive numbers only, maximum value limits
- **Real-time Formatting**: Formats as user types

#### Autocomplete Controls
```razor
<input type="text" class="large" 
       data-bind="autocompleteValue: name, 
       autocompleteSettings: autocompleteSettings, 
       hasFocus: focused" />
```
- **Dynamic Search**: Real-time search as user types
- **Result Filtering**: Context-aware results
- **Keyboard Navigation**: Arrow keys for selection
- **Custom Templates**: Rich result display

### 2. Dropdown Controls

#### Parent Plan Selector
```razor
<select class="parentPricingPlanChooser"
        data-bind="options: source.ParentPricingPlans,
        optionsText: function(arg) { 
            return new Array(arg.Level + 1).join('&#160&#160&#160') + arg.Name 
        },
        optionsValue: 'PricingPlanId',
        optionsCaption: 'None (not inherited)',
        value: parentDeliveryPricingPlanId">
</select>
```
- **Hierarchical Display**: Visual indentation for levels
- **Filtered Options**: Excludes invalid selections
- **None Option**: Clear selection capability
- **Change Events**: Triggers dependent updates

#### Pack Type Selector
```razor
<select class="small packChooser" 
        data-bind="options: source.OrderedPacks,
        optionsText: 'Name',
        optionsValue: 'Id',
        value: id,
        optionsCaption: '(choose)'">
</select>
```
- **Context-Sensitive**: Options based on selected item
- **Sorted Display**: Logical ordering of options
- **Placeholder**: Clear indication of required selection

### 3. Grid Controls

#### Editable Data Grids
```razor
<div class="itemCategoryRulesContainer" data-bind="gridKeyboardNavigation: true">
    <table>
        <tbody data-bind="template: { name: templateName, foreach: itemCategoryRules }, table: itemCategoryRules">
        </tbody>
    </table>
</div>
```
- **Keyboard Navigation**: Tab, arrow keys, Enter for editing
- **Row Addition**: Dynamic row creation
- **Row Deletion**: Individual row removal
- **Validation**: Cell-level validation with visual feedback

#### Template-Based Rows
```razor
@helper ItemCategoryTemplate(string templateName, bool isReadOnly, bool isParent)
{
    using (Html.BeginTemplateContainer(templateName))
    {
        <tr data-row-key-index="">
            <!-- Column definitions with conditional rendering -->
        </tr>
    }
}
```
- **Template Reuse**: Same template for different modes
- **Conditional Content**: Different behavior based on parameters
- **Data Binding**: Each cell bound to specific properties

---

## User Interaction Workflows

### 1. Create New Pricing Plan Workflow

```mermaid
sequenceDiagram
    participant U as User
    participant UI as User Interface
    participant VM as View Model
    participant API as Backend API

    U->>UI: Click "New Pricing Plan"
    UI->>VM: Initialize default values
    VM->>UI: Render empty form
    U->>UI: Enter plan name
    UI->>VM: Update name observable
    VM->>VM: Validate name uniqueness
    U->>UI: Select parent plan (optional)
    UI->>VM: Update parent observable
    VM->>VM: Calculate inherited values
    VM->>UI: Update form display
    U->>UI: Configure pricing rules
    UI->>VM: Update rule observables
    VM->>VM: Calculate effective prices
    VM->>UI: Update price displays
    U->>UI: Click "Save"
    UI->>VM: Execute save command
    VM->>API: POST save request
    API->>VM: Return result
    VM->>UI: Navigate to detail view
```

### 2. Edit Existing Pricing Plan Workflow

```mermaid
sequenceDiagram
    participant U as User
    participant UI as User Interface
    participant VM as View Model
    participant API as Backend API

    U->>UI: Click "Edit" from detail view
    UI->>API: Load initial data
    API->>VM: Return pricing plan data
    VM->>UI: Populate form fields
    U->>UI: Modify pricing rules
    UI->>VM: Update observables
    VM->>VM: Recalculate prices
    VM->>UI: Update displays
    U->>UI: Add/remove pack rules
    UI->>VM: Modify collections
    VM->>UI: Update grid display
    U->>UI: Click "Save"
    UI->>VM: Validate changes
    VM->>API: POST updated data
    API->>VM: Return save result
    VM->>UI: Show success/errors
```

### 3. Pack Rule Management Workflow

```mermaid
flowchart TD
    A[User starts typing product name] --> B[Autocomplete activates]
    B --> C[Search results displayed]
    C --> D[User selects product]
    D --> E[Load available packs]
    E --> F[User selects pack]
    F --> G[Load cost information]
    G --> H[User chooses pricing type]
    
    H --> I{Pricing Type?}
    I -->|Cost Plus| J[Enter percentage]
    I -->|Fixed Price| K[Enter amount]
    I -->|Parent Plus| L[Configure parent adjustment]
    
    J --> M[Calculate final price]
    K --> M
    L --> M
    M --> N[Update grid display]
    N --> O[Validate business rules]
    O --> P{Valid?}
    P -->|Yes| Q[Save to collection]
    P -->|No| R[Show validation errors]
    R --> H
    Q --> S[Update parent plan calculations]
```

### 4. Category Rule Management Workflow

```mermaid
flowchart TD
    A[User types category name] --> B[Autocomplete search]
    B --> C[Select from results]
    C --> D[Choose pack filter type]
    
    D --> E{Pack Filter}
    E -->|Any Pack| F[Apply to all packs]
    E -->|Specific Pack| G[Select pack type]
    E -->|Default Delivery| H[Use default pack]
    
    F --> I[Configure pricing]
    G --> I
    H --> I
    
    I --> J{Pricing Method}
    J -->|Cost Plus| K[Enter percentage]
    J -->|Fixed Price| L[Enter amount]
    J -->|Parent Plus| M[Configure adjustment]
    
    K --> N[Validate and save]
    L --> N
    M --> N
    N --> O[Update affected items]
```

### 5. Import/Export Workflows

#### Excel Import Workflow
```mermaid
sequenceDiagram
    participant U as User
    participant UI as Import Dialog
    participant VM as View Model
    participant API as Import API

    U->>UI: Click "Excel Import"
    UI->>UI: Show import dialog
    U->>UI: Select Excel file
    UI->>VM: File selected
    VM->>VM: Validate file format
    U->>UI: Click "Import"
    UI->>API: Upload file
    API->>API: Parse Excel content
    API->>API: Validate data
    API->>VM: Return import results
    VM->>UI: Show success/error report
    U->>UI: Review results
    UI->>UI: Close dialog
    UI->>VM: Refresh pricing plan data
```

#### Excel Export Workflow
```mermaid
sequenceDiagram
    participant U as User
    participant UI as User Interface
    participant VM as View Model
    participant API as Export API

    U->>UI: Click "Excel Export"
    UI->>VM: Execute export command
    VM->>API: Initialize export
    API->>API: Generate Excel file
    API->>VM: Return download token
    VM->>UI: Redirect to download
    UI->>API: Download file with token
    API->>U: Stream Excel file
```

---

## Templates and Dynamic Content

### 1. Template System Architecture

The frontend uses Knockout.js templates for dynamic content rendering:

#### Template Definition Pattern
```razor
@helper ItemCategoryTemplate(string templateName, bool isReadOnly, bool isParent)
{
    using (Html.BeginTemplateContainer(templateName))
    {
        <!-- Template content with conditional logic -->
    }
}
```

#### Template Usage Pattern
```razor
<tbody data-bind="template: { 
    name: isReadOnly ? 'readOnlyTemplate' : 'editTemplate', 
    foreach: itemCategoryRules 
}">
</tbody>
```

### 2. Template Variations

#### Pack Rule Templates
```razor
@PackRuleTemplate(ParentPackRuleTemplateName, true, true)      // Parent plan rules (read-only)
@PackRuleTemplate(ReadOnlyPackRuleTemplateName, true, false)  // Current plan rules (read-only)
@PackRuleTemplate(PackRuleTemplateName, false, false)         // Current plan rules (editable)
```

#### Category Rule Templates
```razor
@ItemCategoryTemplate(ParentItemCategoryRuleTemplateName, true, true)      // Parent plan rules
@ItemCategoryTemplate(ReadOnlyItemCategoryRuleTemplateName, true, false)   // Read-only current rules
@ItemCategoryTemplate(ItemCategoryRuleTemplateName, false, false)          // Editable current rules
```

### 3. Dynamic Content Features

#### Conditional Column Display
```razor
<td class="numericCell" data-bind="if: !isTemplate && priceCalculationType === ParentPlanPlus">
    <!-- Only show for specific calculation types -->
</td>
```

#### Multi-branch Price Display
```razor
<!-- ko switch: isMultibranch -->
<!-- ko case: true -->
    <!-- ko foreach: branchMarkups -->
    <text>@branchMarkupBinder.Text(arg => arg.name):&nbsp;</text>
    <span data-bind="currencyText: price, precision: 2"></span><br />
    <!-- /ko -->
<!-- /ko -->
<!-- ko case: false -->
    <div data-bind="currencyText: price, precision: 2"></div>
<!-- /ko -->
<!-- /ko -->
```

#### Inheritance Indicators
```razor
<div class="formHelpText itemCategoryInheritedFrom">
    @Mvvm.Format(Mvvm.T["Inherited from {0}"], itemCategoryRuleBinder(arg => arg.parentPricingPlanName))
</div>
```

### 4. Template Data Binding

#### Observable Array Binding
```javascript
// Collection binding with template
itemCategoryRules: ko.observableArray([]),

// Template rendering
<tbody data-bind="template: { 
    name: 'itemCategoryRuleTemplate', 
    foreach: itemCategoryRules 
}, table: itemCategoryRules">
</tbody>
```

#### Context Binding
```razor
<!-- ko with: selectedPackRule -->
    <!-- Template has access to selectedPackRule context -->
    <span data-bind="text: name"></span>
    <span data-bind="currencyText: price"></span>
<!-- /ko -->
```

---

## Import/Export Interface

### 1. Excel Import Dialog

#### Dialog Structure
```razor
@using (Html.BeginTemplateContainer("excelImportDialogTemplate"))
{
    @Html.Partial("~/DeliveryFeatures/DeliveryPricingPlanEditFeature/ExcelImportDialog.cshtml", 
        new DialogModel { 
            Id = "deliveryPricingPlanEditExcelImportDialog", 
            Title = Mvvm.T["Excel Import"] 
        })
}
```

#### File Upload Interface
```javascript
// File upload handling
fileUpload: {
    url: excelImportUrl,
    acceptedTypes: ['.xlsx', '.xls'],
    maxSize: '10MB',
    onSuccess: function(result) {
        handleImportResult(result);
    },
    onError: function(error) {
        showImportError(error);
    }
}
```

#### Import Process Feedback
```razor
<!-- Import progress indicator -->
<div class="importProgress" data-bind="visible: isImporting">
    <div class="progressBar" data-bind="style: { width: importProgress() + '%' }"></div>
    <span data-bind="text: importStatus"></span>
</div>

<!-- Import results display -->
<div class="importResults" data-bind="visible: importCompleted">
    <h4>Import Results</h4>
    <div class="successCount" data-bind="text: successCount() + ' items imported successfully'"></div>
    <div class="errorCount" data-bind="visible: errorCount() > 0, text: errorCount() + ' items failed'"></div>
    
    <!-- Error details -->
    <!-- ko if: importErrors().length > 0 -->
    <div class="errorDetails">
        <h5>Import Errors:</h5>
        <ul data-bind="foreach: importErrors">
            <li>
                <strong>Row <span data-bind="text: rowNumber"></span>:</strong>
                <span data-bind="text: message"></span>
            </li>
        </ul>
    </div>
    <!-- /ko -->
</div>
```

### 2. Excel Export Functionality

#### Export Button Integration
```razor
<input type="button" class="button excelExportButton" value="Excel Export" 
       data-bind="click: excelExport" />
```

#### Export Configuration
```javascript
excelExport: ko.command(function() {
    var exportOptions = {
        includePack: true,
        includePackRules: this.packRules().length > 0,
        includeItemCategoryRules: this.itemCategoryRules().length > 0,
        includeParentRules: this.parentDeliveryPricingPlanId() != null,
        includeAssignments: true,
        includeHistory: true
    };
    
    initiateExcelExport(exportOptions);
})
```

#### Download Process
```javascript
function initiateExcelExport(options) {
    // Initialize export
    $.ajax({
        url: initializeExcelExportUrl,
        type: 'POST',
        data: options,
        success: function(token) {
            // Redirect to download
            window.location = excelExportUrl + '?token=' + token;
        }
    });
}
```

### 3. Template Download

#### Template Generation
```razor
<a href="@rootViewModelBinder(arg => arg.source.DownloadExcelImportTemplateUrl)" 
   class="button templateDownloadButton">
    Download Import Template
</a>
```

#### Template Structure
```javascript
// Template includes:
{
    sheets: [
        {
            name: 'Pricing Plans',
            columns: ['Name', 'Description', 'Parent Plan', 'Cost Plus %', 'Pricing Rule Type'],
            sampleData: [
                { Name: 'Sample Plan', Description: 'Example plan', ParentPlan: '', CostPlus: '25%', PricingRuleType: 'Cost Plus' }
            ]
        },
        {
            name: 'Pack Rules',
            columns: ['Pricing Plan', 'Item Code', 'Pack Name', 'Price Type', 'Value'],
            sampleData: [
                { PricingPlan: 'Sample Plan', ItemCode: 'ITEM001', PackName: 'Each', PriceType: 'Fixed Price', Value: '1.50' }
            ]
        },
        {
            name: 'Category Rules',
            columns: ['Pricing Plan', 'Category Name', 'Pack Filter', 'Price Type', 'Value'],
            sampleData: [
                { PricingPlan: 'Sample Plan', CategoryName: 'Beverages', PackFilter: 'Any Pack', PriceType: 'Cost Plus', Value: '30%' }
            ]
        }
    ]
}
```

---

## Validation and Error Handling

### 1. Client-Side Validation

#### Field-Level Validation
```javascript
// Required field validation
name: ko.observable().extend({
    required: { message: 'Plan name is required' }
}),

// Length validation
name: ko.observable().extend({
    maxLength: { params: 100, message: 'Name cannot exceed 100 characters' }
}),

// Format validation
costPlusInPercentage: ko.observable().extend({
    pattern: { params: /^\d+(\.\d{1,2})?$/, message: 'Invalid percentage format' },
    range: { params: [0, 999], message: 'Percentage must be between 0% and 999%' }
})
```

#### Cross-Field Validation
```javascript
// Conditional required fields
parentPlusInPercentage: ko.observable().extend({
    required: {
        onlyIf: function() { 
            return this.pricingRuleType() === 'ParentPlanPlus' && !this.isParentPlusPriceSelected(); 
        },
        message: 'Percentage is required for Parent Plan Plus pricing'
    }
}),

// Business rule validation
parentDeliveryPricingPlanId: ko.observable().extend({
    validation: {
        validator: function(value) {
            return !this.wouldCreateCircularReference(value);
        },
        message: 'This selection would create a circular reference'
    }
})
```

#### Collection Validation
```javascript
// Pack rules validation
packRules: ko.observableArray().extend({
    validation: {
        validator: function(rules) {
            // Check for duplicate pack rules
            var packIds = rules.map(r => r.id());
            return packIds.length === new Set(packIds).size;
        },
        message: 'Duplicate pack rules are not allowed'
    }
})
```

### 2. Server-Side Validation Integration

#### Validation Error Display
```razor
@Html.ValidationErrorMessagesMvvm(rootViewModelBinder(arg => arg.validation.errorMessages))
```

#### Field-Specific Error Messages
```razor
<span class="field-validation-error" 
      data-bind="validationMessage: name, visible: name.hasError"></span>
```

#### Real-Time Validation
```javascript
// AJAX validation for unique constraints
name: ko.observable().extend({
    async: {
        validator: function(value, callback) {
            $.ajax({
                url: '/api/validate-plan-name',
                data: { name: value, id: this.deliveryPricingPlanId() },
                success: function(result) {
                    callback(result.isValid);
                }
            });
        },
        message: 'Plan name already exists'
    }
})
```

### 3. Error Recovery Mechanisms

#### Auto-Save Functionality
```javascript
// Periodic auto-save of draft data
autoSave: ko.computed(function() {
    var data = this.toJSON();
    localStorage.setItem('pricingPlanDraft_' + this.id(), JSON.stringify(data));
}).extend({ throttle: 5000 }),

// Recovery on page load
loadDraft: function() {
    var draft = localStorage.getItem('pricingPlanDraft_' + this.id());
    if (draft) {
        this.fromJSON(JSON.parse(draft));
    }
}
```

#### Validation State Management
```javascript
// Overall validation state
isValid: ko.computed(function() {
    return this.name.isValid() && 
           this.packRules().every(r => r.isValid()) &&
           this.itemCategoryRules().every(r => r.isValid());
}),

// Conditional save enabling
canSave: ko.computed(function() {
    return this.isValid() && this.hasChanges() && !this.isSaving();
})
```

---

## Responsive Design and Accessibility

### 1. Responsive Layout

#### CSS Grid and Flexbox
```css
/* Responsive grid layout */
.panelContainer {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 20px;
}

@media (max-width: 768px) {
    .panelContainer {
        grid-template-columns: 1fr;
    }
}

/* Flexible button containers */
.buttonsContainer {
    display: flex;
    gap: 10px;
    flex-wrap: wrap;
}

/* Responsive tables */
.packRulesContainer table {
    width: 100%;
    table-layout: fixed;
}

@media (max-width: 1024px) {
    .packRulesContainer {
        overflow-x: auto;
    }
}
```

#### Mobile-Friendly Form Controls
```razor
<!-- Touch-friendly input sizes -->
<input class="nameInput" type="text" 
       style="min-height: 44px; font-size: 16px;" 
       data-bind="textInput: name" />

<!-- Larger tap targets for mobile -->
<button class="button" style="min-height: 44px; min-width: 44px;" 
        data-bind="click: deletePricingPlan">
    Delete
</button>
```

### 2. Accessibility Features

#### Keyboard Navigation
```razor
<!-- Grid keyboard navigation -->
<div class="packRulesContainer" data-bind="gridKeyboardNavigation: true">
    <!-- Table content -->
</div>

<!-- Tab order management -->
<input type="text" tabindex="1" data-bind="textInput: name" />
<select tabindex="2" data-bind="value: parentDeliveryPricingPlanId"></select>
<button tabindex="-1" class="deleteButton">×</button> <!-- Exclude from tab order -->
```

#### ARIA Labels and Roles
```razor
<!-- Screen reader support -->
<input type="text" 
       aria-label="Pricing plan name" 
       aria-required="true"
       aria-describedby="nameHelp"
       data-bind="textInput: name" />
<div id="nameHelp" class="formHelpText">Enter a unique name for this pricing plan</div>

<!-- Table accessibility -->
<table role="grid" aria-label="Pack pricing rules">
    <thead>
        <tr role="row">
            <th role="columnheader" aria-sort="none">Product</th>
            <th role="columnheader" aria-sort="none">Pack</th>
        </tr>
    </thead>
</table>
```

#### Focus Management
```javascript
// Focus management for dynamic content
addPackRule: function() {
    var newRule = new PackRuleModel();
    this.packRules.push(newRule);
    
    // Focus the new row's first input
    setTimeout(function() {
        $('.packRulesContainer tr:last-child input:first').focus();
    }, 100);
},

// Modal focus trapping
showDialog: function() {
    $('#dialog').modal('show');
    $('#dialog').on('shown.bs.modal', function() {
        $(this).find('input:first').focus();
    });
}
```

#### High Contrast Support
```css
/* High contrast mode support */
@media (prefers-contrast: high) {
    .button {
        border: 2px solid currentColor;
        background: ButtonFace;
        color: ButtonText;
    }
    
    .field-validation-error {
        border: 2px solid red;
        background: #ffebee;
    }
}

/* Reduced motion support */
@media (prefers-reduced-motion: reduce) {
    * {
        animation-duration: 0.01ms !important;
        animation-iteration-count: 1 !important;
        transition-duration: 0.01ms !important;
    }
}
```

### 3. Internationalization (i18n)

#### Localized Text
```razor
<!-- Server-side localization -->
@Mvvm.T["Plan Name:"]
@Mvvm.T["Parent Pricing Plan:"]

<!-- Dynamic localization -->
<span data-bind="text: $root.localizedResources.savingText"></span>

<!-- Formatted strings -->
@Mvvm.Format(Mvvm.T["Inherited from {0}"], parentPricingPlanName)
```

#### Number and Currency Formatting
```javascript
// Locale-aware formatting
costPlusInPercentage: ko.observable().extend({
    formatter: {
        read: function(value) {
            return (value * 100).toLocaleString() + '%';
        },
        write: function(value) {
            return parseFloat(value.replace('%', '')) / 100;
        }
    }
}),

price: ko.observable().extend({
    currency: {
        symbol: '$',
        precision: 2,
        locale: 'en-US'
    }
})
```

#### RTL Language Support
```css
/* RTL layout support */
[dir="rtl"] .buttonsContainer {
    flex-direction: row-reverse;
}

[dir="rtl"] .numericCell {
    text-align: left;
}

[dir="rtl"] .costPlusContainer {
    direction: ltr; /* Keep numbers left-to-right */
}
```

---

## JavaScript Functionality

### 1. Event Handling

#### User Interaction Events
```javascript
// Button click handlers
save: ko.command(function() {
    this.validateAndSave();
}),

cancel: ko.command(function() {
    if (this.hasUnsavedChanges()) {
        confirmNavigation(function() {
            window.location = cancelUrl;
        });
    } else {
        window.location = cancelUrl;
    }
}),

// Grid row events
deletePackRule: ko.command(function(rule) {
    confirmDelete(function() {
        this.packRules.remove(rule);
        this.recalculatePrices();
    }.bind(this));
})
```

#### Form Change Detection
```javascript
// Track changes for unsaved work warning
originalData: ko.observable(),
hasUnsavedChanges: ko.computed(function() {
    var current = JSON.stringify(this.toJSON());
    var original = JSON.stringify(this.originalData());
    return current !== original;
}),

// Warn before navigation
window.addEventListener('beforeunload', function(e) {
    if (viewModel.hasUnsavedChanges()) {
        e.preventDefault();
        e.returnValue = 'You have unsaved changes. Are you sure you want to leave?';
        return e.returnValue;
    }
});
```

### 2. AJAX Communication

#### API Call Patterns
```javascript
// Save operation
saveToServer: function() {
    return $.ajax({
        url: this.savePricingPlanUrl,
        type: 'POST',
        contentType: 'application/json',
        data: JSON.stringify(this.toSaveModel()),
        headers: {
            'RequestVerificationToken': this.antiForgeryToken
        }
    });
},

// Search operations
searchItems: ko.command(function(searchTerm) {
    return $.ajax({
        url: this.searchItemsUrl,
        type: 'POST',
        data: { searchTerm: searchTerm, maxResults: 20 }
    }).done(function(results) {
        this.availableItems(results);
    }.bind(this));
})
```

#### Error Handling
```javascript
// Global AJAX error handling
$(document).ajaxError(function(event, xhr, settings, thrownError) {
    if (xhr.status === 401) {
        window.location = '/login';
    } else if (xhr.status === 403) {
        showError('You do not have permission to perform this action.');
    } else if (xhr.status >= 500) {
        showError('A server error occurred. Please try again.');
    }
});

// Operation-specific error handling
save: ko.command(function() {
    this.saveToServer()
        .done(function(result) {
            if (result.success) {
                window.location = result.redirectUrl;
            } else {
                this.handleValidationErrors(result.errors);
            }
        }.bind(this))
        .fail(function(xhr) {
            showError('Failed to save pricing plan. Please try again.');
        });
})
```

### 3. Performance Optimization

#### Computed Observable Optimization
```javascript
// Throttled computeds for expensive calculations
effectivePrice: ko.computed(function() {
    return this.calculateEffectivePrice();
}).extend({ throttle: 100 }),

// Deferred computeds for non-critical updates
summaryText: ko.computed(function() {
    return this.generateSummary();
}).extend({ deferred: true })
```

#### Memory Management
```javascript
// Cleanup on page unload
window.addEventListener('beforeunload', function() {
    if (window.viewModel) {
        window.viewModel.dispose();
    }
});

// Subscription disposal
initialize: function() {
    this.subscriptions = [];
    
    this.subscriptions.push(
        this.parentDeliveryPricingPlanId.subscribe(function(newValue) {
            this.loadParentPlanData(newValue);
        }.bind(this))
    );
},

dispose: function() {
    this.subscriptions.forEach(function(subscription) {
        subscription.dispose();
    });
}
```

#### Lazy Loading
```javascript
// Lazy load expensive data
parentPackRules: ko.computed(function() {
    if (this.parentPackRulesEnabled() && !this._parentPackRulesLoaded) {
        this.loadParentPackRules();
    }
    return this._parentPackRules();
}),

loadParentPackRules: function() {
    if (this._parentPackRulesLoading) return;
    
    this._parentPackRulesLoading = true;
    $.ajax({
        url: this.parentPackRulesUrl,
        data: { planId: this.parentDeliveryPricingPlanId() }
    }).done(function(rules) {
        this._parentPackRules(rules);
        this._parentPackRulesLoaded = true;
    }.bind(this)).always(function() {
        this._parentPackRulesLoading = false;
    }.bind(this));
}
```

---

## Conclusion

The DeliveryPricingPlanEditFeature frontend represents a sophisticated, enterprise-grade user interface that combines modern web technologies to deliver a comprehensive pricing management experience. 

### Key Frontend Strengths

1. **Rich User Experience**: 
   - Dynamic form updates with real-time calculations
   - Intuitive hierarchical pricing plan selection
   - Advanced grid controls with keyboard navigation
   - Context-sensitive help and validation

2. **MVVM Architecture Excellence**:
   - Clean separation of concerns
   - Two-way data binding with observable patterns
   - Command pattern for user actions
   - Template-based dynamic content rendering

3. **Accessibility & Inclusivity**:
   - Full keyboard navigation support
   - Screen reader compatibility
   - High contrast mode support
   - International localization ready

4. **Performance Optimization**:
   - Lazy loading of expensive data
   - Throttled computed observables
   - Efficient template reuse
   - Memory management with proper cleanup

5. **Robust Error Handling**:
   - Multi-level validation (client and server)
   - Graceful error recovery
   - Auto-save functionality
   - User-friendly error messaging

6. **Import/Export Excellence**:
   - Intuitive file upload interface
   - Real-time progress feedback
   - Detailed error reporting
   - Template download for user guidance

### Frontend Innovation

The interface demonstrates advanced frontend patterns including:
- Conditional template rendering based on user permissions
- Dynamic pricing calculations with inheritance resolution
- Context-aware autocomplete with business rule filtering
- Multi-level collapsible sections for complex data organization
- Real-time validation with cross-field business rule enforcement

### User-Centric Design

The frontend prioritizes user productivity through:
- Minimal cognitive load with progressive disclosure
- Consistent interaction patterns across all components
- Visual hierarchy that guides user attention
- Efficient data entry workflows with smart defaults
- Comprehensive feedback for all user actions

This frontend implementation serves as a exemplary model for complex business application interfaces, demonstrating how modern web technologies can be leveraged to create powerful, user-friendly tools for enterprise pricing management.

---

*This documentation provides a complete guide to understanding every aspect of the DeliveryPricingPlanEditFeature frontend functionality, from basic form interactions to advanced MVVM patterns and accessibility features.*
