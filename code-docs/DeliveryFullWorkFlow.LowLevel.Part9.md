## Delivery — Part 9: Deep-dive — Close internals, PDF composition, and Email send

This part traces the exact code paths executed when a Master Invoice is closed (or reopened), the persistent DB updates performed, how invoice PDFs are composed, and how email sending is executed and recorded.

Checklist (user requirements)
- [x] Locate implementation of CloseDeliveryMasterInvoice and document its steps
- [x] Document DB writes/updates performed during close and reopen
- [x] Document payment deletion/allocation logic when reopening
- [x] Describe how CreateInvoicePdf composes PDF content and which templates/models are used
- [x] Describe how SendInvoice works (checkout links, PDF attach, mail submission) and which DB fields are updated

1) Where the close/send PDF flows are called from (controller)
- Controller: `Aeon/Seed.Aeon.Website/DeliveryFeatures/DeliveryMasterInvoiceEditFeature/DeliveryMasterInvoiceEditController.cs`
  - `CloseDeliveryMasterInvoiceAndPdfExport(...)` calls `DeliveryCommon.DeliveryManager.CloseDeliveryMasterInvoice(...)` then `DeliveryCommon.DeliveryManager.CreateInvoicePdf(...)` to return a PDF file.
  - `CloseDeliveryMasterInvoiceAndSendEmail(...)` calls `CloseDeliveryMasterInvoice(...)` then `deliveryManager.SendInvoice(...)` (the runtime IDeliveryManager implementation).

2) CloseDeliveryMasterInvoice — code path and behavior
- Implementation: `Websites\Seed.Aeon\DeliveryFeatures\DeliveryCommon\DeliveryManager.cs`
- High-level steps:
  1. If request `invoiceDate` is null:
     - Ensure master invoice exists via `Repository.DeliveryMasterInvoiceExists(deliveryMasterInvoiceId)`.
     - Compute default/precalculated invoice date via `DeliveryMasterInvoiceManager.PrecalculateInvoiceDate(...)`.
     - Validate tax/commission lock date via `TaxCommissionLockDateValidatorFactory.CreateForDeliveryMasterInvoice(...).Validate(invoiceDate)`; throw `UserFriendlyException` if locked.
  2. Persist invoice date by calling `Repository.SaveInvoiceDate(deliveryMasterInvoiceId, invoiceDate.Value, userId)`.

- The only persistent write performed by this method is `Repository.SaveInvoiceDate(...)` which updates the master invoice row (see next section for the exact DB update).

3) Exact DB updates when saving invoice date
- Method: `Websites\Seed.Aeon\DeliveryFeatures\DeliveryCommon\Repository.cs` → `SaveInvoiceDate`
  - SQL-equivalent update: UPDATE DeliveryMasterInvoiceTable
      SET InvoiceDate = @invoiceDate,
          LastUpdatedByUserId = @userId
    WHERE Id = @deliveryMasterInvoiceId

4) Reopen path (clearing InvoiceDate) and delete-payments-on-reopen
- Where reopened is handled: `Aeon/Seed.Aeon.Website/DeliveryFeatures/DeliveryMasterInvoiceEditFeature/Repository.cs` (save logic) — it detects when invoiceDate changes from non-null to null and sets `deletePaymentsNeeded`.
- When reopening, the repository calls `Delivery.DeliveryMasterInvoiceManager.DeletePayments(dataAccess, deliveryMasterInvoiceId, userId)`.

5) DeletePayments — exact destructive operations
- Implementation: `Versioned\main\Src\Common\Delivery\DeliveryMasterInvoiceManager.cs` -> `DeletePayments`
  - Steps:
    1. Load all delivery order ids in the master via `Repository.LoadDeliveryOrderIds(dataAccess, deliveryMasterInvoiceId)`.
    2. For each delivery order id:
       - Load order allocations via `Repository.LoadOrderPayments(dataAccess, deliveryOrderId)` (returns list of orderPayment rows containing DeliveryPaymentId and amounts).
       - Call `Repository.DeleteDeliveryPaymentOrders(dataAccess, orderPayments)` which:
         - Deletes matching rows from `DeliveryPaymentOrderTable` for each pair (DeliveryOrderId, DeliveryPaymentId).
         - Updates `DeliveryPaymentTable.AllocatedAmountInCents` = previousAllocated - removedOrderAmount for each affected payment.
    3. After iterating orders, call `Repository.ResetDeliveryMasterInvoicePaidAmounts(dataAccess, deliveryMasterInvoiceId, userId)`.

- Exact DB operations performed by `Repository` helpers:
  - `DeleteDeliveryPaymentOrders`:
    - DELETE FROM DeliveryPaymentOrderTable WHERE DeliveryOrderId=@orderId AND DeliveryPaymentId=@paymentId
    - UPDATE DeliveryPaymentTable SET AllocatedAmountInCents = @newAllocated WHERE Id=@paymentId

  - `ResetDeliveryMasterInvoicePaidAmounts` (called after deleting allocations):
    - UPDATE DeliveryOrderTable
        SET PaidAmountInCents = 0,
            DiscountInCents = 0,
            LastUpdatedByUserId = @userId
      WHERE DeliveryMasterInvoiceId = @deliveryMasterInvoiceId

Notes: this is intentionally destructive — it removes allocation rows and zeroes out paid/discount amounts on the child orders of the master invoice.

6) Additional payment deletion behavior (DeleteDeliveryPayment)
- When a single payment is deleted (different flow), `Repository.DeleteDeliveryPayment(...)` is used. Highlights:
  - Validates paymentDate via tax/commission lock validator — a `PaymentLockDateException` may be thrown.
  - Loads related order ids and computes per-order new Paid amounts (`LoadOrderSummaryByDeliveryOrderIdMap`) and updates each DeliveryOrder.PaidAmountInCents to the aggregated remaining payments for that order.
  - Deletes rows in `DeliveryPaymentOrderTable` and marks `DeliveryPaymentTable.DeletedUtcDateTime` and `DeletedByUserId`.

7) CreateInvoicePdf — composition internals
- Two entry points seen in code:
  - Website wrapper: `Websites\Seed.Aeon\DeliveryFeatures\DeliveryCommon\DeliveryManager.cs` -> `CreateInvoicePdf(IDeliveryManager, ConnectionInfo, invoicePdfCreationInfoEnumerable)` which calls `deliveryManager.CreateInvoicePdf(connectionInfo, invoicePdfCreationInfoEnumerable)` and returns a FileContentResult.
  - Core implementation: `Versioned\main\Src\Common\Delivery\DeliveryManager.cs` -> `CreateInvoicePdf(ConnectionInfo, IEnumerable<InvoicePdfCreationInfo>)` which calls `CreateInvoiceModels(...)` then `printManager.CreatePdf(invoices)`.

- How models are built:
  - `DeliveryManager.CreateInvoiceModels` iterates requested InvoicePdfCreationInfo entries.
  - It uses `PrintManager` (via `PrintManagerFactory.Create(connectionInfo)`) to load appropriate models:
    - `PrintManager.LoadStandaloneInvoice(deliveryOrderId)` -> builds a `StandaloneInvoiceModel`:
      - loads DeliveryOrder, packs, delivery point, branch, customer, location
      - computes taxes via `LoadDeliveryOrderTaxDetails` and `BuildOrderPackTaxes`
      - builds PaymentTermModel (payment terms, due date, payment term description)
      - sets signature URL via `DeliveryOrderSignatureBlobManager.BuildUri(...)` when present
      - sets SubTotal, Tax, Deposit amounts, CustomFields, DueDate, etc.
    - `PrintManager.LoadMasterInvoice(deliveryMasterInvoiceId)` -> builds a `MasterInvoiceModel` (child invoices list, aggregated totals). It sets `Preview` if invoiceDate was not set and a precalc invoice date used.

- Rendering:
  - `PrintManager.CreatePdf(invoices)` calls into `IPdfExporter` (injected into PrintManagerFactory) to render the InvoiceModel collection into a PDF.
  - Templates and model->view formatting are in `Common\\Delivery\\InvoicePrinting` (e.g., `MasterInvoice.cshtml`, `StandaloneInvoice.cshtml`, `StandalonePackingSlip.cshtml`, and `InvoiceModel`/`ChildInvoiceModel` definitions). `PrintManager` prepares everything those views expect (packs, taxes, signatures, logos, custom fields, payment term descriptions).

8) SendInvoice — email composition and persistence
- Implementation: `Versioned\\main\\Src\\Common\\Delivery\\DeliveryManager.cs` -> `SendInvoice(SendInvoiceInfo)`
- Steps:
  1. Load email/contact info depending on standalone vs master: `Repository.LoadDeliveryOrderEmailInfo(...)` or `Repository.LoadDeliveryMasterInvoiceEmailInfo(...)`.
 2. Respect sending preference when `RespectInvoiceSendingPreference` true (skip when customer/location preference is PrintOnly).
 3. If not forcing and a previous MailRequestId exists, check `Repository.AnyEmailSendingSucceed(...)` to avoid duplicate successful sends.
 4. If Delivery Checkout is enabled for this operator/branch/invoice, build checkout payment link via `checkoutReferenceManager.GeneratePaymentLink(...)`, produce QR image and a checkout image URL.
 5. Build email subject, body and PDF content:
    - For standalone: `printManager.LoadStandaloneInvoice(...)`; body from `ViewTemplates.StandaloneInvoiceMail(model)`; pdf bytes via `printManager.CreatePdf(new[] { new InvoiceModel(standaloneInvoice) })`.
    - For master invoice: `printManager.LoadMasterInvoice(...)`; body from `ViewTemplates.MasterInvoiceMail(model)`; pdf bytes via `printManager.CreatePdf(new[] { new InvoiceModel(masterInvoice) })`.
  6. Check config: skip sending if `DeliveryInvoiceWithNotPositiveAmountSendingEnabled` is false and SubTotal <= 0.
  7. Submit mail via `mailManager.Submit(mailMessage, connectionInfo, branchOperatorId)` which returns `mailRequestId`.
  8. Persist mailRequestId on the order/master invoice by calling `Repository.SetDeliveryOrderMailSendingStatus(...)` or `Repository.SetDeliveryMasterInvoiceMailSendingStatus(...)` (these set mailRequestId and userId on the order/master invoice row).

9) DB tables/columns touched by close/reopen/email flows (summary)
- DeliveryMasterInvoiceTable: InvoiceDate (SET), LastUpdatedByUserId (SET) — `Repository.SaveInvoiceDate`
- DeliveryOrderTable: PaidAmountInCents (SET to 0 on reopen via ResetDeliveryMasterInvoicePaidAmounts or updated when deleting a payment), DiscountInCents (SET to 0 on reopen), LastUpdatedByUserId
- DeliveryPaymentOrderTable: rows deleted when removing allocations (`DeleteDeliveryPaymentOrders`).
- DeliveryPaymentTable: AllocatedAmountInCents updated when allocations removed; DeletedUtcDateTime and DeletedByUserId set when a payment is deleted via DeleteDeliveryPayment.
- MailRequest / MailRequestRecipient / MailRequestAttachment tables: used by MailManager and read via Repository.LoadMailRequestRecipients / LoadMailRequestCreatedUtcDateTime.
- DeliveryOrder (or DeliveryMasterInvoice) mail sending status columns: set via `SetDeliveryOrderMailSendingStatus` / `SetDeliveryMasterInvoiceMailSendingStatus` — these persist mailRequestId and mail-sent metadata.

10) Edge cases, validation and permissions
- Tax/commission lock-date validators block closing (when invoice date would fall into a locked period) and block deleting payments for locked payment dates.
- Reopen path is destructive: allocations removed and paid/discount reset. The code only does this when the invoice date is cleared (i.e., master invoice reopened).
- CreateInvoicePdf respects a `Preview` mode when InvoiceDate was not yet persisted (the loader sets preview true and precalculates invoiceDate to show what would be used).
- SendInvoice respects operator/customer/location preferences and a `ForceSending` flag. It also avoids resending if a previous successful mail exists (unless forced).

11) Useful file references (what I read)
- Websites wrapper close/create-pdf: `Websites\\Seed.Aeon\\DeliveryFeatures\\DeliveryCommon\\DeliveryManager.cs`
- Website-specific repository save: `Websites\\Seed.Aeon\\DeliveryFeatures\\DeliveryMasterInvoiceEditFeature\\Repository.cs` (detect deletePaymentsNeeded)
- Common delete-payments and reset paid amounts: `Versioned\\main\\Src\\Common\\Delivery\\DeliveryMasterInvoiceManager.cs` and `Versioned\\main\\Src\\Common\\Delivery\\Repository.cs` (DeleteDeliveryPaymentOrders, ResetDeliveryMasterInvoicePaidAmounts)
- PDF composition: `Versioned\\main\\Src\\Common\\Delivery\\DeliveryManager.cs` (CreateInvoicePdf/CreateInvoiceModels) and `Versioned\\main\\Src\\Common\\Delivery\\InvoicePrinting\\PrintManager.cs` plus `InvoicePrinting` templates.
- Email sending: `Versioned\\main\\Src\\Common\\Delivery\\DeliveryManager.cs` (SendInvoice) and `PrintManagerFactory`/`PrintManager` for model creation; mail submission via `IMailManager`.

12) Next steps I can take for you
- I can convert this deep-dive into the same ultra-detailed per-file, per-method narrative you requested previously (expand each item above with code excerpts, call stacks, and small sequence diagrams) — tell me how dense you want Part 9 to be.
- I can add quick unit/integration test suggestions that assert behavior (e.g., delete-payments-on-reopen resets Paid/Discount and deletes DeliveryPaymentOrder rows).

Completion: I read the website wrapper and the Common DeliveryManager/Repository/PrintManager implementations and documented the exact close, reopen, PDF and email flows and the persistent DB changes.
