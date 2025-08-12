# DeliveryPricingPlanEditFeature Analysis

## Overview
The DeliveryPricingPlanEditFeature is a comprehensive module within the Seed.Aeon.Website application that manages delivery pricing plans for vending machine operations. This feature allows operators to create, edit, and manage hierarchical pricing structures with inheritance capabilities, category-level overrides, and individual item pricing rules.

## Business Point of View

### Core Business Purpose
The DeliveryPricingPlanEditFeature serves as the central pricing management system for delivery operations in the vending machine industry. It enables operators to:

1. **Create Hierarchical Pricing Structures**: Build parent-child relationships between pricing plans to enable inheritance and organizational efficiency
2. **Manage Product Pricing**: Set prices using multiple calculation methods (Cost Plus, Fixed Price, Parent Plan Plus)
3. **Category-Level Control**: Apply pricing rules at the item category level for bulk management
4. **Individual Item Overrides**: Fine-tune pricing for specific products when needed
5. **Multi-Branch Support**: Handle different pricing for different business branches
6. **Import/Export Capabilities**: Bulk manage pricing through Excel integration

### Business Workflows

#### 1. Pricing Plan Creation
- **New Plan Creation**: Operators can create standalone pricing plans or plans that inherit from existing parent plans
- **Inheritance Benefits**: Child plans automatically inherit pricing rules from parents, reducing management overhead
- **Override Capability**: Child plans can override specific rules while maintaining inheritance for others

#### 2. Pricing Rule Management
- **Cost Plus Pricing**: Set markup percentages above product cost
- **Fixed Price**: Set absolute prices for products
- **Parent Plan Plus**: Add fixed amounts or percentages to parent plan prices

#### 3. Category-Level Pricing
- **Bulk Rule Application**: Apply pricing rules to entire product categories
- **Pack Type Filtering**: Specify which pack types are affected by category rules
- **Inheritance Visualization**: See how category rules flow from parent to child plans

#### 4. Item-Level Pricing
- **Individual Product Control**: Override pricing for specific items
- **Multi-Branch Pricing**: Set different prices for different business branches
- **Invoice-Only Items**: Special handling for items that are invoice-only

#### 5. Plan Management
- **Usage Tracking**: View which delivery points use each pricing plan
- **Descendant Plans**: See which plans inherit from the current plan
- **Change History**: Track all modifications with audit trail
- **Assignment Management**: Understand plan usage across locations

### Business Rules

#### Inheritance Rules
- Child plans inherit all rules from parent plans unless explicitly overridden
- Multiple levels of inheritance are supported
- Overridden rules are clearly marked and tracked

#### Pricing Calculation Priority
1. Individual item rules (highest priority)
2. Category-level rules
3. Inherited parent plan rules
4. Default plan settings (lowest priority)

#### Validation Rules
- Cost Plus percentages must be valid for non-invoice-only items
- Duplicate rules are not allowed within the same plan
- Parent plan relationships cannot create circular dependencies

## Technical/Coding View

### Architecture Pattern
The feature follows the **MVC (Model-View-Controller)** pattern with additional separation of concerns:

```
Controllers/
├── DeliveryPricingPlanEditController.cs          # Main controller
├── DeliveryPricingPlanEditController.Validation.cs  # Validation logic
└── DeliveryPricingPlanEditController.ImportExport.cs # Import/Export functionality

Models/
├── EditInitialDataModel.cs                      # Main view model
├── ItemCategoryRuleModel.cs                     # Category rule model
├── PackRuleModel.cs                             # Item rule model
├── SavePricingPlanRequestModel.cs               # Save request model
└── Various supporting models...

Views/
├── Index.cshtml                                 # Main view
├── ExcelImportDialog.cshtml                     # Import dialog
└── DeleteDialog.cshtml                          # Delete confirmation
```

### Key Technical Components

#### 1. Controller Structure
The controller is split into multiple partial classes for organization:

- **Main Controller**: Handles routing, view rendering, and data loading
- **Validation Partial**: Contains all validation logic for save operations
- **ImportExport Partial**: Manages Excel import/export functionality

#### 2. Data Models

##### EditInitialDataModel
```csharp
public sealed class EditInitialDataModel : BaseInheritedPricingPlanModel
{
    public int? DeliveryPricingPlanId { get; set; }
    public string? Name { get; set; }
    public int? ParentDeliveryPricingPlanId { get; set; }
    public DeliveryPricingPlanPricingRuleType PricingRuleType { get; set; }
    public decimal? CostPlusInPercentage { get; set; }
    // ... additional properties
}
```

##### ItemCategoryRuleModel
```csharp
public sealed class ItemCategoryRuleModel : BaseRuleModel
{
    public string ItemCategoryName { get; set; }
    public ItemCategoryRulePackFilterTypeModel? PackFilterType { get; set; }
}
```

##### PackRuleModel
```csharp
public sealed class PackRuleModel : BaseRuleModel
{
    public int ItemId { get; set; }
    public IdNameCollection<PackModel> OrderedPacks { get; set; }
    public string ItemTitle { get; set; }
    public string? ItemCategoryName { get; set; }
    public bool IsInvoiceOnly { get; set; }
    public ICollection<BranchCostModel> OrderedBranchCosts { get; }
}
```

#### 3. Pricing Calculation Types
```csharp
public enum PriceCalculationType
{
    [EnumMemberDescription("Cost Plus")]
    CostPlus,           // Percentage markup over cost

    [EnumMemberDescription("Fixed Price")]
    FixedPrice,         // Absolute price amount

    [EnumMemberDescription("Parent Plan Plus")]
    ParentPlanPlus,     // Parent price + additional amount/percentage
}
```

#### 4. Data Access Layer
- **Repository Pattern**: `Repository.cs` handles all database operations
- **Lazy Loading**: Expensive operations are lazily loaded for performance
- **Connection Management**: Uses `ICurrentIdentityOperatorDataAccessFactory` for database connections

#### 5. Security & Authorization
```csharp
[Authorize(Roles = PermissionNames.AeonDeliveryPricingPlanDetailPage)]
public partial class DeliveryPricingPlanEditController
{
    [Authorize(Roles = PermissionNames.AeonDeliveryPricingPlanEditPage)]
    public ActionResult Edit(EditRoutingModel routingModel)

    // Additional role-based security checks throughout
}
```

## Frontend Architecture & Client-Side Logic

### TypeScript/Knockout.js Integration

The DeliveryPricingPlanEditFeature uses a sophisticated **MVVM (Model-View-ViewModel)** pattern implemented with Knockout.js and TypeScript for rich client-side interactivity.

#### Core Frontend Architecture

```typescript
// Main application structure
module Cantaloupe.Seed.Aeon.DeliveryPricingPlanEditScripts {
    export class RootViewModel {
        public validation = new Validation.ValidationContext(this);

        // Observable properties for two-way data binding
        public name: KnockoutObservable<string>;
        public description: KnockoutObservable<string>;
        public pricingRuleType: KnockoutObservable<DeliveryPricingPlanPricingRuleType>;
        public parentDeliveryPricingPlanId: KnockoutObservable<number>;

        // Observable arrays for dynamic lists
        public itemCategoryRules = ko.observableArray<ItemCategoryRule>([]);
        public packRules = ko.observableArray<PackRule>([]);

        // Commands for user actions
        public deleteItemCategoryRuleCommand = new Command<ItemCategoryRule>();
        public deletePackRuleCommand = new Command<PackRule>();
    }
}
```

### Client-Side Component Structure

#### 1. Root ViewModel (`RootViewModel.ts`)
The main view model orchestrates all client-side logic:

```typescript
export class RootViewModel {
    constructor(public source: IEditInitialDataModel) {
        // Initialize observables from server data
        this.name = ko.observable(source.Name);
        this.description = ko.observable(source.Description);
        this.pricingRuleType = ko.observable(source.PricingRuleType);

        // Set up reactive subscriptions
        this.pricingRuleType.subscribe(this.pricingRuleTypeChanged, this);
        this.parentDeliveryPricingPlanId.subscribe(this.parentPlanChanged, this);

        // Initialize validation rules
        this.validation.client(this.name, source.ServerLocalizedResources.NameDisplayName)
            .required()
            .maxLength(50);
    }

    // Reactive behavior when pricing rule type changes
    private pricingRuleTypeChanged(newValue: DeliveryPricingPlanPricingRuleType) {
        this.isParentPlusRuleSelected(newValue === DeliveryPricingPlanPricingRuleType.ParentPlanPlus);
        // Update UI state based on selected pricing rule
    }
}
```

#### 2. Item Category Rules (`ItemCategoryRule.ts`)
Manages category-level pricing with advanced autocomplete and validation:

```typescript
export class ItemCategoryRule extends BaseRule<IItemCategoryRuleModel> {
    public packFilterType: KnockoutObservable<IItemCategoryRulePackFilterTypeModel>;
    public packFilterTypes: CollectionSource<IItemCategoryRulePackFilterTypeModel>;

    constructor(source: IItemCategoryRuleModel, validation: ValidationContext) {
        super(source, /* autocomplete settings */);

        // Dynamic pack filter types based on pricing selection
        this.packFilterTypes = new CollectionSource(
            ko.observableArray(ViewModelLocator.getInstance().initialData.ItemCategoryRulePackFilterTypes),
            filterTypeArg => this.isPriceSelected() ?
                filterTypeArg.ItemCategoryRulePackType !== DeliveryPricingPlanItemCategoryRulePackType.AnyPack :
                true
        );

        // Conditional validation based on price calculation type
        const costPlusCondition = () => this.priceCalculationType() === PriceCalculationType.CostPlus;
        const fixedPriceCondition = () => this.priceCalculationType() === PriceCalculationType.FixedPrice;

        this.validation.client(this.costPlusInPercentage, "Cost Plus")
            .required(costPlusCondition)
            .range(-100, 99999, costPlusCondition);
    }
}
```

#### 3. Pack Rules (`PackRule.ts`)
Handles individual item pricing with multi-branch support:

```typescript
export class PackRule extends BaseRule<IPackRuleModel> {
    public isMultibranch: boolean;
    public cost: KnockoutComputed<number>;
    public branchMarkups: KnockoutObservableArray<BranchMarkup>;

    constructor(public source: IPackRuleModel) {
        super(source, /* configuration */);

        if (source && source.OrderedBranchCosts && source.OrderedBranchCosts.length) {
            this.isMultibranch = source.OrderedBranchCosts.length > 1;

            // Create computed observables for each branch
            this.branchMarkups = ko.observableArray(ko.utils.arrayMap(source.OrderedBranchCosts, arg => {
                var branchCost = ko.pureComputed(() =>
                    this.id() != null ? arg.Cost * this.packIdToItemCount[this.id()] : null
                );

                return new BranchMarkup(
                    arg.Name,
                    branchCost,
                    // Computed cost plus percentage
                    ko.pureComputed(() => this.isPriceSelected() ?
                        PackRule.calculateCostPlusInPercentage(this.price(), branchCost()) :
                        this.costPlusInPercentage()
                    ),
                    // Computed price amount
                    ko.pureComputed(() => !this.isPriceSelected() ?
                        PackRule.calculatePriceAmount(this.costPlusInPercentage(), branchCost()) :
                        this.price()
                    )
                );
            }));
        }
    }
}
```

### Razor View Integration with Knockout.js

#### 1. View Model Binding Setup
The Razor view uses strongly-typed model binders for seamless integration:

```csharp
// C# model binder definitions
static readonly ModelPropertyPathBinder<RootViewModel> rootViewModelBinder =
    ViewHelper.ModelPropertyPathAsStringBinder<RootViewModel>();

static readonly ModelPropertyPathBinder<ItemCategoryRule> itemCategoryRuleBinder =
    ViewHelper.ModelPropertyPathAsStringBinder<ItemCategoryRule>();
```

#### 2. Conditional Rendering with Knockout.js
The view uses Knockout.js conditional binding for dynamic UI:

```razor
<!-- Read-only vs Edit mode switching -->
<!-- ko switch: @rootViewModelBinder(arg => arg.source.IsReadOnly) -->
<!-- ko case: true -->
    <span translate="no">@rootViewModelBinder.Text(arg => arg.name)</span>
<!-- /ko -->
<!-- ko case: false -->
    <input class="nameInput" type="text" data-bind="textInput: @rootViewModelBinder(arg => arg.name)" />
<!-- /ko -->
<!-- /ko -->

<!-- Pricing rule type selection -->
<input id="costPlusRadio" type="radio"
       data-bind="checked: @rootViewModelBinder(arg => arg.pricingRuleType),
                  checkedValue: @((int)DeliveryPricingPlanPricingRuleType.CostPlusPercentage)" />

<!-- Dynamic parent plan selection -->
<select class="parentPricingPlanChooser"
        data-bind="options: @rootViewModelBinder(arg => arg.source.ParentPricingPlans),
                   optionsText: function(arg) { return new Array(arg.Level + 1).join('&#160&#160&#160') + arg.Name },
                   optionsValue: 'PricingPlanId',
                   value: @rootViewModelBinder(arg => arg.parentDeliveryPricingPlanId)">
</select>
```

#### 3. Template-Based Dynamic Content
Advanced template system for rendering rule collections:

```razor
<!-- Item Category Rules Template -->
<tbody data-bind="template: {
    name: @rootViewModelBinder(arg => arg.source.IsReadOnly) ?
        '@ReadOnlyItemCategoryRuleTemplateName' :
        '@ItemCategoryRuleTemplateName',
    foreach: @rootViewModelBinder(arg => arg.itemCategoryRules)
}, table: @rootViewModelBinder(arg => arg.itemCategoryRules)"></tbody>

@helper ItemCategoryTemplate(string templateName, bool isReadOnly, bool isParent) {
    using (Html.BeginTemplateContainer(templateName)) {
        {<tr data-row-key-index=""
             data-bind="@(isParent ? "css: { overriddenRule: " + itemCategoryRuleBinder(arg => arg.isOverridden) + " }" : null)">
            <td translate="no">
                @if (isReadOnly) {
                    <div>@itemCategoryRuleBinder.Text(arg => arg.name)</div>
                } else {
                    <input type="text" class="large"
                           data-bind="autocompleteValue: @itemCategoryRuleBinder(arg => arg.name)" />
                }
            </td>
            <!-- Additional columns with conditional rendering -->
        </tr>}
    }
}
```

### Advanced Client-Side Features

#### 1. Autocomplete Integration
Sophisticated autocomplete with server-side data sources:

```typescript
// Autocomplete configuration
constructor(source: IItemCategoryRuleModel) {
    super(
        source,
        (arg: IItemCategoryRuleModel) => arg.ItemCategoryName, // Display text
        ViewModelLocator.getInstance().initialData.SearchItemCategoriesUrl, // Data source URL
        selectItemCallback,  // Selection handler
        idChangedCallback,   // Change handler
        validation          // Validation context
    );
}
```

#### 2. Grid Keyboard Navigation
Enhanced user experience with keyboard navigation:

```razor
<div class="itemCategoryRulesContainer" data-bind="gridKeyboardNavigation: true">
    <!-- Grid content with keyboard support -->
</div>
```

#### 3. Computed Observables for Business Logic
Dynamic calculations based on user input:

```typescript
// Cost calculation based on pricing type
public cost: KnockoutComputed<number> = ko.pureComputed(() => {
    if (this.isPriceSelected()) {
        return PackRule.calculateCostPlusInPercentage(this.price(), this.branchCost());
    }
    return this.costPlusInPercentage();
});

// Reactive price calculation
public calculatedPrice: KnockoutComputed<number> = ko.pureComputed(() => {
    if (!this.isPriceSelected()) {
        return PackRule.calculatePriceAmount(this.costPlusInPercentage(), this.branchCost());
    }
    return this.price();
});
```

### Client-Side Validation Framework

#### 1. Multi-Level Validation
The feature implements comprehensive client-side validation:

```typescript
// Context-aware validation
this.validation.client(this.costPlusInPercentage, "Cost Plus")
    .required(() => this.priceCalculationType() === PriceCalculationType.CostPlus)
    .range(-100, 99999, () => this.priceCalculationType() === PriceCalculationType.CostPlus);

// Server-side validation integration
this.validation.client(this.packFilterType, "Pack Type").required();
```

#### 2. Real-Time Validation Feedback
Immediate validation feedback as users interact:

```razor
@Html.ValidationErrorMessagesMvvm(rootViewModelBinder(arg => arg.validation.errorMessages))

<!-- Field-level validation styling -->
<input type="text"
       data-bind="textInput: @itemCategoryRuleBinder(arg => arg.name),
                  css: { 'validation-error': @itemCategoryRuleBinder(arg => arg.validation.hasErrors) }" />
```

### Data Flow & State Management

#### 1. Application Initialization
```typescript
// Main program entry point
$(() => {
    Context.startApplication<IEditInitialDataModel>(initialDataModel => {
        ViewModelLocator.initialize(initialDataModel);
        return new RootViewModel(initialDataModel);
    });
});
```

#### 2. Server-Client Data Synchronization
```typescript
// Save operation with data transformation
public createSaveModel(): ISavePricingPlanRequestModel {
    return {
        Name: this.name(),
        Description: this.description(),
        PricingRuleType: this.pricingRuleType(),
        ItemCategoryRules: ko.utils.arrayMap(this.itemCategoryRules(), rule => rule.createSaveModel()),
        PackRules: ko.utils.arrayMap(this.packRules(), rule => rule.createSaveModel())
    };
}
```

#### 3. Reactive State Updates
```typescript
// Parent plan change triggers cascade updates
private parentPlanChanged(newParentId: number) {
    if (newParentId) {
        // Load parent plan data
        this.loadParentPlanData(newParentId).then(parentData => {
            // Update inherited rules
            this.updateInheritedRules(parentData);
            // Refresh UI state
            this.refreshPricingOptions();
        });
    }
}
```

### Performance Optimizations

#### 1. Lazy Loading & Computed Observables
```typescript
// Lazy initialization of expensive data
private readonly Lazy<IDictionary<int, ItemRow>> itemByIdMapLazy =
    new(repository.LoadItemByIdMap);

// Efficient computed observables
public readOnlyPackName: KnockoutComputed<string> = ko.pureComputed(() => {
    if (this.id() && this.source && this.source.OrderedPacks) {
        return ko.utils.arrayFirst(this.source.OrderedPacks, pack => pack.Id === this.id())?.Name;
    }
    return null;
});
```

#### 2. Template Reuse & Minimal DOM Updates
```razor
<!-- Single template for multiple scenarios -->
@helper SharedRuleTemplate(string templateName, bool isReadOnly) {
    <!-- Template adapts behavior based on parameters -->
}

<!-- Knockout.js minimizes DOM manipulation -->
<tbody data-bind="template: { name: 'ruleTemplate', foreach: rules }"></tbody>
```

### User Experience Features

#### 1. Progressive Enhancement
- Server-side rendering provides initial content
- Knockout.js enhances with interactivity
- Graceful degradation if JavaScript is disabled

#### 2. Visual State Indicators
```razor
<!-- Inheritance visualization -->
<tr data-bind="css: {
    overriddenRule: @ruleBinder(arg => arg.isOverridden),
    inheritedRule: @ruleBinder(arg => arg.isInherited),
    editableRule: !@ruleBinder(arg => arg.source.IsReadOnly)
}">
```

#### 3. Real-Time Updates
- Immediate feedback on form changes
- Dynamic calculation updates
- Live validation state changes

This comprehensive feature demonstrates advanced ASP.NET MVC patterns with sophisticated client-side interactivity, hierarchical data management, and enterprise-level validation and security features.
