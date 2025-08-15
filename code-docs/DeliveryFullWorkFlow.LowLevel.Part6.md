# Cantaloupe Delivery Full Workflow — Low‑Level Part 6: Validation System and Business Rules

> Scope: End‑to‑end documentation of Delivery validation, including base validation layers, order/template/recurring managers, tax lock date validator, repositories and error codes. Real code paths and file links are provided.

## Table of contents

1. Overview and files covered
2. Validation architecture (layers and responsibilities)
3. Cross‑cutting validations (apply across features)
4. Pack‑level validation rules (price, quantity, par, state)
5. Manager specifics
   - DeliveryOrderValidationManager (Orders)
   - DeliveryOrderTemplateValidationManager (Templates)
   - DeliveryRecurringOrderValidationManager (Recurring)
6. Error codes matrix and when they trigger
7. Data sources used by validation (repositories/queries)
8. Localization and message construction
9. Integration points in controllers and save flows
10. Example scenarios (✅ correct / ❌ rejected)
11. Developer checklist (quick reference)

---

## 1) Overview and files covered

- Common base and shared rules
  - `Versioned/main/Src/Common/Delivery/Validation/BaseDeliveryOrderValidationManager.cs`
  - `Versioned/main/Src/Common/Delivery/Validation/BaseDeliveryOrderPackValidationManager.cs`
  - `Versioned/main/Src/Common/Delivery/Validation/ErrorCodes.cs`
  - `Versioned/main/Src/Common/Delivery/TaxCommissionLockDateValidator.cs`
  - `Versioned/main/Src/Common/Delivery/TaxCommissionLockDateValidatorFactory.cs`
  - `Versioned/main/Src/Common/Delivery/TaxCommissionLockDateLocalizationResources.cs`
- Web (Aeon) Delivery Order Edit Feature (concrete rule sets)
  - `Versioned/main/Src/Aeon/Seed.Aeon.Website/DeliveryFeatures/DeliveryOrderEditFeature/Validation/BaseDeliveryOrderEditCommonValidationManager.cs`
  - `.../Validation/DeliveryOrderValidationManager.cs`
  - `.../Validation/DeliveryOrderTemplateValidationManager.cs`
  - `.../Validation/DeliveryRecurringOrderValidationManager.cs`

This part also references repository methods invoked by the managers (see section 7) and where controllers wire validation (section 9).

---

## 2) Validation architecture (layers and responsibilities)

- BaseDeliveryOrderValidationManager (Common)
  - Orchestrates high‑level checks: delivery point existence, order signature state, pricing plan presence, tax commission lock date, ability to edit, tax jurisdiction assignment, unassigned item tax deposit categories, schedule lock.
  - Properties for feature managers to supply context: `ScheduleDates`, `TaxJurisdictionAssigned`, `OrderSigned`, `DeliveryPointExists`, `PricingPlanId`, `IsTemplate`.
  - Emits localized errors via `AddError(FormattableString, errorCode)`; concrete managers route to MVC `ModelState`.

- BaseDeliveryOrderPackValidationManager<TPack> (Common)
  - Adds item/pack‑level rules: price format/range, quantity rules, par rules and template par cross‑checks, and state/permission checks (inactive item, disabled pack, pricing plan allowability, invoice‑only item permission).
  - Exposes abstract toggles: `PackParValidationRequired`, `PackQuantityRequired`, `PackPriceValidationRequired`, `CanUseInvoiceOnlyItem`, and contextual `IsInvoice`.

- Feature managers (Web)
  - DeliveryOrderValidationManager: real orders (schedule/date/price change/duplicate packs/lock histories).
  - DeliveryOrderTemplateValidationManager: templates (no price validation, no quantity required; par logic enforced).
  - DeliveryRecurringOrderValidationManager: recurring orders (end date/interval constraints + pack rules similar to orders).

- TaxCommissionLockDateValidator (+ Factory/Localization)
  - Validates a schedule/invoice/payment date against a global “commission lock date” (operator setting), providing feature‑specific messages.

---

## 3) Cross‑cutting validations (apply across features)

Declared in `BaseDeliveryOrderValidationManager` and executed by concrete managers via `Validate()`/`ValidateOrder()`.

- Delivery point existence
  - If `DeliveryPointExists == false` → error `DeliveryPointNotFound`.

- Order signature
  - If `OrderSigned == true` → error `OrderAlreadyAssigned`.
  - Note: Order edit flows in DeliveryOrderEditFeature typically do not pass `OrderSigned`; this is available for reuse where relevant.

- Pricing plan presence (when required)
  - If `PricingPlanValidationRequired` and `PricingPlanId` is null → error `PricingPlanNotFound`.

- Tax commission lock date
  - Skipped for templates (`IsTemplate == true`).
  - For each date in `ScheduleDates`, run `TaxCommissionLockDateValidator.Validate(date)`; if locked → error `ThePeriodContainingThisDateIsLocked` with a message indicating the locked period end.

- Can edit order (status gate)
  - Concrete managers override `ValidateCanEditDeliveryOrder()`; `BaseDeliveryOrderEditCommonValidationManager` calls
    `DeliveryCommon.DeliveryManager.CheckCanEditDeliveryOrder(IsInvoice, DeliveryWebOrderingStatus)` and if false → add error `DeliveryCommon.Validation.Constants.OrderHasAlreadyStartedProcessing`.

- Tax jurisdiction assigned
  - If `TaxJurisdictionAssigned == false` → error `UnassignedTaxJurisdiction`.

- Unassigned item tax deposit categories
  - If any pack’s item lacks a tax deposit category → error `ItemsHaveUnassignedTaxDepositCategories` listing item titles.

- Schedule locked
  - If `IsScheduleLocked()` → error `ScheduleDateLocked`.

- Order total overflow/underflow
  - `ValidateDeliveryOrderTotal()` sums price×qty in cents; if outside `int` bounds → error `OrderTotalInvalid` with a range message.

---

## 4) Pack‑level validation rules (price, quantity, par, state)

From `BaseDeliveryOrderPackValidationManager<TPack>.ValidatePack()`:

- Price (when `PackPriceValidationRequired`)
  - Decimal places: exactly 2.
  - Range: `[-9,999,999 … 9,999,999]` if the pack is an invoice‑only item; otherwise `[0 … 9,999,999]`.
  - Also triggers template‑par cross‑checks (see below).

- Quantity
  - Required: when `PackQuantityRequired` is true.
  - Non‑zero; range: `[-32,000 … 32,000]`.

- Par (when `PackParValidationRequired` and `Par` present)
  - Range: `[1 … 100,000]`.

- Entity/permission gates
  - If `IsItemDeleted` and not an invoice → error `ItemIsInactive`.
  - Else if `!IsPackEnabled` → error `PackIsDisabled`.
  - Else if `!IsPackAllowed` (pricing plan does not allow this pack) → error `PackIsNotAllowedForCurrentPricingPlan`.
  - Else if `IsInvoiceOnlyItem` and `!CanUseInvoiceOnlyItem` → error `ItemIsInvoiceOnly`.

- Template‑par consistency (Par vs. order/template relationship)
  - If incoming pack sets `Par` and there exists any other pack of the same item (different PackId) with an existing `Par` in the template → error `DeliveryPointAlreadyHasParSet` naming existing pack and new pack.
  - If incoming pack leaves `Par` blank but the template has a `Par` for the same `PackId` → error `OrderHasBlankParForItem` with the existing Par value.

All item/pack captions are composed via `DatabaseDrivenDataTranslator` (item title = product code + name; pack title = pack name + items per pack) to produce user‑friendly localized messages.

---

## 5) Manager specifics

### 5.1 DeliveryOrderValidationManager (Orders)

File: `.../DeliveryOrderEditFeature/Validation/DeliveryOrderValidationManager.cs`

- Context wiring
  - Loads `ExistingDeliveryOrderPacks` when editing (`OrderId.HasValue`).
  - Builds `ScheduleDates` with the new `ScheduleDate` plus the existing order’s schedule date (if editing) for lock‑date checks.
  - Optional schedule‑lock introspection: when `CheckIsScheduleLocked` is true, collects lock histories for display (non‑web‑ordering only).

- Duplicate packs (order)
  - Duplicates defined as multiple entries of the same item/pack with the same `Price.Value` within the group keyed by `Id` (pack id).

- Original price change detection
  - For each pack, compute `originalPriceInCents = pack.CalculateOriginalPriceInCents()` vs. catalog price `itemPackPriceInCents` and historical `SavedOrderPacks.OriginalPriceInCents`.
  - If any changed and `PackPriceChangedValidationRequired` → aggregate one message `ItemPricesHaveChanged` and append `ValidatedPacks` with `{ Id, Price }` to the result for client guidance.

- Additional base validations executed: tax jurisdiction, unassigned tax deposit categories, schedule locked.

- Schedule lock histories
  - If any schedule is locked and user is not in Web Ordering, `ValidateOrder()` populates `OrderedScheduleLockHistories` for display.

### 5.2 DeliveryOrderTemplateValidationManager (Templates)

File: `.../DeliveryOrderEditFeature/Validation/DeliveryOrderTemplateValidationManager.cs`

- Key toggles
  - `PackQuantityRequired = false` (quantities are optional in templates).
  - `PackPriceValidationRequired = false` (prices not validated at template level).
  - `PackParValidationRequired = true` (template is the source of truth for Par).
  - `PackPriceChangedValidationRequired = false` (no price‑change warning at template save).
  - `IsTemplate = true` (skips tax commission lock date and certain edit checks in base).

- Duplicate packs (template)
  - Defined broadly as `packs.Count() > 1` for the same template save payload. Intention: prevent adding more than one pack instance for the same template item context.

- Schedule lock
  - Always returns `false` for `IsScheduleLocked()`.

### 5.3 DeliveryRecurringOrderValidationManager (Recurring)

File: `.../DeliveryOrderEditFeature/Validation/DeliveryRecurringOrderValidationManager.cs`

- Pack rules
  - `PackQuantityRequired = true`, `PackPriceValidationRequired = true`, `PackParValidationRequired = false` (par comes from template/global configuration, not from the recurring edit).
  - Duplicate/price‑change rules same as DeliveryOrderValidationManager.

- Recurring‑specific rules
  - End date must be on/after next schedule date:
    - If `EndDate < NextScheduleDate` → error `MustBeGreaterNextDate` (localized via `BaseDeliveryLocalizationResources`).
  - Interval caps (guard against > 10 years)
    - Given `RecurringOrderInterval` and `RecurringOrderIntervalUnit` (Day/Week/Month/Year), compute the next occurrence date; if `> NextScheduleDate + 10 years` → error `ShouldNotExceed10Years`.

- Schedule lock
  - `IsScheduleLocked()` returns `false` (recurring edit does not use the lock‑history mechanism of one‑off orders).

---

## 6) Error codes matrix and when they trigger

From `Common/Delivery/Validation/ErrorCodes.cs` and managers above.

- DeliveryPointNotFound — Delivery point/machineId missing or invalid.
- OrderAlreadyAssigned — Order already signed/assigned and cannot be edited.
- PricingPlanNotFound — Required pricing plan not configured for delivery point.
- ThePeriodContainingThisDateIsLocked — Schedule/Invoice/Payment date falls in a locked commission period.
- UnassignedTaxJurisdiction — Delivery point lacks a tax jurisdiction.
- ItemsHaveUnassignedTaxDepositCategories — One or more items lack a tax deposit category; item titles included in message.
- ScheduleDateLocked — Attempt to schedule into a locked date (when `IsScheduleLocked()` true).
- OrderTotalInvalid — Order total overflows/underflows 32‑bit integer bounds.
- ItemIsInactive — Item deleted/inactive (not permitted unless saving an invoice snapshot).
- PackIsDisabled — Pack disabled.
- PackIsNotAllowedForCurrentPricingPlan — Pack not permitted by pricing plan.
- ItemIsInvoiceOnly — Pack belongs to an invoice‑only item but user lacks permission.
- DeliveryPointAlreadyHasParSet — Another pack for the same item already has a Par in the template.
- OrderHasBlankParForItem — Template has a Par for this pack; order left Par blank.

Note: Message text is localized and composed with item/pack titles and, for time‑locked periods, the formatted lock date.

---

## 7) Data sources used by validation (repositories/queries)

Resolved by `BaseDeliveryOrderEditCommonValidationManager` and feature managers:

- Delivery context
  - `Repository.DeliveryPointExists(machineId)`
  - `Repository.LoadPricingPlanId(machineId)`
  - `Repository.CheckTaxJurisdictionAssigned(machineId)`
  - `Repository.LoadOrderTemplatePacks(machineId, orderTemplateSortingType: null)` (lazy)

- Pack catalog / validation join
  - `Repository.LoadValidateItemPacks(pricingPlanId, machineId, distinctPackIds, existingDeliveryOrderPacks)` → supplies `ValidatableItemPack` (permissions, enablement, catalog price, SavedOrderPacks, etc.).

- Tax deposit category audit
  - `DeliveryFeatures.DeliveryCommon.Repository.LoadUnassignedItemTaxDepositCategories(packIds)`

- Schedule locks (orders only)
  - `Repository.LoadLockedScheduleIds(newDeliveryOrder, oldDeliveryOrder)`
  - `DeliveryFeatures.DeliveryCommon.Repository.LoadScheduleLockHistories(scheduleId)` (collected and returned when appropriate)

---

## 8) Localization and message construction

- `TaxCommissionLockDateLocalizationResources` provides three templates for Orders, Master Invoices, and Payments. The factory selects the correct template.
- `DatabaseDrivenDataTranslator` builds human‑readable item and pack captions for errors (product code + item name; pack name + items per pack).
- MVC glue uses `ModelState.ValidateMvvmWithTranslation(...)` to associate errors with fields while preserving localized display names.

---

## 9) Integration points in controllers and save flows

- DeliveryOrderEditController.* wires managers before saving:
  - Orders: `DeliveryOrderValidationManager(...)` → `ValidateOrder()` → on success proceed to save; on failure, return validation response (see Part 2).
  - Templates: `DeliveryOrderTemplateValidationManager(...)` → `ValidateOrder()`; same flow (see Part 3).
  - Recurring: `DeliveryRecurringOrderValidationManager(...)` → `ValidateOrder()` + recurring‑specific checks; same flow (see Part 3).
- Tax lock validator is created via `TaxCommissionLockDateValidatorFactory` with `CreateForDeliveryOrder(...)` (or appropriate feature) and injected into validation managers.

---

## 10) Example scenarios (✅ correct / ❌ rejected)

- ❌ Add invoice‑only item without permission
  - Pack has `IsInvoiceOnlyItem = true`; user lacks `Delivery.Validation.Constants.CanUseInvoiceOnlyItemPermissionName` → error `ItemIsInvoiceOnly`.

- ❌ Template Par conflict
  - Template already has Par on Pack A of Item X; user sets Par on Pack B of Item X → `DeliveryPointAlreadyHasParSet` naming both packs.

- ❌ Order left Par blank while template has Par
  - Template has Par=12 for Pack A; order leaves Pack A’s Par blank → `OrderHasBlankParForItem (…12…)`.

- ❌ Schedule date in locked commission period
  - `ScheduleDate <= TaxCommissionLockDate` and the operator setting “Use Lock Date For Delivery” is true → error `ThePeriodContainingThisDateIsLocked` with lock date.

- ❌ Duplicate packs (order)
  - Same PackId appears multiple times with the same Price → duplicate detection triggers, adds a localized “Pack duplicated in order” error.

- ❌ Price changed since last save
  - Catalog price differs from original or saved pack original prices → aggregated `ItemPricesHaveChanged` and return of `ValidatedPacks` for client to reconcile.

- ❌ Quantity zero or out of range
  - Quantity = 0 or |Quantity| > 32,000 → rejected.

- ✅ Template save without quantities
  - Allowed (quantity not required); Par validated; price not validated at template level.

- ✅ Recurring order with interval under 10 years
  - Interval and unit compute to a date within 10 years of NextScheduleDate; passes interval guard.

---

## 11) Developer checklist (quick reference)

- Always supply:
  - MachineId, PricingPlanId (or let manager resolve), Packs (with Id/Price/Quantity/Par/flags), and ScheduleDate(s).
- Construct the appropriate validator:
  - Orders → `CreateForDeliveryOrder` (factory)
  - Templates → also use `CreateForDeliveryOrder` (lock‑date skipped by `IsTemplate=true` anyway)
  - Master Invoices/Payments → use the corresponding factory method in those flows.
- For orders/recurring:
  - Populate `ScheduleDates` correctly (new + existing when editing).
  - If checking schedule locks, pass the “check locked schedules” flag; consume `OrderedScheduleLockHistories` in the response.
- Respect permission gates for invoice‑only items.
- Ensure item tax deposit categories are assigned for all packs’ items before save.
- Expect error codes above in API responses; client should map and surface messages as localized strings with item/pack captions.

---

Completion note: This Part 6 covers all delivery validation layers and concrete rules used in Order, Template, and Recurring flows. Payments/master‑invoice validation will be documented in a later part.
