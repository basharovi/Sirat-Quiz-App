# AEON Permission System Documentation

This document provides a comprehensive overview of how the permission system works in the Cantaloupe AEON platform, including user permissions, groups, bundles, business rules, and UI locations for managing permissions.

---

## Overview

The AEON permission system is a role-based access control (RBAC) system that controls what users can see and do within the application. It uses a hierarchical structure of **Permissions**, **Permission Bundles**, **Groups**, and **Users**.

---

## Core Components

### 1. Permission Data (`PermissionData`)
- **Database Table**: `Permission`
- **Entity**: `Cantaloupe.Data.SeedMasterSchema.Entities.PermissionData`
- **Description**: Individual permissions that define specific access rights
- **Key Properties**:
  - `Id`: Unique permission identifier
  - `Name` (PermissionKey): The permission string (e.g., "Aeon.Access", "machine_editcustomview")
  - `Description`: Human-readable description of what the permission allows
  - `PermissionBundleId`: Links to a permission bundle for organization
  - `Deleted`: Soft delete flag

### 2. Permission Bundles (`PermissionBundle`)
- **Database Table**: `PermissionBundle`
- **Entity**: `Cantaloupe.Data.SeedMasterSchema.Entities.PermissionBundle`
- **Description**: Logical groupings of related permissions
- **Key Properties**:
  - `Id`: Unique bundle identifier
  - `Name`: Bundle name (e.g., "Warehouse Access", "Reporting", "Machine Management")
  - Special bundle: "Unassigned" for permissions not categorized

### 3. Groups (`RoleGroup`)
- **Description**: Collections of permissions assigned to users
- Groups contain multiple permissions through the `GroupPermissionData` relationship
- Users are assigned to groups to inherit all group permissions

### 4. Group Permissions (`GroupPermissionData`)
- **Database Table**: `GroupPermission`
- **Entity**: `Cantaloupe.Data.SeedMasterSchema.Entities.GroupPermissionData`
- **Description**: Links groups to specific permissions (many-to-many relationship)
- **Key Properties**:
  - `GroupId`: Reference to the group
  - `PermissionDataId`: Reference to the permission
  - `CreatedByUserId`: User who granted the permission
  - `Deleted`: Soft delete flag for permission revocation

---

## How Permissions Are Handled

### Permission Checking Mechanism

1. **Controller Level**: Uses `[Authorize(Roles = "PermissionName")]` attributes
   ```csharp
   [Authorize(Roles = PermissionNames.AeonHomePage)]
   public class HomeController : Controller
   ```

2. **Code Level**: Uses `User.IsInRole("PermissionName")` or `principal.IsInRole("PermissionName")`
   ```csharp
   if (User.IsInRole(PermissionNames.AeonLocationCreate))
   {
       // User has permission to create locations
   }
   ```

3. **UI Level**: Conditional rendering based on permissions
   ```csharp
   HasAccessToLocationCreation: User.IsInRole(PermissionNames.AeonLocationCreate) && 
                                User.IsInRole(PermissionNames.AeonLocationEditPage)
   ```

### Permission Name Constants
All permission names are defined in `Cantaloupe.Seed.Security.PermissionNames` class:
- Over 500+ permission constants
- Examples:
  - `AeonAccess`: Basic AEON access
  - `AeonLocationCreate`: Can create locations
  - `AeonMachineEditPage`: Can edit machine details
  - `WarehouseAccess`: Can access warehouse features
  - `Delivery`: Can access delivery features

### AeonUserPermissionManager
- **Class**: `Cantaloupe.Seed.Aeon.Website.AeonUserPermissionManager`
- **Purpose**: Centralized permission checking for UI and business logic
- **Usage**: Provides business-friendly permission methods
- **Examples**:
  ```csharp
  AeonUserPermissionManager.Current.AllowSetupPageRoutesSection()
  AeonUserPermissionManager.Current.AllowMachinePageEditCustomView()
  AeonUserPermissionManager.Current.AllowManagementCode()
  ```

---

## How User Permissions Are Set

### 1. Through Groups (Primary Method)
- Users are assigned to one or more groups
- Groups contain collections of permissions
- Users inherit all permissions from their assigned groups
- Managed through the User Management UI

### 2. Database Relationships
```
User → UserRoleGroup → RoleGroup → GroupPermissionData → PermissionData
```

### 3. Permission Assignment Process
1. **Create/Edit Group**: Admin creates groups with specific permissions
2. **Assign Permissions to Group**: Select which permissions the group should have
3. **Assign Users to Groups**: Add users to appropriate groups
4. **Inheritance**: Users automatically get all permissions from their groups

---

## Group Permissions and Permission Bundles

### Permission Bundles Organization
Permission bundles logically group related permissions:
- **Setup & Configuration**: Item management, location setup, machine configuration
- **Warehouse Operations**: Inventory, transfers, receiving
- **Reporting & Analytics**: Sales reports, operational dashboards
- **Financial**: Commission plans, billing, tax management
- **Administrative**: User management, system configuration

### Group Management
- **Business Rule**: Groups are operator-specific (each operator has their own groups)
- **Flexibility**: One user can belong to multiple groups
- **Permission Accumulation**: Users get ALL permissions from ALL their groups (additive)
- **Soft Deletion**: Permissions can be revoked without permanent deletion

### Code Implementation
```csharp
// Setting group permissions (UserDataManager.cs)
internal void SetGroupPermissions(ISeedMasterDataAccess dataAccess, int groupId, 
                                  IEnumerable<int> selectedPermissionIds)
{
    // Remove existing permissions
    var existingPermissions = dataAccess.GroupPermissionDataTable.Query
        .Where(gp => gp.GroupId == groupId && !gp.Deleted);
    dataAccess.GroupPermissionDataTable.Delete(existingPermissions);
    
    // Add new permissions
    foreach (var permissionId in selectedPermissionIds)
    {
        dataAccess.GroupPermissionDataTable.Insert(new GroupPermissionData
        {
            GroupId = groupId,
            PermissionDataId = permissionId,
            CreatedByUserId = currentUserId
        });
    }
}
```

---

## Business Rules

### 1. Operator Isolation
- Each operator has their own set of users, groups, and permissions
- Permissions cannot be shared between operators
- SeedMaster schema manages cross-operator permissions

### 2. Hierarchical Permissions
- Some permissions require other permissions to be meaningful
- Example: `AeonLocationCreate` requires `AeonLocationEditPage` to be useful
- Business logic enforces these relationships in the UI

### 3. Permission Inheritance
- Users inherit permissions from ALL assigned groups
- No permission conflicts - if any group grants permission, user has it
- Soft deletion allows permission history tracking

### 4. Special Permission Types
- **Management Code Permissions**: Special high-level access permissions
- **Page Access vs. Action Permissions**: Different permissions for viewing vs. modifying
- **Feature Bundles**: Related permissions often granted together

### 5. Default Permissions
- New operators may get default permission sets
- System-level permissions for core functionality
- Special permissions for integration and API access

---

## UI Locations for Setting Permissions

### 1. Primary Location: Setup → Users Tab
- **Path**: Main AEON interface → Setup → Users tab
- **File**: `Websites/Seed.Aeon/SetupFeatures/SetupFeature/Setup.aspx`
- **Control**: `UserManager.ascx`
- **Functionality**:
  - View all users and groups
  - Create/edit/delete users
  - Manage group assignments
  - Set user-specific settings

### 2. Access Group Management
- **Control**: `AccessGroup.ascx`
- **Functionality**:
  - View group details (name, description, user count)
  - Manage group permissions
  - View users assigned to group
  - Permission checkboxes organized by bundle

### 3. User Detail Pages
- **Controller**: `UserController.cs` (in UserFeature)
- **Views**: User creation and editing forms
- **Functionality**:
  - Individual user settings
  - Group assignment
  - Role-specific configurations
  - Filter assignments

### 4. SeedRoot (System Level)
- **Path**: SeedRoot interface → Security Features → Permission List
- **Controller**: `PermissionListController.cs`
- **Functionality**:
  - System-wide permission management
  - Create new permissions
  - Manage permission bundles
  - Cross-operator permission settings

---

## Permission Categories (Examples)

### Core Access Permissions
- `AeonAccess`: Basic AEON platform access
- `Administrators`: Full administrative access
- `SeedTechAccess`: Technical support access

### Feature-Specific Permissions
- **Machine Management**: `AeonMachineEditPage`, `AeonMachineCreate`, `machine_editcustomview`
- **Location Management**: `AeonLocationCreate`, `AeonLocationEditPage`, `AeonLocationDelete`
- **Financial**: `AeonCommissionPlansPage`, `AeonTaxGeneratePage`, `AeonCashInput`
- **Warehouse**: `WarehouseAccess`, `WarehouseMachineSettings`, `AeonWarehouseSupervisor`
- **Delivery**: `Delivery`, `DeliveryManage`, `AeonDeliveryPricingPlanDetailPage`

### UI Control Permissions
- `machine_extendedfiltering`: Advanced filtering options
- `report_extendedfiltering`: Extended reporting filters
- `schedule_multischeduleperday`: Multiple schedules per day feature
- `merchandisingWizard`: Access to merchandising wizard

---

## Developer Guidelines

### 1. Adding New Permissions
1. Add permission constant to `PermissionNames.cs`
2. Create permission entry in database via SeedRoot
3. Assign to appropriate permission bundle
4. Add authorization attributes to controllers/actions
5. Update UI conditional rendering
6. Test permission inheritance and group assignments

### 2. Permission Checking Best Practices
- Use permission constants, never hardcode permission strings
- Check permissions at controller level for security
- Use UI conditional rendering for better user experience
- Consider permission combinations for complex features
- Document permission requirements in code comments

### 3. Group and Bundle Organization
- Group related permissions logically
- Use descriptive permission names
- Consider permission hierarchy and dependencies
- Plan for future feature additions
- Maintain permission bundle organization

---

## Common Permission Patterns

### Page Access + Action Permissions
```csharp
// User needs both page access AND specific action permission
HasAccess = User.IsInRole(PermissionNames.AeonLocationEditPage) && 
            User.IsInRole(PermissionNames.AeonLocationCreate);
```

### Feature Toggle Permissions
```csharp
// UI elements shown/hidden based on permission
<% if (User.IsInRole(PermissionNames.Delivery)) { %>
    <!-- Delivery-specific UI -->
<% } %>
```

### Permission Manager Pattern
```csharp
// Centralized permission logic
public static bool HasAccessToInvoiceOnly => 
    Thread.CurrentPrincipal.IsInRole(PermissionNames.Delivery);
```

---

## Troubleshooting Permission Issues

### Common Problems
1. **User can't access feature**: Check group assignments and permission inheritance
2. **Permission not working**: Verify permission name spelling and constants
3. **UI element not showing**: Check conditional rendering logic
4. **Authorization failures**: Verify controller-level authorize attributes

### Debugging Tools
- Database queries to check group assignments
- Permission inheritance traces
- UI permission debugging in browser
- Server-side permission logging

---

*This document provides a comprehensive overview of the AEON permission system. For specific implementation details, refer to the source code in the mentioned classes and files.*
