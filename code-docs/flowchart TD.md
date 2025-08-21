# Delivery Pricing Plan Calculation Flowchart

```mermaid
flowchart TD
  A[Start: Need Final Price for Item, Pack in Child Plan] --> B{Exact pack price exists in<br/>Child Item Override?}
  B -->|Yes| P1[Price = Child Item Override<br/>no markup applied] --> Z[End]
  B -->|No| C{Exact pack price exists in<br/>Child Category Override?}
  C -->|Yes| P2[Price = Child Category Override<br/>no markup applied] --> Z

  C -->|No| D{Exact pack price exists in<br/>Parent Item Override?}
  D -->|Yes| P3[Price = Parent Item Override<br/>no markup applied] --> Z

  D -->|No| E{Exact pack price exists in<br/>Parent Category Override?}
  E -->|Yes| P4[Price = Parent Category Override<br/>no markup applied] --> Z

  E -->|No| F{Any price for this pack from overrides?}
  F -->|No| G[Compute via Base Rule] --> H{Child Markup Rule}
  F -->|Yes| IS[Use Immediate Smaller Pack within SAME source<br/>child item → child category → parent item → parent category]
  IS --> I{Immediate smaller pack found?}
  I -->|Yes| J[Price = Price of immediate smaller pack<br/>from that same source] --> Z
  I -->|No| G

  H -->|SameAsParent| HP[Adopt Parent Base Result for this item/pack<br/>including parent's own markup and costs] --> Z
  H -->|CostPlus x%| HC[Price = Cost × 1 + x%] --> Z
```

## Issues Fixed

1. **Added proper markdown structure** - Added title header and proper Mermaid code fencing with ```` ```mermaid ````
2. **Fixed arrow syntax** - Changed `-- Yes -->` to `-->|Yes|` for proper Mermaid syntax
3. **Cleaned up parentheses** - Removed problematic parentheses from node text
4. **Fixed multi-line text** - Properly formatted the long text in node IS without breaking lines incorrectly
5. **Standardized mathematical notation** - Changed `(1 + x%)` to `1 + x%` and `(x%)` to `x%`
6. **Improved readability** - Made edge labels consistent and clear throughout

The flowchart now follows proper Mermaid syntax and should render correctly in any Markdown parser that supports Mermaid diagrams.
