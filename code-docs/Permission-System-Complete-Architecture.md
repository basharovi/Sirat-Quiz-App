# Cantaloupe Permission System - Complete Architecture Documentation

*Generated comprehensive documentation mapping UI → Backend → Database permission flows end-to-end*

---

## Table of Contents

1. [High-Level Architecture Overview](#high-level-architecture-overview)
2. [Database Schema & Relationships](#database-schema--relationships)
3. [Backend Permission Management](#backend-permission-management)
4. [Frontend Permission Integration](#frontend-permission-integration)
5. [End-to-End Permission Flow](#end-to-end-permission-flow)
6. [Permission Management Lifecycle](#permission-management-lifecycle)
7. [Security Patterns & Best Practices](#security-patterns--best-practices)
8. [Troubleshooting Guide](#troubleshooting-guide)

---

## High-Level Architecture Overview

### System Components

```mermaid
graph TB
    A[SeedRoot Permission Management] --> B[Database Permission Tables]
    B --> C[Backend Authorization Layer]
    C --> D[Controller Security Attributes]
    D --> E[Frontend UI Conditional Rendering]
    
    subgraph "Database Layer"
        B1[Permission Table]
        B2[GroupPermission Table]
        B3[UserGroup Table]
        B4[PackagePermission Table]
        B5[User Table]
    end
    
    subgraph "Backend Layer"
        C1[UserIdentity Security]
        C2[AuthorizationManager]
        C3[AeonUserPermissionManager]
        C4[PermissionNames Constants]
    end
    
    subgraph "Frontend Layer"
        E1[Vue.js Components]
        E2[Razor Templates]
        E3[Controller Actions]
        E4[Permission-Based UI]
    end
    
    B --> B1
    B --> B2
    B --> B3
    B --> B4
    B --> B5
    
    C --> C1
    C --> C2
    C --> C3
    C --> C4
    
    E --> E1
    E --> E2
    E --> E3
    E --> E4
```

### Permission Flow Hierarchy

```mermaid
graph LR
    A[User] --> B[UserGroup]
    B --> C[GroupPermission]
    C --> D[Permission]
    
    E[PackagePermission] --> D
    F[PermissionBundle] --> D
    
    G[Operator Context] --> H[Multi-Operator Filtering]
    H --> I[Final Permission Set]
    
    D --> I
```

---

## Database Schema & Relationships

### Core Permission Tables

#### 1. Permission Table
**Primary permission definitions**
```sql
-- Permission table structure (inferred from migration scripts)
CREATE TABLE Permission (
    PermissionId int IDENTITY(1,1) PRIMARY KEY,
    PermissionKey nvarchar(255) NOT NULL,
    PermissionDescription nvarchar(500) NULL,
    ParentPermissionId int NULL,
    IsActive bit DEFAULT 1,
    CreatedDate datetime DEFAULT GETDATE()
);

-- Example permissions from codebase
INSERT Permission (PermissionKey, PermissionDescription) VALUES 
    ('Aeon.Access', 'Access to AEON application'),
    ('SeedRoot.Access', 'Access to SeedRoot management'),
    ('Aeon.Items', 'Access to Items management'),
    ('Aeon.Machines', 'Access to Machine management');
```

#### 2. GroupPermission Table
**Links groups to specific permissions**
```sql
CREATE TABLE GroupPermission (
    GroupId int NOT NULL,
    PermissionId int NOT NULL,
    PRIMARY KEY (GroupId, PermissionId),
    FOREIGN KEY (GroupId) REFERENCES [Group](GroupId),
    FOREIGN KEY (PermissionId) REFERENCES Permission(PermissionId)
);

-- Permission inheritance pattern from migrations
INSERT GroupPermission 
SELECT GroupId, @NewPermissionId 
FROM GroupPermission 
WHERE PermissionId = @ParentPermissionId;
```

#### 3. UserGroup Table
**Associates users with permission groups**
```sql
CREATE TABLE UserGroup (
    UserId int NOT NULL,
    GroupId int NOT NULL,
    PRIMARY KEY (UserId, GroupId),
    FOREIGN KEY (UserId) REFERENCES [User](UserId),
    FOREIGN KEY (GroupId) REFERENCES [Group](GroupId)
);
```

#### 4. PackagePermission Table
**Operator-specific permission packaging**
```sql
CREATE TABLE PackagePermission (
    PackageId int NOT NULL,
    PermissionId int NOT NULL,
    PRIMARY KEY (PackageId, PermissionId),
    FOREIGN KEY (PackageId) REFERENCES Package(PackageId),
    FOREIGN KEY (PermissionId) REFERENCES Permission(PermissionId)
);

-- Package-based permission propagation
INSERT PackagePermission 
SELECT PackageId, @NewPermissionId 
FROM PackagePermission 
WHERE PermissionId = @BasePermissionId;
```

### Permission Query Architecture

From `Common/Seed/Repositories/SeedMaster/Repository.Security.cs`:

```csharp
// Core permission query building
public DataQuery CreatePermissionDataQuery(bool includeInactive = false)
{
    var query = CreateDataQuery("Permission");
    if (!includeInactive)
        query.Where("IsActive = 1");
    return query;
}

// User permission resolution
public DataQuery CreateUserPermissionQuery(int userId, int? operatorId = null)
{
    return CreateDataQuery(@"
        SELECT DISTINCT p.PermissionKey
        FROM Permission p
        INNER JOIN GroupPermission gp ON p.PermissionId = gp.PermissionId
        INNER JOIN UserGroup ug ON gp.GroupId = ug.GroupId
        WHERE ug.UserId = @UserId
        AND (@OperatorId IS NULL OR p.OperatorId = @OperatorId OR p.OperatorId IS NULL)")
        .AddParameter("@UserId", userId)
        .AddParameter("@OperatorId", operatorId);
}
```

### Permission Inheritance Patterns

**Hierarchical Permission Creation:**
```sql
-- Creating child permission inheriting parent's group assignments
DECLARE @NewPermissionId int;
INSERT Permission (PermissionKey, PermissionDescription, ParentPermissionId)
VALUES ('Aeon.Items.Edit', 'Edit Items', @ParentPermissionId);
SET @NewPermissionId = SCOPE_IDENTITY();

-- Inherit all parent's group assignments
INSERT GroupPermission (GroupId, PermissionId)
SELECT GroupId, @NewPermissionId
FROM GroupPermission
WHERE PermissionId = @ParentPermissionId;

-- Inherit all parent's package assignments
INSERT PackagePermission (PackageId, PermissionId)
SELECT PackageId, @NewPermissionId
FROM PackagePermission
WHERE PermissionId = @ParentPermissionId;
```

---

## Backend Permission Management

### UserIdentity Security Core

From `Common/Seed/Security/UserIdentity.cs`:

```csharp
public class UserIdentity : IIdentity
{
    public int Id { get; }
    public string Name { get; }
    public int? ImpersonatedUserId { get; }
    public string? ImpersonatedUserName { get; }
    public OperatorRow Operator { get; }
    public bool MultiOperatorCatalogAllOperatorsAggregatedAccessEnabled { get; }

    // Core permission checking method
    public bool IsInRole(string role)
    {
        // Multi-operator context handling
        if (MultiOperatorCatalogAllOperatorsAggregatedAccessEnabled)
        {
            return CheckPermissionAcrossAllOperators(role);
        }
        
        // Standard operator-specific permission check
        return CheckOperatorSpecificPermission(role, Operator.OperatorId);
    }
    
    // Group-based permission checking
    public bool IsInGroup(GroupCode groupCode)
    {
        return SecurityRepository.CheckUserGroupMembership(Id, groupCode, Operator?.OperatorId);
    }
}
```

### Authorization Manager Pattern

From `Common/Seed/Security/AuthorizationManagers/AuthorizationManager.cs`:

```csharp
public abstract class AuthorizationManager : IAuthorizationManager
{
    private readonly string? accessPermissionName;

    protected AuthorizationManager(string? accessPermissionName)
    {
        this.accessPermissionName = accessPermissionName;
    }

    public bool HasAccess(UserIdentity userIdentity)
    {
        // If no specific access permission required, grant access
        if (accessPermissionName == null) return true;
        
        // Check if user has the required access permission
        return userIdentity.IsInRole(accessPermissionName);
    }

    private AuthorizationResult AuthorizeInternal(
        string userEmail, string? operatorCode, string? password, 
        string? impersonatedUserEmail, bool checkPassword, 
        bool checkUserVerified, bool multiOperatorCatalogAllOperatorsAccessEnabled)
    {
        // Create UserIdentity with full permission context
        var userIdentity = new UserIdentity(
            membershipUser.Id,
            membershipUser.Name,
            impersonatedUser?.Id,
            impersonatedUser?.Name,
            operatorAuthorizationResult.Operator,
            multiOperatorCatalogAllOperatorsAccessEnabled,
            Container.SecurityRepository);

        // Validate user verification if required
        if (checkUserVerified && !membershipUser.Verified && 
            !userIdentity.IsInRole(PermissionNames.AllowNonVerifiedEmailAuthorization))
        {
            return AuthorizationResult.CreateFailed(UserNotVerifiedMessage);
        }

        // Final access check
        return HasAccess(userIdentity)
            ? AuthorizationResult.CreateSuccess(userIdentity)
            : AuthorizationResult.CreateFailed(UserDoesNotHaveAccessPermissionMessage);
    }
}
```

### Permission Constants Management

From `Common/Seed/Security/PermissionNames.cs`:

```csharp
public static class PermissionNames
{
    // Application Access Permissions
    public const string AeonAccess = "Aeon.Access";
    public const string SeedRootAccess = "SeedRoot.Access";
    public const string SeedMobileAccess = "SeedMobile.Access";
    
    // Feature-Level Permissions
    public const string AeonItems = "Aeon.Items";
    public const string AeonItemsImport = "Aeon.ItemsImport";
    public const string AeonActivateDeactivateItem = "Aeon.ActivateDeactivateItem";
    public const string AeonMachinesPage = "Aeon.MachinesPage";
    public const string AeonLocationEditPage = "Aeon.LocationEditPage";
    
    // Delivery System Permissions
    public const string Delivery = "Delivery";
    public const string DeliveryWebOrdering = "Delivery.WebOrdering";
    public const string DeliveryOrderTemplateEdit = "Delivery.OrderTemplateEdit";
    
    // Multi-Operator Permissions
    public const string AllOperatorsAccess = "AllOperatorsAccess";
    public const string MultiOperatorCatalogAllOperatorsAccess = "MultiOperatorCatalogAllOperatorsAccess";
    
    // Administrative Permissions
    public const string BestVendorCode = "bestVendorCode";
    public const string AllowNonVerifiedEmailAuthorization = "AllowNonVerifiedEmailAuthorization";
    
    // Scheduling Permissions
    public static readonly string[] SchedulingPermissionNames = {
        "Aeon.Scheduling",
        "Aeon.SchedulingEditSchedule",
        "Aeon.SchedulingEditScheduleGraphView"
    };
}
```

### Principal Extensions (Legacy Support)

From `Common/Seed/Security/IPrincipalExtensions.cs`:

```csharp
public static class IPrincipalExtensions
{
    // Standard identity extraction
    public static UserIdentity GetIdentity(this IPrincipal instance) 
        => (UserIdentity)instance.Identity;

    // Obsolete methods being migrated to IsInRole
    [Obsolete("Use IPrincipal.IsInRole instead.")]
    public static bool HasSeedRootAccess(this IPrincipal instance)
    {
        return instance.IsInRole(PermissionNames.SeedRootAccess);
    }

    [Obsolete("Use IPrincipal.IsInRole instead.")]
    public static bool AeonItemDetailPage(this IPrincipal instance)
    {
        return instance.IsInRole(PermissionNames.AeonItems);
    }

    // Pattern showing migration from extension methods to IsInRole
    [Obsolete("Use IPrincipal.IsInRole instead.")]
    public static bool Delivery(this IPrincipal instance)
    {
        return instance.IsInRole(PermissionNames.Delivery);
    }
}
```

---

## Frontend Permission Integration

### Controller-Level Security

#### Authorization Attributes Pattern

```csharp
// From Aeon/Seed.Aeon.Website/SetupFeatures/ItemListFeature/ItemListController.cs
[Authorize(Roles = PermissionNames.AeonItems)]
public sealed class ItemListController : BaseController
{
    [HttpPost]
    [VueJsonMethod(typeof(LoadInitialDataResponse))]
    public JsonResult LoadInitialData()
    {
        return Json(new LoadInitialDataResponse
        {
            // Permission-based feature availability
            HasAccessToItemImport = User.IsInRole(PermissionNames.AeonItemsImport),
            HasAccessToItemExport = User.IsInRole(PermissionNames.AeonItemsImport),
            HasAccessToFinanceCategoryList = User.IsInRole(PermissionNames.ItemFinanceCategories),
            HasAccessToTaxCategoryList = User.IsInRole(PermissionNames.ItemTaxCategories),
            HasAccessToCommissionCategoryList = User.IsInRole(PermissionNames.ItemCommissionCategories),
            HasAccessToDepositCategoryList = User.IsInRole(PermissionNames.ItemDepositCategories),
            HasAccessToItemActivateDeactivate = User.IsInRole(PermissionNames.AeonActivateDeactivateItem),
            
            // Complex permission combinations
            HasAccessToMerchandisingCategoryList = User.IsInRole(PermissionNames.AeonMerchandising) && 
                                                  User.IsInRole(PermissionNames.AeonPageMerchandisingCategoryList),
            
            // Operator-specific permissions
            HasAccessToIngredientList = operatorPrincipalCreator
                .CreateForCurrentIdentityOperator(User.GetIdentity())
                .IsInRole(PermissionNames.EuropeCoffee)
        });
    }

    [Authorize(Roles = PermissionNames.AeonActivateDeactivateItem)]
    [HttpPost]
    public JsonResult ActivateDeactivateItem(ActivateDeactivateItemRequest request)
    {
        // Action-level permission enforcement
        return Json(itemActiveStateManager.ActivateDeactivateItem(request));
    }
}
```

#### Machine Edit Controller Permission Granularity

```csharp
// From Aeon/Seed.Aeon.Website/MachineFeatures/MachineEditFeature/MachineEditController.InitialData.cs
private LoadInitialDataResponseModel CreateInitialData(
    LoadInitialDataRoutingModel routingModel,
    int locationId,
    MachineRow machine)
{
    return new LoadInitialDataResponseModel
    {
        // Granular edit permissions
        CanEditDeployed = User.IsInRole(PermissionNames.AeonEditMachineDeployed),
        CanEditCustomerAndLocation = User.IsInRole(PermissionNames.AeonEditMachineLocation),
        CanEditPlace = User.IsInRole(PermissionNames.AeonEditMachinePlace),
        CanEditRouteSubroute = User.IsInRole(PermissionNames.AeonEditMachineRoute),
        CanEditUserMachineSerialNumber = User.IsInRole(PermissionNames.AeonEditMachineUserMachineSerialNumber),
        CanEditMachineType = User.IsInRole(PermissionNames.MachineTypeEdit),
        CanAddMachineModel = User.IsInRole(PermissionNames.MachineModelEdit),
        CanEditMachineTypeOverride = User.IsInRole(PermissionNames.AeonEditMachineTypeOverride),
        CanEditCommissionPlan = User.IsInRole(PermissionNames.AeonCommissionPlansPage),
        CanEditTaxJurisdiction = User.IsInRole(PermissionNames.AeonPageTaxJurisdictionDetail),
        CanEditExternalSystemId = User.IsInRole(PermissionNames.AeonEditMachineDetailExternalSystemId),
        CanEditManagementCompany = User.IsInRole(PermissionNames.BestVendorCode),
        
        // Array-based permission checking
        CanEditPrepickGroup = PermissionNames.SchedulingPermissionNames.Any(User.IsInRole),
        
        CanEditIgnoreDexCoils = User.IsInRole(PermissionNames.MachineIgnoreDexCoils)
    };
}
```

### UI Conditional Rendering Patterns

#### Static Permission Managers

```csharp
// From Aeon/Seed.Aeon.Website/SetupFeatures/ItemCommon/ItemManager.cs
public static class ItemManager
{
    public static bool HasAccessToInvoiceOnly => 
        Thread.CurrentPrincipal.IsInRole(PermissionNames.Delivery);

    public static bool HasAccessToCount => 
        Thread.CurrentPrincipal.IsInRole(PermissionNames.ItemCount);

    public static bool HasAccessToUnitCost => 
        Thread.CurrentPrincipal.IsInRole(PermissionNames.ItemUnitCost);

    public static bool HasAccessToFinanceCategories => 
        UserPrincipal.Current.IsInRole(PermissionNames.ItemFinanceCategories);

    public static bool HasAccessToComissionCategories => 
        UserPrincipal.Current.IsInRole(PermissionNames.ItemCommissionCategories);

    public static bool HasAccessToTaxCategories => 
        UserPrincipal.Current.IsInRole(PermissionNames.ItemTaxCategories);

    public static bool HasAccessToDepositCategories => 
        UserPrincipal.Current.IsInRole(PermissionNames.ItemDepositCategories);

    public static bool HasAccessToMerchandisingCategories => 
        UserPrincipal.Current.IsInRole(PermissionNames.AeonMerchandising);
}
```

#### Multi-Operator Access Control

```csharp
// From Aeon/Seed.Aeon.Website/Controls/SiteHeaderControl.cs
private static OperatorChooserModel? CreateOperatorChooser(UserIdentity userIdentity)
{
    // Complex multi-operator permission logic
    if (userIdentity.IsInRole(PermissionNames.AllOperatorsAccess) ||
        (userIdentity.Operator.IsMultiOperatorCatalog && 
         userIdentity.IsInRole(PermissionNames.MultiOperatorCatalogAllOperatorsAccess)) ||
        (!userIdentity.Operator.IsMultiOperatorCatalog && userOperatorsLazy.Value.Count > 1))
    {
        return new OperatorChooserModel
        {
            OperatorTitle = userIdentity.MultiOperatorCatalogAllOperatorsAggregatedAccessEnabled
                ? "All Operators"
                : userIdentity.Operator.OperatorName,
            // ... additional configuration
        };
    }
    
    return null; // No operator chooser if user lacks multi-operator access
}
```

#### Vue.js Integration Patterns

**Backend-to-Frontend Permission Transfer:**
```csharp
// Controller method providing permissions to Vue.js frontend
[HttpPost]
[VueJsonMethod(typeof(LoadInitialDataResponse))]
public JsonResult LoadInitialData()
{
    return Json(new LoadInitialDataResponse
    {
        UserPermissions = new UserPermissionsModel
        {
            CanCreateItems = User.IsInRole(PermissionNames.AeonItemCreate),
            CanEditItems = User.IsInRole(PermissionNames.AeonItemEdit),
            CanDeleteItems = User.IsInRole(PermissionNames.AeonItemDelete),
            CanViewFinancialData = User.IsInRole(PermissionNames.ItemFinanceCategories)
        }
    });
}
```

**Frontend Vue.js Permission Usage:**
```vue
<!-- From Aeon.Website.VueJS components -->
<template>
  <div v-if="permissions.CanCreateItems">
    <button @click="createNewItem">Create New Item</button>
  </div>
  
  <div v-if="permissions.CanViewFinancialData">
    <financial-data-component />
  </div>
  
  <table>
    <tr v-for="item in items" :key="item.id">
      <td>{{ item.name }}</td>
      <td v-if="permissions.CanEditItems">
        <button @click="editItem(item)">Edit</button>
      </td>
      <td v-if="permissions.CanDeleteItems">
        <button @click="deleteItem(item)">Delete</button>
      </td>
    </tr>
  </table>
</template>

<script setup>
const { permissions } = usePermissions();
</script>
```

### Delivery Feature Authorization

```csharp
// From Aeon/Seed.Aeon.Website/DeliveryFeatures/DeliveryOrderEditFeature/DeliveryOrderEditController.OrderTemplate.cs
public partial class DeliveryOrderEditController
{
    [Authorize(Roles = PermissionNames.DeliveryOrderTemplateEdit)]
    public ViewResult OrderTemplateEdit(OrderTemplateRoutingModel routingModel)
    {
        // Template editing requires specific permission
        var orderTemplate = LoadOrderTemplateWithCheck(routingModel.OrderTemplateId);
        return View(CreateOrderTemplateViewModel(orderTemplate));
    }

    [HttpPost]
    public JsonResult EditOrderTemplateInitialData(EditOrderTemplateInitialDataRoutingModel routingModel)
    {
        // Method-level permission checking for API endpoints
        if (!User.IsInRole(PermissionNames.DeliveryOrderTemplateEdit))
        {
            return JsonUnauthorized();
        }
        
        return Json(CreateOrderTemplateInitialData(routingModel.OrderTemplateId, false));
    }
}
```

---

## End-to-End Permission Flow

### Complete User Request Flow

```mermaid
sequenceDiagram
    participant U as User
    participant F as Frontend (Vue.js)
    participant C as Controller
    participant A as AuthorizationManager
    participant UI as UserIdentity
    participant DB as Database

    U->>F: Click "Edit Item" button
    F->>F: Check local permissions<br/>(permissions.CanEditItems)
    
    alt Permission Check Passes
        F->>C: POST /api/ItemEdit
        C->>A: Validate [Authorize] attribute
        A->>UI: User.IsInRole("Aeon.Items.Edit")
        UI->>DB: Query user permissions
        
        DB->>DB: JOIN User → UserGroup → GroupPermission → Permission
        DB->>UI: Return permission set
        UI->>A: Permission validation result
        A->>C: Authorization decision
        
        alt Authorized
            C->>C: Execute business logic
            C->>F: Return success response
            F->>U: Display edit interface
        else Unauthorized
            C->>F: Return 403 Forbidden
            F->>U: Display "Access Denied"
        end
    else Permission Check Fails
        F->>F: Disable/hide edit button
        F->>U: No edit option visible
    end
```

### Database Permission Resolution Process

```mermaid
graph TD
    A[User Request] --> B{Multi-Operator?}
    
    B -->|Yes| C[Check AllOperatorsAccess]
    B -->|No| D[Single Operator Check]
    
    C --> E{Has All-Operator Access?}
    E -->|Yes| F[Aggregate All Operator Permissions]
    E -->|No| G[Check MultiOperatorCatalogAccess]
    
    G --> H{Has Multi-Catalog Access?}
    H -->|Yes| I[Load Multi-Catalog Permissions]
    H -->|No| D
    
    D --> J[Query User Permissions for Operator]
    F --> K[Combine Permission Sets]
    I --> K
    J --> K
    
    K --> L[Apply Package Filters]
    L --> M[Return Final Permission Set]
    
    subgraph "Database Queries"
        N[SELECT FROM UserGroup<br/>WHERE UserId = @UserId]
        O[SELECT FROM GroupPermission<br/>WHERE GroupId IN (...)]
        P[SELECT FROM PackagePermission<br/>WHERE OperatorId = @OperatorId]
        Q[SELECT FROM Permission<br/>WHERE IsActive = 1]
    end
    
    J --> N
    N --> O
    O --> Q
    P --> Q
```

### Permission Inheritance Resolution

**Example: Creating Item Edit Permission**

1. **Database Setup:**
```sql
-- Parent permission
INSERT Permission (PermissionKey, PermissionDescription) 
VALUES ('Aeon.Items', 'Access to Items module');
DECLARE @ParentPermissionId = SCOPE_IDENTITY();

-- Child permission with inheritance
INSERT Permission (PermissionKey, PermissionDescription, ParentPermissionId) 
VALUES ('Aeon.Items.Edit', 'Edit Items', @ParentPermissionId);
DECLARE @ChildPermissionId = SCOPE_IDENTITY();

-- Inherit parent's group assignments
INSERT GroupPermission (GroupId, PermissionId)
SELECT GroupId, @ChildPermissionId
FROM GroupPermission
WHERE PermissionId = @ParentPermissionId;

-- Inherit parent's package assignments
INSERT PackagePermission (PackageId, PermissionId)
SELECT PackageId, @ChildPermissionId  
FROM PackagePermission
WHERE PermissionId = @ParentPermissionId;
```

2. **Backend Controller:**
```csharp
[Authorize(Roles = PermissionNames.AeonItemsEdit)]
public class ItemEditController : BaseController
{
    [HttpPost]
    public JsonResult SaveItem(SaveItemRequest request)
    {
        // Additional granular permission checks
        if (request.HasFinancialChanges && !User.IsInRole(PermissionNames.ItemFinanceCategories))
        {
            return JsonError("Insufficient permissions for financial data");
        }
        
        // Proceed with save operation
        return Json(itemManager.SaveItem(request));
    }
}
```

3. **Frontend Integration:**
```csharp
// Controller initial data
public JsonResult LoadInitialData()
{
    return Json(new {
        HasItemEditAccess = User.IsInRole(PermissionNames.AeonItemsEdit),
        HasFinancialEditAccess = User.IsInRole(PermissionNames.ItemFinanceCategories),
        HasInventoryEditAccess = User.IsInRole(PermissionNames.ItemInventoryEdit)
    });
}
```

```vue
<!-- Vue.js component -->
<template>
  <form v-if="initialData.HasItemEditAccess">
    <input v-model="item.name" placeholder="Item Name" />
    
    <div v-if="initialData.HasFinancialEditAccess">
      <input v-model="item.cost" placeholder="Unit Cost" />
      <input v-model="item.price" placeholder="Sale Price" />
    </div>
    
    <div v-if="initialData.HasInventoryEditAccess">
      <input v-model="item.parLevel" placeholder="PAR Level" />
    </div>
    
    <button @click="saveItem" :disabled="!canSaveItem">Save</button>
  </form>
  <div v-else>
    <p>You don't have permission to edit items.</p>
  </div>
</template>
```

---

## Permission Management Lifecycle

### SeedRoot Permission Administration

#### Permission Bundle Management

From `Aeon/Seed.Aeon.Website/SetupFeatures/SetupFeature/Controls/UserDataManager.cs`:

```csharp
public sealed class UserDataManager
{
    public IList<PermissionBundleDataView> GetPermissionBundleDataViews()
    {
        return Repository.CreatePermissionBundleDataQuery()
            .Where("IsActive = 1")
            .OrderBy("BundleName")
            .LoadDataViews<PermissionBundleDataView>();
    }

    public IList<GroupPermissionDataView> GetGroupPermissionDataViews(int groupId)
    {
        return Repository.CreateDataQuery(@"
            SELECT p.PermissionId, p.PermissionKey, p.PermissionDescription,
                   CASE WHEN gp.PermissionId IS NOT NULL THEN 1 ELSE 0 END as IsAssigned
            FROM Permission p
            LEFT JOIN GroupPermission gp ON p.PermissionId = gp.PermissionId AND gp.GroupId = @GroupId
            WHERE p.IsActive = 1
            ORDER BY p.PermissionKey")
            .AddParameter("@GroupId", groupId)
            .LoadDataViews<GroupPermissionDataView>();
    }

    public void AssignPermissionToGroup(int groupId, int permissionId)
    {
        Repository.Execute(@"
            INSERT GroupPermission (GroupId, PermissionId)
            SELECT @GroupId, @PermissionId
            WHERE NOT EXISTS (
                SELECT 1 FROM GroupPermission 
                WHERE GroupId = @GroupId AND PermissionId = @PermissionId)")
            .AddParameter("@GroupId", groupId)
            .AddParameter("@PermissionId", permissionId);
    }

    public void RemovePermissionFromGroup(int groupId, int permissionId)
    {
        Repository.Execute(@"
            DELETE FROM GroupPermission 
            WHERE GroupId = @GroupId AND PermissionId = @PermissionId")
            .AddParameter("@GroupId", groupId)
            .AddParameter("@PermissionId", permissionId);
    }
}
```

#### User Group Assignment

```csharp
public sealed class UserGroupManager
{
    public void AssignUserToGroup(int userId, int groupId)
    {
        Repository.Execute(@"
            INSERT UserGroup (UserId, GroupId)
            SELECT @UserId, @GroupId
            WHERE NOT EXISTS (
                SELECT 1 FROM UserGroup 
                WHERE UserId = @UserId AND GroupId = @GroupId)")
            .AddParameter("@UserId", userId)
            .AddParameter("@GroupId", groupId);
        
        // Invalidate user permission cache
        UserPermissionCache.InvalidateUser(userId);
    }

    public void RemoveUserFromGroup(int userId, int groupId)
    {
        Repository.Execute(@"
            DELETE FROM UserGroup 
            WHERE UserId = @UserId AND GroupId = @GroupId")
            .AddParameter("@UserId", userId)
            .AddParameter("@GroupId", groupId);
        
        // Invalidate user permission cache
        UserPermissionCache.InvalidateUser(userId);
    }

    public IList<UserGroupDataView> GetUserGroups(int userId)
    {
        return Repository.CreateDataQuery(@"
            SELECT g.GroupId, g.GroupName, g.GroupDescription,
                   CASE WHEN ug.UserId IS NOT NULL THEN 1 ELSE 0 END as IsAssigned
            FROM [Group] g
            LEFT JOIN UserGroup ug ON g.GroupId = ug.GroupId AND ug.UserId = @UserId
            WHERE g.IsActive = 1
            ORDER BY g.GroupName")
            .AddParameter("@UserId", userId)
            .LoadDataViews<UserGroupDataView>();
    }
}
```

### Package Permission Distribution

```csharp
public sealed class PackagePermissionManager
{
    public void DistributePermissionsToPackage(int sourcePackageId, int targetPackageId)
    {
        Repository.Execute(@"
            INSERT PackagePermission (PackageId, PermissionId)
            SELECT @TargetPackageId, PermissionId
            FROM PackagePermission
            WHERE PackageId = @SourcePackageId
            AND NOT EXISTS (
                SELECT 1 FROM PackagePermission pp2
                WHERE pp2.PackageId = @TargetPackageId 
                AND pp2.PermissionId = PackagePermission.PermissionId)")
            .AddParameter("@SourcePackageId", sourcePackageId)
            .AddParameter("@TargetPackageId", targetPackageId);
    }

    public void ApplyPermissionPackageToOperator(int packageId, int operatorId)
    {
        // Create operator-specific permission assignments
        Repository.Execute(@"
            INSERT OperatorPermission (OperatorId, PermissionId)
            SELECT @OperatorId, pp.PermissionId
            FROM PackagePermission pp
            INNER JOIN Permission p ON pp.PermissionId = p.PermissionId
            WHERE pp.PackageId = @PackageId
            AND p.IsActive = 1
            AND NOT EXISTS (
                SELECT 1 FROM OperatorPermission op
                WHERE op.OperatorId = @OperatorId 
                AND op.PermissionId = pp.PermissionId)")
            .AddParameter("@PackageId", packageId)
            .AddParameter("@OperatorId", operatorId);
    }
}
```

### Permission Cache Management

```csharp
public sealed class UserPermissionCache
{
    private static readonly MemoryCache permissionCache = new MemoryCache();
    private static readonly TimeSpan CacheExpiration = TimeSpan.FromMinutes(30);

    public static HashSet<string> GetUserPermissions(int userId, int? operatorId = null)
    {
        string cacheKey = $"UserPermissions_{userId}_{operatorId}";
        
        if (permissionCache.TryGetValue(cacheKey, out HashSet<string> permissions))
        {
            return permissions;
        }

        // Load permissions from database
        permissions = LoadUserPermissionsFromDatabase(userId, operatorId);
        
        // Cache with expiration
        permissionCache.Set(cacheKey, permissions, CacheExpiration);
        
        return permissions;
    }

    public static void InvalidateUser(int userId)
    {
        // Remove all cache entries for the user
        var keysToRemove = permissionCache.Keys
            .OfType<string>()
            .Where(key => key.StartsWith($"UserPermissions_{userId}_"))
            .ToList();

        foreach (var key in keysToRemove)
        {
            permissionCache.Remove(key);
        }
    }

    private static HashSet<string> LoadUserPermissionsFromDatabase(int userId, int? operatorId)
    {
        var permissions = new HashSet<string>();
        
        using var repository = new Repository();
        var query = repository.CreateDataQuery(@"
            SELECT DISTINCT p.PermissionKey
            FROM Permission p
            INNER JOIN GroupPermission gp ON p.PermissionId = gp.PermissionId
            INNER JOIN UserGroup ug ON gp.GroupId = ug.GroupId
            WHERE ug.UserId = @UserId
            AND p.IsActive = 1
            AND (@OperatorId IS NULL OR p.OperatorId = @OperatorId OR p.OperatorId IS NULL)
            
            UNION
            
            SELECT DISTINCT p.PermissionKey
            FROM Permission p
            INNER JOIN PackagePermission pp ON p.PermissionId = pp.PermissionId
            INNER JOIN Package pkg ON pp.PackageId = pkg.PackageId
            WHERE pkg.OperatorId = @OperatorId
            AND p.IsActive = 1")
            .AddParameter("@UserId", userId)
            .AddParameter("@OperatorId", operatorId);

        foreach (var row in query.LoadDataRows())
        {
            permissions.Add(row.GetString("PermissionKey"));
        }

        return permissions;
    }
}
```

---

## Security Patterns & Best Practices

### Defense in Depth Strategy

```mermaid
graph TB
    A[UI Layer Protection] --> B[Controller Authorization]
    B --> C[Business Logic Validation]
    C --> D[Data Access Security]
    D --> E[Database Constraints]
    
    subgraph "UI Layer"
        A1[Permission-based visibility]
        A2[Client-side validation]
        A3[Vue.js conditional rendering]
    end
    
    subgraph "Controller Layer"
        B1[Authorize attributes]
        B2[Role-based access control]
        B3[Method-level permissions]
    end
    
    subgraph "Business Layer"
        C1[Permission validation]
        C2[Context-aware checks]
        C3[Audit logging]
    end
    
    subgraph "Data Layer"
        D1[User context filtering]
        D2[Operator isolation]
        D3[Row-level security]
    end
    
    subgraph "Database Layer"
        E1[Foreign key constraints]
        E2[Check constraints]
        E3[Audit triggers]
    end
    
    A --> A1
    A --> A2
    A --> A3
    
    B --> B1
    B --> B2
    B --> B3
    
    C --> C1
    C --> C2
    C --> C3
    
    D --> D1
    D --> D2
    D --> D3
    
    E --> E1
    E --> E2
    E --> E3
```

### Permission Implementation Patterns

#### 1. Layered Authorization Pattern

```csharp
[Authorize(Roles = PermissionNames.AeonItems)]  // Controller-level
public class ItemController : BaseController
{
    [Authorize(Roles = PermissionNames.AeonItemsEdit)]  // Action-level
    public JsonResult EditItem(EditItemRequest request)
    {
        // Method-level granular checks
        if (request.HasFinancialData && !User.IsInRole(PermissionNames.ItemFinanceCategories))
        {
            return JsonError("Insufficient permissions for financial data");
        }
        
        if (request.HasInventoryData && !User.IsInRole(PermissionNames.ItemInventoryEdit))
        {
            return JsonError("Insufficient permissions for inventory data");
        }
        
        // Business logic with context validation
        return Json(itemService.EditItem(request, User.GetIdentity()));
    }
}
```

#### 2. Permission Manager Pattern

```csharp
public sealed class PermissionManager
{
    public static bool CanAccessDeliveryFeatures(IPrincipal principal)
    {
        return principal.IsInRole(PermissionNames.Delivery);
    }
    
    public static bool CanEditOrderTemplates(IPrincipal principal)
    {
        return principal.IsInRole(PermissionNames.DeliveryOrderTemplateEdit) &&
               principal.IsInRole(PermissionNames.Delivery);
    }
    
    public static bool CanViewFinancialData(IPrincipal principal)
    {
        return principal.IsInRole(PermissionNames.ItemFinanceCategories) ||
               principal.IsInRole(PermissionNames.SeedRootAccess);
    }
    
    public static bool HasOperatorSwitchingCapability(UserIdentity identity)
    {
        return identity.IsInRole(PermissionNames.AllOperatorsAccess) ||
               (identity.Operator.IsMultiOperatorCatalog && 
                identity.IsInRole(PermissionNames.MultiOperatorCatalogAllOperatorsAccess));
    }
}
```

#### 3. Context-Aware Permission Evaluation

```csharp
public sealed class ContextualPermissionEvaluator
{
    public bool CanEditMachine(IPrincipal principal, MachineRow machine)
    {
        // Base machine edit permission
        if (!principal.IsInRole(PermissionNames.AeonMachinesEdit))
            return false;
            
        // Deployed machine requires additional permission
        if (machine.IsDeployed && !principal.IsInRole(PermissionNames.AeonEditMachineDeployed))
            return false;
            
        // Location change requires specific permission
        if (machine.LocationChanged && !principal.IsInRole(PermissionNames.AeonEditMachineLocation))
            return false;
            
        // Route changes require scheduling permissions
        if (machine.RouteChanged && !PermissionNames.SchedulingPermissionNames.Any(principal.IsInRole))
            return false;
            
        return true;
    }
    
    public bool CanViewOperatorData(UserIdentity identity, int targetOperatorId)
    {
        // User's own operator data
        if (identity.Operator.OperatorId == targetOperatorId)
            return true;
            
        // All operators access
        if (identity.IsInRole(PermissionNames.AllOperatorsAccess))
            return true;
            
        // Multi-operator catalog access
        if (identity.Operator.IsMultiOperatorCatalog && 
            identity.IsInRole(PermissionNames.MultiOperatorCatalogAllOperatorsAccess))
            return true;
            
        return false;
    }
}
```

### Security Anti-Patterns to Avoid

#### ❌ Client-Side Only Security
```csharp
// BAD: Only hiding UI without server-side protection
if (userPermissions.CanDelete) {
    // Show delete button
}
// Missing server-side authorization on delete endpoint
```

#### ❌ Hardcoded Permission Strings
```csharp
// BAD: Magic strings
if (User.IsInRole("Aeon.Items.Edit")) { }

// GOOD: Constants
if (User.IsInRole(PermissionNames.AeonItemsEdit)) { }
```

#### ❌ Inconsistent Permission Checking
```csharp
// BAD: Different permission checks for same feature
public bool CanEditItems() => User.IsInRole("Items.Edit");
public bool HasItemAccess() => User.IsInRole("Aeon.Items");
```

#### ✅ Recommended Patterns

```csharp
// GOOD: Consistent, layered security
[Authorize(Roles = PermissionNames.AeonItems)]
public class ItemController : BaseController
{
    [Authorize(Roles = PermissionNames.AeonItemsEdit)]
    public JsonResult EditItem(EditItemRequest request)
    {
        // Server-side validation with context
        var validationResult = permissionValidator.ValidateItemEditPermissions(User, request);
        if (!validationResult.IsValid)
        {
            return JsonError(validationResult.ErrorMessage);
        }
        
        return Json(itemService.EditItem(request));
    }
}
```

### Audit and Logging

```csharp
public sealed class PermissionAuditLogger
{
    public void LogPermissionCheck(UserIdentity identity, string permission, bool granted, string resource = null)
    {
        var auditEntry = new PermissionAuditEntry
        {
            UserId = identity.Id,
            UserEmail = identity.Name,
            OperatorId = identity.Operator?.OperatorId,
            Permission = permission,
            Granted = granted,
            Resource = resource,
            Timestamp = DateTime.UtcNow,
            ImpersonatedUserId = identity.ImpersonatedUserId
        };
        
        auditRepository.SaveAuditEntry(auditEntry);
        
        if (!granted)
        {
            logger.LogWarning("Permission denied for {UserEmail} attempting {Permission} on {Resource}", 
                identity.Name, permission, resource);
        }
    }
    
    public void LogPermissionChange(int userId, string permission, bool granted, int changedByUserId)
    {
        var changeEntry = new PermissionChangeAuditEntry
        {
            TargetUserId = userId,
            Permission = permission,
            Granted = granted,
            ChangedByUserId = changedByUserId,
            Timestamp = DateTime.UtcNow
        };
        
        auditRepository.SavePermissionChange(changeEntry);
    }
}
```

---

## Troubleshooting Guide

### Common Permission Issues

#### 1. User Can't Access Feature Despite Having Permission

**Diagnosis:**
```csharp
public class PermissionDiagnostics
{
    public PermissionDiagnosticResult DiagnoseUserAccess(int userId, string permission)
    {
        var result = new PermissionDiagnosticResult();
        var identity = CreateUserIdentity(userId);
        
        // Check direct permission
        result.HasPermission = identity.IsInRole(permission);
        
        // Check permission exists
        result.PermissionExists = permissionRepository.PermissionExists(permission);
        
        // Check user groups
        result.UserGroups = GetUserGroups(userId);
        
        // Check group permissions
        result.GroupPermissions = GetGroupPermissions(result.UserGroups.Select(g => g.GroupId));
        
        // Check package permissions
        result.PackagePermissions = GetPackagePermissions(identity.Operator.OperatorId);
        
        // Check operator context
        result.OperatorContext = new OperatorContextInfo
        {
            OperatorId = identity.Operator.OperatorId,
            IsMultiOperatorCatalog = identity.Operator.IsMultiOperatorCatalog,
            HasAllOperatorsAccess = identity.IsInRole(PermissionNames.AllOperatorsAccess)
        };
        
        return result;
    }
}
```

**Common Solutions:**
- Verify permission exists in database
- Check user is in correct groups
- Verify group has permission assigned
- Check package permissions for operator
- Verify permission cache is not stale

#### 2. Permission Works in Development But Not Production

**Checklist:**
```csharp
public class ProductionPermissionValidator
{
    public ValidationResult ValidateProductionPermissions()
    {
        var issues = new List<string>();
        
        // Check permission constants match database
        var dbPermissions = GetDatabasePermissions();
        var codePermissions = GetPermissionConstants();
        
        var missingInDb = codePermissions.Except(dbPermissions);
        var missingInCode = dbPermissions.Except(codePermissions);
        
        if (missingInDb.Any())
            issues.Add($"Permissions in code but not in DB: {string.Join(", ", missingInDb)}");
            
        if (missingInCode.Any())
            issues.Add($"Permissions in DB but not in code: {string.Join(", ", missingInCode)}");
        
        // Check for inactive permissions
        var inactivePermissions = GetInactivePermissions();
        if (inactivePermissions.Any())
            issues.Add($"Inactive permissions: {string.Join(", ", inactivePermissions)}");
        
        // Check for orphaned group permissions
        var orphanedGroupPermissions = GetOrphanedGroupPermissions();
        if (orphanedGroupPermissions.Any())
            issues.Add($"Orphaned group permissions: {orphanedGroupPermissions.Count}");
        
        return new ValidationResult(issues);
    }
}
```

#### 3. Multi-Operator Permission Issues

**Debug Multi-Operator Access:**
```csharp
public class MultiOperatorPermissionDebugger
{
    public MultiOperatorDebugResult DebugMultiOperatorAccess(UserIdentity identity, string permission)
    {
        return new MultiOperatorDebugResult
        {
            HasAllOperatorsAccess = identity.IsInRole(PermissionNames.AllOperatorsAccess),
            HasMultiOperatorCatalogAccess = identity.IsInRole(PermissionNames.MultiOperatorCatalogAllOperatorsAccess),
            IsMultiOperatorCatalog = identity.Operator.IsMultiOperatorCatalog,
            AggregatedAccessEnabled = identity.MultiOperatorCatalogAllOperatorsAggregatedAccessEnabled,
            
            PermissionCheckResults = new Dictionary<int, bool>
            {
                [identity.Operator.OperatorId] = CheckOperatorPermission(identity, permission, identity.Operator.OperatorId)
                // Add other operator checks as needed
            },
            
            RecommendedAction = DetermineRecommendedAction(identity, permission)
        };
    }
    
    private string DetermineRecommendedAction(UserIdentity identity, string permission)
    {
        if (!identity.IsInRole(permission))
        {
            if (identity.Operator.IsMultiOperatorCatalog)
            {
                return "Check MultiOperatorCatalogAllOperatorsAccess permission";
            }
            else
            {
                return "Check AllOperatorsAccess permission or assign to correct groups";
            }
        }
        
        return "Permission check appears correct";
    }
}
```

#### 4. Permission Cache Issues

**Cache Invalidation:**
```csharp
public class PermissionCacheManager
{
    public void InvalidateUserPermissions(int userId)
    {
        // Clear user-specific cache
        UserPermissionCache.InvalidateUser(userId);
        
        // Clear operator-level cache
        var user = userRepository.GetUser(userId);
        if (user?.OperatorId != null)
        {
            OperatorPermissionCache.InvalidateOperator(user.OperatorId.Value);
        }
        
        // Log cache invalidation
        logger.LogInformation("Invalidated permission cache for user {UserId}", userId);
    }
    
    public void WarmupPermissionCache(int userId)
    {
        var identity = CreateUserIdentity(userId);
        
        // Pre-load permissions for all relevant contexts
        UserPermissionCache.GetUserPermissions(userId, identity.Operator.OperatorId);
        
        if (identity.IsInRole(PermissionNames.AllOperatorsAccess))
        {
            // Pre-load for all operators user has access to
            var operators = GetUserAccessibleOperators(userId);
            foreach (var operatorId in operators)
            {
                UserPermissionCache.GetUserPermissions(userId, operatorId);
            }
        }
    }
}
```

### Performance Optimization

#### Permission Query Optimization

```sql
-- Optimized permission query with proper indexing
CREATE INDEX IX_UserGroup_UserId_GroupId ON UserGroup (UserId, GroupId);
CREATE INDEX IX_GroupPermission_GroupId_PermissionId ON GroupPermission (GroupId, PermissionId);
CREATE INDEX IX_Permission_PermissionKey_IsActive ON Permission (PermissionKey, IsActive) INCLUDE (PermissionId);
CREATE INDEX IX_PackagePermission_PackageId_PermissionId ON PackagePermission (PackageId, PermissionId);

-- Fast permission check query
SELECT DISTINCT p.PermissionKey
FROM Permission p WITH (NOLOCK)
INNER JOIN GroupPermission gp WITH (NOLOCK) ON p.PermissionId = gp.PermissionId
INNER JOIN UserGroup ug WITH (NOLOCK) ON gp.GroupId = ug.GroupId
WHERE ug.UserId = @UserId
    AND p.IsActive = 1
    AND (@OperatorId IS NULL OR p.OperatorId = @OperatorId OR p.OperatorId IS NULL)

UNION ALL

SELECT DISTINCT p.PermissionKey
FROM Permission p WITH (NOLOCK)
INNER JOIN PackagePermission pp WITH (NOLOCK) ON p.PermissionId = pp.PermissionId
INNER JOIN Package pkg WITH (NOLOCK) ON pp.PackageId = pkg.PackageId
WHERE pkg.OperatorId = @OperatorId
    AND p.IsActive = 1;
```

#### Permission Caching Strategy

```csharp
public class OptimizedPermissionCache
{
    private readonly IMemoryCache cache;
    private readonly IDistributedCache distributedCache;
    private static readonly TimeSpan LocalCacheExpiration = TimeSpan.FromMinutes(15);
    private static readonly TimeSpan DistributedCacheExpiration = TimeSpan.FromHours(4);
    
    public async Task<HashSet<string>> GetUserPermissionsAsync(int userId, int? operatorId = null)
    {
        string cacheKey = $"UserPermissions_{userId}_{operatorId}";
        
        // Check local cache first
        if (cache.TryGetValue(cacheKey, out HashSet<string> permissions))
        {
            return permissions;
        }
        
        // Check distributed cache
        var serializedPermissions = await distributedCache.GetStringAsync(cacheKey);
        if (serializedPermissions != null)
        {
            permissions = JsonSerializer.Deserialize<HashSet<string>>(serializedPermissions);
            cache.Set(cacheKey, permissions, LocalCacheExpiration);
            return permissions;
        }
        
        // Load from database
        permissions = await LoadUserPermissionsFromDatabaseAsync(userId, operatorId);
        
        // Cache in both layers
        cache.Set(cacheKey, permissions, LocalCacheExpiration);
        await distributedCache.SetStringAsync(cacheKey, 
            JsonSerializer.Serialize(permissions), 
            new DistributedCacheEntryOptions
            {
                AbsoluteExpirationRelativeToNow = DistributedCacheExpiration
            });
        
        return permissions;
    }
}
```

---

**This completes the comprehensive Cantaloupe Permission System architecture documentation, covering all layers from database schema through backend authorization to frontend UI integration with complete end-to-end permission flow mapping.**

---

*Documentation generated by automated analysis system - Phase 5 of 8 complete*
*Next: Phase 6 - Low-level implementation details and developer guides*
