# Pricing Plan Integration Tests - Comprehensive Documentation

## Overview

This document provides a complete guide to understanding, running, and maintaining the Pricing Plan Integration Tests in the Cantaloupe system. These tests verify the end-to-end pricing calculation engine from user input to final price calculation, ensuring all business rules and edge cases are properly handled.

## Test Architecture & Infrastructure

### Test Inheritance Hierarchy

```csharp
PricingPlanTester : BaseDeliveryTester : BaseTester : BaseMockingTester
```

**Responsibilities by Layer:**

1. **`BaseMockingTester`** - Base mocking infrastructure and DI container setup
2. **`BaseTester`** - Core integration test infrastructure:
   - Database container management (SQL Server Docker containers)
   - Backup file mounting and restoration 
   - Service provider and dependency injection setup
   - Test output comparison (Actual vs Expected)
   - Environment variable configuration
3. **`BaseDeliveryTester`** - Delivery-specific test utilities:
   - Visit cost calculation message mocking
   - Delivery table verification helpers
   - Tester group directory resolution ("Delivery")
4. **`PricingPlanTester`** - Pricing plan specific test logic and test cases

### Key Test Infrastructure Components

#### Database Management
- **Container Setup**: Each test runs in isolated SQL Server Docker container
- **Backup Restoration**: Test-specific `.bak` files are mounted and restored
- **Schema Setup**: Tests use in-memory database setup via `SetupPricingPlans()` method
- **Environment Variables**:
  - `CANTALOUPE_TEST_SQLSERVER_IMAGE` - SQL Server Docker image to use
  - `CANTALOUPE_TEST_SQLSERVER_BACKUP_FOLDER` - Host backup folder mount point

#### Test Data Flow
1. **Setup Phase**: Database containers started, backups restored, test data inserted
2. **Execution Phase**: Pricing plan calculations performed via `PricingPlan.CalculatePrice()`
3. **Verification Phase**: Results serialized to JSON and compared with expected outputs
4. **Cleanup Phase**: Containers cleaned up or returned to pool

## Test Case Categories

### Basic Tests (`Simple`)
**Purpose**: Verify fundamental pricing calculation scenarios with single rule types
**Location**: `Versioned/TestCasesIntegration/Delivery/PricingPlan/Simple/`

**Test Scenario Coverage:**
- Base cost-plus pricing (13% markup)
- Pack-specific fixed price rules
- Pack-specific cost-plus rules  
- Item category fixed price rules
- Item category cost-plus rules
- Mixed pack rules within same item

**Example Test Data Structure:**
```json
{
  "PricingPlan": {
    "Id": 1,
    "CostPlusRate": 0.13,
    "PackFilterType": "AnyPack",
    "PackRules": [...],
    "ItemCategoryRules": [...]
  },
  "CalculatedPacks": [...]
}
```

### Nested Tests (`NestedWithItemCategoryRules`)
**Purpose**: Verify complex inheritance scenarios and rule precedence
**Location**: `Versioned/TestCasesIntegration/Delivery/PricingPlan/NestedWithItemCategoryRules/`

**Complex Scenario Coverage:**
- Parent-child pricing plan inheritance
- Rule override precedence (child overrides parent)
- Cross-category rule interactions
- Pack type specificity (SpecificPack vs DefaultForDelivery vs AnyPack)
- Smallest pack calculation logic

**Inheritance Test Matrix:**
```
Parent Plan (ID: 6) Rules:
├── C1: Fixed Price Box (4.4$) → OVERRIDDEN by Child
├── C1: Cost Plus Case (5%) → OVERRIDDEN by Child  
├── C1: Fixed Price Default Delivery (6.6$) → OVERRIDDEN by Child
├── C1: Cost Plus Any (7%) → USED for Custom Packs
├── C2: Fixed Price Box (8.8$) → INHERITED (No Child Override)
├── C2: Cost Plus Case (9%) → INHERITED (No Child Override)
├── C3: Fixed Price Each (10.0$) → USED as Smallest Pack Rule
└── C4: All Rules → OVERRIDDEN by Child AnyPack Rule

Child Plan (ID: 7) Rules:
├── C1: Fixed Price Box (1.1$) → OVERRIDES Parent
├── C1: Cost Plus Case (2%) → OVERRIDES Parent
├── C1: Fixed Price Default Delivery (3.3$) → OVERRIDES Parent
└── C4: Cost Plus Any (21%) → OVERRIDES ALL Parent C4 Rules
```

## Test Execution Flow

### End-to-End Request Processing

```mermaid
flowchart TD
    A[Test Method Invoked] --> B[SetUp: Database Container Started]
    B --> C[SetUp: Test Data Inserted via SetupPricingPlans]
    C --> D[Test: PricingPlan.Load Called]
    D --> E[Test: Pack Calculations Loop]
    E --> F[PricingPlan.CalculatePrice for Each Pack]
    F --> G[Result Object Assembled]
    G --> H[Basis.CheckSerializedObjectAndStore]
    H --> I[JSON Serialization and Comparison]
    I --> J[Test Pass/Fail Based on Comparison]
```

### Detailed Calculation Flow

For each pack in the test case, the following calculation flow occurs:

```csharp
// 1. Load Pack Summary Data
var packSummary = packSummaryByPackIdDictionary[packId];

// 2. Calculate Price Using Business Logic
var priceAmount = pricingPlan.CalculatePrice(
    packId,                              // Pack identifier
    packSummary.PackName,               // Pack name for matching
    packSummary.ItemId,                 // Item identifier  
    packSummary.PackItemsCount,         // Pack size for scaling
    packSummary.ItemCategoryId,         // Category for rule matching
    ConvertUtilities.CentsToDollars(packSummary.ItemUnitCostInCents), // Cost basis
    packSummary.IsDefaultForDelivery    // Default pack flag
);

// 3. Business Rule Evaluation Priority:
// - Pack-specific rules (highest priority)
// - Smallest pack rules (for scaling)  
// - Category rules (SpecificPack → DefaultForDelivery → AnyPack)
// - Plan default cost-plus rate (fallback)
```

## Test Case Analysis

### Simple Test Case - Detailed Breakdown

**Input Configuration:**
- Pricing Plan ID: 1
- Base Cost-Plus Rate: 13%
- Pack Filter Type: AnyPack

**Pack Test Scenarios:**

| Pack ID | Description | Rule Type | Expected Behavior |
|---------|-------------|-----------|-------------------|
| 1127 | Base cost plus | None | Uses plan default 13% markup |
| 1324 | Pack fixed price | Pack Rule | Uses fixed price $15.00 |
| 1074 | Pack cost plus | Pack Rule | Uses pack-specific 25% markup |
| 1305 | Item category fixed price | Category Rule | Uses category fixed price |
| 1441 | Item category cost plus | Category Rule | Uses category-specific markup |
| 363, 265 | Fixed price packs in same item | Pack Rules | Different fixed prices per pack |
| 1102, 698 | Cost plus packs in same item | Pack Rules | Different markup rates per pack |

**Sample Expected Output:**
```json
{
  "CalculatedPacks": [
    {
      "PackSummary": {
        "PackId": 1127,
        "ItemId": 336,
        "ProductCode": "7UP6PK16.9FO",
        "PackName": "6 Pack",
        "PackItemsCount": 6,
        "ItemCategoryId": 32,
        "ItemUnitCostInCents": 89,
        "IsDefaultForDelivery": false
      },
      "PriceAmount": 1.01,  // $0.89 * 1.13 = $1.0057 → $1.01
      "Description": "base cost plus"
    }
  ]
}
```

### Nested Test Case - Complex Rule Inheritance

**Parent-Child Relationship:**
- Parent Plan: "ItemCategoryPackRuleTestParent" (ID: 6)
- Child Plan: "ItemCategoryPackRuleTestChild" (ID: 7)

**Rule Override Examples:**

1. **Category 1 (C1) - Box Pack Override:**
   ```
   Parent: C1-Fixed Price-Box-4.4$
   Child:  C1-Fixed Price-Box-1.1$ ← WINNER (Child Overrides)
   Result: $1.10
   ```

2. **Category 2 (C2) - Parent Rule Inheritance:**
   ```
   Parent: C2-Fixed Price-Box-8.8$
   Child:  (No Override)
   Result: $8.80 (Inherited from Parent)
   ```

3. **Category 4 (C4) - AnyPack Rule Dominance:**
   ```
   Parent: Multiple specific rules (Box, Case, Default, AnyPack)
   Child:  C4-Cost Plus-AnyPack-21% ← WINNER (Overrides ALL Parent Rules)
   Result: All C4 packs use 21% markup
   ```

**Smallest Pack Logic Example:**
```
Category 3 has two rules:
- Each: $10.00 (1 item per pack)
- Case: $11.10 (24 items per pack)

For a Box (36 items) in Category 3:
Smallest pack = Each (1 item) = $10.00
Scaling factor = 36 items ÷ 1 item = 36
Calculated price = $10.00 × 36 = $360.00
```

## Test Output Structure

### Directory Layout
```
Versioned/
├── TestCasesIntegration/Delivery/PricingPlan/
│   ├── Simple/Output/Simple.json (Expected Output)
│   └── NestedWithItemCategoryRules/Output/NestedWithItemCategoryRules.json
└── ActualTestCases/Delivery/PricingPlan/
    ├── Simple/Output/Simple.json (Actual Test Output)
    ├── Simple/Output.cmd (Diff Command for Rider)
    └── NestedWithItemCategoryRules/Output/NestedWithItemCategoryRules.json
```

### Output Comparison Process
1. **Test Execution**: Results serialized to `ActualTestCases/.../Output/[TestName].json`
2. **Comparison**: `Basis.CheckSerializedObjectAndStore()` compares with expected
3. **Failure Handling**: On mismatch, test fails with path to actual output file
4. **Manual Review**: Use `.cmd` files to launch diff tools (Rider, VS Code, etc.)

### JSON Output Schema
```json
{
  "PricingPlan": {
    "EffectiveUtcDateTime": "ISO DateTime",
    "Id": "int",
    "CostPlusRate": "decimal", 
    "PackFilterType": "enum string",
    "PackRules": [
      {
        "Key": "PackId",
        "Value": {
          "ItemId": "int",
          "PricingPlanId": "int", 
          "ItemsCount": "int",
          "CostPlusRate": "decimal?",
          "Price": "decimal?"
        }
      }
    ],
    "ItemCategoryRules": [
      {
        "ItemCategoryId": "int",
        "PackType": "enum string",
        "DefaultPackTypeName": "string?",
        "CostPlusRate": "decimal?", 
        "Price": "decimal?",
        "PricingPlanId": "int"
      }
    ]
  },
  "CalculatedPacks": [
    {
      "PackSummary": {
        "PackId": "int",
        "ItemId": "int", 
        "ProductCode": "string",
        "PackName": "string",
        "PackItemsCount": "int",
        "ItemCategoryId": "int",
        "ItemUnitCostInCents": "int",
        "IsDefaultForDelivery": "bool"
      },
      "PriceAmount": "decimal",
      "Description": "string"
    }
  ]
}
```

## Running Tests

### Prerequisites
- Docker Desktop running
- SQL Server Docker image available
- Backup folder properly mounted

### Command Line Execution
```bash
# Navigate to test project
cd C:\Cantaloupe\Versioned\main\Src\Common\Delivery.Tests

# Run all pricing plan tests
dotnet test -c Release --filter FullyQualifiedName~PricingPlanTester

# Run specific test case
dotnet test --filter "TestName~Simple"
dotnet test --filter "TestName~NestedWithItemCategoryRules"
```

### Environment Setup
```bash
# Required environment variables
$env:CANTALOUPE_TEST_SQLSERVER_IMAGE = "mcr.microsoft.com/mssql/server:2019-latest"
$env:CANTALOUPE_TEST_SQLSERVER_BACKUP_FOLDER = "C:\Cantaloupe\Versioned\TestBackups"
```

## Debugging and Troubleshooting

### Common Issues and Solutions

**1. Docker Container Failures**
```
Error: "Failed to start SQL Server container"
Solution: 
- Ensure Docker Desktop is running
- Check available disk space
- Verify SQL Server image is pulled: `docker pull mcr.microsoft.com/mssql/server:2019-latest`
```

**2. Test Output Mismatches**
```
Error: "Serialized object comparison failed"
Solution:
- Check ActualTestCases/.../Output/[TestName].json 
- Run Output.cmd to see differences
- Verify if business logic change is intentional
- Update expected output if change is correct
```

**3. Database Setup Failures**
```
Error: "SetupPricingPlans failed to insert data"
Solution:
- Check entity relationships and foreign keys
- Verify test data consistency
- Review database schema changes
```

### Test Output Analysis

**Interpreting Price Calculations:**
```json
{
  "PriceAmount": 1.01,
  "Description": "base cost plus"
}
```
- Check if `PriceAmount` matches expected business rule
- Verify rounding (prices rounded to 2 decimal places)
- Trace calculation: Cost × (1 + Rate) = Final Price

**Rule Precedence Verification:**
1. Pack-specific rules should override category rules
2. Child plan rules should override parent plan rules
3. More specific pack types should override general ones:
   - SpecificPack > DefaultForDelivery > AnyPack

## Extending Tests

### Adding New Test Cases

1. **Create Test Data:**
   ```csharp
   // Add to TestCaseSource() method
   new {
       TestName = "YourNewTest",
       PricingPlanId = newPlanId,
       PackDescriptionByIdDictionary = new Dictionary<int, string> {
           { packId, "test description" }
       }
   }
   ```

2. **Setup Database State:**
   ```csharp
   // Add to SetupPricingPlans() method
   var newPlanId = InsertPricingPlan(dataAccess, "NewTestPlan", parentId);
   InsertPackRule(dataAccess, newPlanId, packId, costPlusRate, fixedPrice);
   InsertItemCategoryRule(dataAccess, newPlanId, categoryId, ...);
   ```

3. **Create Expected Output:**
   - Run test initially (it will fail)
   - Review actual output in `ActualTestCases/.../Output/`
   - Copy to `TestCasesIntegration/.../Output/` as expected result
   - Re-run test to verify it passes

### Test Categories Guidelines

**Basic Tests - Use When:**
- Testing single pricing rule type
- Verifying fundamental calculation logic
- Quick regression testing
- Isolated edge case testing

**Nested Tests - Use When:**  
- Testing rule inheritance
- Verifying precedence logic
- Testing complex business scenarios
- Integration testing across multiple features

## Business Logic Validation

### Price Calculation Rules Tested

**1. Pack-Specific Rules (Highest Priority)**
- Fixed price rules always win
- Pack-specific cost-plus rates override plan defaults
- Pack rules apply only to specified pack

**2. Smallest Pack Rules**
- Find smallest pack (fewest items) with pricing rule
- Scale price proportionally: `(target_pack_size ÷ smallest_pack_size) × smallest_pack_price`
- Only applies when no direct pack or category rule exists

**3. Category Rules (Medium Priority)**
- SpecificPack: Matches exact pack type name
- DefaultForDelivery: Matches packs marked as delivery default
- AnyPack: Matches any pack in category (fallback)

**4. Plan Default (Lowest Priority)**
- Uses plan's base CostPlusRate
- Applied when no other rules match
- Formula: `cost × (1 + CostPlusRate)`

### Edge Cases Covered

**1. Price Rounding**
- All prices rounded to 2 decimal places using `Math.Round(price, 2)`
- Tested across different calculation paths

**2. Inheritance Chain Resolution**
- Parent plan rules loaded first
- Child plan rules override parent rules with same specificity
- Multiple inheritance levels supported

**3. Pack Filter Types**
- AnyPack: All packs allowed
- AnyPackButNotEachWithoutOverride: Blocks "Each" packs unless specific rule exists
- OnlyWithOverride: Only allows packs with explicit rules

**4. Missing Data Handling**
- Null cost handling
- Missing pricing plan graceful degradation
- Invalid pack/category ID handling

## Performance Considerations

### Test Execution Time
- **Simple Tests**: ~2-5 seconds per test
- **Nested Tests**: ~5-10 seconds per test
- **Database Setup Overhead**: ~1-2 seconds per test

### Optimization Strategies
- Container pooling for repeated test runs
- In-memory database setup vs backup restoration
- Parallel test execution where possible

### Resource Usage
- Memory: ~50-100MB per test container
- Disk: Temporary database files cleaned up automatically
- Network: Minimal (local Docker communication only)

## Related Documentation

- **[Pricing Plan Calculation System](pricing-plan-calculation-system.md)** - Core business logic documentation
- **[Pricing Plan User Flow Diagrams](pricing-plan-user-flow-diagrams.md)** - Visual workflow documentation
- **Test Infrastructure**: `Versioned/main/Src/Common/Testing.Integration/`
- **Business Logic**: `Versioned/main/Src/Common/Delivery/PricingPlan.cs`

## Maintenance Checklist

### Regular Maintenance Tasks
- [ ] Review test output for flaky failures
- [ ] Update expected outputs after intentional business logic changes
- [ ] Monitor test execution time and optimize slow tests
- [ ] Verify Docker image compatibility with new versions
- [ ] Clean up obsolete test data and unused test cases

### When Adding New Features
- [ ] Add corresponding test cases for new pricing rules
- [ ] Update both Basic and Nested test categories as appropriate
- [ ] Verify inheritance behavior works correctly
- [ ] Test edge cases and error conditions
- [ ] Update documentation with new test scenarios

### Quality Gates
- [ ] All tests must pass before merging pricing logic changes
- [ ] New test cases must have clear business purpose and documentation
- [ ] Test output must be deterministic and reproducible
- [ ] Performance regression testing for large pricing plan hierarchies
