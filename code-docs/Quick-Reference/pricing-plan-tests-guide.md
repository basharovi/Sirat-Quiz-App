# Pricing Plan Tests - Quick Reference Guide

## Fast Command Reference

### Run Tests
```bash
# Navigate to test project
cd C:\Cantaloupe\Versioned\main\Src\Common\Delivery.Tests

# Run all pricing plan tests
dotnet test -c Release --filter FullyQualifiedName~PricingPlanTester

# Run specific test
dotnet test --filter "TestName~Simple"
dotnet test --filter "TestName~NestedWithItemCategoryRules"

# Run with detailed output
dotnet test -c Release --filter FullyQualifiedName~PricingPlanTester -v normal
```

### Environment Setup
```powershell
# Required environment variables
$env:CANTALOUPE_TEST_SQLSERVER_IMAGE = "mcr.microsoft.com/mssql/server:2019-latest"
$env:CANTALOUPE_TEST_SQLSERVER_BACKUP_FOLDER = "C:\Cantaloupe\Versioned\TestBackups"

# Verify Docker
docker --version
docker images | findstr mssql
```

## Test Categories

| Category | Purpose | Location | Execution Time |
|----------|---------|----------|----------------|
| **Simple** | Basic pricing rules, single scenarios | `TestCasesIntegration/Delivery/PricingPlan/Simple/` | ~2-5 seconds |
| **NestedWithItemCategoryRules** | Complex inheritance, rule precedence | `TestCasesIntegration/Delivery/PricingPlan/NestedWithItemCategoryRules/` | ~5-10 seconds |

## Test Structure Overview

### Simple Test Coverage
- ✅ Base cost-plus pricing (13% markup)
- ✅ Pack-specific fixed price rules  
- ✅ Pack-specific cost-plus rules
- ✅ Item category fixed/cost-plus rules
- ✅ Mixed pack rules within same item

### Nested Test Coverage  
- ✅ Parent-child plan inheritance
- ✅ Rule override precedence (child beats parent)
- ✅ Cross-category rule interactions
- ✅ Pack type specificity (SpecificPack > DefaultForDelivery > AnyPack)
- ✅ Smallest pack calculation logic

## Quick Troubleshooting

| Error | Quick Fix |
|-------|-----------|
| "Failed to start SQL Server container" | • Check Docker Desktop running<br>• `docker pull mcr.microsoft.com/mssql/server:2019-latest` |
| "Serialized object comparison failed" | • Check `ActualTestCases/.../Output/[TestName].json`<br>• Run `Output.cmd` to see diff<br>• Update expected if change is correct |
| "SetupPricingPlans failed" | • Check entity relationships<br>• Verify test data consistency |
| Test timeout | • Check available memory/CPU<br>• Verify no hanging containers: `docker ps` |

## Output File Locations

```
Versioned/
├── TestCasesIntegration/Delivery/PricingPlan/
│   ├── Simple/Output/Simple.json                    (Expected)
│   └── NestedWithItemCategoryRules/Output/...json   (Expected)
└── ActualTestCases/Delivery/PricingPlan/
    ├── Simple/Output/Simple.json                    (Actual)
    ├── Simple/Output.cmd                            (Diff Tool)
    └── NestedWithItemCategoryRules/Output/...json   (Actual)
```

## Key Business Rules Tested

### Rule Priority (High to Low)
1. **Pack-Specific Rules** - Direct pack ID matches
2. **Smallest Pack Rules** - Proportional scaling from smallest pack  
3. **Category Rules** - SpecificPack → DefaultForDelivery → AnyPack
4. **Plan Default** - Base cost-plus rate fallback

### Sample Calculation Flow
```csharp
// Test calls this method for each pack:
var price = pricingPlan.CalculatePrice(
    packId,                    // 1127
    packName,                  // "6 Pack"  
    itemId,                    // 336
    packItemsCount,            // 6
    itemCategoryId,            // 32
    costInDollars,             // 0.89
    isDefaultForDelivery       // false
);
// Result: $0.89 × 1.13 = $1.0057 → $1.01 (rounded)
```

## Test Data Insight

### Simple Test - Plan ID 1
| Pack ID | Description | Rule Type | Expected Logic |
|---------|-------------|-----------|----------------|
| 1127 | "base cost plus" | Plan Default | cost × 1.13 |
| 1324 | "pack fixed price" | Pack Rule | Fixed $15.00 |
| 1074 | "pack cost plus" | Pack Rule | cost × 1.25 |
| 1305 | "item category fixed price" | Category Rule | Fixed price |
| 1441 | "item category cost plus" | Category Rule | Category rate |

### Nested Test - Plan ID 7 (Child of Plan ID 6)
| Pack ID | Category | Rule Source | Logic |
|---------|----------|-------------|-------|
| 911 | C1 | Child Override | $1.10 (was $4.40 in parent) |
| 1199 | C2 | Parent Inherited | $8.80 (no child override) |
| 1028 | C3 | Smallest Pack | $10.00 × scaling factor |
| 522 | C4 | Child AnyPack | cost × 1.21 (overrides all parent C4 rules) |

## Adding New Test Cases

### Quick Steps
1. **Add test data to `TestCaseSource()`:**
   ```csharp
   new {
       TestName = "YourNewTest", 
       PricingPlanId = newId,
       PackDescriptionByIdDictionary = new Dictionary<int, string> {
           { packId, "description" }
       }
   }
   ```

2. **Setup database in `SetupPricingPlans()`:**
   ```csharp
   var planId = InsertPricingPlan(dataAccess, "TestPlan", parentId);
   InsertPackRule(dataAccess, planId, packId, costPlusRate, fixedPrice);
   ```

3. **Generate expected output:**
   - Run test (will fail initially)
   - Copy actual output to TestCasesIntegration as expected
   - Re-run to verify pass

## Performance Notes
- **Container Startup**: ~1-2 seconds overhead per test
- **Database Setup**: In-memory data insertion, very fast
- **Calculation Logic**: Microseconds per pack
- **JSON Serialization**: Milliseconds for typical test sizes

## Related Files
- **Main Test Class**: `Versioned/main/Src/Common/Delivery.Tests/PricingPlanTester.cs`
- **Business Logic**: `Versioned/main/Src/Common/Delivery/PricingPlan.cs` 
- **Test Infrastructure**: `Versioned/main/Src/Common/Testing.Integration/BaseTester.cs`
- **Deep Documentation**: `Helper/code-docs/Feature-Deep-Dives/pricing-plan-integration-tests.md`
