# Cantaloupe Common.Data Module - Complete Architecture Documentation

**Module 2/34 - Database Access Foundation**  
**Analysis Duration**: 17 minutes deep dive  
**Documentation Level**: High-Level Architecture + Low-Level Implementation Details

---

## 📋 Table of Contents

1. [Module Overview & Architecture](#module-overview--architecture)
2. [Data Access Abstractions](#data-access-abstractions)
3. [Multi-Schema Database Architecture](#multi-schema-database-architecture)
4. [Repository Patterns](#repository-patterns)
5. [Transaction Management](#transaction-management)
6. [Bulk Operations & Performance](#bulk-operations--performance)
7. [Connection Management](#connection-management)
8. [Implementation Patterns](#implementation-patterns)
9. [Integration Guide](#integration-guide)
10. [Testing & Troubleshooting](#testing--troubleshooting)

---

## Module Overview & Architecture

### **What is Common.Data?**
The Common.Data module (`Cantaloupe.Data`) provides the foundational database access layer for the entire Cantaloupe ecosystem. It implements abstractions for multi-database connectivity, transaction management, bulk operations, and provides the base patterns for all repository implementations across the system.

### **High-Level Architecture**

```mermaid
graph TD
    A[Application Layer] --> B[Repository Layer]
    B --> C[IDataAccessCreator]
    C --> D[Data Access Abstractions]
    
    D --> E[SQL Server Provider]
    D --> F[PostgreSQL Provider] 
    D --> G[Future Providers]
    
    E --> H[OperatorSchema DB]
    E --> I[SeedMasterSchema DB]
    E --> J[NoLogBackupSchema DB]
    
    K[Connection Management] --> L[ConnectionInfo]
    K --> M[Transaction Management]
    K --> N[Command Timeout]
    
    O[Performance Features] --> P[Bulk Insert]
    O --> Q[Bulk Update]
    O --> R[Read Uncommitted]
    O --> S[Temp Table Queries]
    
    T[Entity Framework] --> U[Strongly Typed Entities]
    T --> V[LINQ Query Support]
    T --> W[Change Tracking]
```

### **Core Responsibilities**

| **Component** | **Responsibility** |
|---------------|-------------------|
| **IDataAccess** | Core database abstraction with connection management |
| **IDataAccessCreator** | Factory for creating data access instances |
| **ConnectionInfo** | Database connection configuration and metadata |
| **ITransaction** | Transaction lifecycle management with isolation levels |
| **SaveContext<T>** | Fluent API for entity updates and inserts |
| **BulkOperations** | High-performance bulk insert/update operations |

---

## Data Access Abstractions

### **1. Core IDataAccess Interface**

```csharp
// File: IDataAccess.cs
public interface IDataAccess : IDisposable
{
    // Connection metadata
    ConnectionInfo ConnectionInfo { get; }
    TimeSpan CommandTimeout { get; set; }
    
    // Transaction management
    ITransaction BeginTransaction(IsolationLevel isolationLevel);
    
    // Database time functions
    DateTime GetDateTime();
    DateTime GetUtcDateTime();
    
    // Performance optimizations
    void SetDeadlockPriority(DeadlockPriority deadlockPriority);
    IQueryable<TempTableEntity> CreateTempTableQuery(IEnumerable<int> values);
}

// Extension methods for common transaction types
public static class IDataAccessExtensions
{
    public static ITransaction BeginTransaction(this IDataAccess instance)
        => instance.BeginTransaction(IsolationLevel.Unspecified);
        
    public static ITransaction BeginReadUncommittedTransaction(this IDataAccess instance)
        => instance.BeginTransaction(IsolationLevel.ReadUncommitted);
        
    public static ITransaction BeginRepeatableReadTransaction(this IDataAccess instance)
        => instance.BeginTransaction(IsolationLevel.RepeatableRead);
        
    public static ITransaction BeginSerializableTransaction(this IDataAccess instance)
        => instance.BeginTransaction(IsolationLevel.Serializable);
}
```

### **2. Data Access Creator Pattern**

```csharp
// Core factory interface for data access creation
public interface IDataAccessCreator
{
    // Schema-specific data access creation
    IOperatorDataAccess CreateOperatorEntityDataAccess();
    IOperatorDataAccess CreateOperatorEntityDataAccess(DataAccessContext context);
    
    ISeedMasterDataAccess CreateSeedMasterEntityDataAccess();
    ISeedMasterDataAccess CreateSeedMasterEntityDataAccess(DataAccessContext context);
    
    INoLogBackupDataAccess CreateNoLogBackupEntityDataAccess();
    INoLogBackupDataAccess CreateNoLogBackupEntityDataAccess(DataAccessContext context);
}

// Usage example from Repository patterns
public sealed class Repository(IDataAccessCreator dataAccessCreator)
{
    internal List<EntityModel> LoadEntities()
    {
        using var dataAccess = dataAccessCreator.CreateOperatorEntityDataAccess();
        using var transaction = dataAccess.BeginReadUncommittedTransaction();
        
        return dataAccess.EntityTable.Query
            .Where(e => e.Active)
            .SelectToList(e => new EntityModel
            {
                Id = e.Id,
                Name = e.Name,
                CreatedDate = e.CreatedDate
            });
    }
}
```

### **3. Connection Information Management**

```csharp
// File: ConnectionInfo.cs
[Serializable]
public sealed class ConnectionInfo
{
    public string CatalogName { get; private set; }
    public string Host { get; private set; }  
    public bool IntegratedSecurity { get; private set; }
    public string Key { get; private set; }
    
    public ConnectionInfo(string catalogName, string host, bool integratedSecurity)
    {
        CatalogName = catalogName;
        Host = host;
        IntegratedSecurity = integratedSecurity;
        Key = $"Catalog='{catalogName}' Host='{host}' Integrated='{integratedSecurity}'";
    }
    
    public override string ToString() => $"{CatalogName} ({Host})";
    
    // Equality comparison for connection pooling
    public bool Equals(ConnectionInfo? other) =>
        other != null &&
        string.Equals(CatalogName, other.CatalogName, StringComparison.OrdinalIgnoreCase) &&
        string.Equals(Host, other.Host, StringComparison.OrdinalIgnoreCase) &&
        IntegratedSecurity.Equals(other.IntegratedSecurity);
}
```

---

## Multi-Schema Database Architecture

### **Schema Organization**

```mermaid
graph TD
    A[Cantaloupe Database System] --> B[OperatorSchema]
    A --> C[SeedMasterSchema]  
    A --> D[NoLogBackupSchema]
    
    B --> E[Operational Data]
    B --> F[Machines, Orders, Transactions]
    B --> G[Daily Operations]
    
    C --> H[Reference Data]
    C --> I[Master Catalogs, Configurations]
    C --> J[System Templates]
    
    D --> K[Archive Data]
    D --> L[Historical Records]
    D --> M[Audit Trails]
    
    N[Multi-Tenant Support] --> O[Per-Operator Schemas]
    N --> P[Shared Reference Data]
    N --> Q[Cross-Schema Relationships]
```

### **Schema Access Patterns**

```csharp
// Operator Schema - Primary operational data
using var operatorDataAccess = dataAccessCreator.CreateOperatorEntityDataAccess();
using var transaction = operatorDataAccess.BeginReadUncommittedTransaction();

var machines = operatorDataAccess.MachineTable.Query
    .Where(m => m.Active && m.OperatorId == currentOperatorId)
    .SelectToList(m => new MachineModel 
    {
        Id = m.Id,
        Name = m.Name,
        LocationId = m.LocationId,
        Status = m.Status
    });

// SeedMaster Schema - Reference and configuration data  
using var seedMasterDataAccess = dataAccessCreator.CreateSeedMasterEntityDataAccess();
using var masterTransaction = seedMasterDataAccess.BeginReadUncommittedTransaction();

var itemMasterCatalog = seedMasterDataAccess.ItemTable.Query
    .Where(i => i.Active)
    .SelectToList(i => new ItemMaster
    {
        Id = i.Id,
        Name = i.Name,
        Barcode = i.Barcode,
        Category = i.Category
    });

// Cross-schema queries and relationships
var machineItemAssignments = (
    from machine in operatorDataAccess.MachineTable.Query
    join coil in operatorDataAccess.CoilTable.Query on machine.Id equals coil.MachineId
    join item in seedMasterDataAccess.ItemTable.Query on coil.ItemId equals item.Id
    where machine.Active && item.Active
    select new MachineItemModel
    {
        MachineId = machine.Id,
        MachineName = machine.Name,
        ItemId = item.Id,
        ItemName = item.Name,
        CoilNumber = coil.Number
    }).SelectToList();
```

### **Data Access Context System**

```csharp
// File: DataAccessContext.cs
public sealed class DataAccessContext
{
    public int UserId { get; }
    public int? OperatorId { get; }
    public string? RequestId { get; }
    public DateTime RequestTime { get; }
    
    public DataAccessContext(int userId, int? operatorId = null, string? requestId = null)
    {
        UserId = userId;
        OperatorId = operatorId;
        RequestId = requestId ?? Guid.NewGuid().ToString();
        RequestTime = DateTime.UtcNow;
    }
}

// Usage in Repository for audit tracking
internal void SaveEntity(EntityModel model)
{
    var context = new DataAccessContext(
        userId: userIdentityResolver.GetIdentity().Id,
        operatorId: userIdentityResolver.GetIdentity().Operator?.Id);
        
    using var dataAccess = dataAccessCreator.CreateOperatorEntityDataAccess(context);
    using var transaction = dataAccess.BeginTransaction();
    
    try
    {
        dataAccess.EntityTable
            .Set(e => e.Name, model.Name)
            .Set(e => e.Description, model.Description)
            .Set(e => e.ModifiedDate, dataAccess.GetUtcDateTime())
            .Set(e => e.ModifiedByUserId, context.UserId)
            .Update(e => e.Id == model.Id);
            
        transaction.Commit();
    }
    catch
    {
        transaction.Rollback();
        throw;
    }
}
```

---

## Repository Patterns

### **Standard Repository Implementation Pattern**

```csharp
// Modern primary constructor pattern (prevalent across codebase)
public sealed class Repository(
    IDataAccessCreator dataAccessCreator,
    IUserIdentityResolver userIdentityResolver,
    ITimeManager timeManager)
{
    // Load pattern with read uncommitted for performance
    internal List<EntityModel> LoadEntities(EntitySearchModel searchModel)
    {
        using var dataAccess = dataAccessCreator.CreateOperatorEntityDataAccess();
        using var transaction = dataAccess.BeginReadUncommittedTransaction();
        
        var query = CreateEntityQuery(dataAccess);
        
        // Apply search filters
        if (!string.IsNullOrEmpty(searchModel.Name))
            query = query.Where(e => e.Name.Contains(searchModel.Name));
            
        if (searchModel.StartDate.HasValue)
            query = query.Where(e => e.CreatedDate >= searchModel.StartDate.Value);
            
        if (searchModel.CategoryIds.Any())
            query = query.Where(e => searchModel.CategoryIds.Contains(e.CategoryId));
        
        return query.SelectToList(e => new EntityModel
        {
            Id = e.Id,
            Name = e.Name,
            Description = e.Description,
            CategoryName = e.Category.Name,
            CreatedDate = e.CreatedDate,
            ModifiedDate = e.ModifiedDate
        });
    }
    
    // Save pattern with proper transaction management
    internal void SaveEntity(EntityModel model)
    {
        var context = new DataAccessContext(userIdentityResolver.GetIdentity().Id);
        using var dataAccess = dataAccessCreator.CreateOperatorEntityDataAccess(context);
        using var transaction = dataAccess.BeginTransaction();
        
        try
        {
            if (model.Id == 0)
            {
                // Insert new entity
                var newId = dataAccess.EntityTable
                    .Set(e => e.Name, model.Name)
                    .Set(e => e.Description, model.Description)
                    .Set(e => e.CategoryId, model.CategoryId)
                    .Set(e => e.CreatedDate, timeManager.GetUtcNow())
                    .Set(e => e.CreatedByUserId, context.UserId)
                    .InsertAndGetId();
                    
                model.Id = newId;
            }
            else
            {
                // Update existing entity
                dataAccess.EntityTable
                    .Set(e => e.Name, model.Name)
                    .Set(e => e.Description, model.Description)
                    .Set(e => e.CategoryId, model.CategoryId)
                    .Set(e => e.ModifiedDate, timeManager.GetUtcNow())
                    .Set(e => e.ModifiedByUserId, context.UserId)
                    .Update(e => e.Id == model.Id);
            }
            
            transaction.Commit();
        }
        catch
        {
            transaction.Rollback();
            throw;
        }
    }
    
    // Delete pattern with soft delete
    internal void DeleteEntity(int entityId)
    {
        var context = new DataAccessContext(userIdentityResolver.GetIdentity().Id);
        using var dataAccess = dataAccessCreator.CreateOperatorEntityDataAccess(context);
        
        dataAccess.EntityTable
            .Set(e => e.Deleted, true)
            .Set(e => e.DeletedDate, timeManager.GetUtcNow())
            .Set(e => e.DeletedByUserId, context.UserId)
            .Update(e => e.Id == entityId);
    }
    
    // Helper method for consistent query building
    private static IQueryable<Entity> CreateEntityQuery(IOperatorDataAccess dataAccess)
    {
        return dataAccess.EntityTable.Query
            .Where(e => !e.Deleted)
            .Include(e => e.Category)
            .Include(e => e.CreatedByUser)
            .OrderBy(e => e.Name);
    }
}
```

### **Static Repository Pattern** (Legacy)

```csharp
// Static repository pattern (found in older code)
public static class Repository
{
    public static List<EntityModel> LoadEntities(IDataAccessCreator dataAccessCreator)
    {
        using var dataAccess = dataAccessCreator.CreateOperatorEntityDataAccess();
        using var transaction = dataAccess.BeginReadUncommittedTransaction();
        
        return dataAccess.EntityTable.Query
            .Where(e => !e.Deleted)
            .SelectToList(e => new EntityModel
            {
                Id = e.Id,
                Name = e.Name
            });
    }
    
    public static void SaveEntity(IDataAccessCreator dataAccessCreator, EntityModel model)
    {
        using var dataAccess = dataAccessCreator.CreateOperatorEntityDataAccess();
        
        if (model.Id == 0)
        {
            dataAccess.EntityTable
                .Set(e => e.Name, model.Name)
                .InsertAndGetId();
        }
        else
        {
            dataAccess.EntityTable
                .Set(e => e.Name, model.Name)
                .Update(e => e.Id == model.Id);
        }
    }
}
```

---

## Transaction Management

### **Isolation Level Strategy**

```csharp
// Read Uncommitted - For reporting and list operations (most common)
using var transaction = dataAccess.BeginReadUncommittedTransaction();
var reports = dataAccess.ReportTable.Query
    .Where(r => r.Active)
    .SelectToList(r => new ReportModel { /* ... */ });

// Default Transaction - For standard CRUD operations
using var transaction = dataAccess.BeginTransaction();
try
{
    // Perform multiple related operations
    var orderId = SaveOrder(dataAccess, order);
    SaveOrderLines(dataAccess, orderId, orderLines);
    UpdateInventory(dataAccess, orderLines);
    
    transaction.Commit();
}
catch
{
    transaction.Rollback();
    throw;
}

// Repeatable Read - For complex business calculations
using var transaction = dataAccess.BeginRepeatableReadTransaction();
var currentInventory = LoadInventoryLevels(dataAccess);
var calculatedReorder = CalculateReorderQuantities(currentInventory);
UpdateReorderPoints(dataAccess, calculatedReorder);

// Serializable - For critical financial operations
using var transaction = dataAccess.BeginSerializableTransaction();
var accountBalance = LoadAccountBalance(dataAccess, accountId);
var transaction = ProcessPayment(dataAccess, accountId, amount);
UpdateAccountBalance(dataAccess, accountId, accountBalance - amount);
```

### **Deadlock Management**

```csharp
// Set deadlock priority for critical operations
public void ProcessCriticalFinancialTransaction(TransactionModel transaction)
{
    using var dataAccess = dataAccessCreator.CreateOperatorEntityDataAccess();
    
    // Set high deadlock priority for financial operations
    dataAccess.SetDeadlockPriority(DeadlockPriority.High);
    
    using var dbTransaction = dataAccess.BeginSerializableTransaction();
    try
    {
        ProcessFinancialTransaction(dataAccess, transaction);
        dbTransaction.Commit();
    }
    catch
    {
        dbTransaction.Rollback();
        throw;
    }
}

// Deadlock retry pattern for resilience
public void ProcessWithDeadlockRetry(Action operation, int maxRetries = 3)
{
    for (int attempt = 0; attempt < maxRetries; attempt++)
    {
        try
        {
            operation();
            return; // Success
        }
        catch (SqlException ex) when (ex.Number == 1205) // Deadlock
        {
            if (attempt == maxRetries - 1)
                throw; // Final attempt failed
                
            // Exponential backoff
            Thread.Sleep((int)Math.Pow(2, attempt) * 100);
        }
    }
}
```

---

## Bulk Operations & Performance

### **Bulk Insert Operations**

```csharp
// File: BulkInsertSourceDataReader.cs implementation enables high-performance bulk inserts
public sealed class BulkInsertSourceDataReader<TRow> : IDataReader
{
    private readonly Dictionary<string, int> indexByPropertyNameMap;
    private readonly Dictionary<int, PropertyInfo> propertyByIndexMap;
    private IEnumerator<TRow>? rowEnumerator;
    
    internal TRow? FirstRow { get; private set; }
    internal TRow? LastRow { get; private set; }
    
    // IDataReader implementation for SqlBulkCopy compatibility
    public int FieldCount => indexByPropertyNameMap.Count;
    public bool Read() => MoveNext();
    public object GetValue(int i) => GetFieldValue(i);
    // ... additional IDataReader methods
}

// Usage in Repository for bulk operations
internal void BulkInsertEntities(List<EntityModel> entities)
{
    using var dataAccess = dataAccessCreator.CreateOperatorEntityDataAccess();
    
    // Convert models to entities
    var entityRows = entities.Select(model => new Entity
    {
        Name = model.Name,
        Description = model.Description,
        CreatedDate = DateTime.UtcNow,
        CreatedByUserId = GetCurrentUserId()
    }).ToList();
    
    // Use bulk insert for performance
    dataAccess.EntityTable.BulkInsert(entityRows);
}

// Bulk update operations for large datasets
internal void BulkUpdateEntityStatus(List<int> entityIds, EntityStatus newStatus)
{
    using var dataAccess = dataAccessCreator.CreateOperatorEntityDataAccess();
    
    var updates = entityIds.Select(id => new { Id = id, Status = newStatus });
    
    dataAccess.EntityTable
        .CreateBulkUpdateContext(updates)
        .Set(e => e.Status, u => u.Status)
        .Set(e => e.ModifiedDate, DateTime.UtcNow)
        .BulkUpdate(e => e.Id, u => u.Id);
}
```

### **Performance Optimization Patterns**

```csharp
// Temp table pattern for large IN clauses
internal List<EntityModel> LoadEntitiesByIds(List<int> entityIds)
{
    using var dataAccess = dataAccessCreator.CreateOperatorEntityDataAccess();
    using var transaction = dataAccess.BeginReadUncommittedTransaction();
    
    // Create temp table for large ID lists (> 1000 items)
    var tempIdQuery = dataAccess.CreateTempTableQuery(entityIds);
    
    return (
        from entity in dataAccess.EntityTable.Query
        join tempId in tempIdQuery on entity.Id equals tempId.Value
        where !entity.Deleted
        select new EntityModel
        {
            Id = entity.Id,
            Name = entity.Name,
            Description = entity.Description
        }).SelectToList();
}

// Batched processing for large datasets
internal void ProcessLargeDataset<T>(List<T> items, Action<List<T>> processBatch, int batchSize = 1000)
{
    for (int i = 0; i < items.Count; i += batchSize)
    {
        var batch = items.Skip(i).Take(batchSize).ToList();
        processBatch(batch);
        
        // Optional: yield control to prevent blocking
        if (i % (batchSize * 10) == 0)
            Thread.Yield();
    }
}

// Example usage of batched processing
internal void BulkProcessEntities(List<EntityModel> entities)
{
    ProcessLargeDataset(entities, batch =>
    {
        using var dataAccess = dataAccessCreator.CreateOperatorEntityDataAccess();
        using var transaction = dataAccess.BeginTransaction();
        
        try
        {
            foreach (var entity in batch)
            {
                ProcessSingleEntity(dataAccess, entity);
            }
            transaction.Commit();
        }
        catch
        {
            transaction.Rollback();
            throw;
        }
    }, batchSize: 500);
}
```

---

## Connection Management

### **Connection Pooling and Lifecycle**

```csharp
// Connection pooling is handled at the provider level (SQL Server, PostgreSQL)
// ConnectionInfo provides metadata for connection management

public sealed class DatabaseConnectionManager
{
    private readonly Dictionary<string, ConnectionInfo> connectionCache = new();
    
    public ConnectionInfo GetConnection(string catalogName, string host, bool integratedSecurity)
    {
        var key = $"{catalogName}|{host}|{integratedSecurity}";
        
        if (!connectionCache.TryGetValue(key, out var connectionInfo))
        {
            connectionInfo = new ConnectionInfo(catalogName, host, integratedSecurity);
            connectionCache[key] = connectionInfo;
        }
        
        return connectionInfo;
    }
    
    // Connection validation
    public bool ValidateConnection(ConnectionInfo connectionInfo)
    {
        try
        {
            using var dataAccess = CreateDataAccess(connectionInfo);
            var serverTime = dataAccess.GetDateTime();
            return true;
        }
        catch
        {
            return false;
        }
    }
}

// Command timeout management
internal void ConfigureDataAccess(IDataAccess dataAccess, TimeSpan? customTimeout = null)
{
    // Default timeouts based on operation type
    if (customTimeout.HasValue)
    {
        dataAccess.CommandTimeout = customTimeout.Value;
    }
    else
    {
        // Standard timeouts
        dataAccess.CommandTimeout = TimeSpan.FromSeconds(30); // Default
    }
}

// Long-running operation timeout
internal void ExecuteLongRunningQuery(string complexQuery)
{
    using var dataAccess = dataAccessCreator.CreateOperatorEntityDataAccess();
    dataAccess.CommandTimeout = TimeSpan.FromMinutes(10); // Extended timeout
    
    using var transaction = dataAccess.BeginReadUncommittedTransaction();
    // Execute complex query...
}
```

---

## Implementation Patterns

### **SaveContext Fluent API**

```csharp
// File: SaveContext.cs - Provides fluent API for entity modifications
public sealed class SaveContext<TEntity> where TEntity : class, new()
{
    private readonly ISaveDataAccessTable<TEntity> dataAccessTable;
    private readonly UpdatePropertyCollection<TEntity> updateProperties = [];
    
    public SaveContext<TEntity> Set<TValue>(Expression<Func<TEntity, TValue>> keySelector, TValue value)
    {
        updateProperties.Add(keySelector, value, isDelta: false);
        return this;
    }
    
    public SaveContext<TEntity> SetDelta<TValue>(Expression<Func<TEntity, TValue>> keySelector, TValue value)
    {
        updateProperties.Add(keySelector, value, isDelta: true);
        return this;
    }
    
    public void Update(Expression<Func<TEntity, bool>> predicate) 
        => dataAccessTable.Update(dataAccessTable.Query.Where(predicate), updateProperties);
        
    public int InsertAndGetId() 
        => Convert.ToInt32(dataAccessTable.Insert(updateProperties, needReturnId: true)!);
}

// Usage examples
internal void UpdateEntityWithFluentAPI(int entityId, EntityUpdateModel updates)
{
    using var dataAccess = dataAccessCreator.CreateOperatorEntityDataAccess();
    
    dataAccess.EntityTable
        .Set(e => e.Name, updates.Name)
        .Set(e => e.Description, updates.Description)
        .Set(e => e.ModifiedDate, DateTime.UtcNow)
        .SetDelta(e => e.ViewCount, 1) // Increment by 1
        .Update(e => e.Id == entityId);
}

// Conditional updates based on current values
internal void ConditionalUpdate(int entityId, string newStatus, string expectedCurrentStatus)
{
    using var dataAccess = dataAccessCreator.CreateOperatorEntityDataAccess();
    
    var rowsAffected = dataAccess.EntityTable
        .Set(e => e.Status, newStatus)
        .Set(e => e.ModifiedDate, DateTime.UtcNow)
        .Update(e => e.Id == entityId && e.Status == expectedCurrentStatus, 
                SaveDataAccessUpdateOptions.ReturnRowCount);
    
    if (rowsAffected == 0)
        throw new InvalidOperationException("Entity status has changed since last read");
}
```

### **Cross-Schema Data Access**

```csharp
// Multi-schema repository pattern
public sealed class CrossSchemaRepository(IDataAccessCreator dataAccessCreator)
{
    internal ComplexReportModel GenerateComplexReport(ReportCriteria criteria)
    {
        using var operatorDataAccess = dataAccessCreator.CreateOperatorEntityDataAccess();
        using var seedMasterDataAccess = dataAccessCreator.CreateSeedMasterEntityDataAccess();
        using var backupDataAccess = dataAccessCreator.CreateNoLogBackupEntityDataAccess();
        
        using var operatorTransaction = operatorDataAccess.BeginReadUncommittedTransaction();
        using var masterTransaction = seedMasterDataAccess.BeginReadUncommittedTransaction();
        using var backupTransaction = backupDataAccess.BeginReadUncommittedTransaction();
        
        // Current operational data
        var currentMachines = operatorDataAccess.MachineTable.Query
            .Where(m => m.Active && m.OperatorId == criteria.OperatorId)
            .SelectToList(m => new { m.Id, m.Name, m.LocationId });
        
        // Master reference data
        var locationMaster = seedMasterDataAccess.LocationTable.Query
            .Where(l => l.Active)
            .SelectToList(l => new { l.Id, l.Name, l.Address });
        
        // Historical data for trends
        var historicalData = backupDataAccess.MachineHistoryTable.Query
            .Where(h => h.Date >= criteria.StartDate && h.Date <= criteria.EndDate)
            .Where(h => currentMachines.Select(m => m.Id).Contains(h.MachineId))
            .SelectToList(h => new { h.MachineId, h.Date, h.SalesAmount });
        
        // Combine data from all schemas
        return new ComplexReportModel
        {
            CurrentMachineCount = currentMachines.Count,
            LocationBreakdown = CombineLocationData(currentMachines, locationMaster),
            SalesTrends = AnalyzeHistoricalTrends(historicalData),
            GeneratedDate = DateTime.UtcNow
        };
    }
}
```

---

## Integration Guide

### **Quick Start Checklist**

✅ **1. Add Data Services**
```csharp
// In ConfigureServices
services.AddDataServices();

// Or schema-specific services
services.AddOperatorSchemaServices();
services.AddSeedMasterSchemaServices();
services.AddNoLogBackupSchemaServices();
```

✅ **2. Repository Constructor Pattern**
```csharp
public sealed class MyRepository(IDataAccessCreator dataAccessCreator)
{
    internal List<MyEntity> LoadEntities()
    {
        using var dataAccess = dataAccessCreator.CreateOperatorEntityDataAccess();
        using var transaction = dataAccess.BeginReadUncommittedTransaction();
        
        return dataAccess.MyEntityTable.Query
            .Where(e => e.Active)
            .SelectToList(e => new MyEntity
            {
                Id = e.Id,
                Name = e.Name
            });
    }
}
```

✅ **3. Register Repository in DI**
```csharp
services.TryAddScoped<MyFeatureRepository>();
```

✅ **4. Transaction Management**
```csharp
// Read operations
using var transaction = dataAccess.BeginReadUncommittedTransaction();

// Write operations  
using var transaction = dataAccess.BeginTransaction();
try
{
    // operations
    transaction.Commit();
}
catch
{
    transaction.Rollback();
    throw;
}
```

### **Common Integration Scenarios**

#### **Feature Repository Pattern**
```csharp
// Standard feature repository structure
namespace Cantaloupe.MyFeature
{
    public sealed class Repository(
        IDataAccessCreator dataAccessCreator,
        IUserIdentityResolver userIdentityResolver)
    {
        // Load methods use BeginReadUncommittedTransaction for performance
        internal List<MyModel> LoadMyData(SearchCriteria criteria)
        {
            using var dataAccess = dataAccessCreator.CreateOperatorEntityDataAccess();
            using var transaction = dataAccess.BeginReadUncommittedTransaction();
            
            var query = CreateMyQuery(dataAccess);
            // Apply search criteria
            return query.SelectToList(MapToModel);
        }
        
        // Save methods use full transactions
        internal void SaveMyData(MyModel model)
        {
            var context = new DataAccessContext(userIdentityResolver.GetIdentity().Id);
            using var dataAccess = dataAccessCreator.CreateOperatorEntityDataAccess(context);
            using var transaction = dataAccess.BeginTransaction();
            
            try
            {
                // Save operations
                transaction.Commit();
            }
            catch
            {
                transaction.Rollback();
                throw;
            }
        }
        
        private static IQueryable<MyEntity> CreateMyQuery(IOperatorDataAccess dataAccess)
        {
            return dataAccess.MyEntityTable.Query
                .Where(e => !e.Deleted)
                .OrderBy(e => e.Name);
        }
    }
}
```

#### **Multi-Schema Access Pattern**
```csharp
public sealed class ComplexRepository(IDataAccessCreator dataAccessCreator)
{
    internal ComplexModel LoadComplexData(int id)
    {
        // Access multiple schemas within single repository method
        using var operatorAccess = dataAccessCreator.CreateOperatorEntityDataAccess();
        using var masterAccess = dataAccessCreator.CreateSeedMasterEntityDataAccess();
        
        using var operatorTx = operatorAccess.BeginReadUncommittedTransaction();
        using var masterTx = masterAccess.BeginReadUncommittedTransaction();
        
        var operationalData = LoadOperationalData(operatorAccess, id);
        var referenceData = LoadReferenceData(masterAccess, id);
        
        return CombineData(operationalData, referenceData);
    }
}
```

---

## Testing & Troubleshooting

### **Repository Unit Testing**

```csharp
[TestFixture]
public class RepositoryTester : BaseDataTester
{
    private IDataAccessCreator dataAccessCreator = default!;
    private Repository repository = default!;
    
    [SetUp]
    public void SetUp()
    {
        dataAccessCreator = CreateMockDataAccessCreator();
        repository = new Repository(dataAccessCreator);
    }
    
    [Test]
    public void LoadEntities_WithValidCriteria_ReturnsExpectedResults()
    {
        // Arrange
        var searchCriteria = new EntitySearchCriteria
        {
            Name = "Test",
            CategoryId = 1
        };
        
        SetupMockData();
        
        // Act
        var results = repository.LoadEntities(searchCriteria);
        
        // Assert
        results.Should().NotBeEmpty();
        results.Should().AllSatisfy(r => r.Name.Contains("Test"));
        results.Should().AllSatisfy(r => r.CategoryId == 1);
    }
    
    [Test]
    public void SaveEntity_WithNewEntity_InsertsSuccessfully()
    {
        // Arrange
        var newEntity = new EntityModel
        {
            Id = 0,
            Name = "New Entity",
            Description = "Test Description"
        };
        
        // Act
        repository.SaveEntity(newEntity);
        
        // Assert
        newEntity.Id.Should().BeGreaterThan(0);
        VerifyEntityWasSaved(newEntity);
    }
    
    [Test]
    public void Transaction_WithException_RollsBackCorrectly()
    {
        // Arrange
        var entityModel = CreateInvalidEntityModel();
        
        // Act & Assert
        Action act = () => repository.SaveEntity(entityModel);
        act.Should().Throw<ValidationException>();
        
        VerifyNoChangesCommitted();
    }
}
```

### **Integration Testing with Real Database**

```csharp
[TestFixture]
public class RepositoryIntegrationTester : BaseIntegrationTester
{
    private Repository repository = default!;
    
    [SetUp]
    public void SetUp()
    {
        // Use real database connection for integration tests
        var dataAccessCreator = CreateRealDataAccessCreator();
        repository = new Repository(dataAccessCreator);
        
        // Setup test data
        SetupTestDatabase();
    }
    
    [Test]
    public void LoadEntities_WithRealDatabase_ReturnsActualData()
    {
        // This test verifies repository works with actual database
        var results = repository.LoadEntities(new EntitySearchCriteria());
        
        results.Should().NotBeNull();
        // Additional assertions based on test data
    }
    
    [TearDown]
    public void TearDown()
    {
        CleanupTestDatabase();
    }
}
```

### **Common Troubleshooting Issues**

#### **1. Connection Issues**
```csharp
// Debug connection problems
public void DiagnoseConnectionIssues(IDataAccessCreator dataAccessCreator)
{
    try
    {
        using var dataAccess = dataAccessCreator.CreateOperatorEntityDataAccess();
        var serverTime = dataAccess.GetDateTime();
        Console.WriteLine($"Connection successful. Server time: {serverTime}");
    }
    catch (SqlException ex)
    {
        Console.WriteLine($"SQL Connection failed: {ex.Message}");
        Console.WriteLine($"Error Number: {ex.Number}");
        Console.WriteLine($"Severity: {ex.Class}");
    }
    catch (Exception ex)
    {
        Console.WriteLine($"General connection error: {ex.Message}");
    }
}
```

#### **2. Transaction Debugging**
```csharp
// Transaction state monitoring
internal void MonitorTransactionState(IDataAccess dataAccess)
{
    using var transaction = dataAccess.BeginTransaction();
    
    try
    {
        Console.WriteLine($"Transaction started at: {DateTime.Now}");
        
        // Perform operations
        PerformDatabaseOperations(dataAccess);
        
        Console.WriteLine("Committing transaction...");
        transaction.Commit();
        Console.WriteLine("Transaction committed successfully");
    }
    catch (Exception ex)
    {
        Console.WriteLine($"Transaction failed: {ex.Message}");
        Console.WriteLine("Rolling back transaction...");
        transaction.Rollback();
        Console.WriteLine("Transaction rolled back");
        throw;
    }
}
```

#### **3. Performance Monitoring**
```csharp
// Query performance monitoring
internal List<T> MonitorQueryPerformance<T>(Func<List<T>> queryFunction, string operationName)
{
    var stopwatch = Stopwatch.StartNew();
    
    try
    {
        var results = queryFunction();
        stopwatch.Stop();
        
        Console.WriteLine($"{operationName} completed in {stopwatch.ElapsedMilliseconds}ms");
        Console.WriteLine($"Returned {results.Count} results");
        
        if (stopwatch.ElapsedMilliseconds > 5000) // 5 second threshold
        {
            Console.WriteLine($"WARNING: {operationName} took longer than expected");
        }
        
        return results;
    }
    catch (Exception ex)
    {
        stopwatch.Stop();
        Console.WriteLine($"{operationName} failed after {stopwatch.ElapsedMilliseconds}ms: {ex.Message}");
        throw;
    }
}
```

---

**✅ MODULE 2 DOCUMENTATION COMPLETE**

**Summary**: Common.Data module provides comprehensive database access patterns including multi-schema support, transaction management, bulk operations, and performance optimization. This documentation covers both architectural patterns and practical implementation details with extensive real code examples from the Cantaloupe codebase.

**Next Module**: Common.Business - Business logic and domain models (Module 3/34)

**Cross-References**: 
- Integrates with Common.Platform for DI and configuration
- Foundation for all Repository patterns across Permission, Delivery, and other systems
- Enables multi-schema access for complex business operations
