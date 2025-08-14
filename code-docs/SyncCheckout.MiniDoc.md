# SyncCheckout.Website - Comprehensive Documentation

## Table of Contents
1. [Overview](#overview)
2. [Architecture](#architecture)
3. [Key Components](#key-components)
4. [User Flow](#user-flow)
5. [API Endpoints](#api-endpoints)
6. [Payment Processing](#payment-processing)
7. [Security & Validation](#security--validation)
8. [Database Integration](#database-integration)
9. [Configuration](#configuration)
10. [Error Handling](#error-handling)
11. [Technical Implementation Details](#technical-implementation-details)

---

## Overview

**SyncCheckout.Website** is a specialized ASP.NET Core 8.0 web API service that facilitates external payment processing for Cantaloupe's vending machine delivery system. It serves as a bridge between external payment processors (like Cantaloupe's checkout system) and the internal delivery invoicing system.

### Purpose
- **External Payment Integration**: Processes payments from external checkout systems
- **Invoice Management**: Retrieves and validates delivery invoices for payment
- **Webhook Processing**: Handles payment completion notifications from external systems
- **QR Code Generation**: Creates QR codes for payment checkout URLs
- **Email Notifications**: Sends payment confirmation emails to customers

### Business Context
SyncCheckout enables customers to pay for delivery invoices through external payment systems, providing a seamless checkout experience while maintaining integration with Cantaloupe's core delivery and billing infrastructure.

---

## Architecture

### High-Level Architecture
```
External Payment System (Cantaloupe Checkout)
           ↓ (Webhook)
    SyncCheckout.Website
           ↓
    Cantaloupe Delivery System
           ↓
    Operator Databases
```

### Technology Stack
- **Framework**: ASP.NET Core 8.0
- **Authentication**: JWT tokens with RSA256 signing
- **Database**: Entity Framework Core with operator-specific databases
- **Dependencies**: 
  - Cantaloupe.Web (base web framework)
  - Cantaloupe.Seed (common services)
  - Cantaloupe.Delivery (delivery-specific logic)
  - Cantaloupe.Storage (blob storage for logos)
  - System.IdentityModel.Tokens.Jwt

### Project Structure
```
SyncCheckout.Website/
├── ApplicationConfiguration.cs     # App configuration model
├── Program.cs                     # Application entry point
├── Startup.cs                     # Service configuration
├── Common/                        # Shared utilities
│   ├── Manager.cs                # Common business logic
│   └── RequestIdHelper.cs        # Request ID utilities
├── InvoiceFeature/               # Invoice retrieval and JWT generation
│   ├── InvoiceController.cs      # Invoice API endpoints
│   ├── Manager.cs                # Invoice business logic
│   ├── Data/Repository.cs        # Invoice data access
│   └── Models/                   # Invoice data models
└── WebhookFeature/               # Payment webhook processing
    ├── WebhookController.cs      # Webhook API endpoint
    ├── Manager.cs                # Webhook business logic
    ├── ConfirmationEmailSender.cs # Email notifications
    ├── Data/Repository.cs        # Webhook data access
    ├── Models/                   # Webhook data models
    └── Validation/               # Signature validation
        └── SignatureValidator.cs # Payment signature verification
```

---

## Key Components

### 1. InvoiceFeature
**Purpose**: Retrieves delivery invoices and generates JWT tokens for external payment systems.

**Core Responsibilities**:
- Decode reference codes to identify invoices
- Validate invoice existence and payment status
- Generate JWT tokens containing invoice data for external systems
- Create QR codes for payment URLs
- Load invoice details including items, taxes, discounts, and surcharges

### 2. WebhookFeature
**Purpose**: Processes payment completion notifications from external payment systems.

**Core Responsibilities**:
- Validate incoming webhook signatures
- Process payment transactions
- Save payment records to operator databases
- Send confirmation emails to customers
- Handle payment status updates

### 3. Common Utilities
**Purpose**: Shared functionality across features.

**Core Responsibilities**:
- Request ID generation and parsing
- Invoice number formatting
- Reference code management

---

## User Flow

### Payment Initiation Flow
```mermaid
graph TD
    A[Customer receives invoice] --> B[Scans QR code or clicks payment link]
    B --> C[External system calls /invoice/{referenceCode}]
    C --> D[SyncCheckout validates reference code]
    D --> E[Load invoice from operator database]
    E --> F[Generate JWT with invoice details]
    F --> G[Return JWT, logo, and checkout info]
    G --> H[External system displays checkout page]
```

### Payment Completion Flow
```mermaid
graph TD
    A[Customer completes payment] --> B[External system sends webhook]
    B --> C[SyncCheckout validates webhook signature]
    C --> D[Decode reference code from webhook]
    D --> E[Load invoice details]
    E --> F[Save payment to operator database]
    F --> G[Send confirmation email]
    G --> H[Return success response]
```

### Detailed User Journey

#### Step 1: Invoice Generation (External to SyncCheckout)
- Delivery invoices are created in the Cantaloupe delivery system
- Reference codes are generated linking to specific invoices
- QR codes are created containing payment URLs

#### Step 2: Payment Request
1. **Customer Action**: Customer scans QR code or clicks payment link
2. **External System**: Calls `GET /invoice/{referenceCode}` endpoint
3. **SyncCheckout Processing**:
   - Decodes reference code to extract operator ID, invoice ID, and invoice type
   - Validates operator exists and has checkout configuration
   - Loads invoice from operator database
   - Checks invoice status (not deleted, generated, unpaid)
   - Builds complete invoice data including items, taxes, discounts
   - Generates JWT token with invoice details
   - Returns invoice data with JWT for external system

#### Step 3: Payment Processing (External to SyncCheckout)
- Customer enters payment information on external checkout page
- External payment system processes the transaction

#### Step 4: Payment Notification
1. **External System**: Sends webhook to `POST /webhook` endpoint
2. **SyncCheckout Processing**:
   - Validates webhook signature using configured keys
   - Extracts transaction data (amount, transaction ID, status)
   - Decodes reference code to identify the invoice
   - Loads invoice details from operator database
   - Saves payment record with transaction details
   - Sends confirmation email to customer
   - Returns success response

#### Step 5: Payment Confirmation
- Customer receives email confirmation
- Payment is reflected in Cantaloupe delivery system
- Invoice status is updated as paid

---

## API Endpoints

### GET /invoice/{referenceCode}
**Purpose**: Retrieves invoice details for external payment systems.

**Parameters**:
- `referenceCode` (string, required): Encoded reference containing operator ID, invoice ID, and invoice type

**Response Model**:
```json
{
    "jwt": "eyJhbGciOiJSUzI1NiIsInR5cCI6IkpXVCJ9...",
    "logo": "https://storage.cantaloupe.com/logos/12345",
    "invoiceId": "INV-2024-001",
    "checkoutId": "checkout-id-123",
    "operatorName": "Acme Vending Co."
}
```

**Status Codes**:
- `200 OK`: Invoice retrieved successfully
- `400 Bad Request`: Invalid reference code format
- `404 Not Found`: Operator or invoice not found
- `422 Unprocessable Entity`: Invoice in invalid state (not generated, already paid, etc.)

**Validation Rules**:
- Reference code must be valid and decodable
- Operator must exist and have checkout configuration
- Invoice must exist, be generated, and unpaid

### GET /qrcodeimage/{referenceCode}
**Purpose**: Generates QR code image for payment URL.

**Parameters**:
- `referenceCode` (string, required): Encoded reference for the invoice

**Response**: PNG image of QR code containing payment checkout URL

**Status Codes**:
- `200 OK`: QR code generated successfully
- `400 Bad Request`: Invalid reference code

### POST /webhook
**Purpose**: Processes payment completion notifications from external systems.

**Request Model**:
```json
{
    "type": "TRANSACTION",
    "code": 0,
    "message": "Payment completed",
    "data": {
        "reqId": "REF123|1642780800",
        "tranId": 987654321,
        "orderId": "INV-2024-001", 
        "amount": 1250,
        "last4": "1234",
        "cardType": "VISA",
        "status": "AS"
    },
    "signature": "signature-hash-value"
}
```

**Response Model**:
```json
{
    "code": 0
}
```

**Status Codes**:
- `200 OK`: Webhook processed successfully
- `400 Bad Request`: Invalid request data or duplicate transaction
- `401 Unauthorized`: Invalid signature
- `404 Not Found`: Invoice or reference code not found

**Processing Logic**:
1. Validate transaction type is "TRANSACTION"
2. Check transaction status is "AS" (Approved) or "CHS" (Charged)
3. Verify webhook signature authenticity
4. Decode reference code to identify invoice
5. Validate invoice exists and is payable
6. Check for duplicate transaction IDs
7. Save payment record to database
8. Send confirmation email

---

## Payment Processing

### JWT Token Generation
SyncCheckout generates JWT tokens containing invoice data for external payment systems.

**JWT Claims**:
- `customerId`: External checkout ID
- `consumerId`: Internal customer ID
- `items`: Serialized array of invoice items
- `reqId`: Request ID combining reference code and timestamp
- `orderId`: Invoice number
- `iat`: Token issued at timestamp
- `exp`: Token expiration timestamp (1 hour)

**Token Structure**:
```json
{
    "customerId": "checkout-id-123",
    "consumerId": "456",
    "items": "[{\"productCode\":\"ITEM1\",\"productName\":\"Product 1\",\"quantity\":2,\"priceInCents\":500}]",
    "reqId": "REF123|1642780800",
    "orderId": "INV-2024-001",
    "iat": 1642780800,
    "exp": 1642784400
}
```

### Invoice Data Assembly
The system builds comprehensive invoice data including:

**Base Invoice Items**: Products from delivery orders
**Calculated Components**:
- **Surcharges**: Additional fees (delivery, service charges)
- **Deposits**: Bottle/container deposits
- **Taxes**: Applied tax amounts
- **Discounts**: Payment term discounts based on customer/location settings
- **Previous Payments**: Applied credits or partial payments

**Example Invoice Structure**:
```json
{
    "invoiceId": "INV-2024-001",
    "customerId": 456,
    "logoImageBlobId": "12345-logo-guid",
    "items": [
        {
            "productCode": "COKE001",
            "productName": "Coca-Cola 12oz",
            "quantity": 2,
            "priceInCents": 150
        },
        {
            "productCode": "Surcharge",
            "productName": "Delivery Fee",
            "quantity": 1,
            "priceInCents": 500
        },
        {
            "productCode": "Tax",
            "productName": "Sales Tax",
            "quantity": 1,
            "priceInCents": 95
        }
    ]
}
```

### Payment Validation and Saving
When processing webhooks, the system:

1. **Validates Transaction Data**:
   - Ensures transaction ID is unique
   - Verifies amount matches invoice
   - Checks transaction status

2. **Creates Payment Record**:
   - Maps to internal payment types (CantaloupeCheckout)
   - Associates with correct invoice (standalone or master invoice)
   - Sets payment date and reference information

3. **Updates Invoice Status**:
   - Marks invoice as paid
   - Updates payment allocations
   - Triggers downstream processes

---

## Security & Validation

### Webhook Signature Validation
All incoming webhooks must include valid signatures to prevent unauthorized access.

**Validation Process**:
1. Extract signature from webhook request
2. Verify signature using configured public key
3. Ensure signature matches request content
4. Reject requests with invalid signatures

**Configuration Requirements**:
- `Kid`: Key identifier for signature verification
- `PrivatePemKey`: Private key for JWT signing
- `PublicPemKey`: Public key for webhook signature validation

### Reference Code Security
Reference codes encode sensitive information and must be validated carefully:

**Encoding**: Contains operator ID, invoice ID, and invoice type
**Validation**: 
- Must decode successfully
- Operator must exist and have checkout enabled
- Invoice must be in valid state for payment

### Authorization Model
- **No User Authentication**: API endpoints are public for external integration
- **CORS Enabled**: Configured for specific allowed origins
- **Signature-Based Security**: Webhooks use cryptographic signatures
- **System User Context**: Internal operations use SyncCheckout system user

---

## Database Integration

### Multi-Tenant Architecture
SyncCheckout operates in Cantaloupe's multi-tenant environment:

- **Operator Isolation**: Each operator has separate database
- **Connection Management**: Dynamic connection creation based on operator
- **Transaction Handling**: Proper transaction scoping for data consistency

### Data Access Patterns
The system uses several data access approaches:

**Invoice Loading**:
```csharp
// Load invoice with all related data
var invoices = LoadInvoices(dataAccess, invoiceId, invoiceType);
var items = LoadItems(dataAccess, invoiceId, invoiceType);
var payments = LoadPayments(dataAccess, invoiceId, invoiceType);
```

**Payment Saving**:
```csharp
// Create payment with validation
var savingPayment = new SavingPayment(
    paymentId: null,
    paymentDate: currentDate,
    target: paymentTarget,
    method: DeliveryPaymentMethod.CantaloupeCheckout,
    amount: transactionAmount,
    referenceNumber: transactionId,
    description: null,
    invoices: new[] { paymentInvoice }
);
```

### Repository Pattern Implementation
Each feature implements repository pattern for data access:

**InvoiceFeature.Data.Repository**:
- `LoadCheckoutId()`: Get checkout configuration
- `LoadInvoiceSummary()`: Get invoice status
- `LoadItems()`: Get invoice line items

**WebhookFeature.Data.Repository**:
- `LoadDeliveryOrder()`: Get standalone invoice
- `LoadDeliveryMasterInvoice()`: Get master invoice
- `IsReferenceNumberExists()`: Check for duplicate payments

---

## Configuration

### Application Configuration
The system requires specific configuration for operation:

```yaml
# Application Configuration
AllowedOrigins:
  - "https://checkout.cantaloupe.com"
  - "https://checkout-staging.cantaloupe.com"

# Cryptographic Keys
Kid: "key-identifier-123"
PrivatePemKey: |
  -----BEGIN PRIVATE KEY-----
  [Private Key Content]
  -----END PRIVATE KEY-----
PublicPemKey: |
  -----BEGIN PUBLIC KEY-----
  [Public Key Content]
  -----END PUBLIC KEY-----
```

### CORS Configuration
Configured to allow specific origins for external checkout systems:
```csharp
options.AddDefaultPolicy(policy =>
{
    policy.WithOrigins(applicationConfiguration.AllowedOrigins.ToArray())
        .AllowAnyHeader()
        .AllowAnyMethod();
});
```

### Service Dependencies
The application configures multiple services:
- **Seed Services**: Core Cantaloupe functionality
- **Delivery Services**: Delivery-specific operations  
- **Blob Storage**: Logo image management
- **Email Services**: Confirmation email sending

---

## Error Handling

### Comprehensive Error Responses
The system provides detailed error information for different scenarios:

**Invoice Retrieval Errors**:
- `400 Bad Request`: "Reference code is invalid"
- `404 Not Found`: "Operator not found" / "Invoice not found"
- `422 Unprocessable Entity`: "CheckoutId is not assigned to operator" / "Invoice is paid" / "Invoice hasn't been generated yet"

**Webhook Processing Errors**:
- `400 Bad Request`: "Invalid data" / "Invalid reqId" / "The payment with such transactionId already exists"
- `401 Unauthorized`: "Invalid signature"
- `404 Not Found`: "Reference code is not valid" / "Invoice not found"

### Validation Error Handling
The system includes comprehensive validation:

**Payment Validation**:
```csharp
var validationContext = new ValidationContext("amount", "tranId");
var saveManager = new ValidationSaveManager(savingPayment, validationContext, validationSaveManagerContext);
var paymentId = saveManager.ValidateAndSave();

if (paymentId == null)
    return new SavePaymentResult(null, validationContext.Errors.Select(e => e.Message));
```

**Business Rule Validation**:
- Invoice must exist and be generated
- Invoice must not be deleted or already paid
- Transaction must be unique (no duplicate processing)
- Signature must be valid for webhooks

---

## Technical Implementation Details

### Reference Code Management
Reference codes are central to the system's operation:

**Format**: `{operatorId}|{invoiceId}|{invoiceType}`
**Encoding**: Base64 or custom encoding for security
**Usage**: Links external payment requests to internal invoices

**Helper Implementation**:
```csharp
internal static class RequestIdHelper
{
    internal static string BuildRequestId(string referenceCode, long timestamp)
        => $"{referenceCode}|{timestamp}";
        
    internal static string? ResolveReferenceCode(string requestId)
    {
        var parts = requestId.Split('|');
        return parts.Length != 2 ? null : parts[0];
    }
}
```

### Email Integration
The system sends confirmation emails using Cantaloupe's messaging infrastructure:

**Email Components**:
- **Recipient Resolution**: Based on customer/location email preferences
- **Template Processing**: Uses configured email templates
- **Delivery Tracking**: Monitors email sending success
- **Contact Information**: Includes operator contact details

**Implementation**:
```csharp
await confirmationEmailSender.SendAsync(
    paymentId.Value,
    ConvertUtilities.CentsToDollars(transactionData.AmountInCents),
    emailInfo,
    commonManager.BuildInvoiceNumber(checkoutReferenceInfo)
).ConfigureAwait(false);
```

### JWT Token Security
JWT tokens use RSA256 signing for security:

**Key Management**:
- Private key for token signing
- Public key for external verification
- Key rotation support through configuration
- Expiration handling (1 hour default)

**Token Generation Process**:
1. Load RSA private key from configuration
2. Create signing credentials with RSA256 algorithm
3. Build claims with invoice data
4. Set expiration time
5. Sign and serialize token

### Performance Considerations

**Database Optimization**:
- Read-uncommitted transactions for invoice loading
- Efficient queries with proper joins
- Minimal data loading for webhook processing

**Caching Strategy**:
- Operator information caching
- Configuration data caching
- Logo URL generation with blob storage

**Async Processing**:
- Asynchronous email sending
- Non-blocking webhook responses
- Proper async/await patterns throughout

---

## Integration Points

### External System Integration
- **Cantaloupe Checkout**: Primary external payment processor
- **QR Code Scanning**: Mobile app integration
- **Email Services**: Cantaloupe messaging infrastructure

### Internal System Integration  
- **Delivery System**: Invoice and payment management
- **Operator Databases**: Multi-tenant data storage
- **Security System**: User resolution and authorization
- **Blob Storage**: Logo image management

### Data Flow Dependencies
1. **Delivery invoices** must be generated before payment processing
2. **Operator checkout configuration** must be set up
3. **Email templates** must be configured for confirmations
4. **Cryptographic keys** must be properly configured

---

This documentation provides a comprehensive overview of the SyncCheckout.Website feature, covering all aspects from high-level architecture to implementation details. The system serves as a critical bridge between external payment systems and Cantaloupe's internal delivery infrastructure, ensuring secure and reliable payment processing for vending machine deliveries.
