# DeliveryPricingPlanHistory — Constraints Documentation

This document explains the **check constraints** on `dbo.DeliveryPricingPlanHistory`.  
Each constraint has a **single responsibility**, follows naming `CK_DeliveryPricingPlanHistory_<Columns>`, and is backed by **test cases**.

---

## 📑 Table of Contents
1. [ParentPlusRate vs ParentPlusAmount Exclusivity](#1-ck_deliverypricingplanhistory_parentplusrate_parentplusamount)
2. [CostPlus implies no ParentPlus](#2-ck_deliverypricingplanhistory_costplusrate_parentplusrate_parentplusamount)
3. [ParentPlus % Rules](#3-ck_deliverypricingplanhistory_parentplusrate_parentdeliverypricingplanid_costplusrate_parentplusamount)
4. [ParentPlus $ Rules](#4-ck_deliverypricingplanhistory_parentplusamount_parentdeliverypricingplanid_costplusrate_parentplusrate)
5. [Top-Level Plan must define Rule](#5-ck_deliverypricingplanhistory_parentdeliverypricingplanid_costplusrate_parentplusrate_parentplusamount)
6. [PackFilterType — Base Allow-List](#6-packfiltertype--base-allow-list)
7. [PackFilterType — Top-Level Narrowing](#7-packfiltertype--top-level-parent-narrowing)
8. [PackFilterType — ParentPlus Narrowing](#8-packfiltertype--parentplus-narrowing-child)
9. [PackFilterType — Child Modes](#9-packfiltertype--child-sameasparent-or-costplus)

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

---

## 6. PackFilterType — Base Allow-List

**Constraint**: `CK_DeliveryPricingPlanHistory_PackFilterType`  
**Rule**:  
`PackFilterType` must be **NULL** or one of **`ANY`**, **`NEC`**, **`OVR`**, **`PRN`**.

✅ **Valid**:
```sql
-- Any known value or NULL
INSERT dbo.DeliveryPricingPlanHistory (...)
VALUES (2, 'Valid-PFT-Any',  5.00, 'ANY', SYSUTCDATETIME(), DATEADD(HOUR,1,SYSUTCDATETIME()), 1, NULL, NULL);
```

❌ **Invalid**:
```sql
-- Unknown value 'XXX'
INSERT dbo.DeliveryPricingPlanHistory (...)
VALUES (2, 'Invalid-PFT-XXX', 5.00, 'XXX', SYSUTCDATETIME(), DATEADD(HOUR,1,SYSUTCDATETIME()), 1, NULL, NULL);
```

---

## 7. PackFilterType — Top-Level (Parent) Narrowing

**Constraint**: `CK_DeliveryPricingPlanHistory_ParentDeliveryPricingPlanId_PackFilterType`  
**Rule**:  
At **top‑level (ParentDeliveryPricingPlanId IS NULL)**, `PackFilterType` may be **NULL**, **ANY**, **NEC**, or **OVR** — **PRN is not allowed**.

✅ **Valid**:
```sql
-- Parent/top-level with OVR
INSERT dbo.DeliveryPricingPlanHistory (...)
VALUES (1, 'Valid-Parent-OVR', 8.00, 'OVR', SYSUTCDATETIME(), DATEADD(HOUR,1,SYSUTCDATETIME()), NULL, NULL, NULL);
```

❌ **Invalid**:
```sql
-- Parent/top-level with PRN (forbidden)
INSERT dbo.DeliveryPricingPlanHistory (...)
VALUES (1, 'Invalid-Parent-PRN', 8.00, 'PRN', SYSUTCDATETIME(), DATEADD(HOUR,1,SYSUTCDATETIME()), NULL, NULL, NULL);
```

---

## 8. PackFilterType — ParentPlus Narrowing (Child)

**Constraint**: `CK_DeliveryPricingPlanHistory_ParentPlusRate_ParentPlusAmount_PackFilterType`  
**Rule**:  
When **ParentPlus** is active (either `%` or `$` set), `PackFilterType` may be **NULL**, **OVR**, or **PRN**.  
**ANY** and **NEC** are **not allowed** in ParentPlus scenarios.

✅ **Valid**:
```sql
-- ParentPlus % with PRN
INSERT dbo.DeliveryPricingPlanHistory (...)
VALUES (2, 'Valid-PP-Percent-PRN', NULL, 'PRN', SYSUTCDATETIME(), DATEADD(HOUR,1,SYSUTCDATETIME()), 1, -5.00, NULL);
```

❌ **Invalid**:
```sql
-- ParentPlus % with ANY (forbidden in PP mode)
INSERT dbo.DeliveryPricingPlanHistory (...)
VALUES (2, 'Invalid-PP-Percent-ANY', NULL, 'ANY', SYSUTCDATETIME(), DATEADD(HOUR,1,SYSUTCDATETIME()), 1, 2.50, NULL);
```

---

## 9. PackFilterType — Child (SameAsParent or CostPlus)

**Rule**:  
When **child** row is **not using ParentPlus** (i.e., SameAsParent or Child CostPlus), the **base allow‑list** applies:  
`PackFilterType` may be **NULL**, **ANY**, **NEC**, **OVR**, or **PRN**.

✅ **Valid**:
```sql
-- SameAsParent with PRN
INSERT dbo.DeliveryPricingPlanHistory (...)
VALUES (2, 'Valid-SAP-PRN', NULL, 'PRN', SYSUTCDATETIME(), DATEADD(HOUR,1,SYSUTCDATETIME()), 1, NULL, NULL);
```

