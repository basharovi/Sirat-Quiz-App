# Delivery Payments — Full Low-Level Flow (Part 7)

This part documents Delivery Payments end-to-end: common domain models, validation + save pipeline, allocation math and discount rules, website edit flows (create/edit/detail/delete), and import/export. File paths and symbols reference the Cantaloupe monorepo under `Versioned/main` unless stated otherwise.

---

## 1) Core domain types (Common)

- `SavingPayment` (`Common/Delivery/Payments/SavingPayment.cs`)
  - Fields: `DeliveryPaymentId?`, `PaymentDate`, `PaymentTarget Target`, `DeliveryPaymentMethod PaymentMethod`, `decimal Amount`, `string? ReferenceNumber`, `string? Description`, `IReadOnlyList<SavingPaymentInvoice> PaymentInvoices`
  - Purpose: the aggregate you validate and save (create or update).
- `SavingPaymentInvoice` (`Common/Delivery/Payments/SavingPaymentInvoice.cs`)
  - Fields: `InvoiceId InvoiceId`, `decimal? Amount`
  - Meaning: allocation against a single invoice (standalone DeliveryOrder or DeliveryMasterInvoice).
- `InvoiceId` (`Common/Delivery/Payments/InvoiceId.cs`)
  - Union-like id: either `DeliveryOrderId` or `DeliveryMasterInvoiceId`. Constructors: `CreateDeliveryOrder(int)`, `CreateDeliveryMasterInvoice(int)`.
- `PaymentTarget` (`Common/Delivery/Payments/PaymentTarget.cs`)
  - Target scope: exactly one of Customer, Location, or Machine. Constructors: `CreateCustomer`, `CreateLocation`, `CreateMachine`.
- `PaymentUtilities` (`Common/Delivery/Payments/PaymentUtilities.cs`)
  - `CalculateDiscountInCents(...)` returns discount only if total won’t be exceeded by other payments + discount.
  - `ResolveAllowedPaymentMethods(user, isReadOnly, current)` filters payment methods by roles and context (hides InvoiceCreditHidden; disallows InvoiceCredit for edit; restricts WebOrderingProvider and CantaloupeCheckout unless applicable/authorized).
- Terms (`Common/Delivery/CalculatedDeliveryPaymentTerm.cs`, `Common/Delivery/DeliveryPaymentTermRow.cs`)
  - Picks location’s term if present, else customer’s. Provides `CalculateDiscountInCents` and `CalculateDiscountDueDate`.
- Repository DTOs used during save:
  - `SavingMasterInvoiceRow` (invoice date, payment term)
  - `SavingStandaloneInvoiceRow` (schedule/invoice dates, payment term)
  - `DeliveryPaymentOrderRow` (existing allocations snapshot)


## 2) Validation + Save pipeline (Common)

- Entry: `ValidationSaveManager` (`Common/Delivery/Payments/ValidationSaveManager.cs`)
  - Dependencies: `IValidationContext` (interface), `ValidationSaveManagerContext` (time, data access, tax lock validator, userId, invoice prefix), `ValidationSaveManagerRepository`.
  - Operations:
    1) Load existing payment if updating; if missing -> error.
    2) Description: validated by `IValidationContext.ValidatePaymentDescription` (Import uses invariant that description must be null; Website context allows it through MVVM binding).
    3) Reference number: if `PaymentMethod == CantaloupeCheckout`, must be non-empty; always `<= 50` chars.
    4) Lock-date check: `TaxCommissionLockDateValidator.Validate(paymentDate)`. For updates, if date/method/amount changed, also validate original payment date.
    5) Resolve invoice sets:
       - Master invoices: `PaymentInvoices` where `InvoiceId.DeliveryMasterInvoiceId != null`.
       - Standalone invoices: map each `InvoiceId.DeliveryOrderId` to `SavingPaymentDeliveryOrder` with `CreatedFromRecurringOrder=false` initially.
       - Ensure every master invoice exists and is payable by resolving `SavingMasterInvoiceRow` via a lazy cache; if not, add error “Invoice '...' not found or can not be paid.”
    6) DB read in REPEATABLE READ transaction:
       - Load child invoices per master: `LoadChildInvoicesByDeliveryMasterInvoiceIdMap` → list of delivery orders with CreatedFromRecurringOrder flag.
       - Build `invoiceSummaryByInvoiceIdMap` with Order totals and other payments (excludes current payment id when updating). Standalone orders become invoice entries; master invoice entry is synthesized from its children’s summaries.
    7) Validate payment consistency:
       - Detect out-of-sync: if existing allocations reference orders not in current summaries → error “Payment was changed. Refresh the page.”
       - For each requested invoice allocation: it must be payable (has summary) else error “Invoice '...' not found or can not be paid.”
       - Amount validations:
         - Per-allocation: positive, range [0.01; 9,999,999].
         - Total amount: positive, range, and must be >= sum of allocations.
    8) Compute early-payment discounts per invoice:
       - For each invoice, pick invoice date and payment term (from master or standalone source).
       - Call `CalculateSavingDiscountInCents` which wraps `PaymentUtilities.CalculateDiscountInCents` and ensures discount only applies when payment is on/before discount due date AND paid + discount + other payments >= total.
    9) Overpayment checks:
       - For each allocation, ensure amount + otherPayments + discount <= total, else “Total payments for invoice 'X' is more than required.”
    10) If save=false or any errors -> stop.
    11) Allocation for master invoices to children:
       - If master is fully paid by this payment (amountInCents + discountInCents == payableAmountInCents), then:
         - For recurring child invoices, allocate the full child payable; set discount=0 for those children.
       - Otherwise, compute proportional payment rate across children’s payable amounts; distribute rounding remainders fairly via running fraction.
       - If master has discount, distribute discount as (childPayable - roundedChildPayment) so that sum fits exactly.
    12) Persist:
       - Insert/update the Payment record; recalc AllocatedAmountInCents from allocations.
       - Diff existing vs desired allocations per delivery order and insert/update/delete rows accordingly; update each order’s PaidAmountInCents/DiscountInCents; compute `fullyPaidUtcDateTime` when residual becomes 0.
       - Commit.

- Validation contexts implementing `IValidationContext`:
  - Website MVC: `DeliveryPaymentEditFeature/ValidationContext.cs` bridges to ModelState; provides per-field validation mapping for Amount, ReferenceNumber, Description, and each `PaymentInvoices[i].Amount`.
  - Import/Export: `Common/Delivery/Payments/ValidationContext.cs` is a lightweight context with property names supplied by the import manager (for clean error column mapping). Also enforces a rule here: description must be null (not supported in SyncDeliveryWebOrdering).

- Context object: `ValidationSaveManagerContext` holds time manager, data factory, connection info, userId, and a lazily loaded default Delivery Invoice Prefix (for formatting standalone invoice ids). It injects a TaxCommissionLockDateValidator specific to Delivery Payments.

- Repository: `ValidationSaveManagerRepository` supplies read/write helpers used inside the transaction (load payment, load saving invoice terms, load existing allocations, save payment, upsert/delete allocation rows, update DeliveryOrder paid totals/discounts).


## 3) Allocation and discount math (key rules)

- Payable predicate: invoice summary is payable only if `TotalAmountInCents > 0` and order has `DeliveredUtcDateTime`.
- Discount eligibility window: if `discountDueDate` exists and `paymentDate <= discountDueDate` and the payment results in invoice being fully covered (paid+discount+otherPayments >= total), discount applies; otherwise 0.
- Master allocation:
  - Fully-paid master by this payment:
    - If a child was created from a recurring order: allocate child’s entire payable; set child discount to 0.
  - Partial master payment: proportional allocation by payable amounts; remainders tracked and rounded with MidpointRounding.AwayFromZero, distributing fractions across children.
  - Discount distribution for partial master: if master discount > 0, child discount = childPayable - roundedChildPayment; else 0.


## 4) Website: Delivery Payment Edit flow

Files: `.../DeliveryPaymentEditFeature/DeliveryPaymentEditController.cs`, `Repository.cs`, `ValidationContext.cs`.

- Index vs Detail:
  - Index routes decide read-only mode based on payment method (InvoiceCredit readonly; CantaloupeCheckout requires special role to edit). Detail is always readonly and hides allocation.
- LoadInitialData:
  - When editing: loads Payment by id, builds page model (title, readonly flags, payment properties, target model), and wires links (detail/edit/delete URLs based on permissions). If target exists, loads payable invoices and incomplete payments for the target scope.
  - When creating: builds default page model with provided route hints (date, method, target).
  - Payable invoices source:
    - If editing: union of allocated standalone + allocated masters for this payment.
    - Plus unpaid standalone invoices scoped to target and unpaid master invoices for the scope.
    - Sorting: by InvoiceDate, then by MasterId, then by OrderId.
    - For each invoice:
      - Calculate Total, PaymentAmount (pre-filled when editing), OtherPayments (paid-allocated), NonDiscountable portion, Discounted total preview or AppliedDiscount (when viewing an existing payment), Payment Term description + Discount Due Date, resource URLs (customer/location/machine/invoice detail).
  - Methods list: resolved with `PaymentUtilities.ResolveAllowedPaymentMethods` for the current user and mode.
- SearchTargets + SelectTarget: autocomplete and selection return payable invoice list and incomplete payments for new target.
- SavePayment:
  - Validates a mutually exclusive Target (customer/location/machine). Builds `SavingPayment` from request including allocations. Creates Common `ValidationSaveManager` with Website `ValidationContext`; calls `ValidateAndSave()`. On success, sets temp data and returns redirect URL (either “save & create new” or payment list).
- DeletePayment:
  - Uses Website repo to delete (Serializable transaction). Catches `PaymentLockDateException` to show localized lock-date message.


## 5) Website Repository queries (Edit)

- LoadPayment: returns payment row if exists and has `AmountInCents > 0` (credit payments excluded from regular edit). Maps `PaymentMethod` string to enum.
- LoadAllocatedStandaloneInvoices / LoadUnpaidStandaloneInvoices:
  - Unpaid uses `DeliveryCommon.Repository.CreateUnpaidDeliveryOrderQuery`, filtered by target (customer/location/machine), excludes orders already allocated to this payment when editing.
  - Projects each order to `PayableInvoiceRow` with payment term sources from Location/Customer, and operator invoice prefix for standalone title.
- LoadAllocatedMasterInvoices / LoadUnpaidMasterInvoices:
  - Master summaries are aggregated across child delivery orders using `CreateDeliveryMasterInvoiceOrderQuery` to compute totals, discounts, and paid amounts.
- LoadIncompletePayments: returns payments within the target scope where `AmountInCents > AllocatedAmountInCents`.
- DeletePayment: wraps `Delivery.Repository.DeleteDeliveryPayment` in a serializable transaction.
- ResolvePaymentMethod: reads persisted method for mode decisions.


## 6) Import/Export flow

Files: `.../DeliveryPaymentImportExportFeature/*`

- Controller: renders page with upload/download endpoints; sample Excel export uses 5 columns: Invoice Number, Payment Date, Amount, Payment Method, Reference.
- Repository: utilities for invoice prefix and resolving targets for imported rows:
  - For DeliveryOrder rows: maps order id to MachineId to set `PaymentTarget.CreateMachine(machineId)`.
  - For MasterInvoice rows: picks Machine/Location/Customer target by fields present on master invoice.
- ImportExportConcreteManager:
  - Keeps allowed payment methods limited by current user and disallows hidden/inapplicable methods.
  - Columns configured with formats and required flags; sample rows provided for export-only view.
  - Parsing:
    - Standalone invoice id is matched as `<Operator.DeliveryInvoicePrefix><number>`.
    - Master invoice id is matched as `MI<number>` using the shared seed Utilities prefix.
    - Payment method string is converted via converters and validated against allowed set.
  - Batched pre-parse of all rows builds maps to resolve targets for each row’s invoice id.
  - Per-row Validate and Save:
    - Build Import `ValidationContext` with column property names (for precise error mapping).
    - Build Common `SavingPayment` with a single `SavingPaymentInvoice` equal to the full row amount and a resolved `PaymentTarget` for that invoice id.
    - Call `ValidationSaveManager.Validate()` for preview, and `ValidateAndSave()` when saving. Errors collected from the context are returned to UI.
- ImportRowValidator:
  - InvoiceId: must parse and exist in the operator scope; else “invalid format” or NotFound template.
  - PaymentMethod: optional; if provided, must map to a supported value given user permissions.
- Notes:
  - Description is not supported via import (enforced by import ValidationContext).
  - Max rows per import is 500.


## 7) Validation rules recap (Payments)

- Amounts: each allocation > 0 and <= 9,999,999; total amount >= sum of allocations; all in dollars.
- Reference number: required for CantaloupeCheckout; otherwise optional; always <= 50 chars.
- Lock dates: payment date (and previous payment date on update if sensitive fields changed) validated by `TaxCommissionLockDateValidatorFactory.CreateForDeliveryPayment`.
- Payable invoice: delivered and total > 0; master synthesized from its children’s payable orders.
- No overpayments: allocation + other payments + discount <= total.
- Concurrency/consistency: if the set of existing allocations diverged from the DB snapshot, surface “Payment was changed. Refresh the page.”
- Targets: exactly one of Customer, Location, or Machine must be provided.


## 8) Edge cases and behaviors

- Recurring orders under fully-paid master: allocations set to child payable, discount forced to 0 for recurring children.
- Credit invoices: appear as already paid children; skipped in allocation.
- Rounding: proportional allocations on partial master use AwayFromZero with a running remainder to keep totals exact.
- Deleting payment: serializable transaction; subject to lock-date via underlying common validator when attempting to recreate or change history.
- Checkout payments: editable only with `AeonDeliveryCheckoutPaymentsEdit` role; require reference number; appear read-only otherwise.


## 9) Minimal integration contract (for callers)

- Input: `SavingPayment` with target and at least one `SavingPaymentInvoice`.
- Output: new `deliveryPaymentId` on save; or `null` if validation fails. Use the provided `IValidationContext` to capture field-level errors.
- Error modes: validation errors (lock date, overpay, invoice not payable/found, amounts), concurrency/"refresh" error.
- Success criteria: Payment saved, allocations persisted and delivery orders updated; discounts computed; fully-paid timestamp set when balanced to zero.


## 10) Developer checklist

- Building a custom UI/API for payments:
  - Use `PaymentUtilities.ResolveAllowedPaymentMethods` to show valid methods for the user and mode.
  - Construct `SavingPayment` using `PaymentTarget.Create{Scope}` and `InvoiceId.Create{Type}` helpers.
  - For master invoices with a single amount, you may pass only the master row; the allocator will distribute among children.
  - Always provide an `IValidationContext` wired to your form state to capture errors with correct field names.
  - Respect lock-date failures; don’t attempt to override.
  - On update, send the full desired invoice list; deleted allocations will be removed accordingly.

- Import usage tips:
  - Ensure invoice numbers use the correct prefixes: operator DeliveryInvoicePrefix for standalone; master invoice prefix for master.
  - Keep Description empty; Reference is optional but may be required by method (e.g., Checkout).
  - Limit to <= 500 rows per batch.


---

This concludes Part 7: Delivery Payments. Next parts will cover remaining Delivery flows not yet documented, if any (e.g., payment reporting, statements, or cross-feature integrations).
