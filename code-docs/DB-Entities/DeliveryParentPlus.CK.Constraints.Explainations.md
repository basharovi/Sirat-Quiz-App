# DeliveryPricingPlanHistory — Constraints Documentation

This document explains the **check constraints** on `dbo.DeliveryPricingPlanHistory`.  
Each constraint has a **single responsibility**, follows naming `CK_DeliveryPricingPlanHistory_<Columns>`, and is backed by **test cases**.

---

## 1. `CK_DeliveryPricingPlanHistory_ParentPlusRate_ParentPlusAmount`

**Rule**:  
At most one of `ParentPlusRate` (%) or `ParentPlusAmount` ($) can be set — never both.

✅ **Valid**:
```sql
-- % only
INSERT dbo.DeliveryPricingPlanHistory (...)
VALUES (2, 'Valid-PP-Percent', NULL, 'OVR', SYSUTCDATETIME(), DATEADD(HOUR,1,SYSUTCDATETIME()), 1, 5.00, NULL);

-- $ only
INSERT dbo.DeliveryPricingPlanHistory (...)
VALUES (2, 'Valid-PP-Dollar', NULL, 'PRN', SYSUTCDATETIME(), DATEADD(HOUR,1,SYSUTCDATETIME()), 1, NULL, 2.00);
```

❌ **Invalid**:
```sql
-- Both % and $ set
INSERT dbo.DeliveryPricingPlanHistory (...)
VALUES (2, 'Invalid-PP-Both', NULL, 'OVR', SYSUTCDATETIME(), DATEADD(HOUR,1,SYSUTCDATETIME()), 1, 5.00, 2.00);
```

---

## 2. `CK_DeliveryPricingPlanHistory_CostPlusRate_ParentPlusRate_ParentPlusAmount`

**Rule**:  
If `CostPlusRate` is set, then `ParentPlusRate` and `ParentPlusAmount` must be NULL.

✅ **Valid**:
```sql
-- Child plan with CostPlus 10%
INSERT dbo.DeliveryPricingPlanHistory (...)
VALUES (2, 'Valid-CostPlus', 10.00, 'ANY', SYSUTCDATETIME(), DATEADD(HOUR,1,SYSUTCDATETIME()), 1, NULL, NULL);
```

❌ **Invalid**:
```sql
-- CostPlus + $ (not allowed)
INSERT dbo.DeliveryPricingPlanHistory (...)
VALUES (2, 'Invalid-CostPlus-ParentPlus$', 5.00, 'OVR', SYSUTCDATETIME(), DATEADD(HOUR,1,SYSUTCDATETIME()), 1, NULL, 1.00);
```

---

## 3. `CK_DeliveryPricingPlanHistory_ParentPlusRate_ParentDeliveryPricingPlanId_CostPlusRate_ParentPlusAmount`

**Rule**:  
If `ParentPlusRate` (%) is set:
- Must have a parent (`ParentDeliveryPricingPlanId` NOT NULL)  
- `CostPlusRate` and `ParentPlusAmount` must be NULL  

✅ **Valid**:
```sql
-- Child with +5% markup
INSERT dbo.DeliveryPricingPlanHistory (...)
VALUES (2, 'Valid-PP-Percent', NULL, 'OVR', SYSUTCDATETIME(), DATEADD(HOUR,1,SYSUTCDATETIME()), 1, 5.00, NULL);
```

❌ **Invalid**:
```sql
-- % set without parent
INSERT dbo.DeliveryPricingPlanHistory (...)
VALUES (2, 'Invalid-PP-NoParent', NULL, 'OVR', SYSUTCDATETIME(), DATEADD(HOUR,1,SYSUTCDATETIME()), NULL, 5.00, NULL);
```

---

## 4. `CK_DeliveryPricingPlanHistory_ParentPlusAmount_ParentDeliveryPricingPlanId_CostPlusRate_ParentPlusRate`

**Rule**:  
If `ParentPlusAmount` ($) is set:
- Must have a parent  
- `CostPlusRate` and `ParentPlusRate` must be NULL  

✅ **Valid**:
```sql
-- Child with +$2 markup
INSERT dbo.DeliveryPricingPlanHistory (...)
VALUES (2, 'Valid-PP-Dollar', NULL, 'PRN', SYSUTCDATETIME(), DATEADD(HOUR,1,SYSUTCDATETIME()), 1, NULL, 2.00);
```

❌ **Invalid**:
```sql
-- $ set but no parent
INSERT dbo.DeliveryPricingPlanHistory (...)
VALUES (2, 'Invalid-PP-Dollar-NoParent', NULL, 'OVR', SYSUTCDATETIME(), DATEADD(HOUR,1,SYSUTCDATETIME()), NULL, NULL, 2.00);
```

---

## 5. `CK_DeliveryPricingPlanHistory_ParentDeliveryPricingPlanId_CostPlusRate_ParentPlusRate_ParentPlusAmount`

**Rule**:  
At **top-level (no parent)**, a plan cannot have all knobs NULL.  
- One of CostPlus, ParentPlus %, or ParentPlus $ must be set.

✅ **Valid**:
```sql
-- Parent plan with CostPlus defined
INSERT dbo.DeliveryPricingPlanHistory (...)
VALUES (1, 'Valid-TopLevel-CostPlus', 8.00, 'ANY', SYSUTCDATETIME(), DATEADD(HOUR,1,SYSUTCDATETIME()), NULL, NULL, NULL);
```

❌ **Invalid**:
```sql
-- Parent plan with nothing set (not allowed)
INSERT dbo.DeliveryPricingPlanHistory (...)
VALUES (1, 'Invalid-TopLevel-None', NULL, 'ANY', SYSUTCDATETIME(), DATEADD(HOUR,1,SYSUTCDATETIME()), NULL, NULL, NULL);
```
