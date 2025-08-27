# :receipt: Pricing Plan Hierarchy – Rule Resolution System

**Comprehensive guide to final price resolution for Each, Box, and Case pack types in the Cantaloupe pricing hierarchy.**

*Last Updated: August 27, 2025*

---

## :dart: Core Resolution Principles

### :small_blue_diamond: Rule Priority Hierarchy (Top Wins)

```
1. Child Item Override     (Highest Priority)
2. Child Category Override
3. Parent Item Override  
4. Parent Category Override
5. Parent of Parent Item Override
6. Parent of Parent Category Override  (Lowest Priority)
```

### :small_blue_diamond: Resolution Logic Rules

1. **Priority (top wins):**  
   Child Item → Child Category → Parent Item → Parent Category → Parent of Parent Item → Parent of Parent Category  

2. **Direct Override:**  
   If pack override exists → use it as final (no markup).  

3. **No Override:**  
   Use **immediate smaller pack** in same level (e.g., Box from Each, Case from Box).  
   Always scale downward (never Each from Case).  

4. **Build Packs from Source:**  
   - Each overridden → build Box & Case from Each  
   - Box overridden → build Case from Box, Each → base rule  
   - Case overridden → Each & Box → base rule  

5. **Base Rule:**  
   `Cost * (1 + markup%)`  
   - Parent always has markup  
   - Child uses own markup or *SameAsParent*  

6. **SameAsParent:**  
   Copy parent’s price including markup for *Base Rule*

7. **Tie-breakers:**  
   - Item wins over Category  
   - Child wins over Parent  

---


### :triangular_ruler: Resolution Flow Diagram

```mermaid
flowchart TD
    A[Start: Calculate Pack Price] --> B{Direct Override Exists?}
    
    B -->|Yes| C[Apply Direct Override]
    C --> D[Final Price - No Markup]
    
    B -->|No| E{Smaller Pack Available?}
    E -->|Yes| F[Find Immediate Smaller Pack]
    F --> G[Calculate: Smaller Price * Pack Ratio]
    G --> H[Apply Scaling Logic]
    
    E -->|No| I{SameAsParent Rule?}
    I -->|Yes| J[Copy Parent Final Price]
    I -->|No| K[Apply Base Rule]
    K --> L["Cost * (1 + Markup Rate)"]
    
    H --> M[Build Other Pack Sizes]
    J --> M
    L --> M
    
    M --> N[Validate Against Priority Hierarchy]
    N --> O[Final Price Resolution]
    
    style A fill:#e1f5fe
    style D fill:#c8e6c9
    style O fill:#c8e6c9
    style C fill:#fff3e0
    style J fill:#f3e5f5
```

---

## :gear: Implementation Examples

### Example 1: Direct Override Scenario
```
Scenario: Child has specific Box override
├── Child Item Box: $5.00 (override)
├── Child Category Each: $1.50 
└── Parent Category Box: $4.50

Result: Box = $5.00 (direct override, no markup)
```

### Example 2: Scaling from Each
```
Scenario: Box scales from Each rule
├── Child Category Each: $1.00 (override)  
├── Pack Quantities: Each=1, Box=24
└── No Box-specific override exists

Result: Box = $1.00 * 24 = $24.00
```

### Example 3: Base Rule Fallback
```
Scenario: No overrides available
├── Unit Cost: $0.50
├── Plan Markup: 15%
└── No pack-specific overrides

Result: Each = $0.50 * (1 + 0.15) = $0.575
```

### Example 4: SameAsParent Inheritance
```
Scenario: Child inherits parent pricing
├── Parent Each: $1.20 (with 20% markup applied)
├── Child Plan: SameAsParent = true
└── No child-specific overrides

Result: Child Each = $1.20 (copies parent final price)
```

---

## :warning: Critical Edge Cases

### Edge Case 1: Child Category vs Parent Item
```
Setup:
├── Parent Item Box: $5.00 (specific override)
└── Child Category Box: $4.00 (category override)

Resolution: Child Category wins ($4.00)
Priority: Child Category > Parent Item
```

### Edge Case 2: Multi-Level Scaling Prevention  
```
Setup:
├── Case Override: $50.00
├── Box: No override (needs price)
└── Each: No override (needs price)

Resolution: 
├── Box uses base rule (Cost * Markup) - NO reverse scaling from Case
└── Each uses base rule (Cost * Markup) - NO reverse scaling from Case
```

### Edge Case 3: Same-Level Item vs Category Conflict
```
Setup:
├── Child Item Each: $2.00 (specific item rule)
└── Child Category Each: $1.50 (category rule)

Resolution: Item rule wins ($2.00)
Priority: Item > Category at same level
```

---

## :memo: Best Practices

### ✅ **DO**
- Always check for direct overrides first
- Scale only from smaller to larger pack sizes
- Apply markup only to base rule calculations
- Respect hierarchy priority strictly
- Use SameAsParent for simple inheritance scenarios

### ❌ **DON'T**
- Never scale Each from Case (reverse scaling)
- Don't apply markup to direct overrides
- Don't skip hierarchy levels in priority checking
- Don't mix scaling and base rule markup application

---

## :books: Related Documentation

- **[PricingPlan Test Coverage](pricing-plan-test-data-analysis.md)** - Comprehensive test scenarios and edge cases
- **[Pricing Plan Integration Tests](pricing-plan-integration-tests.md)** - Test implementation details
- **[Delivery Pricing Plan Architecture](pricing-plan-calculation-system.md)** - System architecture overview

---

*This document provides the definitive guide for implementing and testing price resolution logic in the Cantaloupe pricing plan hierarchy system.*
