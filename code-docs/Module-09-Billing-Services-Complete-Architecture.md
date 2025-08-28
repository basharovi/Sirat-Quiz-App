# Module 09: Billing Services - Complete Architecture Documentation

## 1. Overview and Purpose

The **Billing Services** module represents Cantaloupe's comprehensive billing and invoice processing infrastructure, encompassing sophisticated billing calculations, automated invoice generation, payment processing, and financial reporting. This enterprise-grade system handles complex billing scenarios including tiered pricing, prorated charges, hardware leasing, and multi-operator billing relationships across the entire vending ecosystem.

**Key Responsibilities:**
- **Automated Billing Generation**: Sophisticated billing calculation engine supporting multiple billing models and tiers
- **Invoice Processing**: Comprehensive invoice generation, management, and payment tracking
- **Financial Calculations**: Advanced financial calculations including tax computation, discounts, and surcharges
- **Multi-Operator Billing**: Complex billing relationships and cross-operator charge management
- **Payment Processing**: Complete payment workflow integration with delivery and finance systems
- **Billing Analytics**: Detailed reporting and analytics for billing operations and financial insights

**Business Context:**
This module processes billions of dollars in transactions annually, managing billing for thousands of operators with complex pricing structures, contractual obligations, and diverse payment terms. The system ensures accurate financial calculations while maintaining compliance with tax jurisdictions and contractual agreements across multiple business models including vending, micromarkets, and office coffee services.

## 2. Technical Architecture

### 2.1 Multi-Service Billing Architecture

```mermaid
graph TB
    A[Billing Request] --> B[Billing Processor]
    B --> C[Billing Calculator]
    B --> D[Billing Plan Manager]
    
    C --> E[Billing Context Builder]
    C --> F[Billing Line Generator]
    C --> G[Usage Calculator]
    
    D --> H[Plan Repository]
    D --> I[Tier Management]
    D --> J[Contract Management]
    
    E --> K[Historical Data]
    E --> L[Operator Context]
    E --> M[Time Period Context]
    
    F --> N[Regular Billing]
    F --> O[Hardware Lease Billing]
    F --> P[Activation Billing]
    
    subgraph "Billing Storage"
        Q[Billing Lines]
        R[Billing Periods]
        S[Billing Item History]
        T[Billing Plans]
    end
    
    subgraph "Integration Points"
        U[Finance Services]
        V[Payment Processing]
        W[Invoice Generation]
        X[Delivery Services]
    end
    
    subgraph "Supporting Services"
        Y[Error Management]
        Z[Export Services]
        AA[Reporting Services]
        BB[Audit Services]
    end
```

### 2.2 Service Structure Overview

```
Billing Services/
├── Billing.Processor/                   # Core billing processing service (.NET 8)
│   ├── Generating/                      # Modern billing generation engine
│   │   ├── Generator.cs                 # Main billing generation orchestrator
│   │   ├── BillingCalculator.cs         # Sophisticated billing calculations
│   │   ├── BillingPlanManager.cs        # Billing plan management and tiers
│   │   ├── Repository.cs                # Billing data access and persistence
│   │   └── BillingContext.cs            # Billing calculation context
│   ├── GeneratingOld/                   # Legacy billing generation (migration support)
│   ├── DetailedReportExport/            # Billing report export functionality
│   └── ServiceFeature/                  # Web API endpoints for billing services
├── Billing.Website/                     # Billing management web interface
│   └── UsageFeature/                    # Usage reporting and management
├── Libraries/Business/Billing/          # Core billing business logic library
│   ├── BillingManager.cs                # Primary billing management interface
│   ├── BillingHelper.cs                 # Billing utilities and calculations
│   ├── DeviceBillingManager.cs          # Device-specific billing logic
│   └── Export/                          # Billing data export functionality
├── Finance Integration/
│   ├── VisitSaleManager.cs              # Financial visit sale processing
│   ├── TaxManager.cs                    # Tax calculation and management
│   ├── Repository.cs                    # Financial data access
│   └── PackTaxCalculation/              # Product tax calculation engine
└── Sync Services/                       # Data synchronization services
    ├── Billing.MachineSync/             # Machine billing data synchronization
    ├── Billing.OperatorSync/            # Operator billing configuration sync
    ├── Billing.IntelligenceSync/        # Intelligence data billing sync
    └── Billing.ReportSync/              # Billing report synchronization
```

## 3. Core Billing Processing Engine

### 3.1 Billing Generation Orchestrator

```csharp
// Billing.Processor/Generating/Generator.cs
public sealed class Generator(
    BillingCalculator billingCalculator,
    IErrorRepository errorRepository,
    Repository processorRepository,
    BillingPlanManagerFactory billingPlanManagerFactory,
    Repository repository,
    IUnitUsageRepository unitUsageRepository,
    ILog log)
{
    internal async Task GenerateAsync(CancellationToken cancellationToken)
    {
        using var context = log.WithContext(new { Generator = "Generating.Generator" });
        var billingPeriod = processorRepository.LoadBillingPeriod(BillingPeriodStatus.Generating);

        if (billingPeriod == null)
        {
            log.Info($"Billing period for generation not found.");
            return;
        }

        try
        {
            var calculatedBillingResult = Generate(billingPeriod);
            log.Info($"Billing generated for period {billingPeriod.Id}.");

            log.Info($"Saving billing results.");
            var errorId = await SaveErrorsAsync(calculatedBillingResult, billingPeriod, cancellationToken);
            repository.SaveBilling(calculatedBillingResult.BillingLines, billingPeriod.Id, errorId);
            log.Info($"Billing saved successfully.");
            
            // Update billing period status to completed
            processorRepository.UpdateBillingPeriodStatus(billingPeriod.Id, BillingPeriodStatus.Generated);
        }
        catch (Exception ex)
        {
            log.Error(ex, "Billing generation failed for period {BillingPeriodId}", billingPeriod.Id);
            processorRepository.UpdateBillingPeriodStatus(billingPeriod.Id, BillingPeriodStatus.GenerationFailed);
            throw;
        }
    }

    private BillingResult Generate(BillingPeriodRow billingPeriod)
    {
        using var context = log.WithContext(new { Method = nameof(Generate) });
        
        // Load comprehensive billing context
        var billingContext = BuildBillingContext(billingPeriod);
        log.Info($"Loaded billing context for {billingContext.NonTieredBillingItemHistories.Count} billing items.");
        
        // Calculate billing lines for all items
        var billingLines = billingCalculator.CalculateNonTieredBilling(billingContext);
        log.Info($"Generated {billingLines.Count} billing lines.");
        
        // Generate tiered billing if applicable
        var tieredBillingResult = GenerateTieredBilling(billingContext);
        billingLines.AddRange(tieredBillingResult.BillingLines);
        
        return new BillingResult
        {
            BillingLines = billingLines,
            Errors = tieredBillingResult.Errors,
            ProcessingSummary = CreateProcessingSummary(billingLines)
        };
    }
    
    private BillingContext BuildBillingContext(BillingPeriodRow billingPeriod)
    {
        var currentPeriod = new DateRange(billingPeriod.StartDate, billingPeriod.EndDate);
        var previousPeriod = currentPeriod.GetPreviousPeriod();
        
        return new BillingContext
        {
            CurrentPeriod = currentPeriod,
            PreviousPeriod = previousPeriod,
            NonTieredBillingItemHistories = repository.LoadBillingItemHistories(currentPeriod),
            BillingPlanByIdMap = repository.LoadBillingPlans().ToDictionary(bp => bp.Id, bp => bp),
            OperatorByIdMap = repository.LoadOperators().ToDictionary(op => op.Id, op => op),
            UnitUsagesByBillingItemIdMap = unitUsageRepository.LoadUnitUsages(currentPeriod)
                .GroupBy(uu => uu.BillingItemId)
                .ToDictionary(g => g.Key, g => g.ToList())
        };
    }
}
```

### 3.2 Sophisticated Billing Calculator

```csharp
// Billing.Processor/Generating/BillingCalculator.cs
public sealed class BillingCalculator(ILog log)
{
    internal List<BillingLine> CalculateNonTieredBilling(BillingContext context)
    {
        using var logContext = log.WithContext(new { Method = nameof(CalculateNonTieredBilling) });
        var billingLines = new List<BillingLine>();
        
        // Group billing items by billing characteristics
        var billingItemGroups = CreateBillingItemGroups(context);
        log.Info($"Created {billingItemGroups.Count} billing item groups.");
        
        var billingItemHistoriesByBillingItemIdMap = context.NonTieredBillingItemHistories
            .GroupBy(bih => bih.BillingItemId)
            .ToDictionary(g => g.Key, g => g.ToList());

        foreach (var billingItemGroup in billingItemGroups)
        {
            // Generate regular recurring billing
            var regularBilling = CreateRegularBilling(
                billingItemGroup, 
                billingItemHistoriesByBillingItemIdMap,
                context.CurrentPeriod);
                
            if (regularBilling != null)
                billingLines.Add(regularBilling);

            // Generate hardware lease billing if applicable
            if (billingItemGroup.BillingPlan.HardwareLeaseCharge.HasValue)
            {
                var hardwareLeaseBilling = CreateHardwareLeaseBilling(
                    billingItemGroup, 
                    context.CurrentPeriod.StartDate, 
                    context.CurrentPeriod.EndDate);
                    
                if (hardwareLeaseBilling != null)
                    billingLines.Add(hardwareLeaseBilling);
            }

            // Generate activation billing for new installations
            var activationBilling = CreateActivationBilling(
                billingItemGroup, 
                context.CurrentPeriod.ToUtcDateTime().StartDateTime);
                
            if (activationBilling != null)
                billingLines.Add(activationBilling);
        }

        log.Info($"Generated {billingLines.Count} total billing lines.");
        return billingLines;
    }

    internal static List<BillingItemGroup> CreateBillingItemGroups(BillingContext context)
    {
        var periodDayUtcDateTimes = Enumerable
            .Range(0, context.CurrentPeriod.DayCount)
            .SelectToList(dayIndex => context.CurrentPeriod.StartDate
                .AddDays(dayIndex)
                .ConvertToUtc(TimeManagement.Constants.PstSystemTimeZoneId));

        return context.NonTieredBillingItemHistories
            .Select(billingItemHistory =>
            {
                var billingPlan = context.BillingPlanByIdMap[billingItemHistory.BillingPlanId];
                var recurringChargeIsFlatFee = billingPlan.UnitType == BillingUnitTypes.FlatFee;
                
                return new
                {
                    // Group flat fee items together, but keep unit-based items separate
                    BillingItemId = recurringChargeIsFlatFee ? (int?)null : billingItemHistory.BillingItemId,
                    BillingItemHistory = billingItemHistory,
                };
            })
            .GroupBy(item => new
            {
                item.BillingItemId,
                item.BillingItemHistory.BillingPlanId,
                item.BillingItemHistory.BillToServiceOperatorId,
                item.BillingItemHistory.ReportToOperatorId,
            })
            .SelectToList(rowGroup =>
            {
                var @operator = context.OperatorByIdMap[rowGroup.Key.BillToServiceOperatorId];
                var billingPlan = context.BillingPlanByIdMap[rowGroup.Key.BillingPlanId];

                // Calculate active days for prorated billing
                var activeDayCount = billingPlan.Prorated
                    ? CalculateActiveDayCount(periodDayUtcDateTimes, rowGroup.Select(arg => arg.BillingItemHistory))
                    : null;

                return new BillingItemGroup
                {
                    BillToServiceOperatorId = rowGroup.Key.BillToServiceOperatorId,
                    ReportToOperatorId = rowGroup.Key.ReportToOperatorId,
                    ActiveDayCount = activeDayCount,
                    BillingItemId = rowGroup.Key.BillingItemId,
                    BillingFeeType = BillingHelper.ResolveBillingFeeType(billingPlan.CategoryType, @operator.PrimaryPackageCode),
                    BillingInAdvance = @operator.BillingInAdvance,
                    BillingPlan = billingPlan,
                    BillingItemHistories = rowGroup.SelectToList(row => row.BillingItemHistory),
                };
            });
    }

    internal static BillingLine? CreateRegularBilling(
        BillingItemGroup billingItemGroup,
        Dictionary<int, List<BillingItemHistory>> billingItemHistoriesByBillingItemIdMap,
        DateRange currentPeriod)
    {
        if (billingItemGroup.BillingPlan.RecurringCharge == null)
            return null;

        var currentPeriodUtc = currentPeriod.ToUtcDateTime();
        
        // Handle advance billing logic
        var isAdvanceBillingActiveLastPeriod = billingItemGroup.BillingInAdvance &&
            billingItemGroup.BillingItemHistories
                .Select(bih => bih.BillingItemId)
                .Distinct()
                .Any(billingItemId => billingItemHistoriesByBillingItemIdMap[billingItemId]
                    .Any(bih =>
                        bih.BillingPlanId == billingItemGroup.BillingPlan.Id &&
                        bih.BillToServiceOperatorId == billingItemGroup.BillToServiceOperatorId &&
                        bih.StartUtcDateTime < currentPeriodUtc.StartDateTime &&
                        bih.EndUtcDateTime > currentPeriodUtc.StartDateTime));

        if (isAdvanceBillingActiveLastPeriod)
            return null; // Already billed in advance

        // Calculate billing amount based on plan type
        var baseAmount = billingItemGroup.BillingPlan.RecurringCharge.Value;
        var billingQuantity = CalculateBillingQuantity(billingItemGroup);
        var proratedAmount = CalculateProratedAmount(baseAmount, billingItemGroup, currentPeriod);
        
        return new BillingLine
        {
            BillToServiceOperatorId = billingItemGroup.BillToServiceOperatorId,
            ReportToOperatorId = billingItemGroup.ReportToOperatorId,
            BillingItemId = billingItemGroup.BillingItemId,
            BillingPlanId = billingItemGroup.BillingPlan.Id,
            BillingFeeType = billingItemGroup.BillingFeeType,
            Description = CreateBillingDescription(billingItemGroup),
            Amount = proratedAmount,
            Quantity = billingQuantity,
            StartDate = currentPeriod.StartDate,
            EndDate = currentPeriod.EndDate,
            BillingPeriod = currentPeriod.ToString()
        };
    }

    internal static BillingLine? CreateHardwareLeaseBilling(
        BillingItemGroup billingItemGroup, 
        DateTime startDate, 
        DateTime endDate)
    {
        if (!billingItemGroup.BillingPlan.HardwareLeaseCharge.HasValue)
            return null;
            
        return new BillingLine
        {
            BillToServiceOperatorId = billingItemGroup.BillToServiceOperatorId,
            ReportToOperatorId = billingItemGroup.ReportToOperatorId,
            BillingItemId = billingItemGroup.BillingItemId,
            BillingPlanId = billingItemGroup.BillingPlan.Id,
            BillingFeeType = BillingFeeTypes.HardwareLease,
            Description = $"Hardware Lease - {billingItemGroup.BillingPlan.Description}",
            Amount = billingItemGroup.BillingPlan.HardwareLeaseCharge.Value,
            Quantity = 1,
            StartDate = startDate,
            EndDate = endDate,
            BillingPeriod = $"{startDate:yyyy-MM-dd} to {endDate:yyyy-MM-dd}"
        };
    }
}
```

### 3.3 Billing Plan Management

```csharp
// Billing.Processor/Generating/BillingPlanManager.cs
public sealed class BillingPlanManager
{
    private readonly IBillingPlanManagerRepository repository;
    private readonly ILog log;
    
    public BillingPlanManager(IBillingPlanManagerRepository repository, ILog log)
    {
        this.repository = repository;
        this.log = log;
    }
    
    public BillingPlanResult CalculateTieredBilling(BillingContext context, int operatorId)
    {
        using var logContext = log.WithContext(new { Method = nameof(CalculateTieredBilling), OperatorId = operatorId });
        
        var operatorBillingPlan = repository.LoadOperatorBillingPlan(operatorId);
        if (operatorBillingPlan == null)
        {
            log.Warn($"No billing plan found for operator {operatorId}");
            return new BillingPlanResult { BillingLines = new List<BillingLine>(), Errors = new List<string>() };
        }
        
        var billingLines = new List<BillingLine>();
        var errors = new List<string>();
        
        try
        {
            // Calculate tiered billing based on usage volumes
            var usageResult = CalculateUsageTiers(context, operatorBillingPlan);
            billingLines.AddRange(usageResult.BillingLines);
            
            // Apply volume discounts if applicable
            var discountResult = ApplyVolumeDiscounts(billingLines, operatorBillingPlan);
            billingLines.AddRange(discountResult.DiscountLines);
            
            // Calculate contractual obligations
            var contractualResult = CalculateContractualObligations(context, operatorBillingPlan);
            billingLines.AddRange(contractualResult.BillingLines);
            
            log.Info($"Generated {billingLines.Count} tiered billing lines for operator {operatorId}");
        }
        catch (Exception ex)
        {
            log.Error(ex, $"Error calculating tiered billing for operator {operatorId}");
            errors.Add($"Tiered billing calculation failed: {ex.Message}");
        }
        
        return new BillingPlanResult
        {
            BillingLines = billingLines,
            Errors = errors
        };
    }
    
    private BillingUsageResult CalculateUsageTiers(BillingContext context, OperatorBillingPlanRow operatorBillingPlan)
    {
        var billingLines = new List<BillingLine>();
        var totalUsage = CalculateTotalUsage(context);
        
        foreach (var tier in operatorBillingPlan.BillingPlanTiers.OrderBy(t => t.MinimumUsage))
        {
            var tierUsage = CalculateTierUsage(totalUsage, tier);
            if (tierUsage > 0)
            {
                var tierAmount = tierUsage * tier.RatePerUnit;
                
                billingLines.Add(new BillingLine
                {
                    BillToServiceOperatorId = operatorBillingPlan.OperatorId,
                    ReportToOperatorId = operatorBillingPlan.OperatorId,
                    BillingPlanId = operatorBillingPlan.BillingPlanId,
                    BillingFeeType = BillingFeeTypes.UsageTier,
                    Description = $"Usage Tier: {tier.MinimumUsage}-{tier.MaximumUsage} units @ ${tier.RatePerUnit:F4}",
                    Amount = tierAmount,
                    Quantity = tierUsage,
                    StartDate = context.CurrentPeriod.StartDate,
                    EndDate = context.CurrentPeriod.EndDate
                });
            }
        }
        
        return new BillingUsageResult { BillingLines = billingLines };
    }
}
```

## 4. Finance Integration and Tax Management

### 4.1 Visit Sale Manager

```csharp
// Common/Finance/VisitSaleManager.cs
public class VisitSaleManager(Repository financeRepository, ISender visitCostSender) : IVisitSaleManager
{
    public async Task SaveCalculatedVisitSalesAsync(
        IOperatorDataAccess dataAccess,
        int operatorId,
        IList<CalculatedVisitSale> calculatedVisitSales,
        DateTime taxJurisdictionEffectiveUtcDateTime,
        int deliveryOrderVisitTargetId)
    {
        using var transaction = dataAccess.BeginTransaction();
        
        try
        {
            // Save visit sales with comprehensive financial calculations
            var result = Repository.SaveCalculatedVisitSales(
                dataAccess, 
                calculatedVisitSales, 
                deliveryOrderVisitTargetId, 
                taxJurisdictionEffectiveUtcDateTime);
            
            // Trigger visit cost recalculation for affected targets
            var messages = result.VisitCostDirtyVisitTargetIds.Distinct()
                .Select(visitTargetId => new VisitTargetCalculationMessage 
                { 
                    OperatorId = operatorId, 
                    VisitTargetId = visitTargetId 
                });
            
            await visitCostSender.SendAsync(messages).ConfigureAwait(false);
            
            transaction.Commit();
        }
        catch
        {
            transaction.Rollback();
            throw;
        }
    }
    
    public void SaveCalculatedVisitSales(
        ConnectionInfo connectionInfo,
        int operatorId,
        IList<CalculatedVisitSale> calculatedVisitSales,
        DateTime taxJurisdictionEffectiveUtcDateTime,
        DateTime startDate,
        DateTime endDate)
    {
        // Comprehensive visit sale processing with financial calculations
        financeRepository.SaveCalculatedVisitSales(
            connectionInfo, 
            calculatedVisitSales, 
            startDate, 
            endDate, 
            taxJurisdictionEffectiveUtcDateTime);
    }
}
```

### 4.2 Advanced Tax Management

```csharp
// Common/Finance/TaxManager.cs
public sealed class TaxManager
{
    private readonly Repository repository;
    private readonly ILog log;
    
    public TaxManager(Repository repository, ILog log)
    {
        this.repository = repository;
        this.log = log;
    }
    
    public List<CalculatedVisitSaleTaxRule> CalculateTaxes(
        CalculatedVisitSale visitSale,
        DateTime effectiveDateTime,
        TaxCustomerLocationMachine taxContext)
    {
        using var logContext = log.WithContext(new 
        { 
            Method = nameof(CalculateTaxes), 
            MachineId = visitSale.MachineId,
            PackId = visitSale.PackId 
        });
        
        var taxRules = new List<CalculatedVisitSaleTaxRule>();
        
        // Load applicable tax jurisdictions
        var taxJurisdictions = repository.LoadTaxJurisdictions(
            taxContext.CustomerId, 
            taxContext.LocationId, 
            taxContext.MachineId, 
            effectiveDateTime);
        
        foreach (var jurisdiction in taxJurisdictions)
        {
            // Calculate tax for each applicable jurisdiction
            var taxCalculation = CalculateJurisdictionTax(visitSale, jurisdiction, taxContext);
            if (taxCalculation.TaxAmountInCents > 0)
            {
                taxRules.Add(new CalculatedVisitSaleTaxRule
                {
                    TaxJurisdictionId = jurisdiction.TaxJurisdictionId,
                    TaxAmountInCents = taxCalculation.TaxAmountInCents,
                    DepositAmountInCents = taxCalculation.DepositAmountInCents,
                    TaxRate = jurisdiction.TaxRate,
                    TaxBasisInCents = taxCalculation.TaxBasisInCents
                });
            }
        }
        
        // Apply tax rounding rules
        ApplyTaxRounding(taxRules, taxContext.TaxRounding);
        
        log.Info($"Calculated {taxRules.Count} tax rules for visit sale. Total tax: ${taxRules.Sum(tr => tr.TaxAmountInCents) / 100.0:F2}");
        
        return taxRules;
    }
    
    private PackTaxCalculation CalculateJurisdictionTax(
        CalculatedVisitSale visitSale,
        TaxJurisdictionRow jurisdiction,
        TaxCustomerLocationMachine taxContext)
    {
        var taxBasisInCents = CalculateTaxBasis(visitSale, jurisdiction);
        var taxAmountInCents = (int)(taxBasisInCents * jurisdiction.TaxRate);
        
        // Calculate deposit tax if applicable
        var depositAmountInCents = CalculateDepositTax(visitSale, jurisdiction, taxContext);
        
        return new PackTaxCalculation
        {
            TaxBasisInCents = taxBasisInCents,
            TaxAmountInCents = taxAmountInCents,
            DepositAmountInCents = depositAmountInCents,
            TaxJurisdictionId = jurisdiction.TaxJurisdictionId
        };
    }
    
    private int CalculateTaxBasis(CalculatedVisitSale visitSale, TaxJurisdictionRow jurisdiction)
    {
        // Tax basis calculation considering discounts and tax-exempt amounts
        var taxableAmount = visitSale.TaxableSalesAmountInCents;
        var discountAmount = visitSale.DiscountInCents;
        
        // Apply discount to taxable amount based on jurisdiction rules
        if (jurisdiction.DiscountTaxable)
        {
            taxableAmount = Math.Max(0, taxableAmount - discountAmount);
        }
        
        return taxableAmount;
    }
    
    private void ApplyTaxRounding(List<CalculatedVisitSaleTaxRule> taxRules, TaxRounding taxRounding)
    {
        foreach (var taxRule in taxRules)
        {
            switch (taxRounding)
            {
                case TaxRounding.RoundToNearestCent:
                    // Already in cents, no additional rounding needed
                    break;
                    
                case TaxRounding.RoundUpToNearestCent:
                    if (taxRule.TaxAmountInCents % 1 != 0)
                        taxRule.TaxAmountInCents = (int)Math.Ceiling(taxRule.TaxAmountInCents);
                    break;
                    
                case TaxRounding.RoundDownToNearestCent:
                    taxRule.TaxAmountInCents = (int)Math.Floor(taxRule.TaxAmountInCents);
                    break;
            }
        }
    }
}
```

## 5. Payment Processing Integration

### 5.1 Delivery Payment Management

```csharp
// Common/Delivery/Payments/ValidationSaveManager.cs
public sealed class ValidationSaveManager
{
    private readonly ILog log;
    private readonly PaymentValidationService validationService;
    
    public SaveResult SavePayment(SavingPayment payment, ValidationContext context)
    {
        using var logContext = log.WithContext(new 
        { 
            Method = nameof(SavePayment),
            PaymentId = payment.DeliveryPaymentId,
            Amount = payment.Amount 
        });
        
        var validationResult = ValidatePaymentRequest(payment, context);
        if (!validationResult.IsValid)
        {
            return new SaveResult
            {
                Success = false,
                Errors = validationResult.Errors
            };
        }
        
        try
        {
            using var transaction = context.DataAccess.BeginTransaction();
            
            // Process payment invoices
            var processedInvoices = ProcessPaymentInvoices(payment.PaymentInvoices, context);
            
            // Calculate and apply payment discounts
            var discountResult = CalculatePaymentDiscounts(payment, processedInvoices, context);
            
            // Save payment record
            var paymentId = SavePaymentRecord(payment, discountResult, context);
            
            // Update invoice statuses
            UpdateInvoicePaymentStatus(processedInvoices, paymentId, context);
            
            // Generate payment confirmation
            await GeneratePaymentConfirmation(paymentId, payment, context);
            
            transaction.Commit();
            
            log.Info($"Successfully saved payment {paymentId} for amount ${payment.Amount:F2}");
            
            return new SaveResult
            {
                Success = true,
                PaymentId = paymentId,
                ProcessedInvoices = processedInvoices.Count,
                TotalDiscountApplied = discountResult.TotalDiscount
            };
        }
        catch (Exception ex)
        {
            log.Error(ex, $"Failed to save payment for amount ${payment.Amount:F2}");
            throw;
        }
    }
    
    private PaymentDiscountResult CalculatePaymentDiscounts(
        SavingPayment payment,
        List<ProcessedPaymentInvoice> invoices,
        ValidationContext context)
    {
        var totalDiscount = 0m;
        var discountDetails = new List<PaymentDiscountDetail>();
        
        foreach (var invoice in invoices)
        {
            var discountCalculation = CalculateInvoiceDiscount(
                invoice,
                payment.PaymentDate,
                context);
                
            if (discountCalculation.DiscountAmount > 0)
            {
                totalDiscount += discountCalculation.DiscountAmount;
                discountDetails.Add(new PaymentDiscountDetail
                {
                    InvoiceId = invoice.InvoiceId.ToInt32(),
                    DiscountAmount = discountCalculation.DiscountAmount,
                    DiscountType = discountCalculation.DiscountType,
                    DiscountDescription = discountCalculation.Description
                });
            }
        }
        
        return new PaymentDiscountResult
        {
            TotalDiscount = totalDiscount,
            DiscountDetails = discountDetails
        };
    }
    
    private DiscountCalculation CalculateInvoiceDiscount(
        ProcessedPaymentInvoice invoice,
        DateTime paymentDate,
        ValidationContext context)
    {
        // Early payment discount calculation
        if (invoice.PaymentTerms?.DeliveryPaymentDiscount != null)
        {
            var discount = invoice.PaymentTerms.DeliveryPaymentDiscount;
            var daysSinceInvoice = (paymentDate - invoice.InvoiceDate).Days;
            
            if (daysSinceInvoice <= discount.DiscountDays)
            {
                var discountAmount = invoice.TotalAmount * discount.DiscountRate;
                
                return new DiscountCalculation
                {
                    DiscountAmount = discountAmount,
                    DiscountType = "Early Payment",
                    Description = $"{discount.DiscountRate:P1} early payment discount (paid within {discount.DiscountDays} days)"
                };
            }
        }
        
        return new DiscountCalculation { DiscountAmount = 0 };
    }
}
```

### 5.2 Invoice Processing and Management

```csharp
// Common/Delivery/InvoicePrinting/PrintManager.cs
public sealed class PrintManager
{
    public async Task<byte[]> GenerateInvoicePdfAsync(InvoiceModel invoiceModel)
    {
        using var logContext = log.WithContext(new { Method = nameof(GenerateInvoicePdfAsync) });
        
        try
        {
            // Prepare invoice template context
            var templateContext = BuildInvoiceTemplateContext(invoiceModel);
            
            // Generate PDF using template engine
            var pdfBytes = await pdfExporter.ExportToPdfAsync(
                template: GetInvoiceTemplate(invoiceModel.InvoiceType),
                model: templateContext,
                options: GetPdfExportOptions(invoiceModel));
            
            log.Info($"Generated {pdfBytes.Length} byte PDF for invoice");
            
            return pdfBytes;
        }
        catch (Exception ex)
        {
            log.Error(ex, "Failed to generate invoice PDF");
            throw;
        }
    }
    
    private InvoiceTemplateContext BuildInvoiceTemplateContext(InvoiceModel invoiceModel)
    {
        return new InvoiceTemplateContext
        {
            Invoice = invoiceModel,
            Company = BuildCompanyInfo(invoiceModel),
            Customer = BuildCustomerInfo(invoiceModel),
            PaymentTerms = BuildPaymentTermsInfo(invoiceModel),
            LineItems = BuildLineItems(invoiceModel),
            TaxSummary = BuildTaxSummary(invoiceModel),
            Totals = BuildTotalsSummary(invoiceModel),
            Logo = LoadCompanyLogo(invoiceModel.OperatorId),
            Footer = BuildFooterInfo(invoiceModel),
            Localization = GetLocalizationResources(invoiceModel.Culture)
        };
    }
    
    private PaymentTermsInfo BuildPaymentTermsInfo(InvoiceModel invoiceModel)
    {
        var paymentTerms = invoiceModel.GetPaymentTerms();
        
        return new PaymentTermsInfo
        {
            TermsText = paymentTerms.Render(),
            DueDate = invoiceModel.DueDate,
            EarlyPaymentDiscount = paymentTerms.DeliveryPaymentDiscount != null
                ? new EarlyPaymentDiscountInfo
                {
                    DiscountRate = paymentTerms.DeliveryPaymentDiscount.DiscountRate,
                    DiscountDays = paymentTerms.DeliveryPaymentDiscount.DiscountDays,
                    DiscountAmount = CalculateDiscountAmount(invoiceModel, paymentTerms.DeliveryPaymentDiscount)
                }
                : null
        };
    }
}
```

## 6. Data Synchronization Services

### 6.1 Machine Billing Synchronization

```csharp
// Billing.MachineSync/MachineSyncProcessor.cs
public sealed class MachineSyncProcessor
{
    private readonly Repository repository;
    private readonly BillingManager billingManager;
    private readonly ILog log;
    
    public async Task ProcessMachineBillingSync(int machineId, CancellationToken cancellationToken)
    {
        using var logContext = log.WithContext(new { Method = nameof(ProcessMachineBillingSync), MachineId = machineId });
        
        try
        {
            // Load machine billing configuration
            var machineConfig = await repository.LoadMachineBillingConfigAsync(machineId);
            if (machineConfig == null)
            {
                log.Warn($"No billing configuration found for machine {machineId}");
                return;
            }
            
            // Synchronize billing plan assignments
            await SyncBillingPlanAssignments(machineConfig, cancellationToken);
            
            // Update billing item history
            await UpdateBillingItemHistory(machineConfig, cancellationToken);
            
            // Process pending billing changes
            await ProcessPendingBillingChanges(machineConfig, cancellationToken);
            
            log.Info($"Successfully synchronized billing for machine {machineId}");
        }
        catch (Exception ex)
        {
            log.Error(ex, $"Failed to synchronize billing for machine {machineId}");
            throw;
        }
    }
    
    private async Task SyncBillingPlanAssignments(MachineBillingConfig config, CancellationToken cancellationToken)
    {
        var currentAssignments = await repository.LoadCurrentBillingPlanAssignmentsAsync(config.MachineId);
        var expectedAssignments = CalculateExpectedAssignments(config);
        
        // Identify assignments to start
        var assignmentsToStart = expectedAssignments
            .Where(expected => !currentAssignments.Any(current => 
                current.BillingPlanId == expected.BillingPlanId && 
                current.IsActive))
            .ToList();
        
        foreach (var assignment in assignmentsToStart)
        {
            billingManager.StartBilling(
                billingItemId: config.BillingItemId,
                billingPlanId: assignment.BillingPlanId,
                startUtcDateTime: DateTime.UtcNow,
                userId: SystemUserId,
                reportToOperatorId: config.ReportToOperatorId,
                billToServiceOperatorId: config.BillToServiceOperatorId,
                chargeForActivation: assignment.ChargeForActivation);
                
            log.Info($"Started billing plan {assignment.BillingPlanId} for machine {config.MachineId}");
        }
        
        // Identify assignments to end
        var assignmentsToEnd = currentAssignments
            .Where(current => current.IsActive && 
                !expectedAssignments.Any(expected => expected.BillingPlanId == current.BillingPlanId))
            .ToList();
        
        foreach (var assignment in assignmentsToEnd)
        {
            billingManager.EndBilling(
                billingItemHistoryId: assignment.BillingItemHistoryId,
                endUtcDateTime: DateTime.UtcNow,
                userId: SystemUserId);
                
            log.Info($"Ended billing plan {assignment.BillingPlanId} for machine {config.MachineId}");
        }
    }
}
```

## 7. Web Interface and API Services

### 7.1 Billing Web API Services

```csharp
// Billing.Website/UsageFeature/UsageController.cs
[ApiController]
[Route("api/[controller]")]
public sealed class UsageController : ControllerBase
{
    private readonly Repository repository;
    private readonly BillingManager billingManager;
    private readonly ILog log;
    
    [HttpPost("generate-usage-report")]
    [ProducesResponseType(typeof(UsageReportResponse), StatusCodes.Status200OK)]
    public async Task<IActionResult> GenerateUsageReport([FromBody] UsageReportRequest request)
    {
        using var logContext = log.WithContext(new 
        { 
            Method = nameof(GenerateUsageReport),
            OperatorId = request.OperatorId,
            StartDate = request.StartDate,
            EndDate = request.EndDate
        });
        
        try
        {
            var usageData = await repository.LoadUsageDataAsync(
                request.OperatorId,
                request.StartDate,
                request.EndDate);
            
            var billingLines = await repository.LoadBillingLinesAsync(
                request.OperatorId,
                request.StartDate,
                request.EndDate);
            
            var response = new UsageReportResponse
            {
                OperatorId = request.OperatorId,
                StartDate = request.StartDate,
                EndDate = request.EndDate,
                TotalUsageAmount = usageData.Sum(u => u.Amount),
                TotalBillingAmount = billingLines.Sum(bl => bl.Amount),
                UsageDetails = usageData.ToList(),
                BillingDetails = billingLines.ToList(),
                GeneratedAt = DateTime.UtcNow
            };
            
            log.Info($"Generated usage report for operator {request.OperatorId}: ${response.TotalBillingAmount:F2}");
            
            return Ok(response);
        }
        catch (Exception ex)
        {
            log.Error(ex, $"Failed to generate usage report for operator {request.OperatorId}");
            return StatusCode(500, new { error = "Failed to generate usage report", details = ex.Message });
        }
    }
    
    [HttpGet("billing-summary/{operatorId}")]
    [ProducesResponseType(typeof(BillingSummaryResponse), StatusCodes.Status200OK)]
    public async Task<IActionResult> GetBillingSummary(int operatorId, [FromQuery] DateTime? asOfDate = null)
    {
        var effectiveDate = asOfDate ?? DateTime.UtcNow;
        
        try
        {
            var summary = await repository.LoadBillingSummaryAsync(operatorId, effectiveDate);
            
            var response = new BillingSummaryResponse
            {
                OperatorId = operatorId,
                AsOfDate = effectiveDate,
                CurrentMonthBilling = summary.CurrentMonthAmount,
                PreviousMonthBilling = summary.PreviousMonthAmount,
                YearToDateBilling = summary.YearToDateAmount,
                ActiveBillingPlans = summary.ActiveBillingPlans.Count,
                PendingInvoicesCount = summary.PendingInvoices.Count,
                PendingInvoicesAmount = summary.PendingInvoices.Sum(i => i.Amount),
                RecentBillingActivity = summary.RecentActivity.Take(10).ToList()
            };
            
            return Ok(response);
        }
        catch (Exception ex)
        {
            log.Error(ex, $"Failed to load billing summary for operator {operatorId}");
            return StatusCode(500, new { error = "Failed to load billing summary" });
        }
    }
}
```

## 8. Error Handling and Monitoring

### 8.1 Billing Error Management

```csharp
// Billing.Processor/ErrorManagement/BillingErrorHandler.cs
public sealed class BillingErrorHandler : IErrorRepository
{
    private readonly Repository repository;
    private readonly INotificationService notificationService;
    private readonly ILog log;
    
    public async Task<int?> SaveErrorsAsync(List<BillingError> errors, int billingPeriodId, CancellationToken cancellationToken)
    {
        if (!errors.Any())
            return null;
        
        using var logContext = log.WithContext(new 
        { 
            Method = nameof(SaveErrorsAsync), 
            ErrorCount = errors.Count,
            BillingPeriodId = billingPeriodId 
        });
        
        try
        {
            var errorBatchId = await repository.CreateErrorBatchAsync(billingPeriodId, cancellationToken);
            
            foreach (var error in errors)
            {
                await repository.SaveBillingErrorAsync(new BillingErrorRecord
                {
                    BatchId = errorBatchId,
                    BillingPeriodId = billingPeriodId,
                    OperatorId = error.OperatorId,
                    BillingItemId = error.BillingItemId,
                    ErrorType = error.ErrorType,
                    ErrorMessage = error.ErrorMessage,
                    ErrorDetails = error.ErrorDetails,
                    CreatedAt = DateTime.UtcNow
                }, cancellationToken);
            }
            
            // Send notifications for critical errors
            var criticalErrors = errors.Where(e => e.Severity == BillingErrorSeverity.Critical).ToList();
            if (criticalErrors.Any())
            {
                await NotifyCriticalBillingErrors(criticalErrors, billingPeriodId, cancellationToken);
            }
            
            log.Info($"Saved {errors.Count} billing errors to batch {errorBatchId}");
            
            return errorBatchId;
        }
        catch (Exception ex)
        {
            log.Error(ex, $"Failed to save billing errors for period {billingPeriodId}");
            throw;
        }
    }
    
    private async Task NotifyCriticalBillingErrors(
        List<BillingError> criticalErrors, 
        int billingPeriodId, 
        CancellationToken cancellationToken)
    {
        var notification = new BillingErrorNotification
        {
            BillingPeriodId = billingPeriodId,
            ErrorCount = criticalErrors.Count,
            AffectedOperators = criticalErrors.Select(e => e.OperatorId).Distinct().Count(),
            ErrorSummary = criticalErrors
                .GroupBy(e => e.ErrorType)
                .ToDictionary(g => g.Key, g => g.Count()),
            Timestamp = DateTime.UtcNow
        };
        
        await notificationService.SendBillingErrorAlertAsync(notification, cancellationToken);
    }
}
```

## 9. Performance Optimization and Monitoring

### 9.1 Billing Performance Monitoring

```csharp
// Billing.Processor/Monitoring/PerformanceMonitor.cs
public sealed class BillingPerformanceMonitor
{
    private readonly IMetricsCollector metricsCollector;
    private readonly ILog log;
    
    public async Task<PerformanceReport> MonitorBillingGeneration(
        Func<Task<BillingResult>> billingOperation,
        int billingPeriodId)
    {
        var stopwatch = Stopwatch.StartNew();
        var startMemory = GC.GetTotalMemory(false);
        var performanceCounters = new Dictionary<string, object>();
        
        try
        {
            // Monitor billing generation process
            using var billingTimer = metricsCollector.StartTimer("billing.generation.duration");
            var result = await billingOperation();
            stopwatch.Stop();
            
            var endMemory = GC.GetTotalMemory(false);
            var memoryUsed = endMemory - startMemory;
            
            // Collect performance metrics
            performanceCounters["billing_lines_generated"] = result.BillingLines.Count;
            performanceCounters["total_billing_amount"] = result.BillingLines.Sum(bl => bl.Amount);
            performanceCounters["generation_time_ms"] = stopwatch.ElapsedMilliseconds;
            performanceCounters["memory_used_bytes"] = memoryUsed;
            performanceCounters["errors_count"] = result.Errors.Count;
            
            // Record metrics
            metricsCollector.Record("billing.lines.generated", result.BillingLines.Count);
            metricsCollector.Record("billing.amount.total", result.BillingLines.Sum(bl => bl.Amount));
            metricsCollector.Record("billing.generation.time", stopwatch.ElapsedMilliseconds);
            metricsCollector.Record("billing.memory.used", memoryUsed);
            
            var report = new PerformanceReport
            {
                BillingPeriodId = billingPeriodId,
                Success = true,
                Duration = stopwatch.Elapsed,
                MemoryUsed = memoryUsed,
                BillingLinesGenerated = result.BillingLines.Count,
                TotalAmount = result.BillingLines.Sum(bl => bl.Amount),
                ErrorCount = result.Errors.Count,
                PerformanceCounters = performanceCounters
            };
            
            log.Info($"Billing generation completed in {stopwatch.ElapsedMilliseconds}ms. " +
                    $"Generated {result.BillingLines.Count} billing lines totaling ${result.BillingLines.Sum(bl => bl.Amount):F2}");
            
            return report;
        }
        catch (Exception ex)
        {
            stopwatch.Stop();
            
            log.Error(ex, $"Billing generation failed after {stopwatch.ElapsedMilliseconds}ms");
            
            return new PerformanceReport
            {
                BillingPeriodId = billingPeriodId,
                Success = false,
                Duration = stopwatch.Elapsed,
                ErrorMessage = ex.Message,
                PerformanceCounters = performanceCounters
            };
        }
    }
}
```

## 10. Implementation Guidelines

### 10.1 Adding New Billing Features

**Creating Custom Billing Plans:**
```csharp
// 1. Define billing plan structure
public class CustomBillingPlan : BillingPlanRow
{
    public decimal CustomRate { get; set; }
    public string CustomCriteria { get; set; }
    public List<CustomTier> CustomTiers { get; set; }
}

// 2. Implement billing calculator extension
public static class CustomBillingCalculatorExtensions
{
    public static BillingLine? CreateCustomBilling(
        this BillingCalculator calculator,
        BillingItemGroup billingItemGroup,
        CustomBillingPlan customPlan,
        BillingContext context)
    {
        // Custom billing logic implementation
        var customAmount = CalculateCustomAmount(billingItemGroup, customPlan, context);
        
        return new BillingLine
        {
            BillingFeeType = BillingFeeTypes.Custom,
            Description = $"Custom Billing - {customPlan.Description}",
            Amount = customAmount,
            // ... other properties
        };
    }
}

// 3. Register custom billing plan manager
services.TryAddScoped<ICustomBillingPlanManager, CustomBillingPlanManager>();
```

### 10.2 Security Best Practices

**Implementation Security Guidelines:**
- **Data Access Security**: Use parameterized queries and stored procedures
- **Amount Precision**: Always use decimal precision for financial calculations
- **Audit Trails**: Maintain comprehensive audit logs for all billing operations
- **Transaction Integrity**: Use database transactions for multi-step billing operations
- **Input Validation**: Validate all billing parameters and amounts
- **Error Handling**: Implement comprehensive error handling and recovery mechanisms
- **Performance Monitoring**: Monitor billing performance and resource usage

### 10.3 Financial Accuracy Guidelines

**Financial Calculation Best Practices:**
- Use `decimal` type for all monetary calculations
- Round amounts consistently using business rules
- Maintain cent-level precision throughout calculations
- Validate totals and balances at each processing stage
- Implement reconciliation processes for billing accuracy
- Use transaction-based operations for financial consistency

---

## Summary

The **Billing Services** module represents a sophisticated, enterprise-grade billing and financial processing infrastructure that successfully handles the complex requirements of the modern vending industry. This comprehensive system delivers:

**Technical Excellence:**
- **Advanced Billing Engine**: Sophisticated calculation engine supporting complex billing scenarios including tiered pricing, prorated charges, and contractual obligations
- **Multi-Service Architecture**: Distributed service architecture with .NET 8 processors, web APIs, and comprehensive integration points
- **Financial Integration**: Deep integration with finance systems, tax management, and payment processing workflows
- **Performance Optimization**: High-performance processing capabilities handling large-scale billing operations with comprehensive monitoring and error management
- **Data Synchronization**: Comprehensive sync services ensuring billing data consistency across all system components

**Business Impact:**
- **Revenue Accuracy**: Precise billing calculations ensuring accurate revenue recognition and financial reporting
- **Operational Efficiency**: Automated billing processes reducing manual intervention and processing time
- **Complex Billing Support**: Support for diverse billing models including hardware leasing, usage-based billing, and volume discounts
- **Financial Compliance**: Comprehensive tax management and regulatory compliance capabilities
- **Scalable Operations**: Architecture designed to handle enterprise-scale billing operations with performance monitoring and optimization

This module exemplifies modern financial processing architecture, successfully balancing accuracy, performance, and scalability while providing the flexibility needed for diverse business models and complex billing scenarios across the global Cantaloupe ecosystem.
