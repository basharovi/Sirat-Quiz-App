/*
alter table DeliveryPricingPlanHistory 
drop constraint 
    CK_DeliveryPricingPlanHistory_CostPlusRate_ParentPlusRate_ParentPlusAmount,
    CK_DeliveryPricingPlanHistory_ParentPlusRate_ParentDeliveryPricingPlanId_CostPlusRate_ParentPlusAmount,
    CK_DeliveryPricingPlanHistory_ParentPlusAmount_ParentDeliveryPricingPlanId_CostPlusRate_ParentPlusRate,
    CK_DeliveryPricingPlanHistory_ParentPlusRate_ParentPlusAmount,               -- exclusivity
    CK_DeliveryPricingPlanHistory_ParentDeliveryPricingPlanId_CostPlusRate_ParentPlusRate_ParentPlusAmount, -- top-level shape
    CK_DeliveryPricingPlanHistory_ParentDeliveryPricingPlanId_PackFilterType,   -- parent/top-level PFT rule
    CK_DeliveryPricingPlanHistory_ParentPlusRate_ParentPlusAmount_PackFilterType, -- parent-plus PFT rule

alter table DeliveryPricingPlanHistory
drop column ParentPlusRate, ParentPlusAmount

alter table DeliveryPricingPlanHistory 
drop constraint CK_DeliveryPricingPlanHistory_PackFilterType

alter table DeliveryPricingPlanHistory
add constraint CK_DeliveryPricingPlanHistory_PackFilterType
check (PackFilterType is null or PackFilterType in ('ANY', 'NEC', 'OVR'))
*/

alter table DeliveryPricingPlanHistory
add 
    ParentPlusRate decimal(5,2) null,
    ParentPlusAmount decimal(5,2) null;
go

alter table DeliveryPricingPlanHistory
drop constraint CK_DeliveryPricingPlanHistory_PackFilterType

alter table DeliveryPricingPlanHistory
add constraint CK_DeliveryPricingPlanHistory_PackFilterType
check (
    PackFilterType is null or PackFilterType in ('ANY', 'NEC', 'OVR', 'PRN'))
GO


--------------------------------------------------------------------------------
-- 1) Exclusivity: at most one of ParentPlus knobs
--------------------------------------------------------------------------------
alter table DeliveryPricingPlanHistory
add constraint CK_DeliveryPricingPlanHistory_ParentPlusRate_ParentPlusAmount
check (not (ParentPlusRate is not null and ParentPlusAmount is not null));

--------------------------------------------------------------------------------
-- 2) Mode “shape” implications (each rule has single responsibility)
--------------------------------------------------------------------------------

-- 2a) If CostPlus is set, ParentPlus knobs must be null (parent optional)
alter table DeliveryPricingPlanHistory
add constraint CK_DeliveryPricingPlanHistory_CostPlusRate_ParentPlusRate_ParentPlusAmount
check (CostPlusRate is null or (ParentPlusRate is null and ParentPlusAmount is null));

-- 2b) If ParentPlusRate (%) is set → must be a child; CostPlus and $ must be null
alter table DeliveryPricingPlanHistory
add constraint CK_DeliveryPricingPlanHistory_ParentPlusRate_ParentDeliveryPricingPlanId_CostPlusRate_ParentPlusAmount
check (
    ParentPlusRate is null
    or (ParentDeliveryPricingPlanId is not null
        and CostPlusRate is null
        and ParentPlusAmount is null)
);

-- 2c) If ParentPlusAmount ($) is set → must be a child; CostPlus and % must be null
alter table DeliveryPricingPlanHistory
add constraint CK_DeliveryPricingPlanHistory_ParentPlusAmount_ParentDeliveryPricingPlanId_CostPlusRate_ParentPlusRate
check (
    ParentPlusAmount is null
    or (ParentDeliveryPricingPlanId is not null
        and CostPlusRate is null
        and ParentPlusRate is null)
);

-- 2d) At top-level (no parent), you cannot be “all knobs off” (disallow top-level SameAsParent)
alter table DeliveryPricingPlanHistory
add constraint CK_DeliveryPricingPlanHistory_ParentDeliveryPricingPlanId_CostPlusRate_ParentPlusRate_ParentPlusAmount
check (
    not (ParentDeliveryPricingPlanId is null
         and CostPlusRate is null
         and ParentPlusRate is null
         and ParentPlusAmount is null)
);

--------------------------------------------------------------------------------
-- 3) PackFilterType by-mode (base allow-list remains separate)
--    - Parent/top-level: NULL | ANY | NEC | OVR               (no PRN)
--    - Child ParentPlus (%/$): NULL | OVR | PRN
--    - Child SameAsParent / Child CostPlus: governed by base allow-list (all four)
--------------------------------------------------------------------------------

-- 3a) Parent/top-level restriction (disallows PRN at top level)
alter table DeliveryPricingPlanHistory
add constraint CK_DeliveryPricingPlanHistory_ParentDeliveryPricingPlanId_PackFilterType
check (
    ParentDeliveryPricingPlanId is not null
    or (PackFilterType is null or PackFilterType in ('ANY','NEC','OVR'))
);

-- 3b) ParentPlus restriction (OVR/PRN only when any ParentPlus knob is set)
alter table DeliveryPricingPlanHistory
add constraint CK_DeliveryPricingPlanHistory_ParentPlusRate_ParentPlusAmount_PackFilterType
check (
    (ParentPlusRate is null and ParentPlusAmount is null)
    or (PackFilterType is null or PackFilterType in ('OVR','PRN'))
);

-- Child SameAsParent and Child CostPlus need no extra constraint here:
-- the base allow-list already permits NULL/ANY/NEC/OVR/PRN, and the two rules above
-- narrow top-level and ParentPlus modes only—no duplication, no overlap.


-- -- select the CONSTRAINTS
select 
    name as ConstraintName,
    type_desc as ConstraintType,
    definition as ConstraintDefinition
from sys.check_constraints
where parent_object_id = object_id('DeliveryPricingPlanHistory')
