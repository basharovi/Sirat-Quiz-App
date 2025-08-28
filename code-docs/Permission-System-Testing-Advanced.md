# Cantaloupe Permission System - Testing & Advanced Scenarios

*Continuation of implementation guide covering testing, advanced scenarios, and troubleshooting*

---

## Table of Contents

1. [Testing Permission Logic](#testing-permission-logic)
2. [Advanced Permission Scenarios](#advanced-permission-scenarios)
3. [Performance Optimization](#performance-optimization)
4. [Debugging and Troubleshooting](#debugging-and-troubleshooting)
5. [Migration and Deployment](#migration-and-deployment)

---

## Testing Permission Logic

### Unit Testing Controllers

```csharp
// File: Tests/Controllers/ItemControllerTests.cs
[TestClass]
public class ItemControllerTests
{
    private ItemController controller;
    private Mock<IItemService> mockItemService;
    private Mock<IPrincipal> mockPrincipal;
    private Mock<IUserIdentity> mockIdentity;

    [TestInitialize]
    public void Setup()
    {
        mockItemService = new Mock<IItemService>();
        mockPrincipal = new Mock<IPrincipal>();
        mockIdentity = new Mock<IUserIdentity>();
        
        controller = new ItemController(mockItemService.Object);
        controller.ControllerContext = new ControllerContext();
        controller.ControllerContext.HttpContext = new DefaultHttpContext();
        controller.ControllerContext.HttpContext.User = mockPrincipal.Object;
    }

    [TestMethod]
    public void LoadInitialData_WithEditPermission_ReturnsCanEditTrue()
    {
        // Arrange
        mockPrincipal.Setup(x => x.IsInRole(PermissionNames.AeonItemsEdit)).Returns(true);
        mockPrincipal.Setup(x => x.IsInRole(PermissionNames.ItemFinanceCategories)).Returns(false);

        // Act
        var result = controller.LoadInitialData() as JsonResult;
        var response = result.Value as LoadInitialDataResponse;

        // Assert
        Assert.IsTrue(response.CanEdit);
        Assert.IsFalse(response.CanViewFinancialData);
    }

    [TestMethod]
    public void SaveItem_WithoutEditPermission_ReturnsUnauthorized()
    {
        // Arrange
        mockPrincipal.Setup(x => x.IsInRole(PermissionNames.AeonItemsEdit)).Returns(false);
        var request = new SaveItemRequest { Name = "Test Item" };

        // Act & Assert
        Assert.ThrowsException<UnauthorizedAccessException>(() => controller.SaveItem(request));
    }

    [TestMethod]
    public void SaveItem_WithFinancialDataWithoutPermission_ReturnsError()
    {
        // Arrange
        mockPrincipal.Setup(x => x.IsInRole(PermissionNames.AeonItemsEdit)).Returns(true);
        mockPrincipal.Setup(x => x.IsInRole(PermissionNames.ItemFinanceCategories)).Returns(false);
        
        var request = new SaveItemRequest 
        { 
            Name = "Test Item",
            HasFinancialChanges = true,
            UnitCost = 10.50m
        };

        // Act
        var result = controller.SaveItem(request) as JsonResult;
        var response = result.Value as ErrorResponse;

        // Assert
        Assert.IsNotNull(response);
        Assert.IsTrue(response.Error.Contains("financial data"));
    }

    [TestMethod]
    public void SaveItem_WithAllPermissions_Succeeds()
    {
        // Arrange
        mockPrincipal.Setup(x => x.IsInRole(PermissionNames.AeonItemsEdit)).Returns(true);
        mockPrincipal.Setup(x => x.IsInRole(PermissionNames.ItemFinanceCategories)).Returns(true);
        mockPrincipal.Setup(x => x.IsInRole(PermissionNames.ItemInventoryEdit)).Returns(true);
        
        mockItemService.Setup(x => x.SaveItem(It.IsAny<SaveItemRequest>()))
            .Returns(new SaveItemResponse { Success = true, ItemId = 123 });
        
        var request = new SaveItemRequest 
        { 
            Name = "Test Item",
            HasFinancialChanges = true,
            HasInventoryChanges = true,
            UnitCost = 10.50m,
            ParLevel = 100
        };

        // Act
        var result = controller.SaveItem(request) as JsonResult;
        var response = result.Value as SaveItemResponse;

        // Assert
        Assert.IsNotNull(response);
        Assert.IsTrue(response.Success);
        Assert.AreEqual(123, response.ItemId);
        mockItemService.Verify(x => x.SaveItem(request), Times.Once);
    }
}
```

### Integration Testing with Database

```csharp
// File: Tests/Integration/PermissionIntegrationTests.cs
[TestClass]
public class PermissionIntegrationTests : BaseDatabaseTest
{
    private Repository repository;
    private UserIdentity testUserIdentity;

    [TestInitialize]
    public void Setup()
    {
        repository = new Repository();
        testUserIdentity = CreateTestUserWithPermissions(new[]
        {
            PermissionNames.AeonItems,
            PermissionNames.AeonItemsEdit
        });
    }

    [TestMethod]
    public void UserIdentity_IsInRole_WithAssignedPermission_ReturnsTrue()
    {
        // Act
        var hasPermission = testUserIdentity.IsInRole(PermissionNames.AeonItems);

        // Assert
        Assert.IsTrue(hasPermission);
    }

    [TestMethod]
    public void UserIdentity_IsInRole_WithoutAssignedPermission_ReturnsFalse()
    {
        // Act
        var hasPermission = testUserIdentity.IsInRole(PermissionNames.AeonItemsDelete);

        // Assert
        Assert.IsFalse(hasPermission);
    }

    [TestMethod]
    public void PermissionInheritance_ChildPermission_InheritsParentGroupAssignments()
    {
        // Arrange
        var parentPermissionId = CreatePermission("Test.Parent", "Parent Permission");
        var childPermissionId = CreatePermission("Test.Child", "Child Permission", parentPermissionId);
        var groupId = CreateGroup("Test Group");
        
        // Assign parent permission to group
        AssignPermissionToGroup(groupId, parentPermissionId);
        
        // Execute inheritance
        ExecutePermissionInheritance(parentPermissionId, childPermissionId);
        
        // Create user and assign to group
        var userId = CreateUser("test@example.com");
        AssignUserToGroup(userId, groupId);
        
        var userIdentity = CreateUserIdentity(userId);

        // Act & Assert
        Assert.IsTrue(userIdentity.IsInRole("Test.Parent"));
        Assert.IsTrue(userIdentity.IsInRole("Test.Child"));
    }

    [TestMethod]
    public void MultiOperatorPermissions_AllOperatorsAccess_AccessesAllOperatorData()
    {
        // Arrange
        var userId = CreateUser("multiop@example.com");
        AssignPermissionToUser(userId, PermissionNames.AllOperatorsAccess);
        AssignPermissionToUser(userId, PermissionNames.AeonItems);
        
        var operator1Id = CreateOperator("Operator 1");
        var operator2Id = CreateOperator("Operator 2");
        
        var userIdentity = CreateUserIdentity(userId, operator1Id);

        // Act - Check access to other operator's data
        var canAccessOp1 = CanAccessOperatorData(userIdentity, operator1Id);
        var canAccessOp2 = CanAccessOperatorData(userIdentity, operator2Id);

        // Assert
        Assert.IsTrue(canAccessOp1);
        Assert.IsTrue(canAccessOp2);
    }

    [TestMethod]
    public void PackagePermissions_OperatorSpecific_OnlyAccessibleToCorrectOperator()
    {
        // Arrange
        var operator1Id = CreateOperator("Operator 1");
        var operator2Id = CreateOperator("Operator 2");
        
        var package1Id = CreatePackage("Package 1", operator1Id);
        var package2Id = CreatePackage("Package 2", operator2Id);
        
        var permissionId = CreatePermission("Test.Permission", "Test Permission");
        
        // Assign permission to operator 1's package only
        AssignPermissionToPackage(package1Id, permissionId);
        
        var user1Id = CreateUser("user1@example.com");
        var user2Id = CreateUser("user2@example.com");
        
        var user1Identity = CreateUserIdentity(user1Id, operator1Id);
        var user2Identity = CreateUserIdentity(user2Id, operator2Id);

        // Act
        var user1HasPermission = user1Identity.IsInRole("Test.Permission");
        var user2HasPermission = user2Identity.IsInRole("Test.Permission");

        // Assert
        Assert.IsTrue(user1HasPermission);
        Assert.IsFalse(user2HasPermission);
    }

    private UserIdentity CreateTestUserWithPermissions(string[] permissions)
    {
        var userId = CreateUser("test@example.com");
        var operatorId = CreateOperator("Test Operator");
        var groupId = CreateGroup("Test Group");
        
        // Assign user to group
        AssignUserToGroup(userId, groupId);
        
        // Assign permissions to group
        foreach (var permission in permissions)
        {
            var permissionId = GetOrCreatePermission(permission);
            AssignPermissionToGroup(groupId, permissionId);
        }
        
        return CreateUserIdentity(userId, operatorId);
    }
}
```

### Frontend Permission Testing

```typescript
// File: tests/composables/usePermissions.test.ts
import { describe, it, expect } from 'vitest';
import { ref } from 'vue';
import { usePermissions } from '../../src/composables/usePermissions';

describe('usePermissions', () => {
  it('should return true for granted permissions', () => {
    const initialData = ref({
      permissions: {
        'CanEdit': true,
        'CanDelete': false
      }
    });

    const { hasPermission } = usePermissions(initialData);

    expect(hasPermission('CanEdit')).toBe(true);
    expect(hasPermission('CanDelete')).toBe(false);
  });

  it('should return false for missing permissions', () => {
    const initialData = ref({
      permissions: {
        'CanEdit': true
      }
    });

    const { hasPermission } = usePermissions(initialData);

    expect(hasPermission('NonExistentPermission')).toBe(false);
  });

  it('should check any permission correctly', () => {
    const initialData = ref({
      permissions: {
        'CanEdit': true,
        'CanDelete': false,
        'CanView': false
      }
    });

    const { hasAnyPermission } = usePermissions(initialData);

    expect(hasAnyPermission(['CanEdit', 'CanDelete'])).toBe(true);
    expect(hasAnyPermission(['CanDelete', 'CanView'])).toBe(false);
  });

  it('should check all permissions correctly', () => {
    const initialData = ref({
      permissions: {
        'CanEdit': true,
        'CanDelete': true,
        'CanView': false
      }
    });

    const { hasAllPermissions } = usePermissions(initialData);

    expect(hasAllPermissions(['CanEdit', 'CanDelete'])).toBe(true);
    expect(hasAllPermissions(['CanEdit', 'CanView'])).toBe(false);
  });
});
```

```typescript
// File: tests/components/PermissionGate.test.ts
import { describe, it, expect } from 'vitest';
import { mount } from '@vue/test-utils';
import PermissionGate from '../../src/components/PermissionGate.vue';

describe('PermissionGate', () => {
  it('should show content when permission is granted', () => {
    const wrapper = mount(PermissionGate, {
      props: {
        permission: 'CanEdit',
        initialData: {
          permissions: {
            'CanEdit': true
          }
        }
      },
      slots: {
        default: '<div>Edit Content</div>'
      }
    });

    expect(wrapper.text()).toContain('Edit Content');
  });

  it('should hide content when permission is denied', () => {
    const wrapper = mount(PermissionGate, {
      props: {
        permission: 'CanEdit',
        initialData: {
          permissions: {
            'CanEdit': false
          }
        }
      },
      slots: {
        default: '<div>Edit Content</div>'
      }
    });

    expect(wrapper.text()).not.toContain('Edit Content');
  });

  it('should show denied message when configured', () => {
    const wrapper = mount(PermissionGate, {
      props: {
        permission: 'CanEdit',
        initialData: {
          permissions: {
            'CanEdit': false
          }
        },
        showDenied: true,
        deniedMessage: 'Access denied for editing'
      },
      slots: {
        default: '<div>Edit Content</div>'
      }
    });

    expect(wrapper.text()).toContain('Access denied for editing');
    expect(wrapper.text()).not.toContain('Edit Content');
  });

  it('should handle multiple permissions with requireAll=true', () => {
    const wrapper = mount(PermissionGate, {
      props: {
        permissions: ['CanEdit', 'CanDelete'],
        requireAll: true,
        initialData: {
          permissions: {
            'CanEdit': true,
            'CanDelete': false
          }
        }
      },
      slots: {
        default: '<div>Content</div>'
      }
    });

    expect(wrapper.text()).not.toContain('Content');
  });

  it('should handle multiple permissions with requireAll=false', () => {
    const wrapper = mount(PermissionGate, {
      props: {
        permissions: ['CanEdit', 'CanDelete'],
        requireAll: false,
        initialData: {
          permissions: {
            'CanEdit': true,
            'CanDelete': false
          }
        }
      },
      slots: {
        default: '<div>Content</div>'
      }
    });

    expect(wrapper.text()).toContain('Content');
  });
});
```

---

## Advanced Permission Scenarios

### Dynamic Permission Evaluation

```csharp
// File: Services/DynamicPermissionEvaluator.cs
public class DynamicPermissionEvaluator
{
    public bool EvaluateContextualPermission(UserIdentity identity, string basePermission, PermissionContext context)
    {
        // Base permission check
        if (!identity.IsInRole(basePermission))
            return false;

        // Apply contextual rules
        foreach (var rule in GetContextualRules(basePermission))
        {
            if (!rule.Evaluate(identity, context))
                return false;
        }

        return true;
    }

    public bool CanEditMachineInContext(UserIdentity identity, MachineEditContext context)
    {
        // Base machine edit permission
        if (!identity.IsInRole(PermissionNames.AeonMachinesEdit))
            return false;

        // Deployed machine additional check
        if (context.Machine.IsDeployed && !identity.IsInRole(PermissionNames.AeonEditMachineDeployed))
            return false;

        // Location change check
        if (context.IsLocationChange && !identity.IsInRole(PermissionNames.AeonEditMachineLocation))
            return false;

        // Route change check
        if (context.IsRouteChange)
        {
            if (!PermissionNames.SchedulingPermissionNames.Any(identity.IsInRole))
                return false;
        }

        // Operator boundary check
        if (!CanAccessOperatorData(identity, context.Machine.OperatorId))
            return false;

        // Time-based restrictions
        if (context.Machine.IsInOperation && !identity.IsInRole(PermissionNames.EditOperationalMachine))
            return false;

        return true;
    }

    public bool CanAccessFinancialDataInDateRange(UserIdentity identity, DateTime startDate, DateTime endDate)
    {
        // Base financial access permission
        if (!identity.IsInRole(PermissionNames.FinancialDataAccess))
            return false;

        // Current month - always allowed with base permission
        if (startDate >= DateTime.Now.Date.AddDays(-DateTime.Now.Day + 1))
            return true;

        // Historical data requires additional permission
        if (startDate < DateTime.Now.Date.AddMonths(-1))
        {
            if (!identity.IsInRole(PermissionNames.HistoricalFinancialDataAccess))
                return false;
        }

        // Date range span restrictions
        var dateSpan = endDate - startDate;
        if (dateSpan > TimeSpan.FromDays(365) && !identity.IsInRole(PermissionNames.ExtendedDateRangeAccess))
            return false;

        return true;
    }

    private bool CanAccessOperatorData(UserIdentity identity, int targetOperatorId)
    {
        // User's own operator
        if (identity.Operator.OperatorId == targetOperatorId)
            return true;

        // All operators access
        if (identity.IsInRole(PermissionNames.AllOperatorsAccess))
            return true;

        // Multi-operator catalog access
        if (identity.Operator.IsMultiOperatorCatalog && 
            identity.IsInRole(PermissionNames.MultiOperatorCatalogAllOperatorsAccess))
        {
            // Check if target operator is in same catalog
            return IsOperatorInSameCatalog(identity.Operator.CatalogId, targetOperatorId);
        }

        return false;
    }

    private IList<IPermissionRule> GetContextualRules(string basePermission)
    {
        return permissionRuleRepository.GetRulesForPermission(basePermission);
    }
}

public class PermissionContext
{
    public int? OperatorId { get; set; }
    public DateTime? EffectiveDate { get; set; }
    public string? ResourceType { get; set; }
    public int? ResourceId { get; set; }
    public Dictionary<string, object> AdditionalData { get; set; } = new();
}

public class MachineEditContext : PermissionContext
{
    public MachineRow Machine { get; set; }
    public bool IsLocationChange { get; set; }
    public bool IsRouteChange { get; set; }
    public bool IsStatusChange { get; set; }
}

public interface IPermissionRule
{
    string RuleName { get; }
    bool Evaluate(UserIdentity identity, PermissionContext context);
}

public class TimeBasedPermissionRule : IPermissionRule
{
    public string RuleName => "TimeBasedAccess";

    public bool Evaluate(UserIdentity identity, PermissionContext context)
    {
        if (!context.EffectiveDate.HasValue)
            return true;

        var effectiveDate = context.EffectiveDate.Value;
        var currentTime = DateTime.Now;

        // Business hours restriction (8 AM - 6 PM)
        if (effectiveDate.Hour < 8 || effectiveDate.Hour >= 18)
        {
            return identity.IsInRole(PermissionNames.AfterHoursAccess);
        }

        // Weekend restriction
        if (effectiveDate.DayOfWeek == DayOfWeek.Saturday || effectiveDate.DayOfWeek == DayOfWeek.Sunday)
        {
            return identity.IsInRole(PermissionNames.WeekendAccess);
        }

        return true;
    }
}
```

### Hierarchical Permission Management

```csharp
// File: Services/HierarchicalPermissionManager.cs
public class HierarchicalPermissionManager
{
    public void CreatePermissionHierarchy(string rootPermission, PermissionHierarchyNode[] children)
    {
        var rootPermissionId = GetOrCreatePermission(rootPermission);
        
        foreach (var child in children)
        {
            CreatePermissionNode(rootPermissionId, child);
        }
    }

    private void CreatePermissionNode(int parentPermissionId, PermissionHierarchyNode node)
    {
        // Create the permission
        var permissionId = Repository.Execute(@"
            INSERT Permission (PermissionKey, PermissionDescription, ParentPermissionId)
            VALUES (@PermissionKey, @Description, @ParentId);
            SELECT SCOPE_IDENTITY();")
            .AddParameter("@PermissionKey", node.PermissionKey)
            .AddParameter("@Description", node.Description)
            .AddParameter("@ParentId", parentPermissionId)
            .LoadScalar<int>();

        // Inherit parent's assignments
        InheritParentAssignments(parentPermissionId, permissionId);

        // Create children recursively
        foreach (var child in node.Children)
        {
            CreatePermissionNode(permissionId, child);
        }
    }

    private void InheritParentAssignments(int parentPermissionId, int childPermissionId)
    {
        // Inherit group assignments
        Repository.Execute(@"
            INSERT GroupPermission (GroupId, PermissionId)
            SELECT GroupId, @ChildPermissionId
            FROM GroupPermission
            WHERE PermissionId = @ParentPermissionId")
            .AddParameter("@ParentPermissionId", parentPermissionId)
            .AddParameter("@ChildPermissionId", childPermissionId);

        // Inherit package assignments
        Repository.Execute(@"
            INSERT PackagePermission (PackageId, PermissionId)
            SELECT PackageId, @ChildPermissionId
            FROM PackagePermission
            WHERE PermissionId = @ParentPermissionId")
            .AddParameter("@ParentPermissionId", parentPermissionId)
            .AddParameter("@ChildPermissionId", childPermissionId);
    }

    public void PropagatePermissionChanges(int permissionId, bool isGranted)
    {
        if (isGranted)
        {
            // When granting permission, also grant all parent permissions
            GrantParentPermissions(permissionId);
        }
        else
        {
            // When revoking permission, also revoke all child permissions
            RevokeChildPermissions(permissionId);
        }
    }

    private void GrantParentPermissions(int permissionId)
    {
        var parentPermissionIds = GetParentPermissionIds(permissionId);
        
        foreach (var parentId in parentPermissionIds)
        {
            // Grant parent permission to all groups that have the child permission
            Repository.Execute(@"
                INSERT GroupPermission (GroupId, PermissionId)
                SELECT DISTINCT gp.GroupId, @ParentPermissionId
                FROM GroupPermission gp
                WHERE gp.PermissionId = @ChildPermissionId
                AND NOT EXISTS (
                    SELECT 1 FROM GroupPermission gp2 
                    WHERE gp2.GroupId = gp.GroupId 
                    AND gp2.PermissionId = @ParentPermissionId)")
                .AddParameter("@ParentPermissionId", parentId)
                .AddParameter("@ChildPermissionId", permissionId);
        }
    }

    private void RevokeChildPermissions(int permissionId)
    {
        var childPermissionIds = GetChildPermissionIds(permissionId);
        
        foreach (var childId in childPermissionIds)
        {
            // Revoke child permission from all groups that no longer have parent
            Repository.Execute(@"
                DELETE gp FROM GroupPermission gp
                WHERE gp.PermissionId = @ChildPermissionId
                AND NOT EXISTS (
                    SELECT 1 FROM GroupPermission gp2 
                    WHERE gp2.GroupId = gp.GroupId 
                    AND gp2.PermissionId = @ParentPermissionId)")
                .AddParameter("@ChildPermissionId", childId)
                .AddParameter("@ParentPermissionId", permissionId);
        }
    }
}

public class PermissionHierarchyNode
{
    public string PermissionKey { get; set; }
    public string Description { get; set; }
    public PermissionHierarchyNode[] Children { get; set; } = Array.Empty<PermissionHierarchyNode>();
}

// Usage example:
var itemsHierarchy = new PermissionHierarchyNode
{
    PermissionKey = "Items",
    Description = "Access to Items module",
    Children = new[]
    {
        new PermissionHierarchyNode
        {
            PermissionKey = "Items.View",
            Description = "View Items",
            Children = new[]
            {
                new PermissionHierarchyNode { PermissionKey = "Items.View.Basic", Description = "View Basic Item Info" },
                new PermissionHierarchyNode { PermissionKey = "Items.View.Financial", Description = "View Item Financial Data" },
                new PermissionHierarchyNode { PermissionKey = "Items.View.Inventory", Description = "View Item Inventory Data" }
            }
        },
        new PermissionHierarchyNode
        {
            PermissionKey = "Items.Edit",
            Description = "Edit Items",
            Children = new[]
            {
                new PermissionHierarchyNode { PermissionKey = "Items.Edit.Basic", Description = "Edit Basic Item Info" },
                new PermissionHierarchyNode { PermissionKey = "Items.Edit.Financial", Description = "Edit Item Financial Data" },
                new PermissionHierarchyNode { PermissionKey = "Items.Edit.Inventory", Description = "Edit Item Inventory Data" }
            }
        }
    }
};
```

### Role-Based Permission Templates

```csharp
// File: Services/PermissionTemplateManager.cs
public class PermissionTemplateManager
{
    public void CreateRoleTemplate(string roleName, string[] permissions)
    {
        // Create role group
        var groupId = Repository.Execute(@"
            INSERT [Group] (GroupName, GroupDescription, IsRoleTemplate)
            VALUES (@RoleName, @Description, 1);
            SELECT SCOPE_IDENTITY();")
            .AddParameter("@RoleName", roleName)
            .AddParameter("@Description", $"Role template for {roleName}")
            .LoadScalar<int>();

        // Assign permissions to role
        foreach (var permission in permissions)
        {
            var permissionId = GetPermissionId(permission);
            if (permissionId.HasValue)
            {
                AssignPermissionToGroup(groupId, permissionId.Value);
            }
        }
    }

    public void ApplyRoleTemplateToUser(int userId, string roleName)
    {
        var roleGroupId = Repository.Execute(@"
            SELECT GroupId FROM [Group] 
            WHERE GroupName = @RoleName AND IsRoleTemplate = 1")
            .AddParameter("@RoleName", roleName)
            .LoadScalar<int?>();

        if (roleGroupId.HasValue)
        {
            AssignUserToGroup(userId, roleGroupId.Value);
        }
    }

    public void CreatePredefinedRoles()
    {
        // Administrator role
        CreateRoleTemplate("Administrator", new[]
        {
            PermissionNames.SeedRootAccess,
            PermissionNames.AllOperatorsAccess,
            PermissionNames.AeonAccess,
            PermissionNames.UserManagement,
            PermissionNames.SystemConfiguration
        });

        // Operations Manager role
        CreateRoleTemplate("Operations Manager", new[]
        {
            PermissionNames.AeonAccess,
            PermissionNames.AeonMachinesPage,
            PermissionNames.AeonLocationEditPage,
            PermissionNames.AeonSchedulingPage,
            PermissionNames.AeonInventoryPage
        });

        // Financial Analyst role
        CreateRoleTemplate("Financial Analyst", new[]
        {
            PermissionNames.AeonAccess,
            PermissionNames.FinancialDataAccess,
            PermissionNames.HistoricalFinancialDataAccess,
            PermissionNames.FinancialReports,
            PermissionNames.ItemFinanceCategories
        });

        // Route Driver role
        CreateRoleTemplate("Route Driver", new[]
        {
            PermissionNames.SeedMobileAccess,
            PermissionNames.Delivery,
            PermissionNames.InventoryTransactions,
            PermissionNames.ServiceTicketCreate
        });

        // Customer Service role
        CreateRoleTemplate("Customer Service", new[]
        {
            PermissionNames.AeonAccess,
            PermissionNames.CustomerManagement,
            PermissionNames.ServiceTicketView,
            PermissionNames.ServiceTicketCreate,
            PermissionNames.AeonMachinesPage
        });
    }
}
```

---

## Performance Optimization

### Permission Caching Strategies

```csharp
// File: Services/OptimizedPermissionCache.cs
public class OptimizedPermissionCache
{
    private readonly IMemoryCache localCache;
    private readonly IDistributedCache distributedCache;
    private readonly ILogger<OptimizedPermissionCache> logger;

    private static readonly TimeSpan LocalCacheExpiration = TimeSpan.FromMinutes(15);
    private static readonly TimeSpan DistributedCacheExpiration = TimeSpan.FromHours(4);

    public async Task<PermissionSet> GetUserPermissionsAsync(int userId, int? operatorId = null)
    {
        string cacheKey = CreateCacheKey(userId, operatorId);
        
        // Try local cache first
        if (localCache.TryGetValue(cacheKey, out PermissionSet cachedPermissions))
        {
            return cachedPermissions;
        }

        // Try distributed cache
        var serializedPermissions = await distributedCache.GetStringAsync(cacheKey);
        if (serializedPermissions != null)
        {
            var permissions = JsonSerializer.Deserialize<PermissionSet>(serializedPermissions);
            localCache.Set(cacheKey, permissions, LocalCacheExpiration);
            return permissions;
        }

        // Load from database
        permissions = await LoadPermissionsFromDatabaseAsync(userId, operatorId);
        
        // Cache in both layers
        await CachePermissions(cacheKey, permissions);
        
        return permissions;
    }

    public async Task InvalidateUserCacheAsync(int userId)
    {
        // Get all possible cache keys for user
        var cacheKeys = await GetUserCacheKeysAsync(userId);
        
        // Remove from local cache
        foreach (var key in cacheKeys)
        {
            localCache.Remove(key);
        }

        // Remove from distributed cache
        var tasks = cacheKeys.Select(key => distributedCache.RemoveAsync(key));
        await Task.WhenAll(tasks);
        
        logger.LogInformation("Invalidated permission cache for user {UserId}", userId);
    }

    public async Task WarmupCacheAsync(int userId)
    {
        var userOperators = await GetUserOperatorsAsync(userId);
        
        // Pre-load permissions for all relevant contexts
        var tasks = new List<Task>();
        
        foreach (var operatorId in userOperators)
        {
            tasks.Add(GetUserPermissionsAsync(userId, operatorId));
        }
        
        // Also load without operator context
        tasks.Add(GetUserPermissionsAsync(userId, null));
        
        await Task.WhenAll(tasks);
        
        logger.LogInformation("Warmed up permission cache for user {UserId}", userId);
    }

    private async Task<PermissionSet> LoadPermissionsFromDatabaseAsync(int userId, int? operatorId)
    {
        using var repository = new Repository();
        
        // Optimized query with proper indexing
        var permissions = await repository.CreateDataQuery(@"
            SELECT DISTINCT p.PermissionKey, p.PermissionDescription
            FROM Permission p WITH (NOLOCK)
            INNER JOIN GroupPermission gp WITH (NOLOCK) ON p.PermissionId = gp.PermissionId
            INNER JOIN UserGroup ug WITH (NOLOCK) ON gp.GroupId = ug.GroupId
            WHERE ug.UserId = @UserId
                AND p.IsActive = 1
                AND (@OperatorId IS NULL OR p.OperatorId = @OperatorId OR p.OperatorId IS NULL)
            
            UNION
            
            SELECT DISTINCT p.PermissionKey, p.PermissionDescription
            FROM Permission p WITH (NOLOCK)
            INNER JOIN PackagePermission pp WITH (NOLOCK) ON p.PermissionId = pp.PermissionId
            INNER JOIN Package pkg WITH (NOLOCK) ON pp.PackageId = pkg.PackageId
            WHERE pkg.OperatorId = @OperatorId
                AND p.IsActive = 1")
            .AddParameter("@UserId", userId)
            .AddParameter("@OperatorId", operatorId)
            .LoadDataRowsAsync();

        return new PermissionSet(permissions.Select(r => r.GetString("PermissionKey")).ToHashSet());
    }

    private string CreateCacheKey(int userId, int? operatorId)
    {
        return $"UserPermissions_{userId}_{operatorId ?? 0}";
    }

    private async Task CachePermissions(string cacheKey, PermissionSet permissions)
    {
        localCache.Set(cacheKey, permissions, LocalCacheExpiration);
        
        var serialized = JsonSerializer.Serialize(permissions);
        await distributedCache.SetStringAsync(cacheKey, serialized, new DistributedCacheEntryOptions
        {
            AbsoluteExpirationRelativeToNow = DistributedCacheExpiration
        });
    }
}

public class PermissionSet
{
    private readonly HashSet<string> permissions;

    public PermissionSet(HashSet<string> permissions)
    {
        this.permissions = permissions ?? new HashSet<string>();
    }

    public bool HasPermission(string permission) => permissions.Contains(permission);
    
    public bool HasAnyPermission(params string[] permissionList) 
        => permissionList.Any(permissions.Contains);
    
    public bool HasAllPermissions(params string[] permissionList) 
        => permissionList.All(permissions.Contains);
    
    public IReadOnlySet<string> GetAllPermissions() => permissions;
}
```

### Database Query Optimization

```sql
-- File: DBScripts/Indexes/PermissionOptimization.sql

-- Covering index for user permission queries
CREATE NONCLUSTERED INDEX IX_UserGroup_UserId_Covering
ON UserGroup (UserId)
INCLUDE (GroupId);

-- Covering index for group permission queries
CREATE NONCLUSTERED INDEX IX_GroupPermission_GroupId_Covering
ON GroupPermission (GroupId)
INCLUDE (PermissionId);

-- Optimized permission lookup index
CREATE NONCLUSTERED INDEX IX_Permission_Key_Active_Covering
ON Permission (PermissionKey, IsActive)
INCLUDE (PermissionId, PermissionDescription, OperatorId);

-- Package permission optimization
CREATE NONCLUSTERED INDEX IX_PackagePermission_PackageId_Covering
ON PackagePermission (PackageId)
INCLUDE (PermissionId);

-- Operator package lookup
CREATE NONCLUSTERED INDEX IX_Package_OperatorId_Active
ON Package (OperatorId, IsActive)
INCLUDE (PackageId);

-- Optimized permission existence check
CREATE NONCLUSTERED INDEX IX_Permission_Key_Unique
ON Permission (PermissionKey);

-- Statistics update for optimal query plans
UPDATE STATISTICS Permission WITH FULLSCAN;
UPDATE STATISTICS GroupPermission WITH FULLSCAN;
UPDATE STATISTICS UserGroup WITH FULLSCAN;
UPDATE STATISTICS PackagePermission WITH FULLSCAN;
```

### Bulk Permission Operations

```csharp
// File: Services/BulkPermissionManager.cs
public class BulkPermissionManager
{
    public async Task BulkAssignPermissionsToUsersAsync(int[] userIds, string[] permissions, int? operatorId = null)
    {
        using var connection = new SqlConnection(connectionString);
        await connection.OpenAsync();
        
        using var transaction = await connection.BeginTransactionAsync();
        
        try
        {
            // Get permission IDs
            var permissionIds = await GetPermissionIdsAsync(connection, transaction, permissions);
            
            // Create temporary table for bulk insert
            await CreateTempUserPermissionTableAsync(connection, transaction);
            
            // Bulk insert user-permission combinations
            await BulkInsertUserPermissionsAsync(connection, transaction, userIds, permissionIds);
            
            // Merge with existing data
            await MergeUserPermissionsAsync(connection, transaction, operatorId);
            
            // Invalidate caches for affected users
            await InvalidateCachesForUsersAsync(userIds);
            
            await transaction.CommitAsync();
        }
        catch
        {
            await transaction.RollbackAsync();
            throw;
        }
    }

    public async Task BulkRemovePermissionsFromUsersAsync(int[] userIds, string[] permissions)
    {
        using var connection = new SqlConnection(connectionString);
        await connection.OpenAsync();
        
        using var transaction = await connection.BeginTransactionAsync();
        
        try
        {
            var permissionIds = await GetPermissionIdsAsync(connection, transaction, permissions);
            
            foreach (var userId in userIds)
            {
                // Remove from user groups that grant these permissions
                await connection.ExecuteAsync(@"
                    DELETE ug FROM UserGroup ug
                    INNER JOIN GroupPermission gp ON ug.GroupId = gp.GroupId
                    WHERE ug.UserId = @UserId 
                    AND gp.PermissionId IN @PermissionIds",
                    new { UserId = userId, PermissionIds = permissionIds },
                    transaction);
            }
            
            await InvalidateCachesForUsersAsync(userIds);
            await transaction.CommitAsync();
        }
        catch
        {
            await transaction.RollbackAsync();
            throw;
        }
    }

    private async Task CreateTempUserPermissionTableAsync(SqlConnection connection, SqlTransaction transaction)
    {
        await connection.ExecuteAsync(@"
            CREATE TABLE #TempUserPermissions (
                UserId int NOT NULL,
                PermissionId int NOT NULL,
                PRIMARY KEY (UserId, PermissionId)
            )", transaction: transaction);
    }

    private async Task BulkInsertUserPermissionsAsync(SqlConnection connection, SqlTransaction transaction, int[] userIds, int[] permissionIds)
    {
        var bulkData = new DataTable();
        bulkData.Columns.Add("UserId", typeof(int));
        bulkData.Columns.Add("PermissionId", typeof(int));
        
        foreach (var userId in userIds)
        {
            foreach (var permissionId in permissionIds)
            {
                bulkData.Rows.Add(userId, permissionId);
            }
        }
        
        using var bulkCopy = new SqlBulkCopy(connection, SqlBulkCopyOptions.Default, transaction);
        bulkCopy.DestinationTableName = "#TempUserPermissions";
        await bulkCopy.WriteToServerAsync(bulkData);
    }

    private async Task MergeUserPermissionsAsync(SqlConnection connection, SqlTransaction transaction, int? operatorId)
    {
        // Create groups for users who don't have appropriate permissions
        await connection.ExecuteAsync(@"
            MERGE UserGroup AS target
            USING (
                SELECT tmp.UserId, g.GroupId
                FROM #TempUserPermissions tmp
                INNER JOIN GroupPermission gp ON tmp.PermissionId = gp.PermissionId
                INNER JOIN [Group] g ON gp.GroupId = g.GroupId
                WHERE (@OperatorId IS NULL OR g.OperatorId = @OperatorId OR g.OperatorId IS NULL)
            ) AS source ON target.UserId = source.UserId AND target.GroupId = source.GroupId
            WHEN NOT MATCHED THEN
                INSERT (UserId, GroupId) VALUES (source.UserId, source.GroupId);",
            new { OperatorId = operatorId },
            transaction);
    }

    private async Task InvalidateCachesForUsersAsync(int[] userIds)
    {
        var tasks = userIds.Select(userId => permissionCache.InvalidateUserCacheAsync(userId));
        await Task.WhenAll(tasks);
    }
}
```

---

*Testing and Advanced Scenarios documentation continues with Debugging, Troubleshooting, and Migration guides in next chunk...*
