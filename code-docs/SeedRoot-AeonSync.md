# SeedRoot ↔ Seed.Aeon — High-level Synchronization & Integration

Purpose
- Document a high-level, implementation-agnostic view of how `SeedRoot` and `Seed.Aeon` are (or should be) connected and synchronized.
- Provide a checklist for engineers who need to inspect, extend, or troubleshoot the sync.

Scope & assumptions
- Scope: application-level integration patterns, common data flows, auth, error handling, and operational considerations.
- Reasonable assumptions (based on repository layout and typical enterprise patterns):
  - `SeedRoot` is a root/central service or data hub providing canonical data (accounts, products, pricing, configurations) used by downstream applications.
  - `Seed.Aeon` is a consumer application (front-end + backend services) that needs up-to-date data from `SeedRoot` and also sends back events (orders, usage, payments).
  - Sync uses a combination of APIs, scheduled jobs (batch import/export), and event-driven notifications; alternative transports may include file drops or DB replication in special cases.
  - These are high-level recommendations—verify concrete endpoints, queue names, table names, and credentials in the runtime configuration.

High-level architecture (text diagram)

- SeedRoot (Canonical Hub)
  - Authoritative data: Customers, Accounts, Pricing Plans, Product Catalog, Operator/Device Master Data, Global Config
  - Exposes: REST APIs, event hooks (webhooks), or message topics
  - Responsible for: master data edits, approvals, global policies, and audit trail

- Integration Layer / Middleware (optional)
  - API gateway, message broker (e.g., Kafka/RabbitMQ), ETL / scheduler
  - Responsibility: format translation, retries, batching, rate-limiting, monitoring, security boundary

- Seed.Aeon (Consumer Application)
  - Local read models / caches for performance (product catalog, pricing)
  - Workflows: Order creation, Payment capture, Delivery orchestration, Master invoices
  - Sends events (orders, payments, delivery confirmations) back to SeedRoot or to central accounting/BI systems

Primary data flows
1. Master data distribution (SeedRoot → Seed.Aeon)
   - What: Products, Pricing Plans, Customer master, Delivery points, Operator configs
   - How: Pull (periodic HTTP sync or DB snapshot) OR push (SeedRoot webhooks or messaging topics)
   - Frequency: near-real-time for critical changes (pricing, product availability), nightly for bulk updates
   - Consumer behavior: Seed.Aeon writes into local cache or normalized DB tables and invalidates caches on updates

2. Orders & Payments (Seed.Aeon → SeedRoot)
   - What: Confirmed orders, invoice creation, payment events, refunds
   - How: Event-forwarding (message queue) or API calls to SeedRoot endpoints for accounting and reconciliation
   - Guarantees: At-least-once delivery with idempotency on consumer (use an idempotency key / unique transaction id)

3. Billing & Master Invoice sync (bidirectional)
   - What: Master invoice creation/close/send actions in Seed.Aeon may be reported to SeedRoot and accounting systems
   - How: API calls from Aeon to SeedRoot followed by asynchronous document retrieval (PDFs) or status callbacks

4. Template, Import/Export and Bulk operations
   - What: Large imports (packs, historical payments) and exports created by users
   - How: File-based uploads (SFTP/Cloud storage) or batch endpoints; processing occurs asynchronously with result logs

Authentication & authorization
- Use OAuth2, JWTs, or mutual TLS between services depending on security policy.
- Each service/service-account should have scoped credentials only for required operations (read-only for distribution feeds; write for events).
- All API calls must be authenticated and authorized; log both success and failure with correlation IDs.

Reliability and delivery guarantees
- Events must be idempotent: every event includes a stable unique id to allow safe retries.
- Broker-based approach (recommended): message broker with dead-letter queues for poison messages.
- Retries: exponential backoff and alerting if retries exceed threshold.

Consistency and conflict handling
- Authoritative source: SeedRoot wins for master data. Aeon may accept local edits for operational reasons, but these must be reconciled with SeedRoot policies.
- Conflict resolution: use timestamps + versioning (ETag or row-version) or explicit reconciliation procedures.

Performance & scaling patterns
- Use cached read models in Seed.Aeon to avoid synchronous calls for user-facing flows.
- For high-frequency updates (pricing changes during promotions), push deltas (only changed items) rather than full snapshots.

Security considerations
- Sensitive data (PII, payment tokens) should not flow in clear text; use encryption (TLS in transit, at-rest encryption where appropriate).
- Mask or tokenize payment-related identifiers; use payment gateway tokens for any charge operations.
- Audit trails and access logs must be retained for compliance.

Operational monitoring & troubleshooting
- Correlation IDs: attach trace IDs across API calls and messages so a single transaction can be followed across systems.
- Health endpoints: SeedRoot and Seed.Aeon should expose health and readiness endpoints queried by monitoring.
- Metrics: number of sync messages, processing latency, failed messages, import job durations.
- Alerts: notify on repeated failures, DLQ growth, or schema migration mismatches.

Common failure modes & mitigations
- Missing schema/version mismatch: detect and block incompatible imports; maintain backward-compatible schemas where possible
- Message storms: rate-limit at gateway and apply circuit-breaker patterns
- Stale data: include 'lastUpdated' timestamps in payloads and display data age in AoE when helpful
- Partial failures on batch imports: process per-row with reporting, do not rollback good rows unless explicitly required

Data model touch points (typical entities to inspect)
- Customer / Account
- Product / Pack / SKU
- PricingPlan / PricingTier / Promotions
- DeliveryPoint / Machine
- Order / OrderLine / Status
- Payment / Allocation
- MasterInvoice / InvoiceLine

Configuration & environment keys to check (examples)
- API endpoint URLs: `SEEDROOT_API_URL` / `SEED_AEON_API_URL`
- Credentials / secrets: `SEEDROOT_CLIENT_ID`, `SEEDROOT_CLIENT_SECRET`, `SERVICE_ACCOUNT_KEY`
- Broker config: `MQ_URL`, `MQ_TOPIC_PRICING_UPDATES`, `MQ_TOPIC_ORDERS`
- File import location: `IMPORT_SFTP_HOST`, `IMPORT_SFTP_PATH`
- Sync cadence: `PRICE_SYNC_CRON`, `MASTERDATA_SYNC_WINDOW`

Checklist for engineers (next steps to make this concrete)
- [ ] Inventory actual endpoints: find SeedRoot API definitions (OpenAPI/Swagger) and list endpoints used by Seed.Aeon
- [ ] Locate message broker config and topic names in the runtime configuration
- [ ] Confirm authentication mechanism and rotate service credentials if expired
- [ ] Add or verify correlation ID propagation in service code
- [ ] Implement/verify idempotency keys for order/payment events
- [ ] Add monitoring dashboards for sync success/failure rates and DLQ sizes

Quick troubleshooting recipe
1. Reproduce the failing operation in a test environment and capture the correlation ID.
2. Check Seed.Aeon logs for outbound request and response; note status and error body.
3. Inspect middleware/broker (if used) for message delivery and DLQ entries.
4. Check SeedRoot access logs and API gateway for inbound request and processing errors.
5. For schema-related failures, compare payload vs. SeedRoot's expected schema (OpenAPI/contract).

Notes & caveats
- This document intentionally stays at a high level. Implementation specifics (exact endpoints, topic names, DB tables) should be sourced from runtime config, API specs, and code (controllers / message handlers).
- If you want, I can: search the repository for `SeedRoot` and `Seed.Aeon` strings and extract endpoint names, or produce a visual diagram (Mermaid) of the flow and render it.

Created: Aug 15, 2025
Location: `c:\Cantaloupe\Helper\code-docs\SeedRoot-AeonSync.md`

## Diagrams

### 1) High-level Architecture (SeedRoot ⇄ Integration Layer ⇄ Seed.Aeon)

```mermaid
flowchart LR
  %% Simplified, parser-friendly architecture flowchart
  SeedRoot["SeedRoot - Canonical Hub"]
  Integration["Integration Layer / Middleware"]
  Aeon["Seed.Aeon - Consumer"]

  SeedRoot --> Integration
  Integration --> Aeon
  Aeon --> Integration
  Integration --> SeedRoot

  subgraph SeedRootDetails
    SR1[Customers & Accounts]
    SR2[Product Catalog & Pricing]
    SR3[Global Config]
  end

  subgraph IntegrationDetails
    I1[API Gateway]
    I2[Message Broker]
    I3[Batch / ETL]
  end

  subgraph AeonDetails
    A1[Local DB / Cache]
    A2[Order Service]
    A3[Payment Service]
  end

  %% keep labels simple and avoid special characters in arrows/notes
```

```mermaid
sequenceDiagram
  %% Lightweight sequence for the common happy-path order flow
  participant User
  participant Aeon as Seed.Aeon
  participant Integration as IntegrationLayer
  participant Root as SeedRoot

  User->>Aeon: Create Order
  Aeon->>Aeon: Validate & persist locally
  Aeon->>Integration: Publish event (order.created, idempotencyKey)
  Integration->>Root: Deliver event to SeedRoot
  Root-->>Integration: Ack
  Integration-->>Aeon: Delivery Ack
```

### 2) Typical Interaction Sequence (Create Order → Invoice Sync)

```mermaid
sequenceDiagram
  participant User
  participant Aeon as Seed.Aeon
  participant MID as Integration Layer
  participant Root as SeedRoot

  User->>Aeon: Create Order (order request)
  Aeon->>Aeon: Validate, price, persist (local DB)
  Aeon-->>User: Order accepted (id)

  Aeon->>MID: Publish event "order.created" (id, idempotencyKey)
  MID->>Root: Forward or store for SeedRoot

  Root-->>MID: Ack (or DLQ on failure)
  MID-->>Aeon: Delivery ack (optional)

  Note over Root, Aeon: Accounting/Invoice flows may be async
  Aeon->>Root: Request invoice generation (if Aeon triggers)
  Root->>Aeon: Invoice status callback / PDF link

  alt failure
    MID->>Aeon: NACK / Retry instructions
  end
```

### Caption
- The first diagram shows authoritative data flow and middleware responsibilities.
- The second shows the common happy-path sequence and the acknowledgement/async patterns.

If you'd like, I can also render these diagrams to SVG files and add them alongside the doc (`Helper/code-docs/diagrams/`).
