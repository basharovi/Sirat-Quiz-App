# Cantaloupe DB Scripts Writing Guide

This document summarizes the conventions, patterns, and best practices observed in the Cantaloupe DB scripts, based on analysis of representative scripts from `main/DBScripts`. Use this as a reference for writing new scripts or reviewing existing ones.

---

## 1. General Structure & Comments
- Scripts often start with comments describing the purpose or special instructions (e.g., rollback steps, backup commands).
- Rollback or backup instructions may be included at the top, sometimes commented out for reference.

**Example:**
```sql
/*
declare @SourceCentralMachineConfigurationId int = 193
execute sp_BackupTable 'CentralMachineConfigurationDetectionRule'
-- ...rollback or backup steps...
*/
```

---

## 2. Naming Conventions
### Table Names
- Use PascalCase for table names (e.g., `PackagePermission`, `CentralMachineConfigurationDetectionRule`).
- Table names are singular or compound words in PascalCase.

### Column Names
- Use PascalCase for column names (e.g., `PackageId`, `PermissionDescription`).
- Avoid abbreviations unless standard (e.g., `Id`, `UtcDateTime`).

### Constraints & Indexes
- Constraints: Prefix with type (e.g., `UQ_` for unique, `PK_` for primary key).
- Indexes: Use `IX_` prefix, followed by table and column names.

**Example:**
```sql
alter table PackagePermission
    add constraint UQ_PackagePermission_PackageId_PermissionId unique (PackageId, PermissionId)
```

---

## 3. DML & DDL Patterns
### Insert Statements
- Use explicit column lists.
- Use PascalCase for columns.
- Multi-row inserts use comma-separated value lists.

**Example:**
```sql
insert Permission (PermissionKey, PermissionDescription, CreatedBy)
values ('ProsaWebSite.Access', 'Access to Prosa feed', 'aza@ua.fm')
```

### Update Statements
- Use `set` with each column on a new line for clarity.

**Example:**
```sql
update Permission 
set
    PermissionDescription = 'Access to Seed Web Application'
where PermissionKey = 'Aeon.Access'
```

### Delete Statements
- Sometimes commented out for rollback or reference.
- Use `where` clause to target specific rows.

**Example:**
```sql
/*
delete from Permission where PermissionKey = 'SeedSync.Configuration'
*/
```

### Select Statements
- Use PascalCase for aliases.
- Use explicit column lists and aliasing for clarity.
- Use `cross apply` and `inner join` for complex queries.

**Example:**
```sql
select
    Device = sal.DeviceSerialNumber,
    Month = dat.MonthDate,
    "Regular Debit/Credit Card" = sum(iif(dat.CardType = 'Regular', dat.SaleAmount, 0)),
    ...
from CashlessSale sal
    cross apply (...)
where ...
group by ...
order by ...
```

---

## 4. Temporary Tables & Variables
- Use `#TempTable` for temporary tables, defined at the top.
- Use `declare` for variables, with PascalCase names.

**Example:**
```sql
if object_id('tempdb..#MachineImport') is not null
    drop table #MachineImport

create table #MachineImport (...)
```

---

## 5. Transactions & Rollbacks
- Rollback steps are often included as comments at the top.
- Use `begin tran`/`commit`/`rollback` for transactional safety in complex scripts.

---

## 6. Scripting for Data Integrity
- Use constraints (unique, primary key) and checks.
- Use `raiserror` for validation failures.

**Example:**
```sql
if (select count(*) from @KeyPackage kep where not exists (select null from Packages pac where kep.Name = pac.Name)) > 0
begin
    raiserror ('Some of key packages was renamed/deleted.', 16, 1)
    return
end
```

---

## 7. Script Organization
- Use `use <database>` to specify the target database at the top.
- Group related operations (e.g., all inserts, then all updates).
- Use clear sectioning with comments.

---

## 8. Miscellaneous Patterns
- Use `sp_rename` for renaming tables/columns.
- Use PascalCase for all identifiers.
- Use `go` to separate batches.
- Use `scope_identity()` to retrieve last inserted identity value.

**Example:**
```sql
sp_rename 'PackagesPermission', 'PackagePermission'
go
sp_rename 'PackagePermission.PackagesPermissionId', 'PackagePermissionId', 'column'
go
```

---

## 9. Example: Full Table Insert with Validation
```sql
declare @KeyPackage table (Name varchar(50) not null unique)
insert into @KeyPackage values
('Seed Pro (Full/Level 2)'),
('SeedLight BV (no cash no scheduling)'),
...
if (select count(*) from @KeyPackage kep where not exists (select null from Packages pac where kep.Name = pac.Name)) > 0
begin
    raiserror ('Some of key packages was renamed/deleted.', 16, 1)
    return
end
insert Permission(PermissionKey, PermissionDescription, CreatedBy)
values ('Aeon.Help', 'Access to Help', '')
```

---

## 10. Example: Temporary Table Usage
```sql
if object_id('tempdb..#MachineImport') is not null
    drop table #MachineImport
create table #MachineImport (...)
insert #MachineImport (...)
values (...)
```

---

## 11. Example: Alter Table & Constraints
```sql
alter table PackagePermission
    add constraint UQ_PackagePermission_PackageId_PermissionId unique (PackageId, PermissionId)
```

---

## 12. Example: Using `go` for Batch Separation
```sql
sp_rename 'PackagesPermission', 'PackagePermission'
go
```

---

## 13. Example: Using `use` to Set Database
```sql
use black_tie_svc
```

---

## 14. Example: Data Migration/Transformation
```sql
update rul
set CentralMachineConfigurationId = @SourceCentralMachineConfigurationId
from CentralMachineConfigurationDetectionRule rul
join CentralMachineConfiguration cfg on
    rul.CentralMachineConfigurationId = cfg.CentralMachineConfigurationId
where ...
```

---

## 15. Example: Multi-Row Insert
```sql
insert #DeliveryPricingPlanImport (Name)
values
    ('D97015-ABRAMS LEARNING CENTER'),
    ('D97016-ABSOLUTE SECURITY/SAFE STREETS'),
    ...
```

---

## 16. Example: Primary Key on Temp Table
```sql
create table #CoilImport (
    AssetId varchar(50) not null,
    CoilGroupName varchar(50) null,
    CoilName varchar(50) not null,
    ...
    primary key (AssetId, CoilName)
)
```

---

## 17. Example: Using Functions in Queries
```sql
declare @StartUtcDate datetime2(2) = dbo.ConvertToUtc('20150601', @OperatorTimeZoneId)
```

---

## 18. Example: Data Validation with `raiserror`
```sql
if (select count(*) from @KeyPackage kep where not exists (select null from Packages pac where kep.Name = pac.Name)) > 0
begin
    raiserror ('Some of key packages was renamed/deleted.', 16, 1)
    return
end
```

---

## 19. Example: Using `scope_identity()`
```sql
insert Permission(PermissionKey, PermissionDescription, CreatedBy)
values ('Aeon.Help', 'Access to Help', '')
set @PermissionId = scope_identity()
```

---

## 20. Example: Dropping Objects
```sql
if object_id('tempdb..#MachineImport') is not null
    drop table #MachineImport
```

---

## 21. Example: Using `inner join` and `cross apply`
```sql
from Packages pac
    inner join @KeyPackage kep on pac.Name = kep.Name
```

---

## 22. Example: Using `order by` and `group by`
```sql
group by sal.DeviceSerialNumber, dat.MonthDate
order by sal.DeviceSerialNumber, dat.MonthDate
```

---

## 23. Example: Using `case` in Select
```sql
CardType =
    case sal.CardBrand
        when 'QUAD' then 'Quad'
        when 'GSBN' then 'USConnect'
        else 'Regular'
    end
```

---

## 24. Miscellaneous
- Use `-- opt:no-format` to prevent auto-formatting in some scripts.
- Use clear, descriptive names for all objects.
- Use lower case for SQL keywords, PascalCase for identifiers.

---
