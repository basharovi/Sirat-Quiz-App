# Cantaloupe DB Scripts Writing Guide - Complete Documentation

This comprehensive guide provides all the conventions, patterns, validation rules, and best practices for writing new database scripts in the Cantaloupe monorepo. **Following these rules is mandatory** - scripts that don't comply will be rejected by the SQL script rules checking manager.

---

## Table of Contents

1. [Script File Naming Conventions](#script-file-naming-conventions)
2. [Directory Structure and Organization](#directory-structure-and-organization)
3. [General Structure and Comments](#general-structure-and-comments)
4. [SQL Naming Conventions](#sql-naming-conventions)
5. [DDL and DML Patterns](#ddl-and-dml-patterns)
6. [Transaction Management](#transaction-management)
7. [Data Integrity and Validation](#data-integrity-and-validation)
8. [Special Script Types](#special-script-types)
9. [Backup and Rollback Requirements](#backup-and-rollback-requirements)
10. [Performance Considerations](#performance-considerations)
11. [Validation Rules and Checks](#validation-rules-and-checks)
12. [Complete Examples](#complete-examples)
13. [Common Pitfalls and How to Avoid Them](#common-pitfalls-and-how-to-avoid-them)

---

## Script File Naming Conventions

### 1. Standard Pattern
```
{database_prefix}_{version}.{build}.{increment}.{sub_increment}-{Description}.sql
```

**Examples:**
- `sm_219.0.0200.10-PermissionBundle.Create.Populate.sql` (seed_master)
- `um_2.10.0.0300-Permission.sql` (user_master)

### 2. Database Prefixes
- **`sm_`** - seed_master database scripts
- **`um_`** - user_master database scripts
- **No prefix** - OneTime scripts or special operations

### 3. Version Numbering Rules
- **Major versions:** `sm_219.0.xxxx.xx`
- **Build numbers:** `sm_xxx.0.1200.xx` (increments of 50-100 typically)
- **Increments:** `sm_xxx.x.xxxx.10`, `sm_xxx.x.xxxx.20`, etc. (increments of 10)
- **Sub-increments:** For related operations in sequence

### 4. Description Naming
- **Use PascalCase** for all identifiers: `PermissionBundle.Create.Populate`
- **Use descriptive action verbs:** Create, Update, Drop, Add, Remove, Populate, Cleanup
- **Include table/feature name:** `Permission.AddColumn.PermissionBundle`
- **Separate concepts with dots:** `CentralMachine.Configuration.Update`

### 5. Special Suffixes
- **`-#NOTRAN`** - Scripts that should NOT run in a transaction
- **`-#UNBOUND`** - Scripts with no execution time limits
- **No special characters** in standard script names except hyphens and dots

**❌ WRONG:**
```
sm_219-permission_bundle.sql
SM_219.0.200.10-permission-bundle-create.sql
sm_219.0.0200.10_PermissionBundle_Create.sql
```

**✅ CORRECT:**
```
sm_219.0.0200.10-PermissionBundle.Create.Populate.sql
sm_183.0.0050.0-ThirdPartyDeviceProviderCustomer.MicromarketPartialUploadEnabled.Drop.sql
sm_166.0.0300.0-DataWarehouseChangeTrackingEnabling-#NOTRAN.sql
```

---

## Directory Structure and Organization

### Main Directories
```
DBScripts/
├── seed_master/          # seed_master database scripts
├── user_master/          # user_master database scripts
├── OneTime/             # One-time execution scripts
├── Customer/            # Customer-specific scripts
├── maintenance/         # Maintenance and utility scripts
├── QA/                 # QA environment specific scripts
├── RecurringSql/       # Recurring maintenance scripts
├── SimpleSqlReports/   # Report-related scripts
└── Temp/               # Temporary scripts (avoid using)
```

### Script Placement Rules
1. **Regular schema changes** → `seed_master/` or `user_master/`
2. **One-time data fixes** → `OneTime/`
3. **Customer-specific changes** → `Customer/`
4. **QA testing scripts** → `QA/`

---

## General Structure and Comments

### 1. Script Header Pattern
```sql
/*
-- ROLLBACK INSTRUCTIONS (always include)
drop table PermissionBundle

-- OR for column additions:
alter table Permission
drop constraint FK_Permission_PermissionBundleId

alter table Permission
drop column PermissionBundleId
*/

-- Main script content here
```

### 2. Required Header Elements
- **Rollback instructions** (commented out)
- **Purpose description** for complex scripts
- **Dependencies or prerequisites** if applicable
- **Special execution notes**

### 3. Inline Comments
```sql
-- Check if column exists before attempting to drop
if col_length('dbo.ThirdPartyDeviceProviderCustomer', 'MicromarketPartialUploadEnabled') is null
    return

-- Create table with proper constraints
create table PermissionBundle (
    PermissionBundleId int identity(1,1)
    constraint PK_PermissionBundle primary key clustered (PermissionBundleId),
    Name varchar(100) not null
    constraint UQ_PermissionBundle_Name unique
);
```

---

## SQL Naming Conventions

### 1. Table Names
- **ALWAYS use PascalCase:** `PermissionBundle`, `CentralMachineConfiguration`
- **Singular form:** `Permission` (not `Permissions`)
- **No underscores:** `GroupPermissionData` (not `Group_Permission_Data`)

### 2. Column Names
- **ALWAYS use PascalCase:** `PermissionBundleId`, `CreatedUtcDateTime`
- **Descriptive names:** `PermissionDescription` (not `Description`)
- **Standard suffixes:**
  - `Id` for primary keys: `PermissionBundleId`
  - `UtcDateTime` for datetime columns: `CreatedUtcDateTime`
  - `InCents` for monetary values: `CashDiscountInCents`

### 3. Constraints and Indexes
- **Primary Keys:** `PK_TableName` → `PK_PermissionBundle`
- **Foreign Keys:** `FK_TableName_ColumnName` → `FK_Permission_PermissionBundleId`
- **Unique Constraints:** `UQ_TableName_ColumnName` → `UQ_PermissionBundle_Name`
- **Indexes:** `IX_TableName_ColumnName` → `IX_Permission_PermissionKey`
- **Default Constraints:** `DF_TableName_ColumnName` → `DF_Permission_Deleted`

### 4. Variables and Aliases
```sql
-- Variables use PascalCase with @ prefix
declare @UserId int = 1
declare @PermissionBundleId int

-- Table aliases use meaningful abbreviations
select per.PermissionKey, bun.Name
from Permission per
join PermissionBundle bun on per.PermissionBundleId = bun.PermissionBundleId

-- Use descriptive aliases for complex queries
select
    Device = sal.DeviceSerialNumber,
    Month = dat.MonthDate,
    Amount = sum(dat.SaleAmount)
from CashlessSale sal
    cross apply (select ...) dat
```

---

## DDL and DML Patterns

### 1. CREATE TABLE Pattern
```sql
create table PermissionBundle (
    PermissionBundleId int identity(1,1)
    constraint PK_PermissionBundle primary key clustered (PermissionBundleId),
    Name varchar(100) not null
    constraint UQ_PermissionBundle_Name unique,
    CreatedUtcDateTime datetime2(2) not null
    constraint DF_PermissionBundle_CreatedUtcDateTime default sysutcdatetime(),
    Deleted bit not null
    constraint DF_PermissionBundle_Deleted default 0
);
```

### 2. ALTER TABLE Patterns
```sql
-- Adding columns with constraints
alter table Permission
add PermissionBundleId int;

alter table Permission with check add constraint FK_Permission_PermissionBundleId 
foreign key(PermissionBundleId) references PermissionBundle (PermissionBundleId)

-- Dropping columns safely
if col_length('dbo.Permission', 'OldColumn') is not null
begin
    alter table Permission drop constraint FK_Permission_OldColumn
    alter table Permission drop column OldColumn
end
```

### 3. INSERT Patterns
```sql
-- Always use explicit column lists
insert Permission (PermissionKey, PermissionDescription, CreatedBy)
values ('Aeon.Access', 'Access to AEON platform', 'system')

-- Multi-row inserts with values clause
insert into PermissionBundle(Name)
values 
    ('Alerts & Service'),
    ('Cash'),
    ('Cashless'),
    ('Core')
```

### 4. UPDATE Patterns
```sql
-- Always use sp_BackupTable before major updates
execute sp_BackupTable 'Permission'

-- Clear WHERE clause requirements
update Permission
set PermissionBundleId = (select PermissionBundleId from PermissionBundle where Name = 'Core')
where PermissionKey in ('Aeon.Access', 'SeedMobile.Access', 'Aeon.Help')

-- Set-based updates with proper formatting
update per
set
    PermissionBundleId = bun.PermissionBundleId,
    LastUpdatedUtcDateTime = sysutcdatetime()
from Permission per
join PermissionBundle bun on bun.Name = 'Core'
where per.PermissionKey like 'Aeon.%'
```

### 5. SELECT Query Standards
```sql
-- Use explicit column lists
select
    per.PermissionKey,
    per.PermissionDescription,
    bun.Name as BundleName
from Permission per
    left join PermissionBundle bun on per.PermissionBundleId = bun.PermissionBundleId
where per.Deleted = 0
order by bun.Name, per.PermissionKey

-- Use meaningful aliases
select
    AssetId = mac.AssetId,
    LastContact = mac.LastContactUtcDateTime,
    DaysOffline = datediff(day, mac.LastContactUtcDateTime, sysutcdatetime())
from CentralMachine mac
where mac.LastContactUtcDateTime < dateadd(day, -7, sysutcdatetime())
```

---

## Transaction Management

### 1. Default Transaction Behavior
- **Most scripts run in transactions automatically**
- **Use explicit transactions for complex operations**
- **Use `#NOTRAN` suffix for scripts that must not use transactions**

### 2. Explicit Transaction Pattern
```sql
begin transaction

    execute sp_BackupTable 'Permission'
    
    update Permission
    set PermissionDescription = 'Updated description'
    where PermissionKey = 'Aeon.Access'
    
    if @@error <> 0
    begin
        rollback transaction
        return
    end

commit transaction
```

### 3. No-Transaction Scripts (`#NOTRAN`)
```sql
-- Scripts that modify database settings
declare @DatabaseSqlQuery varchar(max) = '
    alter database "' + db_name() + '"
    set change_tracking (change_retention = 1 days)'

execute (@DatabaseSqlQuery)
```

---

## Data Integrity and Validation

### 1. Pre-Execution Checks
```sql
-- Check if operation is needed
if col_length('dbo.Permission', 'PermissionBundleId') is not null
begin
    print 'Column already exists, skipping'
    return
end

-- Validate required data exists
if not exists(select 1 from PermissionBundle where Name = 'Core')
begin
    raiserror('Required PermissionBundle does not exist', 16, 1)
    return
end
```

### 2. Data Validation with RAISERROR
```sql
declare @KeyPackage table (Name varchar(50) not null unique)
insert into @KeyPackage values
('Seed Pro (Full/Level 2)'),
('SeedLight BV (no cash no scheduling)')

-- Validate all referenced packages exist
if (select count(*) from @KeyPackage kep 
    where not exists (select null from Packages pac where kep.Name = pac.Name)) > 0
begin
    raiserror ('Some of key packages was renamed/deleted.', 16, 1)
    return
end
```

### 3. Safe Object Operations
```sql
-- Drop temporary tables safely
if object_id('tempdb..#TempTable') is not null
    drop table #TempTable

-- Check constraints before dropping
if exists(select 1 from sys.foreign_keys where name = 'FK_Permission_PermissionBundleId')
    alter table Permission drop constraint FK_Permission_PermissionBundleId
```

---

## Special Script Types

### 1. Data Population Scripts
```sql
execute sp_BackupTable 'Permission'

-- Use table variables for validation
declare @NewPermissions table (
    PermissionKey varchar(100) not null,
    PermissionDescription varchar(500) not null,
    BundleName varchar(100) not null
)

insert @NewPermissions values
('Aeon.NewFeature', 'Access to new feature', 'Core'),
('Aeon.AnotherFeature', 'Access to another feature', 'Reports')

-- Validate bundle exists
if exists(select 1 from @NewPermissions np
    where not exists(select 1 from PermissionBundle pb where pb.Name = np.BundleName))
begin
    raiserror('One or more PermissionBundles do not exist', 16, 1)
    return
end

-- Insert with proper error handling
insert Permission (PermissionKey, PermissionDescription, PermissionBundleId, CreatedBy)
select 
    np.PermissionKey,
    np.PermissionDescription,
    pb.PermissionBundleId,
    'system'
from @NewPermissions np
join PermissionBundle pb on np.BundleName = pb.Name
where not exists(select 1 from Permission p where p.PermissionKey = np.PermissionKey)
```

### 2. Cleanup Scripts
```sql
declare @UserId int = (select UserId from SystemUser where UserType = 'SEED')

-- Create temporary table for items to clean up
drop table if exists #ObsoletePermission

create table #ObsoletePermission (
    Id int primary key
)

insert #ObsoletePermission
select per.Id
from Permission per
where per.PermissionKey in ('ObsoletePermission1', 'ObsoletePermission2')

-- Soft delete related records
execute sp_BackupTable 'GroupPermission'

update gpe
set
    Deleted = 1,
    DeletedByUserId = @UserId,
    DeletedUtcDateTime = sysutcdatetime()
from GroupPermission gpe
join #ObsoletePermission op on gpe.PermissionId = op.Id
where gpe.Deleted = 0

-- Mark permissions as deprecated
execute sp_BackupTable 'Permission'

update per
set PermissionDescription = PermissionDescription + ' (deprecated; don''t use)'
from Permission per
join #ObsoletePermission op on per.Id = op.Id
```

### 3. Migration Scripts
```sql
-- Step 1: Create new structure
create table NewPermissionBundle (
    PermissionBundleId int identity(1,1)
    constraint PK_NewPermissionBundle primary key clustered (PermissionBundleId),
    Name varchar(100) not null
    constraint UQ_NewPermissionBundle_Name unique
);

-- Step 2: Migrate data
insert NewPermissionBundle (Name)
select distinct BundleName
from OldPermissionStructure
where BundleName is not null

-- Step 3: Update references
execute sp_BackupTable 'Permission'

update per
set PermissionBundleId = npb.PermissionBundleId
from Permission per
join OldPermissionStructure ops on per.Id = ops.PermissionId
join NewPermissionBundle npb on ops.BundleName = npb.Name

-- Step 4: Clean up old structure (in separate script if needed)
-- drop table OldPermissionStructure
```

---

## Backup and Rollback Requirements

### 1. MANDATORY Backup Operations
```sql
-- ALWAYS backup before destructive operations
execute sp_BackupTable 'Permission'
execute sp_BackupTable 'GroupPermission'

-- Perform the operation
update Permission set PermissionDescription = 'New description'
where PermissionKey = 'Aeon.Access'
```

### 2. Rollback Instructions in Headers
```sql
/*
ROLLBACK INSTRUCTIONS:

-- To rollback column addition:
alter table Permission
drop constraint FK_Permission_PermissionBundleId

alter table Permission
drop column PermissionBundleId

-- To rollback data changes:
-- Restore from backup table created by sp_BackupTable
*/
```

### 3. Versioning for Complex Operations
```sql
-- Turn on system versioning for tracking
alter table OperatorRemotePriceChange set (system_versioning = on (
    history_table = dbo.OperatorRemotePriceChangeHistory,
    data_consistency_check = on
))
```

---

## Performance Considerations

### 1. Index Management
```sql
-- Drop indexes before bulk operations
if exists(select 1 from sys.indexes where name = 'IX_Permission_PermissionKey')
    drop index IX_Permission_PermissionKey on Permission

-- Perform bulk operation
-- ... bulk insert/update operations ...

-- Recreate indexes
create index IX_Permission_PermissionKey on Permission (PermissionKey)
    with (fillfactor = 90, online = on)
```

### 2. Batch Processing for Large Updates
```sql
declare @BatchSize int = 10000
declare @RowsUpdated int = 1

while @RowsUpdated > 0
begin
    update top (@BatchSize) Permission
    set PermissionBundleId = 1
    where PermissionBundleId is null
    
    set @RowsUpdated = @@rowcount
    
    -- Prevent blocking
    if @RowsUpdated > 0
        waitfor delay '00:00:01'
end
```

### 3. Compression for Large Tables
```sql
-- Add compression to indexes
create unique index UQ_CentralMachine_CatalogId_MachineId 
on CentralMachine (CatalogId, MachineId)
with (data_compression = page)

-- Rebuild with compression
alter index IX_CashlessSale_CreatedUtcDateTime 
on CashlessSale 
rebuild with (data_compression = page, fillfactor = 85)
```

---

## Validation Rules and Checks

### 1. SQL Script Rules Checking Manager Validates:

#### A. File Naming Rules
- ❌ **Will REJECT** scripts with incorrect naming patterns
- ❌ **Will REJECT** scripts without proper version numbering
- ❌ **Will REJECT** scripts with lowercase or snake_case descriptions

#### B. SQL Syntax Rules
- ❌ **Will REJECT** scripts using lowercase for table/column names
- ❌ **Will REJECT** scripts without explicit column lists in INSERT
- ❌ **Will REJECT** scripts without proper PascalCase naming

#### C. Structure Rules
- ❌ **Will REJECT** scripts without rollback instructions
- ❌ **Will REJECT** scripts missing sp_BackupTable before destructive operations
- ❌ **Will REJECT** scripts without proper error handling

### 2. Pre-Deployment Validation Checklist

```sql
-- ✅ Check 1: Naming convention compliance
-- File: sm_219.0.0200.10-PermissionBundle.Create.Populate.sql

-- ✅ Check 2: Rollback instructions present
/*
drop table PermissionBundle
*/

-- ✅ Check 3: Backup before destructive operations
execute sp_BackupTable 'Permission'

-- ✅ Check 4: PascalCase for all identifiers
create table PermissionBundle (
    PermissionBundleId int identity(1,1) -- ✅ PascalCase
    constraint PK_PermissionBundle primary key clustered (PermissionBundleId), -- ✅ PascalCase
    Name varchar(100) not null -- ✅ PascalCase
    constraint UQ_PermissionBundle_Name unique -- ✅ PascalCase constraint name
);

-- ✅ Check 5: Explicit column lists
insert Permission (PermissionKey, PermissionDescription, CreatedBy) -- ✅ Explicit columns
values ('Aeon.Access', 'Access to AEON platform', 'system')

-- ✅ Check 6: Proper error handling
if @@error <> 0
begin
    raiserror('Operation failed', 16, 1)
    return
end
```

---

## Complete Examples

### Example 1: Simple Table Creation
```sql
/*
ROLLBACK:
drop table PermissionBundle
*/

create table PermissionBundle (
    PermissionBundleId int identity(1,1)
    constraint PK_PermissionBundle primary key clustered (PermissionBundleId),
    Name varchar(100) not null
    constraint UQ_PermissionBundle_Name unique,
    CreatedUtcDateTime datetime2(2) not null
    constraint DF_PermissionBundle_CreatedUtcDateTime default sysutcdatetime(),
    Deleted bit not null
    constraint DF_PermissionBundle_Deleted default 0
);

insert into PermissionBundle(Name)
values 
    ('Alerts & Service'),
    ('Cash'),
    ('Cashless'),
    ('Core'),
    ('Customer'),
    ('Delivery'),
    ('Unassigned')
```

### Example 2: Column Addition with Foreign Key
```sql
/*
ROLLBACK:
alter table Permission
drop constraint FK_Permission_PermissionBundleId

alter table Permission
drop column PermissionBundleId
*/

-- Check if column already exists
if col_length('dbo.Permission', 'PermissionBundleId') is not null
begin
    print 'Column PermissionBundleId already exists'
    return
end

-- Add the column
alter table Permission
add PermissionBundleId int;

-- Add foreign key constraint
alter table Permission with check add constraint FK_Permission_PermissionBundleId 
foreign key(PermissionBundleId) references PermissionBundle (PermissionBundleId)
```

### Example 3: Data Population with Validation
```sql
/*
ROLLBACK:
execute sp_BackupTable 'Permission'

update Permission
set PermissionBundleId = null
where PermissionKey in ('Aeon.Access', 'SeedMobile.Access')
*/

execute sp_BackupTable 'Permission'

-- Validate required bundle exists
if not exists(select 1 from PermissionBundle where Name = 'Core')
begin
    raiserror('PermissionBundle ''Core'' does not exist', 16, 1)
    return
end

-- Update permissions in batches
update Permission
set PermissionBundleId = (select PermissionBundleId from PermissionBundle where Name = 'Core')
where PermissionKey in(
    'search','plantyourseed','bestVendorCode','gettingstarted',
    'SeedMobile.Access','Aeon.Access','Aeon.Help','EuropeCoffee',
    'CatalogVersion','SeedCashlessPulse','Aeon.HomePage',
    'Aeon.ExtendedHelp','SeedMobile.Dex','Aeon.HelpVideo'
)
```

### Example 4: Safe Object Cleanup
```sql
/*
ROLLBACK:
-- Objects were already deleted, restore from backup if needed
*/

declare @UserId int = (select UserId from SystemUser where UserType = 'SEED')

-- Create temp table for cleanup items
drop table if exists #ObsoletePermissions

create table #ObsoletePermissions (
    PermissionId int primary key
)

-- Find permissions to clean up
insert #ObsoletePermissions
select Id
from Permission
where PermissionKey in ('ObsoleteFeature1', 'ObsoleteFeature2')
  and Deleted = 0

-- Soft delete related group permissions
execute sp_BackupTable 'GroupPermission'

update gpe
set
    Deleted = 1,
    DeletedByUserId = @UserId,
    DeletedUtcDateTime = sysutcdatetime()
from GroupPermission gpe
join #ObsoletePermissions op on gpe.PermissionId = op.PermissionId
where gpe.Deleted = 0

-- Mark permissions as deprecated
execute sp_BackupTable 'Permission'

update per
set PermissionDescription = PermissionDescription + ' (deprecated; don''t use)'
from Permission per
join #ObsoletePermissions op on per.Id = op.PermissionId

print 'Cleaned up ' + cast((select count(*) from #ObsoletePermissions) as varchar(10)) + ' permissions'
```

---

## Common Pitfalls and How to Avoid Them

### 1. ❌ Naming Convention Violations

**WRONG:**
```sql
-- File: sm_219-permission_bundle.sql
create table permission_bundle (
    id int identity(1,1),
    bundle_name varchar(100)
);

insert permission_bundle (bundle_name) values ('core');
```

**CORRECT:**
```sql
-- File: sm_219.0.0200.10-PermissionBundle.Create.Populate.sql
create table PermissionBundle (
    PermissionBundleId int identity(1,1)
    constraint PK_PermissionBundle primary key clustered (PermissionBundleId),
    Name varchar(100) not null
    constraint UQ_PermissionBundle_Name unique
);

insert PermissionBundle (Name) values ('Core');
```

### 2. ❌ Missing Backup Operations

**WRONG:**
```sql
update Permission
set PermissionDescription = 'Updated description'
where PermissionKey = 'Aeon.Access'
```

**CORRECT:**
```sql
execute sp_BackupTable 'Permission'

update Permission
set PermissionDescription = 'Updated description'
where PermissionKey = 'Aeon.Access'
```

### 3. ❌ Missing Rollback Instructions

**WRONG:**
```sql
alter table Permission
add PermissionBundleId int;
```

**CORRECT:**
```sql
/*
ROLLBACK:
alter table Permission
drop constraint FK_Permission_PermissionBundleId

alter table Permission
drop column PermissionBundleId
*/

alter table Permission
add PermissionBundleId int;
```

### 4. ❌ Unsafe Object Operations

**WRONG:**
```sql
drop table TempTable
```

**CORRECT:**
```sql
if object_id('tempdb..#TempTable') is not null
    drop table #TempTable
    
-- OR for regular tables:
if object_id('dbo.TempTable') is not null
    drop table TempTable
```

### 5. ❌ Missing Validation

**WRONG:**
```sql
insert Permission (PermissionKey, PermissionBundleId)
values ('NewPermission', 999)
```

**CORRECT:**
```sql
if not exists(select 1 from PermissionBundle where PermissionBundleId = 999)
begin
    raiserror('PermissionBundle with ID 999 does not exist', 16, 1)
    return
end

insert Permission (PermissionKey, PermissionBundleId)
values ('NewPermission', 999)
```

---

## Summary Checklist for New Scripts

### Before Writing Your Script:
- [ ] Choose correct directory (`seed_master/`, `user_master/`, or `OneTime/`)
- [ ] Follow naming convention: `{prefix}_{version}-{PascalCaseDescription}.sql`
- [ ] Determine if script needs `#NOTRAN` or `#UNBOUND` suffix

### While Writing Your Script:
- [ ] Add rollback instructions in header comment
- [ ] Use `execute sp_BackupTable 'TableName'` before destructive operations
- [ ] Use PascalCase for ALL table names, column names, and constraints
- [ ] Use explicit column lists in INSERT statements
- [ ] Add proper error handling and validation
- [ ] Include meaningful comments for complex operations

### Before Submitting Your Script:
- [ ] Verify file name matches pattern exactly
- [ ] Test rollback instructions work
- [ ] Check that all identifiers use PascalCase
- [ ] Ensure script is idempotent (can run multiple times safely)
- [ ] Validate that all referenced objects exist

### Script Quality Check:
- [ ] No lowercase table/column names
- [ ] No snake_case identifiers
- [ ] No missing backup operations
- [ ] No unsafe object drops
- [ ] Clear and descriptive naming throughout

---

**Remember: The SQL script rules checking manager will reject any script that doesn't follow these conventions exactly. When in doubt, examine existing scripts in the same directory for reference patterns.**

This guide ensures your database scripts maintain the high quality and consistency standards required by the Cantaloupe development team.
