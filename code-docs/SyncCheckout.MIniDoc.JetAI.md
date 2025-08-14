# SyncCheckout.Website — MiniDoc (JetAI Edition)

Purpose: Explain what SyncCheckout “Checkout” is, how it works, and the end-to-end user flow for operators, customers, and external systems.

Contents
- What is Checkout
- High-level architecture
- End-to-end user flow (happy path)
- Alternative/edge flows
- API surface (what’s called and when)
- Data and security model
- Operational notes (config, errors, observability)

What is Checkout
SyncCheckout.Website is a lightweight service that enables customers to pay Delivery invoices through an external payment experience (Cantaloupe Checkout). It:
- Resolves an invoice based on a compact “reference code”
- Produces a signed JWT containing payable invoice data for the external checkout page
- Receives a webhook from the external checkout when payment is approved
- Validates signature and idempotency, then records the payment to the operator’s delivery database
- Sends confirmation email(s) when payment succeeds

It is a stateless, multi-tenant façade that sits between:
- External payment UI/processor (Cantaloupe Checkout)
- Internal Delivery/Invoice domain in operator-specific databases

High-level architecture
External Payment UI (Cantaloupe Checkout)
  ↕ (GET invoice + JWT)     ↕ (POST webhook)
SyncCheckout.Website  —  resolves invoices, signs JWT, validates webhooks, records payments
  ↕ (read/write, multi-tenant)
Delivery/Operator DBs
  ↕ (assets/email)
Blob Storage / Email Services

Key concepts
- Reference Code: Encodes which operator/invoice/type to load. Used in links/QR codes.
- JWT for Checkout: A short-lived, RSA-signed token with invoice line items and metadata consumed by the external checkout page.
- Webhook: Payment processor callback back to SyncCheckout with transaction details and signature.
- Multi-tenant DB access: Operator-specific connection determined from the reference.
- Idempotency: Duplicate transaction IDs are rejected.

End-to-end user flow (happy path)

A. Operator setup (preconditions)
- Operator has a CheckoutId configured/enabled for external checkout.
- Delivery invoices are generated within the Delivery system.
- System keys (private/public) and allowed CORS origins are configured for SyncCheckout.

B. Customer payment initiation
1) Customer receives an invoice payment link or scans a QR code that contains a referenceCode.
2) External Checkout (or the calling site) invokes GET /invoice/{referenceCode} on SyncCheckout.
3) SyncCheckout:
   - Decodes/validates the referenceCode.
   - Resolves operator context and ensures Checkout is enabled.
   - Loads invoice details (status, items, surcharges, taxes, discounts, prior payments).
   - Validates that invoice is generated, unpaid, and not deleted.
   - Builds a short-lived RSA-signed JWT that encapsulates payable line items and metadata.
   - Returns the JWT, branding info (logo URL), invoice display number, operator name, and checkoutId.
4) External Checkout renders the payment UI using the returned JWT.

C. Payment on external UI
- Customer provides payment details and confirms.
- The processor authorizes/captures funds and finalizes a transaction.

D. Webhook to SyncCheckout
1) External Checkout posts a webhook (POST /webhook) to SyncCheckout with:
   - type (e.g., TRANSACTION)
   - reqId (built from referenceCode and timestamp)
   - transaction details (tranId, amount, status, last4, cardType, etc.)
   - signature (computed over payload)
2) SyncCheckout:
   - Validates signature using configured public key (kid).
   - Parses reqId to recover the original referenceCode.
   - Loads operator + invoice again (same validations for existence/payability).
   - Confirms no duplicate payment for the given tranId (idempotency).
   - Verifies status is approved and optionally that amount aligns with invoice.
   - Saves a new payment record with method = CantaloupeCheckout and associates it to the correct invoice or master invoice.
   - Sends confirmation email(s) to the customer (if configured).
   - Returns { code: 0 } on success.

E. Post-payment
- Invoice reflects the payment in the Delivery system.
- Customer receives confirmation email.
- Operator sees the invoice marked as paid and payment recorded.

Alternative flows and edges

- Invalid referenceCode on GET /invoice
  - 400/404/422 depending on error cause (invalid format, operator not found, invoice missing, already paid, or not generated).
- Checkout disabled for operator
  - 422: “CheckoutId is not assigned to operator” (cannot proceed with external checkout).
- Duplicate payments (webhook)
  - If tranId already recorded for invoice/operator, return 400 with “The payment with such transactionId already exists”.
- Signature validation fails
  - 401 Unauthorized.
- Amount mismatches
  - Validation may reject or flag; behavior can be configured or validated per business rules.
- Non-approved statuses
  - Non-success statuses (e.g., declined) are ignored/rejected without recording a payment.
- Email not configured
  - Payment still posts; email sending may be skipped or logged as a soft error.

API surface

GET /invoice/{referenceCode}
- Input: referenceCode (string)
- Output: JWT for checkout, branding info, checkoutId, invoice display number/operator name.
- Validation:
  - Reference decode
  - Operator exists and checkout enabled
  - Invoice exists, is generated, unpaid, not deleted
- Errors: 400/404/422 per condition above

GET /qrcodeimage/{referenceCode}
- Returns a PNG QR image that encodes the external payment URL (or reference for the external UI).

POST /webhook
- Input: Payment transaction payload from external checkout including signature and reqId.
- Steps:
  - Verify signature using configured public key (kid).
  - Decode reqId -> referenceCode; load operator/invoice.
  - Validate status approved and not duplicate.
  - Save payment and send confirmation email.
- Output: { code: 0 } on success
- Errors: 400 (invalid/duplicate), 401 (invalid signature), 404 (invoice/reference missing)

Data model highlights

Invoice data assembled for JWT:
- Items: Base line items from invoice/order.
- Surcharges/Deposits/Taxes/Discounts: Appended as separate items where applicable.
- Previous Payments: Included in totals/logic to ensure payable balance presented.
- Branding: Operator logo id resolved to blob URL for UI display.
- Identifiers:
  - orderId: invoice number for display/auditing
  - reqId: composed as referenceCode|timestamp (short-lived binding)

Payment record saved on webhook:
- Method: CantaloupeCheckout
- Amount: transaction amount (in cents/dollars per implementation)
- ReferenceNumber: external tranId
- Target: correct invoice or master invoice
- PaymentDate: transaction time
- Description/notes: optional

Security model

- JWT issuance:
  - Signed with private RSA key (RS256), short expiration (e.g., 1 hour).
  - Claims: customerId (checkoutId), consumerId, items (serialized), reqId, orderId, iat/exp.
- Webhook verification:
  - Uses configured public key and kid to validate signature over request.
  - Rejects on any verification failure.
- No end-user authentication on endpoints:
  - Security enforced via data validation, signature checks, and strict reference code handling.
- Reference code:
  - Encodes operatorId, invoiceId, invoiceType; must decode and validate state.

Multi-tenant data access

- Operator isolation:
  - ReferenceCode -> operator context -> operator DB connection.
- Repositories:
  - Invoice: checkout id, invoice summary, items.
  - Webhook: load invoice/master invoice, check duplicate tranId, persist payment.
- Transactions:
  - Read-uncommitted for some reads; transactional save for payments.

Configuration and operations

- App settings:
  - AllowedOrigins for CORS (only trusted checkout UIs).
  - Keys: kid, PrivatePemKey (JWT signing), PublicPemKey (webhook validation).
- Services:
  - Seed/Delivery domain services
  - Blob storage for logos
  - Email sender for confirmations
- Observability:
  - Log requestId and referenceCode correlation across GET /invoice and POST /webhook.
  - Capture validation failures (signature, duplicate tranId, invoice state).
  - Emit metrics for success/error rates.

Error handling quick reference

Invoice retrieval (GET /invoice):
- 400: invalid reference code format
- 404: operator or invoice not found
- 422: invalid invoice state or checkout disabled

Webhook (POST /webhook):
- 400: invalid payload or duplicate transaction
- 401: signature invalid
- 404: reference/invoice not found
- 200: { code: 0 } success

Sequence summary (concise)

1) Customer opens link/QR -> external UI calls GET /invoice/{referenceCode}.
2) SyncCheckout validates + returns JWT, branding, operator/checkout info.
3) Customer pays on external UI.
4) External UI posts webhook to SyncCheckout with signed payload.
5) SyncCheckout validates signature, ensures idempotency, writes payment, sends email.
6) Delivery system shows invoice paid; customer receives confirmation.

This MiniDoc provides a practical mental model for engineers and stakeholders to understand Checkout, the request/response shapes, and the precise path a payment takes from link/QR to paid invoice.