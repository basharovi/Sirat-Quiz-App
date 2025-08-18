# Pricing Plan System - User Flow & Decision Diagrams

## Overview
This document provides visual flow diagrams and decision trees for the Cantaloupe Pricing Plan calculation system, complementing the main technical documentation. It focuses on user interactions, system decision points, and end-to-end processing flows.

## Complete End-to-End User Flow

### High-Level Process Flow
```mermaid
flowchart TD
    A[User POST LoadItem] --> B[DeliveryOrderEditController]
    B --> C[LoadPricingPlanId]
    C --> D{PricingPlan Found?}
    D -->|No| Z[Return Empty]
    D -->|Yes| E[PricingPlan.Load]
    E --> F[Build PricingPlan Instance]
    F --> G[LoadMachineBranchId]
    G --> H[LoadItemCost with BranchId]

    H --> I[CreateItems with Resolved Cost]
    I --> J[Create PackModels]
    J --> K[Calculate Price for Each Pack]
    K --> L[Apply Pricing Rules]
    L --> M[Finalize and Round Price]
    M --> N[Return JSON Response]

    style Z fill:#ffcccc
    style N fill:#ccffcc
```

### Detailed Request Processing Flow
```mermaid
flowchart TD
    A[User Triggers Load Item] --> B[DeliveryOrderEditController.LoadItem]
    B --> C[LoadPricingPlanId from DB]
    C --> D{PricingPlan Found?}
    D -->|No| E[Return Error]
    D -->|Yes| F[PricingPlan.Load]

    F --> G[Load Base Plan Data]
    G --> H[Build Inheritance Chain]
    H --> I[Load Pack Rules Dictionary]
    I --> J[Load Category Rules List]
    J --> K[Create SharedPricingPlans Instance]

    K --> L[CreateItems Manager Call]
    L --> M[Query Item-Pack Combinations]
    M --> N[Load Branch-Aware Item Costs]

    N --> O[Calculate Price for Each Pack]
    O --> P[Create PackModel with Price]
    P --> Q{More Packs?}
    Q -->|Yes| O
    Q -->|No| R[Assemble ItemModels and Return JSON]

    style E fill:#ffcccc
    style R fill:#ccffcc
```

## Price Calculation Decision Flow

### Main Calculation Logic Flow
```mermaid
flowchart TD
    A[CalculatePrice Called] --> B[Check Pack-Specific Rules]
    B --> C{Pack Rule Exists?}
    C -->|Yes| D{Has Fixed Price?}
    C -->|No| E[Check Category Rules]

    D -->|Yes| F[Use Fixed Price from Pack Rule]
    D -->|No| G{Has CostPlus Rate Override?}
    G -->|Yes| H[Apply Pack-Level CostPlus Rate]
    G -->|No| E

    E --> I[Iterate Category Rules]
    I --> J{Rule Matches Item/Category/Pack?}
    J -->|No| K{More Category Rules?}
    J -->|Yes| L{Has Fixed Price?}
    L -->|Yes| M[Use Fixed Price from Category Rule]
    L -->|No| N{Has CostPlus Rate?}
    N -->|Yes| O[Apply Category-Level CostPlus Rate]
    N -->|No| K

    K -->|Yes| I
    K -->|No| P[Use Plan Default CostPlus Rate]

    H --> Q[Calculate Final Price]
    O --> Q
    P --> Q

    Q --> R{Item Cost Available?}
    R -->|No| S[Return null]
    R -->|Yes| T{Is Invoice-Only Item?}
    T -->|Yes| U[Return Cost with No Markup]
    T -->|No| V[Calculate Cost times Rate]
    V --> W[Apply Rounding and Caps]
    U --> W
    F --> W
    M --> W

    W --> X[Return Final Price]

    style F fill:#e1f5fe
    style M fill:#e1f5fe
    style U fill:#fff3e0
    style S fill:#ffebee
    style X fill:#e8f5e8
```

### Pack Allowance Decision Tree
```mermaid
flowchart TD
    A[CheckPackAllowed Called] --> B{What is PackFilterType?}
    
    B -->|AnyPack| C[ALLOW: Return true]
    
    B -->|AnyPackButNotEachWithoutOverride| D{Is Pack 'Each' type?}
    D -->|No| C
    D -->|Yes| E{Pack has specific rule?}
    E -->|Yes| C
    E -->|No| F[BLOCK: Return false]
    
    B -->|OnlyWithOverride| G{Pack has specific rule?}
    G -->|Yes| C
    G -->|No| F
    
    style C fill:#c8e6c9
    style F fill:#ffcdd2
```

### Category Rule Matching Logic
```mermaid
flowchart TD
    A[Category Rule Check] --> B{Rule PackType?}
    
    B -->|SpecificPack| C{Pack name matches DefaultPackTypeName?}
    C -->|Yes| D[MATCH: Apply rule]
    C -->|No| E[NO MATCH: Skip rule]
    
    B -->|DefaulForDeliveryPack| F{Is pack marked as default for delivery?}
    F -->|Yes| D
    F -->|No| E
    
    B -->|AnyPack| D
    
    style D fill:#c8e6c9
    style E fill:#ffcdd2
```

## Inheritance Chain Resolution

### Parent Plan Traversal Flow
```mermaid
flowchart TD
    A[Start with Current Pricing Plan] --> B[Load Plan Data from DB]
    B --> C[Add Current Plan Rules to List]
    C --> D{Plan Has Parent?}
    D -->|No| E[Rules Collection Complete]
    D -->|Yes| F[Load Parent Plan Data]
    F --> G[Add Parent Rules to List]
    G --> H[Set Parent as Current Plan]
    H --> D
    E --> I[Return Ordered Rules List]

    style E fill:#e8f5e8
    style I fill:#e8f5e8
```

### Effective Date Handling
```mermaid
flowchart TD
    A[Load Pricing Plan] --> B[Get Effective UTC DateTime]
    B --> C[Load Plan History at Date]
    C --> D{Plan exists at date?}
    D -->|No| E[Throw PricingPlanNotFoundException]
    D -->|Yes| F[Load Rules at Effective Date]
    F --> G[Traverse Parent Chain at Same Date]
    G --> H[Build Complete Rule Hierarchy]
    
    style E fill:#ffcdd2
    style H fill:#e8f5e8
```

## Error Handling & Edge Cases

### Exception Flow Chart
```mermaid
flowchart TD
    A[Pricing Calculation Start] --> B{Pricing Plan ID exists?}
    B -->|No| C[UserFriendlyException: PricingPlanNotFound]
    
    B -->|Yes| D[Load Pricing Plan]
    D --> E{Plan data loaded successfully?}
    E -->|No| F[DeliveryManager.CreatePricingPlanNotFoundException]
    
    E -->|Yes| G[Calculate Price]
    G --> H{Item cost available?}
    H -->|No| I[Return null - Cannot calculate]
    
    H -->|Yes| J{Is cost negative?}
    J -->|Yes| K[Log Warning, Use absolute value]
    
    J -->|No| L[Proceed with calculation]
    K --> L
    L --> M[Apply cost-plus formula]
    M --> N[Round to 2 decimal places]
    N --> O[Return calculated price]
    
    style C fill:#ffcdd2
    style F fill:#ffcdd2
    style I fill:#fff3e0
    style O fill:#e8f5e8
```

### Special Case Handling
```mermaid
flowchart TD
    A[Begin Special Case Checks] --> B{Is Invoice-Only Item?}
    B -->|Yes| C[Return Cost with No Markup]
    B -->|No| D{Is Item Cost Zero?}
    D -->|Yes| E[Return Zero Price]
    D -->|No| F{Is CostPlus Rate Zero?}
    F -->|Yes| G[Return Item Cost As-Is]
    F -->|No| H[Calculate Cost times Rate]
    H --> I{Apply Price Caps?}
    I -->|Yes| J[Apply Cap and Log]
    I -->|No| K[Round to Standard Precision]
    J --> L[Return Final Capped Price]
    K --> L

    style C fill:#fff3e0
    style E fill:#fff3e0
    style G fill:#e3f2fd
    style L fill:#e8f5e8
```

## Performance Optimization Flow

### Caching and Lazy Loading Strategy
```mermaid
flowchart TD
    A[Pricing Plan Creation] --> B[Create with Function Delegates]
    B --> C[itemIdPacksDictionaryLoader: Lazy]
    B --> D[invoiceOnlyItemIdsLoader: Lazy]
    
    E[First Price Calculation] --> F{Pack dictionary loaded?}
    F -->|No| G[Execute itemIdPacksDictionaryLoader]
    G --> H[Cache pack dictionary]
    F -->|Yes| I[Use cached pack dictionary]
    
    I --> J{Invoice-only list loaded?}
    J -->|No| K[Execute invoiceOnlyItemIdsLoader]
    K --> L[Cache invoice-only list]
    J -->|Yes| M[Use cached invoice-only list]
    
    H --> M
    L --> M
    M --> N[Proceed with calculation]
    
    style G fill:#e3f2fd
    style K fill:#e3f2fd
    style I fill:#e8f5e8
    style M fill:#e8f5e8
```

## Database Query Optimization

### Single Query Strategy
```mermaid
flowchart LR
    A[Single Database Query] --> B[Item Table JOIN]
    B --> C[Pack Table JOIN]  
    C --> D[DeliveryOrderTemplatePack JOIN]
    D --> E[Combined Result Set]
    
    E --> F[In-Memory Processing]
    F --> G[Group by Item]
    G --> H[Create Item-Pack Models]
    H --> I[Apply Pricing to Each Pack]
    
    style A fill:#e3f2fd
    style E fill:#f3e5f5
    style I fill:#e8f5e8
```

## Real-World Calculation Examples

### Example 1: Simple Cost-Plus
```mermaid
flowchart TD
    A["Item: Coca-Cola<br/>Cost: $1.20<br/>Pack: 12-pack<br/>Cost-Plus Rate: 25%"] 
    A --> B["Calculation: $1.20 × 1.25"]
    B --> C["Result: $1.50"]
    C --> D["Rounded: $1.50"]
    
    style A fill:#e3f2fd
    style D fill:#e8f5e8
```

### Example 2: Pack Rule Override
```mermaid
flowchart TD
    A["Item: Premium Snack<br/>Cost: $2.00<br/>Pack: Single<br/>Pack Rule: Fixed $3.99"]
    A --> B["Check Pack Rules"]
    B --> C["Pack Rule Found: Fixed Price"]
    C --> D["Return: $3.99<br/>(Ignores cost-plus)"]
    
    style A fill:#e3f2fd
    style D fill:#e8f5e8
```

### Example 3: Category Rule Application
```mermaid
flowchart TD
    A["Item: Chips (Snacks Category)<br/>Cost: $1.80<br/>Pack: Default Delivery<br/>Category Rule: 30% markup"]
    A --> B["No Pack Rule Found"]
    B --> C["Check Category Rules"]
    C --> D["Snacks Category Rule Matches"]
    D --> E["Apply 30% rate: $1.80 × 1.30"]
    E --> F["Result: $2.34"]
    
    style A fill:#e3f2fd
    style F fill:#e8f5e8
```

## Summary

This user flow and decision diagram documentation provides:

1. **Complete end-to-end process visualization** from web request to final price
2. **Decision tree diagrams** for all major calculation branches
3. **Error handling flows** for exception scenarios
4. **Performance optimization strategies** with caching and lazy loading
5. **Real-world calculation examples** showing practical applications

These diagrams complement the main technical documentation by providing visual representations of the complex pricing logic, making it easier for developers to understand the system's decision-making process and implement changes or troubleshoot issues.
