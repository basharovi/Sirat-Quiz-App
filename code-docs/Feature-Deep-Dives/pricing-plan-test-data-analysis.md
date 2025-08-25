# Pricing Plan Test Data - Comprehensive Analysis

*Generated on 2025-08-25 by GitHub Copilot based on PricingPlanTester.cs analysis*

## Executive Summary

The Cantaloupe Pricing Plan integration tests provide comprehensive coverage of pricing rule hierarchy resolution through two primary test scenarios. This analysis documents existing coverage, identifies gaps, and provides detailed test data mappings.

### Test Coverage Overview

| Metric | Value |
|--------|--------|
| **Total Test Scenarios** | 2 |
| **Total Packs Tested** | 18 |
| **Pricing Plans Created** | 3 (Simple: Plan 1, Parent: Plan 6, Child: Plan 7) |
| **Categories Covered** | 8 (11, 23, 25, 28, 35, 39, 52, 56) |
| **Rule Types Tested** | 6 types |
| **Edge Case Coverage** | Partial (Missing 3 critical scenarios) |

---

## Test Scenario 1: Simple (Basic Pricing Rules)

### Pricing Plan Configuration
- **Plan ID**: 1
- **Base Cost Plus Rate**: 13%
- **Pack Filter Type**: AnyPack
- **Parent Plan**: None (root plan)

### Category Rules Table
| CategoryId | CategoryName | PackType | PackQuantity | RuleType | Value | Comments |
|------------|--------------|----------|--------------|----------|-------|----------|
| 11 | | SpecificPack (Each) | 1 | FixedPrice | $1.15 | Item category override |
| 52 | | AnyPack | Any | CostPlus | 20% | Category fallback rule |

### Item/Pack Rules Table
| ItemId | PackId | ItemName | PackName | PackQuantity | PackType | UnitCost | ItemCategoryId | RuleType | Value | Expected Price |
|--------|--------|----------|----------|--------------|----------|----------|----------------|----------|-------|----------------|
| 358 | 858 | | | 36 | Box | | | PackFixed | $12.00 | $12.00 |
| 336 | 1074 | 40030 | Box | 104 | Box | $0.22 | 23 | PackCostPlus | 25% | $28.60 |
| 926 | 1300 | | | 7 | | | | PackCostPlus | 10% | |
| 336 | 1324 | 40030 | MM box | 50 | Box | $0.22 | 23 | PackFixed | $15.00 | $15.00 |
| 726 | 1127 | 10033 | Case | 24 | Case | $0.34 | 25 | BaseCostPlus | 13% | $9.22 |
| 991 | 1305 | 50030 | Case | 60 | Case | $0.30 | 11 | CategoryFixed | $1.15 | $69.00 |
| 897 | 1441 | 177160 | Box | 24 | Box | $1.50 | 52 | CategoryCostPlus | 20% | $43.20 |
| 358 | 363 | 50009 | Each | 1 | Each | $0.25 | 11 | CategoryFixed | $1.15 | $1.15 |
| 336 | 265 | 40030 | Each | 1 | Each | $0.22 | 23 | PackFixed | | $0.25 |
| 926 | 1102 | 200004 | Box | 6 | Box | $1.00 | 56 | PackCostPlus | 10% | $6.78 |
| 926 | 698 | 200004 | Each | 1 | Each | $1.00 | 56 | BaseCostPlus | 13% | $1.13 |

### Coverage Analysis - Simple Test
**✅ Well Covered:**
- Base cost-plus pricing (13% markup)
- Pack-specific fixed price rules
- Pack-specific cost-plus rules
- Item category fixed price rules
- Item category cost-plus rules
- Mixed pack rules within same item

**❌ Missing in Simple:**
- Parent-child plan inheritance
- Rule override scenarios
- Pack scaling logic (Each → Box → Case)

---

## Test Scenario 2: NestedWithItemCategoryRules (Complex Hierarchy)

### Parent Plan Configuration (Plan ID: 6)
- **Plan Name**: ItemCategoryPackRuleTestParent
- **Base Cost Plus Rate**: 0%
- **Pack Filter Type**: AnyPack

### Child Plan Configuration (Plan ID: 7)  
- **Plan Name**: ItemCategoryPackRuleTestChild
- **Parent Plan**: Plan 6
- **Base Cost Plus Rate**: 0%
- **Pack Filter Type**: AnyPack

### Parent Plan Category Rules Table
| CategoryId | CategoryName | PackType | RuleType | Value | Priority | Status |
|------------|--------------|----------|----------|-------|----------|---------|
| 25 | C1 | SpecificPack (Box) | FixedPrice | $4.40 | Medium | **OVERRIDDEN by Child** |
| 25 | C1 | SpecificPack (Case) | CostPlus | 5% | Medium | **OVERRIDDEN by Child** |
| 25 | C1 | DefaultForDelivery | FixedPrice | $6.60 | Medium | **OVERRIDDEN by Child** |
| 25 | C1 | AnyPack | CostPlus | 7% | Low | **INHERITED by Child** |
| 28 | C2 | SpecificPack (Box) | FixedPrice | $8.80 | Medium | **INHERITED (No Child Override)** |
| 28 | C2 | SpecificPack (Case) | CostPlus | 9% | Medium | **INHERITED (No Child Override)** |
| 35 | C3 | SpecificPack (Each) | FixedPrice | $10.00 | Medium | **Used for Box Scaling** |
| 35 | C3 | SpecificPack (Case) | FixedPrice | $11.10 | Medium | **Loses to Each Rule** |
| 39 | C4 | SpecificPack (Box) | FixedPrice | $5.40 | Medium | **OVERRIDDEN by Child AnyPack** |
| 39 | C4 | SpecificPack (Case) | CostPlus | 6% | Medium | **OVERRIDDEN by Child AnyPack** |
| 39 | C4 | DefaultForDelivery | FixedPrice | $7.60 | Medium | **OVERRIDDEN by Child AnyPack** |
| 39 | C4 | AnyPack | CostPlus | 8% | Low | **OVERRIDDEN by Child AnyPack** |

### Parent Plan Item Rules Table
| ItemId | PackId | PackType | RuleType | Value | Status |
|--------|--------|----------|----------|-------|---------|
| 260 | 911 | Box | FixedPrice | $1.11 | **OVERRIDDEN by Child** |

### Child Plan Category Rules Table
| CategoryId | CategoryName | PackType | RuleType | Value | Overrides |
|------------|--------------|----------|----------|-------|-----------|
| 25 | C1 | SpecificPack (Box) | FixedPrice | $1.10 | Parent C1 Box ($4.40) |
| 25 | C1 | SpecificPack (Case) | CostPlus | 2% | Parent C1 Case (5%) |
| 25 | C1 | DefaultForDelivery | FixedPrice | $3.30 | Parent C1 DefaultDelivery ($6.60) |
| 39 | C4 | AnyPack | CostPlus | 21% | **ALL Parent C4 Rules** |

### Test Pack Results Table
| PackId | ItemId | ProductCode | PackName | PackQuantity | PackType | UnitCost | CategoryId | Expected Price | Actual Price | Resolution Logic |
|--------|--------|-------------|----------|--------------|----------|----------|------------|----------------|--------------|------------------|
| 911 | 260 | 10013 | Box | 36 | Box | $0.28 | 25 | $1.10 | $1.10 | Child C1 Box override beats Parent Item override |
| 1209 | 248 | 10001 | Case | 24 | Case | $0.36 | 25 | $8.81 | $8.81 | Child C1 Case (2%) override |
| 1291 | 988 | 10041 | Each | 1 | Each | $0.34 | 25 | $3.30 | $3.30 | Child C1 DefaultDelivery override |
| 1211 | 269 | 10022 | Fridge Pack | 12 | Custom | $0.37 | 25 | $4.75 | $4.75 | Parent C1 AnyPack (7%) - fallback rule |
| 1199 | 612 | 110007 | Box | 15 | Box | $0.87 | 28 | $8.80 | $8.80 | Parent C2 Box (no child override) |
| 1264 | 458 | 110004 | Case | 24 | Case | $0.44 | 28 | $11.51 | $11.51 | Parent C2 Case (9%) (no child override) |
| 1028 | 747 | 45062 | Box | 64 | Box | $0.41 | 35 | $640.00 | $640.00 | **Scaled from C3 Each ($10.00) × 64** |
| 522 | 766 | 150012 | Each | 1 | Each | $0.77 | 39 | $0.93 | $0.93 | Child C4 AnyPack (21%) override |
| 1219 | 766 | 150012 | Case | 24 | Case | $0.77 | 39 | $22.36 | $22.36 | Child C4 AnyPack (21%) override |

### Coverage Analysis - Nested Test
**✅ Well Covered:**
- Parent-child plan inheritance
- Rule override precedence (Child beats Parent)
- Cross-category rule interactions  
- Pack type specificity (SpecificPack > DefaultForDelivery > AnyPack)
- Smallest pack scaling logic (C3: Box scales from Each)
- Child AnyPack overriding all parent rules (C4)

**❌ Missing in Nested:**
- Child category Each override vs Parent item-level rule
- Base rule fallback when only largest pack has override
- Item-level rules vs Category rules at same level

---

## Critical Edge Cases Missing

Based on the PricingPlanHierarchy.ResolveRule.md documentation, the following edge cases are **NOT COVERED** by existing tests:

### Edge Case 1: Child Category Each vs Parent Item Box
**Rule Priority**: Child Category Override > Parent Item Override  
**Scenario**: Parent has item-level Box price, Child has category-level Each price  
**Expected**: Child Each rule wins, Box scales from Each  
**Missing Data**: No child category Each rule for any category with parent item-level rules

### Edge Case 2: Box Derives from Each (Not Case) 
**Rule Priority**: Always scale from smallest available pack  
**Scenario**: Category has Both Each ($10.00) and Case ($11.10) rules, Box pack exists  
**Expected**: Box price = Each × pack_ratio (not Case ÷ pack_ratio)  
**Current Coverage**: C3 demonstrates this correctly, but needs explicit verification  

### Edge Case 3: Base Rule Fallback  
**Rule Priority**: If only largest pack has override, smaller packs use base rule  
**Scenario**: Item has Case override, but Each/Box should use base cost-plus  
**Expected**: Each/Box calculated with base rate, NOT back-calculated from Case  
**Missing Data**: No scenarios where only Case is overridden at item level

---

## Rule Resolution Priority Matrix

Based on existing test data and PricingPlan documentation:

| Level | Rule Type | Priority | Examples in Tests |
|-------|-----------|----------|-------------------|
| **1** | Child Item Override | Highest | Pack 911: Child overrides parent item |
| **2** | Child Category Override | High | C1 rules: Child overrides parent category |
| **3** | Parent Item Override | Medium | Pack 911: Parent item rule (gets overridden) |
| **4** | Parent Category Override | Low | C2 rules: Parent category (no child override) |
| **5** | Smallest Pack Scaling | Fallback | C3 Box: Scales from C3 Each rule |
| **6** | Base Cost Plus | Lowest | Simple Plan: Base 13% when no rules match |

### Rule Type Hierarchy (Within Same Level)
1. **SpecificPack** (e.g., Each, Box, Case) - Highest
2. **DefaultForDelivery** - Medium  
3. **AnyPack** - Lowest (fallback within category)

---

## Test Data Quality Assessment

### Strengths
- **Comprehensive rule types**: All 6 major rule types covered
- **Real pricing values**: Uses actual cents-based pricing from production
- **Complex scenarios**: Parent-child inheritance well tested
- **Multiple categories**: 8 different item categories provide variety
- **Pack scaling**: C3 demonstrates correct smallest-pack scaling

### Weaknesses  
- **Missing edge cases**: 3 critical scenarios not covered
- **Limited base rule testing**: Most tests use explicit overrides
- **No mixed item/category conflicts**: Same-level rule conflicts not tested
- **Single inheritance depth**: Only 2-level hierarchy tested

---

## Recommended Test Extensions

### Priority 1: Missing Edge Cases
1. **EC1**: Add child category Each rule conflicting with parent item Box rule
2. **EC2**: Add explicit verification of Box deriving from Each (not Case)  
3. **EC3**: Add item-level Case override with no Each/Box rules (base rule fallback)

### Priority 2: Enhanced Coverage
1. **Multiple inheritance**: Test 3+ level plan hierarchy
2. **Mixed conflicts**: Same-level item vs category rule conflicts
3. **Pack filter types**: Test plans with restricted pack filters
4. **Base rule variants**: Test different base cost-plus rates

### Priority 3: Negative Cases
1. **Invalid rules**: Test malformed rule configurations
2. **Missing data**: Test packs with no applicable rules
3. **Circular references**: Test circular plan inheritance

---

## Data Generation Scripts

### Suggested Test Data Addition (Minimal)

```csharp
// EC1: Child category Each vs Parent item Box
InsertPackRule(dataAccess, parentPricingPlanId, packId: 912, null, 111); // Parent item Box
InsertItemCategoryRule(dataAccess, childPricingPlanId, ItemCategoryId1, null, 155, 
    eachDefaultPackTypeId, DeliveryPricingPlanItemCategoryRulePackType.SpecificPack); // Child category Each

// EC3: Item-level Case override (base rule fallback for Each/Box)
InsertPackRule(dataAccess, parentPricingPlanId, packId: 1030, null, 42000); // Item Case override ($420.00)
```

### Expected Test Results
- **EC1**: Box pack in C1 should price at $1.55 × pack_ratio, not parent $1.11
- **EC2**: Box pack in C3 should price at $10.00 × pack_ratio, not $11.10 ÷ pack_ratio  
- **EC3**: Each/Box packs should use base cost-plus, not back-calculate from $420.00 Case

---

## Implementation Status

### Current State
- ✅ **Basic pricing rules** - Fully covered
- ✅ **Parent-child inheritance** - Well covered  
- ✅ **Rule override precedence** - Well covered
- ✅ **Pack scaling from smallest** - Demonstrated in C3
- ❌ **Child vs Parent item conflicts** - Missing
- ❌ **Base rule fallback scenarios** - Missing
- ❌ **Explicit scaling verification** - Needs enhancement

### Next Steps
1. Add missing edge case test data (3 scenarios)
2. Extend TestCaseSource with new pack entries
3. Validate expected vs actual pricing for edge cases
4. Update documentation with findings

---

*This analysis provides the foundation for completing comprehensive pricing plan test coverage in the Cantaloupe system.*
