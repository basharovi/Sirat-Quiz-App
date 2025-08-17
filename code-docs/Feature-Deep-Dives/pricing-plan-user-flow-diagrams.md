# Pricing Plan System - User Flow & Decision Diagrams

## Overview
This document provides visual flow diagrams and decision trees for the Cantaloupe Pricing Plan calculation system, complementing the main technical documentation. It focuses on user interactions, system decision points, and end-to-end processing flows.

## Complete End-to-End User Flow

### High-Level Process Flow
```mermaid
sequenceDiagram
    participant User as User Browser
    participant Controller as DeliveryOrderEditController
    participant PackManager as DeliveryOrderTemplatePackManager
    participant PricingPlan as Delivery.PricingPlan
    participant SharedPP as SharedPricingPlans.PricingPlan
    participant Database as Database

    User->>Controller: POST /LoadItem (MachineId, ItemId)
    Controller->>Database: LoadPricingPlanId(MachineId)
    Database-->>Controller: PricingPlanId
    
    Controller->>PricingPlan: Load(ConnectionInfo, PricingPlanId)
    PricingPlan->>Database: Load pricing plan data + inheritance chain
    Database-->>PricingPlan: PricingPlan data, Parent plans, Rules
    PricingPlan->>SharedPP: new PricingPlan(costPlus, filter, rules...)
    SharedPP-->>PricingPlan: Initialized pricing plan
    PricingPlan-->>Controller: PricingPlan instance
    
    Controller->>PackManager: CreateItems(machineId, itemCosts, pricingPlan...)
    
    loop For each item pack
        PackManager->>SharedPP: CalculatePrice(packId, itemId, cost...)
        SharedPP->>SharedPP: Check pack rules
        SharedPP->>SharedPP: Check category rules  
        SharedPP->>SharedPP: Apply cost-plus calculation
        SharedPP-->>PackManager: Calculated price
    end
    
    PackManager-->>Controller: ItemModels with calculated prices
    Controller-->>User: JSON response with priced items
```

### Detailed Request Processing Flow
```mermaid
flowchart TD
    A[User clicks Load Item] --> B[DeliveryOrderEditController.LoadItem]
    B --> C{Machine has Pricing Plan?}
    C -->|No| D[Throw PricingPlanNotFound Exception]
    C -->|Yes| E[Load PricingPlan.Load(connectionInfo, planId)]
    
    E --> F[Load Base Pricing Plan Row]
    F --> G[Build Inheritance Chain]
    G --> H[Load Pack Rules Dictionary]
    H --> I[Load Category Rules List]
    I --> J[Create SharedPricingPlans Instance]
    
    J --> K[DeliveryOrderTemplatePackManager.CreateItems]
    K --> L[Query Item-Pack Combinations]
    L --> M[Load Item Costs]
    
    M --> N{For Each Pack}
    N --> O[Call pricingPlan.CalculatePrice]
    O --> P[Create PackModel with Price]
    P --> Q{More Packs?}
    Q -->|Yes| N
    Q -->|No| R[Create ItemModels Collection]
    
    R --> S[Return JSON Response to User]
    S --> T[User Sees Priced Items]
    
    style D fill:#ffcccc
    style T fill:#ccffcc
```

## Price Calculation Decision Flow

### Main Calculation Logic Flow
```mermaid
flowchart TD
    A[CalculatePrice Called] --> B[Check Pack-Specific Rules]
    B --> C{Pack Rule Exists?}
    C -->|Yes| D{Rule Has Fixed Price?}
    C -->|No| E[Check Category Rules]
    
    D -->|Yes| F[Return Fixed Price]
    D -->|No| G{Rule Has Cost-Plus Rate?}
    G -->|Yes| H[Calculate with Pack Rate]
    G -->|No| E
    
    E --> I{Loop Category Rules}
    I --> J{Rule Matches Category?}
    J -->|No| K{More Rules?}
    J -->|Yes| L{Pack Type Matches?}
    
    L -->|No| K
    L -->|Yes| M{Rule Has Fixed Price?}
    M -->|Yes| N[Return Category Fixed Price]
    M -->|No| O{Rule Has Cost-Plus Rate?}
    O -->|Yes| P[Calculate with Category Rate]
    O -->|No| K
    
    K -->|Yes| I
    K -->|No| Q[Use Default Cost-Plus Rate]
    
    H --> R[CalculateCostPlusRatePackPrice]
    P --> R
    Q --> R
    
    R --> S{Item Cost Available?}
    S -->|No| T[Return null]
    S -->|Yes| U{Is Invoice-Only Item?}
    U -->|Yes| V[Return $0.00]
    U -->|No| W[Calculate: cost × (1 + rate)]
    W --> X[Round to 2 decimal places]
    
    F --> Y[Round and Return]
    N --> Y
    X --> Y
    V --> Y
    Y --> Z[Final Price]
    
    style F fill:#e1f5fe
    style N fill:#e1f5fe
    style V fill:#fff3e0
    style T fill:#ffebee
    style Z fill:#e8f5e8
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
    A[Start with Current Pricing Plan] --> B[Load Plan Data from Database]
    B --> C[Add Current Plan Rules to List]
    C --> D{Plan has Parent?}
    
    D -->|No| E[Rules Collection Complete]
    D -->|Yes| F[Load Parent Plan Data]
    F --> G[Add Parent Rules to List]
    G --> H[Set Parent as Current Plan]
    H --> D
    
    E --> I[Return Hierarchically Ordered Rules]
    
    style I fill:#e8f5e8
    
    subgraph "Rule Priority Order"
    J[1. Current Plan Rules - HIGHEST]
    K[2. Immediate Parent Rules]
    L[3. Grandparent Rules]
    M[4. ... (up the chain)]
    N[5. Root Parent Rules - LOWEST]
    end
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
    A[Special Case Check] --> B{Is Invoice-Only Item?}
    B -->|Yes| C[Return $0.00 - Free for invoice]
    
    B -->|No| D{Cost-Plus Rate Calculation}
    D --> E{Item cost is zero?}
    E -->|Yes| F[Return $0.00 - No markup on zero]
    
    E -->|No| G{Cost-Plus Rate is zero?}
    G -->|Yes| H[Return item cost as-is]
    
    G -->|No| I[Calculate: cost × (1 + rate)]
    I --> J{Result exceeds maximum?}
    J -->|Yes| K[Apply maximum price cap]
    J -->|No| L[Return calculated result]
    
    K --> M[Log pricing cap applied]
    M --> N[Return capped price]
    
    style C fill:#fff3e0
    style F fill:#fff3e0
    style H fill:#e3f2fd
    style L fill:#e8f5e8
    style N fill:#fff8e1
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
