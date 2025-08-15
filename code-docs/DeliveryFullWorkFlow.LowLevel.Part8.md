# Delivery Master Invoices — Full Low-Level Flow (Part 8)

Plan: document master-invoice lifecycle and behavior: period calculations, when master invoices are required, loader and repository reads, assignment/movement of child invoices, closing/invoice-date logic, lock-date validation, payments interaction, printing/export, mail sending, and edge-cases. All file references are exact paths from the repo.

Checklist
- [x] Period calculations (start/end) and group/period types — `Common/DeliveryMasterInvoiceManager.cs`
- [x] When master invoices are required — `Common/DeliveryMasterInvoiceManager.cs`
- [x] Core DTOs and order summaries used for master invoice aggregation — `Common/DeliveryMasterInvoiceOrder.cs`, `Common/DeliveryMasterInvoiceRow` (loader/repo views)
- [x] Loader and repository reads for master invoice detail and child invoices — `Aeon/.../DeliveryMasterInvoiceLoader.cs`, `.../Repository.cs`
- [x] Save/close behavior including invoice date persistence and delete-payments-on-reopen — `Repository.SaveDeliveryMasterInvoice`, `DeliveryMasterInvoiceManager.DeletePayments` and `DeliveryMasterInvoiceLockDateException`
- [x] Assignable invoice discovery, add-assignment logic, convert-to-standalone — `Repository.LoadAssignableInvoices`, `Repository.AddAssignableInvoice`, `Repository.ConvertToStandaloneInvoice`
- [x] Move child invoice between masters and validations — `Controller.MoveChildInvoice`, `Repository.MoveChildInvoice`, status checks via `DeliveryManager.CalculateMasterInvoiceStatus`
- [x] PDF/Excel export and close-and-export flows — controller methods and DeliveryCommon helpers
- [x] Email sending flow and resend — controller `SendEmail` and `deliveryManager.SendInvoice`
- [x] Edge cases and constraints (unique constraint reopen, max lengths, permissions, lock dates)

---

## 1. Overview / contract

A "Delivery Master Invoice" (master invoice) groups many delivered DeliveryOrders into a single invoice period for a customer (optionally scoped to location or machine). The code supports creating, loading, assigning orders into a master invoice, closing (persisting an invoice date), moving child invoices between masters, converting an order to a standalone invoice, exporting invoice rows, generating PDF invoices, and sending invoice emails.

Primary callers: website controllers under `Aeon/Seed.Aeon.Website/DeliveryFeatures/DeliveryMasterInvoiceEditFeature/*`.

Success criteria for close/save: invoice date set (closing), any automatic side-effects applied (payments deletion on reopening), caller gets a `SaveDeliveryMasterInvoiceResponse` indicating conflicts.

Inputs/Outputs (contract):
- Input: master invoice id and request model (invoice date? note?).
- Output: `SaveDeliveryMasterInvoiceResponse` with conflict flag; or validation errors surfaced on ModelState.
- Error modes: tax/lock-date validation errors, unique-constraint invoice reopening conflict, missing master invoice.

Files of highest importance (examples referenced in this doc):
- `Versioned/main/Src/Common/Delivery/DeliveryMasterInvoiceManager.cs`
- `Versioned/main/Src/Common/Delivery/DeliveryMasterInvoiceOrder.cs`
- `Versioned/main/Src/Aeon/Seed.Aeon.Website/DeliveryFeatures/DeliveryMasterInvoiceEditFeature/Repository.cs`
- `Versioned/main/Src/Aeon/Seed.Aeon.Website/DeliveryFeatures/DeliveryMasterInvoiceEditFeature/DeliveryMasterInvoiceLoader.cs`
- `Versioned/main/Src/Aeon/Seed.Aeon.Website/DeliveryFeatures/DeliveryMasterInvoiceEditFeature/DeliveryMasterInvoiceEditController*.cs`


## 2. Period calculations and "required" logic

- DeliveryMasterInvoiceManager.CalculateStartDate/CalculateEndDate
  - Period types: DayOfService, Week, TwoWeeks, Month.
  - DayOfService: start=end=scheduleDate.
  - Week: start = StartOfWeek(scheduleDate), end = EndOfWeek(scheduleDate).
  - TwoWeeks: uses a deterministic two-week index (CalculateTwoWeekIndex) computed against a default epoch (2000-01-02 start) to split alternating two-week windows.
  - Month: start = StartOfMonth(scheduleDate), end = EndOfMonth(scheduleDate).
- MasterInvoiceRequired
  - Dependent on the machine configuration (`DeliveryMasterInvoiceGroupType` and `DeliveryMasterInvoicePeriodType`):
    - Master invoice is NOT required only when GroupType == DeliveryPoint AND PeriodType == DayOfService.
    - All other combinations require master invoices.

Reference: `Common/DeliveryMasterInvoiceManager.cs` (CalculateStartDate, CalculateEndDate, MasterInvoiceRequired variants).


## 3. Loader + repository read model (detail page)

- `DeliveryMasterInvoiceLoader` constructs the full page model used by the master-invoice UI (detail/edit).
  - Lazily loads `DeliveryMasterInvoiceRow` using `Repository.LoadDeliveryMasterInvoice(deliveryMasterInvoiceId)`.
  - `LoadChildInvoiceByDeliveryOrderMap()` returns a dictionary keyed by `DeliveryOrderRow` -> `ChildInvoiceModel`.
    - Uses `Repository.LoadDeliveryOrders(deliveryMasterInvoiceId)` to load all delivery orders assigned to the master.
    - For each order, the loader resolves: delivery point, location, customer, packs, visit-target tax details (via calls to Delivery.Repository helpers), signature blob URLs (via DeliveryOrderSignatureBlobManager), and formats pack/item captions via DatabaseDrivenDataTranslator.
    - Computes sub totals, taxable subtotals, tax amounts, deposit, surcharge info, and total amounts.
  - Loader resolves customer, location, and delivery point DTOs with links if the user has the appropriate permissions.
  - The loader precomputes recent customer master invoices and payments to show recent activity and payment links, using `Repository.LoadCustomerRecentMasterInvoices`.

- `Repository` read helpers include:
  - `LoadDeliveryMasterInvoice(int)` -> `DeliveryMasterInvoiceRow` (CustomerId, LocationId, MachineId, Start/End dates, InvoiceDate, Note, MailRequestId, HasMailSendingAttempt)
  - `LoadDeliveryOrders(int)` -> List<DeliveryOrderRow> with fields: Id, MachineId, ScheduleDate, DeliveredUtcDateTime, SurchargeAmount, SurchargeName, TotalAmountInCents, DiscountInCents, PaidAmountInCents, SignatureImageBlobId, Note, ReferenceNumber, CreatedFromRecurringOrder
  - `LoadDeliveryOrderPacks(masterId)` to build pack rows for each order.
  - `LoadCustomer`, `LoadLocation`, `LoadDeliveryPoint` that include UI link wiring based on user roles.
  - Aggregation queries for destination master invoices and recent customer invoices.

Files: `.../DeliveryMasterInvoiceLoader.cs` and `.../Repository.cs`.


## 4. Save/Close semantics, lock-date validation, and payments interaction

- Saving a master invoice (`Repository.SaveDeliveryMasterInvoice`) updates the DeliveryMasterInvoice row's `InvoiceDate`, `Note`, and `LastUpdatedByUserId` inside a REPEATABLE READ transaction.
- Reopening behaviour (deleting invoice date):
  - If `InvoiceDate` changes from non-null to null (reopening), repository detects `deletePaymentsNeeded` and calls `DeliveryMasterInvoiceManager.DeletePayments(dataAccess, deliveryMasterInvoiceId, userId)` which:
    - Loads all deliveryOrder ids under the master;
    - For each order, loads order payments and deletes delivery payment order rows (DeliveryPaymentOrder rows) via `Repository.DeleteDeliveryPaymentOrders`;
    - Finally resets delivery master invoice paid amounts via `Repository.ResetDeliveryMasterInvoicePaidAmounts` (clearing paid/discount values on orders and related aggregates).
  - This ensures a reopened invoice removes payments that had been allocated to now-removed invoice assignments.
- Lock-date validation on save/close:
  - Controller call `SaveDeliveryMasterInvoice` performs `ValidateSaveDeliveryMasterInvoice(...)` which:
    - Compares the incoming `InvoiceDate` against the old invoice date on the DB; if different, it obtains a `TaxCommissionLockDateValidator` via `taxCommissionLockDateValidatorFactory.CreateForDeliveryMasterInvoice(...)` and validates both candidate and existing dates where applicable.
    - If the validator returns a non-null message, the ModelState records a user-facing error.
  - The `TaxCommissionLockDateValidator` enforces operator-level tax/commission lock windows.
- Reopen race/unique constraint handling:
  - `TrySaveDeliveryMasterInvoice` calls `repository.SaveDeliveryMasterInvoice(...)` inside try/catch; if a unique-constraint violation occurs (DeliveryMasterInvoice(CustomerId, LocationId, MachineId, StartDate, EndDate) unique constraint), it returns `HasInvoiceReopeningConflict=true` to the UI.
  - Controller logic then attempts to resolve the conflict by checking `LoadOpenDeliveryMasterInvoiceId(...)` for an open invoice and `repository.DeleteMasterInvoiceIfEmpty(openId)`; if that succeeds, it will retry save; otherwise it surfaces a localized "Another invoice opened for same period" message via ModelState.

Reference: `DeliveryMasterInvoiceEditController.SaveDeliveryMasterInvoice` and `Repository.SaveDeliveryMasterInvoice`.


## 5. Assignable invoices, adding, converting to standalone, and moving child invoices

- Assignable invoices discovery (`Repository.LoadAssignableInvoices`):
  - Queries unpaid delivery orders that are delivered and not yet assigned to a master invoice. Filters by customer/location/machine and by schedule date within requested start/end.
  - Projects `AssignableInvoiceRow` containing the invoice model and totals (TotalAmountInCents, Discount, PaidAmountInCents) plus operator delivery invoice prefix.
  - The UI filters out rows that would not be appropriate to assign by checking `CanBeAssigned(total, discount, paid)` which uses `DeliveryManager.CalculateInvoiceStatus(...)` and a whitelist of statuses.
- Add assignable invoices (`Repository.AddAssignableInvoice`):
  - Updates `DeliveryOrder.DeliveryMasterInvoiceId = deliveryMasterInvoiceId`, resets `InvoiceDate=null`, sets LastUpdatedByUserId.
  - The controller registers a machine event `StandaloneInvoiceAddedToMasterInvoice` on success (via `Seed.Common.CommonManager.RegisterMachineEvent`).
  - The repository update uses ForceUpdate=false guard to avoid clobbering concurrent changes.
- Convert a child invoice to standalone (`Repository.ConvertToStandaloneInvoice`):
  - Sets `DeliveryOrder.DeliveryMasterInvoiceId = null`, sets `InvoiceDate = scheduleDate` and updates LastUpdatedByUserId if the delivery order still belongs to the source master.
  - Controller registers `ChildInvoiceConvertedToStandaloneInvoice` machine event on success.
- Move child invoice between masters (`Repository.MoveChildInvoice`):
  - Updates the `DeliveryOrder.DeliveryMasterInvoiceId` to the destination master id with a conditional clause on source master id.
  - Controller validates both source and destination masters can accept moves via `AssertMasterInvoiceForChildInvoiceMovement` which checks current master invoice status with `DeliveryManager.CalculateMasterInvoiceStatus` and that status is in a permitted set (`Open`, `ReadyToReview`, `Unpaid`). If not allowed, it throws `UserFriendlyException` with localized message.

Files: `Repository.LoadAssignableInvoices`, `Repository.AddAssignableInvoice`, `Repository.ConvertToStandaloneInvoice`, `Repository.MoveChildInvoice`, `DeliveryMasterInvoiceEditController` actions.


## 6. Closing, PDF export, and email sending

- Close-and-PDF export flow (controller):
  - `CloseDeliveryMasterInvoiceAndPdfExport` receives a request with InvoiceDate, calls `DeliveryCommon.DeliveryManager.CloseDeliveryMasterInvoice(...)` which performs the close (persist invoice date, adjust related state), then creates a PDF via `DeliveryCommon.DeliveryManager.CreateInvoicePdf(...)` that accepts `InvoicePdfCreationInfo.CreateForDeliveryMasterInvoice(deliveryMasterInvoiceId)`.
  - There is also an `InitializeCloseDeliveryMasterInvoiceAndPdfExport` validation step performed earlier to validate invoice date and lock-date via `ValidateCloseDeliveryMasterInvoice(...)`.
- Excel export: `ExcelExport` calls the Delivery Order Pack export manager to get a worksheet of packs for the master invoice, returns a file stream.
- Email sending: `CloseDeliveryMasterInvoiceAndSendEmail` closes the invoice (same close procedure) then calls `deliveryManager.SendInvoice(SendInvoiceInfo.CreateForDeliveryMasterInvoice(...))` to dispatch email(s).
  - There is also a `ResendDeliveryMasterInvoiceEmailUrl` action to retry email sending; it enforces that invoice must be closed (InvoiceDate.HasValue) or else adds ModelState error.

Files: controller methods `CloseDeliveryMasterInvoiceAndPdfExport`, `CloseDeliveryMasterInvoiceAndSendEmail`, `PdfExport`, `ExcelExport`, and email helpers in `DeliveryManager`.


## 7. UI/initial-data and status calculation

- InitialData built in controller (`LoadInitialData`) uses the loader to build child invoices and a `TotalInvoiceModel` (subtotals, tax, deposit, surcharges), and computes `InvoiceStatus` using `DeliveryManager.CalculateMasterInvoiceStatus(InvoiceDate, TodayDate, EndDate, emailSentSuccessfully, discountedAmount, paidAmount)`.
- The controller exposes many helper URLs to the UI: LoadAssignableInvoices, AddAssignableInvoices, ConvertToStandaloneInvoice, MoveChildInvoice, PDF/Excel export, Close+, Resend email.
- The UI sees per-child invoice items including Signature image URL (if present) and detail links, plus a pre-calculated PaymentTermDescription and create-payment link when applicable.

Files: `DeliveryMasterInvoiceEditController.LoadInitialData`, `DeliveryMasterInvoiceLoader`, `Repository` helper methods.


## 8. Validation, lock-date and related exceptions

- `TaxCommissionLockDateValidatorFactory.CreateForDeliveryMasterInvoice` is used to validate invoice date on save/close; the same factory used for payments but different validator scope.
- If a lock-date violation occurs when saving/closing, controller surfaces ModelState error.
- There is `DeliveryMasterInvoiceLockDateException` type provided (a custom InvalidOperationException subtype) used by some flows (and caught by UI or higher layers) to indicate lock date problems.

Files: `DeliveryMasterInvoiceEditController.ValidateSaveDeliveryMasterInvoice`, `DeliveryMasterInvoiceLockDateException.cs`.


## 9. Payments interaction and side-effects

- The master invoice detail UI shows payments aggregated by grouped query (`Repository.LoadCustomerRecentMasterInvoices` which calls `LoadPayments` that groups DeliveryPaymentOrder rows by DeliveryMasterInvoiceId and DeliveryPaymentId). Payment rows contain `DeliveryPaymentId` and amount in cents; the loader uses these to build `DeliveryPaymentOrderModel` records with edit/detail links.
- Reopening master invoices can trigger `DeletePayments` which removes `DeliveryPaymentOrder` rows and resets delivery order paid/discount columns: this is a destructive operation and is performed only when invoice date is cleared.
- When adding assignable invoices (moving standalone invoice into master), the controller registers machine events used by other systems or auditing.

Files: `Repository.LoadCustomerRecentMasterInvoices`, `DeliveryMasterInvoiceManager.DeletePayments`, `Repository.SaveDeliveryMasterInvoice`.


## 10. Edge cases and operational notes

- Reopen conflict: saving an invoice date can fail with a unique-constraint if another master invoice for the same (Customer,Location,Machine,StartDate,EndDate) slot was created concurrently — the controller will attempt to detect and delete an empty open invoice and retry once; if it still conflicts, it surfaces a message.
- Empty master invoice deletion: `Repository.DeleteMasterInvoiceIfEmpty` deletes the master invoice row only when it has no assigned delivery orders.
- Max master invoice length / moving window: `CalculateInvoiceMovingPeriod` enforces a safe bound for moving invoices and the UI validates the requested start/end within this window.
- Permissions: many UI links and actions are gated by roles (AeonDeliveryMasterInvoiceEditPage, AeonDeliveryMasterInvoiceDetailPage, etc.). Loader and repository wire detail/edit URLs only if the principal is in the relevant role.
- Precision: money is stored in cents in DB and converted to dollars for presentation; all calculations aggregate cents and only round to dollars for UI.


## 11. Quick reference: important methods and their responsibilities

- `DeliveryMasterInvoiceManager.CalculateStartDate/CalculateEndDate` (period math)
- `DeliveryMasterInvoiceManager.DeletePayments(dataAccess, deliveryMasterInvoiceId, userId)` (remove payment allocations when reopening)
- `Repository.LoadDeliveryMasterInvoice(...), LoadDeliveryOrders(...), LoadDeliveryOrderPacks(...)` (detail reads)
- `Repository.SaveDeliveryMasterInvoice(deliveryMasterInvoiceId, invoiceDate, note, userId)` (persist invoice date, delete payments if reopened)
- `Repository.LoadAssignableInvoices(...)` & `Repository.AddAssignableInvoice(...)` (discover and assign invoices)
- `Repository.ConvertToStandaloneInvoice(...)` (split one child invoice into standalone invoice)
- `Repository.MoveChildInvoice(...)` (move child between masters safely)
- `DeliveryMasterInvoiceLoader.LoadChildInvoiceByDeliveryOrderMap()` (build child invoice view model with packs, taxes, signature image URL)
- `DeliveryCommon.DeliveryManager.CreateInvoicePdf(...)`, `CloseDeliveryMasterInvoice(...)`, `SendInvoice(...)` (printing/closing/email helpers)


## 12. Next steps / follow-ups (optional enhancements)

- Document `DeliveryCommon.DeliveryManager.CloseDeliveryMasterInvoice` internal steps (if you want deep internals of close logic). I did not expand Close internals in this pass; I can deep-dive next.
- Add cross-links to the Payments Part (Part 7) where `DeletePayments` and payment aggregation are referenced.
- Add small sequence diagrams for "close -> pdf -> email" and "reopen -> delete payments" to show side effects.

---

Files referenced above are present under `Versioned/main/Src/...` and `Websites/...` as listed in the repo search results. This completes Part 8 (Delivery Master Invoice flows).
