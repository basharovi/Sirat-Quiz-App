# Cantaloupe Permission System - Implementation Guide & Developer Reference

*Comprehensive developer guide for implementing and extending the Cantaloupe permission system*

---

## Table of Contents

1. [Quick Start Implementation](#quick-start-implementation)
2. [Adding New Permissions](#adding-new-permissions)
3. [Controller Security Implementation](#controller-security-implementation)
4. [Frontend Permission Integration](#frontend-permission-integration)
5. [Testing Permission Logic](#testing-permission-logic)
6. [Advanced Permission Scenarios](#advanced-permission-scenarios)

---

## Quick Start Implementation

### New Feature Permission Checklist

**Step 1: Define Permission Constants**
```csharp
// File: Common/Seed/Security/PermissionNames.cs
public static class PermissionNames
{
    // Add your new permission constant
    public const string MyFeatureAccess = "MyFeature.Access";
    public const string MyFeatureEdit = "MyFeature.Edit";
    public const string MyFeatureDelete = "MyFeature.Delete";
    public const string MyFeatureAdvanced = "MyFeature.Advanced";
}
```

**Step 2: Create Database Permission Entries**
```sql
-- Execute in SeedRoot or via migration script
INSERT Permission (PermissionKey, PermissionDescription) VALUES 
    ('MyFeature.Access', 'Access to My Feature module'),
    ('MyFeature.Edit', 'Edit My Feature data'),
    ('MyFeature.Delete', 'Delete My Feature items'),
    ('MyFeature.Advanced', 'Advanced My Feature operations');
```

**Step 3: Implement Controller Security**
```csharp
// File: Controllers/MyFeatureController.cs
[Authorize(Roles = PermissionNames.MyFeatureAccess)]
public class MyFeatureController : BaseController
{
    [HttpGet]
    public ViewResult Index()
    {
        return View();
    }

    [HttpPost]
    [VueJsonMethod(typeof(LoadInitialDataResponse))]
    public JsonResult LoadInitialData()
    {
        return Json(new LoadInitialDataResponse
        {
            CanEdit = User.IsInRole(PermissionNames.MyFeatureEdit),
            CanDelete = User.IsInRole(PermissionNames.MyFeatureDelete),
            CanUseAdvancedFeatures = User.IsInRole(PermissionNames.MyFeatureAdvanced)
        });
    }

    [HttpPost]
    [Authorize(Roles = PermissionNames.MyFeatureEdit)]
    public JsonResult SaveItem(SaveItemRequest request)
    {
        // Additional validation
        if (request.IsAdvancedOperation && !User.IsInRole(PermissionNames.MyFeatureAdvanced))
        {
            return JsonError("Insufficient permissions for advanced operations");
        }

        return Json(myFeatureService.SaveItem(request));
    }

    [HttpPost]
    [Authorize(Roles = PermissionNames.MyFeatureDelete)]
    public JsonResult DeleteItem(int itemId)
    {
        return Json(myFeatureService.DeleteItem(itemId));
    }
}
```

**Step 4: Frontend Integration**
```vue
<!-- File: MyFeaturePage.vue -->
<template>
  <div v-if="initialData">
    <h1>My Feature</h1>
    
    <button 
      v-if="initialData.CanEdit" 
      @click="editItem"
      class="btn btn-primary">
      Edit Item
    </button>
    
    <button 
      v-if="initialData.CanDelete" 
      @click="deleteItem"
      class="btn btn-danger">
      Delete Item
    </button>
    
    <div v-if="initialData.CanUseAdvancedFeatures">
      <advanced-feature-component />
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue';
import { fetchAeonJson } from '../service/AeonFetchBuilder';

const initialData = ref(null);

onMounted(async () => {
  const response = await fetchAeonJson('/MyFeature/LoadInitialData', {});
  initialData.value = response;
});

const editItem = () => {
  // Edit logic
};

const deleteItem = () => {
  // Delete logic with confirmation
};
</script>
```

---

## Adding New Permissions

### Database Permission Creation

#### Basic Permission Creation
```sql
-- Script: DBScripts/seed_master/sm_add_my_feature_permissions.sql
BEGIN TRANSACTION;

DECLARE @BasePermissionId int, @EditPermissionId int, @DeletePermissionId int, @AdvancedPermissionId int;

-- 1. Create base permission
INSERT Permission (PermissionKey, PermissionDescription)
VALUES ('MyFeature.Access', 'Access to My Feature module');
SET @BasePermissionId = SCOPE_IDENTITY();

-- 2. Create child permissions with inheritance
INSERT Permission (PermissionKey, PermissionDescription, ParentPermissionId)
VALUES ('MyFeature.Edit', 'Edit My Feature data', @BasePermissionId);
SET @EditPermissionId = SCOPE_IDENTITY();

INSERT Permission (PermissionKey, PermissionDescription, ParentPermissionId)
VALUES ('MyFeature.Delete', 'Delete My Feature items', @BasePermissionId);
SET @DeletePermissionId = SCOPE_IDENTITY();

INSERT Permission (PermissionKey, PermissionDescription, ParentPermissionId)
VALUES ('MyFeature.Advanced', 'Advanced My Feature operations', @BasePermissionId);
SET @AdvancedPermissionId = SCOPE_IDENTITY();

-- 3. Inherit parent permission's group assignments
INSERT GroupPermission (GroupId, PermissionId)
SELECT GroupId, @EditPermissionId FROM GroupPermission WHERE PermissionId = @BasePermissionId;

INSERT GroupPermission (GroupId, PermissionId)
SELECT GroupId, @DeletePermissionId FROM GroupPermission WHERE PermissionId = @BasePermissionId;

INSERT GroupPermission (GroupId, PermissionId)
SELECT GroupId, @AdvancedPermissionId FROM GroupPermission WHERE PermissionId = @BasePermissionId;

-- 4. Inherit parent permission's package assignments
INSERT PackagePermission (PackageId, PermissionId)
SELECT PackageId, @EditPermissionId FROM PackagePermission WHERE PermissionId = @BasePermissionId;

INSERT PackagePermission (PackageId, PermissionId)
SELECT PackageId, @DeletePermissionId FROM PackagePermission WHERE PermissionId = @BasePermissionId;

INSERT PackagePermission (PackageId, PermissionId)
SELECT PackageId, @AdvancedPermissionId FROM PackagePermission WHERE PermissionId = @BasePermissionId;

COMMIT TRANSACTION;
```

#### Advanced Permission with Conditional Logic
```sql
-- Complex permission creation with business rules
BEGIN TRANSACTION;

-- Create permission with operator-specific rules
INSERT Permission (PermissionKey, PermissionDescription, RequiresOperatorContext)
VALUES ('MyFeature.OperatorSpecific', 'Operator-specific My Feature access', 1);
DECLARE @OperatorPermissionId = SCOPE_IDENTITY();

-- Only assign to specific operator packages
INSERT PackagePermission (PackageId, PermissionId)
SELECT p.PackageId, @OperatorPermissionId 
FROM Package p 
INNER JOIN Operator o ON p.OperatorId = o.OperatorId
WHERE o.OperatorType = 'Enterprise' -- Only enterprise operators get this permission
AND p.IsActive = 1;

-- Create conditional group assignment
INSERT GroupPermission (GroupId, PermissionId)
SELECT g.GroupId, @OperatorPermissionId
FROM [Group] g
WHERE g.GroupName IN ('Administrators', 'PowerUsers')
AND g.IsActive = 1;

COMMIT TRANSACTION;
```

### Permission Bundle Management

```csharp
// File: Services/PermissionBundleManager.cs
public class PermissionBundleManager
{
    public void CreateFeaturePermissionBundle(string bundleName, string[] permissionKeys)
    {
        using var transaction = Repository.BeginTransaction();
        
        try
        {
            // Create permission bundle
            var bundleId = Repository.Execute(@"
                INSERT PermissionBundle (BundleName, BundleDescription, CreatedDate)
                VALUES (@BundleName, @Description, GETDATE());
                SELECT SCOPE_IDENTITY();")
                .AddParameter("@BundleName", bundleName)
                .AddParameter("@Description", $"Permission bundle for {bundleName}")
                .LoadScalar<int>();

            // Add permissions to bundle
            foreach (var permissionKey in permissionKeys)
            {
                var permissionId = Repository.Execute(@"
                    SELECT PermissionId FROM Permission WHERE PermissionKey = @PermissionKey")
                    .AddParameter("@PermissionKey", permissionKey)
                    .LoadScalar<int?>();

                if (permissionId.HasValue)
                {
                    Repository.Execute(@"
                        INSERT PermissionBundlePermission (BundleId, PermissionId)
                        VALUES (@BundleId, @PermissionId)")
                        .AddParameter("@BundleId", bundleId)
                        .AddParameter("@PermissionId", permissionId.Value);
                }
            }

            transaction.Commit();
        }
        catch
        {
            transaction.Rollback();
            throw;
        }
    }

    public void AssignBundleToGroup(int bundleId, int groupId)
    {
        // Get all permissions in bundle
        var permissions = Repository.CreateDataQuery(@"
            SELECT p.PermissionId
            FROM Permission p
            INNER JOIN PermissionBundlePermission pbp ON p.PermissionId = pbp.PermissionId
            WHERE pbp.BundleId = @BundleId")
            .AddParameter("@BundleId", bundleId)
            .LoadDataRows();

        // Assign each permission to group
        foreach (var permission in permissions)
        {
            Repository.Execute(@"
                INSERT GroupPermission (GroupId, PermissionId)
                SELECT @GroupId, @PermissionId
                WHERE NOT EXISTS (
                    SELECT 1 FROM GroupPermission 
                    WHERE GroupId = @GroupId AND PermissionId = @PermissionId)")
                .AddParameter("@GroupId", groupId)
                .AddParameter("@PermissionId", permission.GetInt32("PermissionId"));
        }
    }
}
```

---

## Controller Security Implementation

### Standard Controller Patterns

#### Basic Authorization
```csharp
[Authorize(Roles = PermissionNames.MyFeatureAccess)]
public class BasicController : BaseController
{
    // All actions require MyFeatureAccess permission
    
    [HttpGet]
    public ViewResult Index()
    {
        return View();
    }
    
    [HttpPost]
    public JsonResult GetData()
    {
        return Json(dataService.GetData());
    }
}
```

#### Mixed Authorization Levels
```csharp
[Authorize(Roles = PermissionNames.MyFeatureAccess)]
public class MixedAuthController : BaseController
{
    // Base permission required for all actions
    
    [HttpGet]
    public ViewResult Index()
    {
        // Anyone with base access can view
        return View();
    }
    
    [HttpPost]
    [Authorize(Roles = PermissionNames.MyFeatureEdit)]
    public JsonResult SaveData(SaveDataRequest request)
    {
        // Requires additional edit permission
        return Json(dataService.SaveData(request));
    }
    
    [HttpPost]
    [Authorize(Roles = PermissionNames.MyFeatureDelete)]
    public JsonResult DeleteData(int id)
    {
        // Requires delete permission
        return Json(dataService.DeleteData(id));
    }
}
```

#### Context-Sensitive Authorization
```csharp
[Authorize(Roles = PermissionNames.MyFeatureAccess)]
public class ContextSensitiveController : BaseController
{
    [HttpPost]
    public JsonResult SaveItem(SaveItemRequest request)
    {
        // Base permission check passed via attribute
        
        // Additional context-sensitive checks
        if (request.Item.IsFinancialData && !User.IsInRole(PermissionNames.FinancialDataAccess))
        {
            return JsonError("Insufficient permissions for financial data");
        }
        
        if (request.Item.IsConfidential && !User.IsInRole(PermissionNames.ConfidentialDataAccess))
        {
            return JsonError("Insufficient permissions for confidential data");
        }
        
        // Operator-specific validation
        var userIdentity = User.GetIdentity();
        if (!CanAccessOperatorData(userIdentity, request.Item.OperatorId))
        {
            return JsonError("Cannot access data for this operator");
        }
        
        return Json(itemService.SaveItem(request));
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
            return true;
            
        return false;
    }
}
```

### Permission Validation Helpers

```csharp
// File: Common/Security/PermissionValidationHelper.cs
public static class PermissionValidationHelper
{
    public static ValidationResult ValidateItemEditPermissions(IPrincipal principal, SaveItemRequest request)
    {
        var errors = new List<string>();
        
        // Base edit permission
        if (!principal.IsInRole(PermissionNames.ItemEdit))
        {
            errors.Add("Edit permission required");
        }
        
        // Financial data validation
        if (request.HasFinancialChanges && !principal.IsInRole(PermissionNames.ItemFinanceCategories))
        {
            errors.Add("Financial data permission required");
        }
        
        // Inventory data validation
        if (request.HasInventoryChanges && !principal.IsInRole(PermissionNames.ItemInventoryEdit))
        {
            errors.Add("Inventory edit permission required");
        }
        
        // Cost data validation
        if (request.HasCostChanges && !principal.IsInRole(PermissionNames.ItemUnitCost))
        {
            errors.Add("Unit cost edit permission required");
        }
        
        return new ValidationResult
        {
            IsValid = errors.Count == 0,
            Errors = errors
        };
    }
    
    public static bool CanPerformBulkOperations(IPrincipal principal, BulkOperationType operationType)
    {
        // Base permission for bulk operations
        if (!principal.IsInRole(PermissionNames.BulkOperationsAccess))
            return false;
            
        return operationType switch
        {
            BulkOperationType.Import => principal.IsInRole(PermissionNames.ItemImport),
            BulkOperationType.Export => principal.IsInRole(PermissionNames.ItemExport),
            BulkOperationType.Update => principal.IsInRole(PermissionNames.ItemEdit),
            BulkOperationType.Delete => principal.IsInRole(PermissionNames.ItemDelete),
            _ => false
        };
    }
    
    public static OperatorAccessLevel GetOperatorAccessLevel(UserIdentity identity)
    {
        if (identity.IsInRole(PermissionNames.AllOperatorsAccess))
            return OperatorAccessLevel.AllOperators;
            
        if (identity.Operator.IsMultiOperatorCatalog && 
            identity.IsInRole(PermissionNames.MultiOperatorCatalogAllOperatorsAccess))
            return OperatorAccessLevel.MultiOperatorCatalog;
            
        return OperatorAccessLevel.SingleOperator;
    }
}

public enum OperatorAccessLevel
{
    SingleOperator,
    MultiOperatorCatalog,
    AllOperators
}

public class ValidationResult
{
    public bool IsValid { get; set; }
    public List<string> Errors { get; set; } = new();
    public string ErrorMessage => string.Join("; ", Errors);
}
```

---

## Frontend Permission Integration

### Vue.js Permission Composables

```typescript
// File: src/composables/usePermissions.ts
import { computed, type ComputedRef } from 'vue';
import type { InitialDataResponse } from '../types/permissions';

interface PermissionState {
  initialData: ComputedRef<InitialDataResponse | null>;
  hasPermission: (permission: string) => boolean;
  hasAnyPermission: (permissions: string[]) => boolean;
  hasAllPermissions: (permissions: string[]) => boolean;
  canEdit: ComputedRef<boolean>;
  canDelete: ComputedRef<boolean>;
  canCreate: ComputedRef<boolean>;
  canViewFinancial: ComputedRef<boolean>;
}

export function usePermissions(initialDataRef: ComputedRef<InitialDataResponse | null>): PermissionState {
  const hasPermission = (permission: string): boolean => {
    return initialDataRef.value?.permissions?.[permission] ?? false;
  };

  const hasAnyPermission = (permissions: string[]): boolean => {
    return permissions.some(permission => hasPermission(permission));
  };

  const hasAllPermissions = (permissions: string[]): boolean => {
    return permissions.every(permission => hasPermission(permission));
  };

  const canEdit = computed(() => 
    hasPermission('CanEdit') || hasPermission('CanEditItems'));
    
  const canDelete = computed(() => 
    hasPermission('CanDelete') || hasPermission('CanDeleteItems'));
    
  const canCreate = computed(() => 
    hasPermission('CanCreate') || hasPermission('CanCreateItems'));
    
  const canViewFinancial = computed(() => 
    hasPermission('CanViewFinancialData') || hasPermission('HasFinancialAccess'));

  return {
    initialData: initialDataRef,
    hasPermission,
    hasAnyPermission,
    hasAllPermissions,
    canEdit,
    canDelete,
    canCreate,
    canViewFinancial
  };
}
```

### Permission-Based Component Visibility

```vue
<!-- File: src/components/PermissionGate.vue -->
<template>
  <div v-if="hasAccess">
    <slot />
  </div>
  <div v-else-if="showDenied">
    <slot name="denied">
      <div class="permission-denied">
        {{ deniedMessage }}
      </div>
    </slot>
  </div>
</template>

<script setup lang="ts">
import { computed } from 'vue';
import { usePermissions } from '../composables/usePermissions';

interface Props {
  permission?: string;
  permissions?: string[];
  requireAll?: boolean;
  showDenied?: boolean;
  deniedMessage?: string;
  initialData: any;
}

const props = withDefaults(defineProps<Props>(), {
  requireAll: false,
  showDenied: false,
  deniedMessage: 'Access denied'
});

const { hasPermission, hasAnyPermission, hasAllPermissions } = usePermissions(
  computed(() => props.initialData)
);

const hasAccess = computed(() => {
  if (props.permission) {
    return hasPermission(props.permission);
  }
  
  if (props.permissions) {
    return props.requireAll 
      ? hasAllPermissions(props.permissions)
      : hasAnyPermission(props.permissions);
  }
  
  return true;
});
</script>

<style scoped>
.permission-denied {
  padding: 1rem;
  background-color: #f8f9fa;
  color: #6c757d;
  text-align: center;
  border-radius: 4px;
}
</style>
```

### Feature Component with Permissions

```vue
<!-- File: src/pages/ItemList/ItemListPage.vue -->
<template>
  <div v-if="initialData" class="item-list-page">
    <div class="page-header">
      <h1>Items</h1>
      
      <div class="header-actions">
        <permission-gate permission="CanCreateItems" :initial-data="initialData">
          <button @click="createItem" class="btn btn-primary">
            Create New Item
          </button>
        </permission-gate>
        
        <permission-gate 
          :permissions="['CanImportItems', 'CanExportItems']" 
          :initial-data="initialData">
          <div class="dropdown">
            <button class="btn btn-secondary dropdown-toggle">Import/Export</button>
            <div class="dropdown-menu">
              <a v-if="permissions.hasPermission('CanImportItems')" 
                 @click="importItems" class="dropdown-item">Import Items</a>
              <a v-if="permissions.hasPermission('CanExportItems')" 
                 @click="exportItems" class="dropdown-item">Export Items</a>
            </div>
          </div>
        </permission-gate>
      </div>
    </div>

    <div class="filters-section">
      <permission-gate permission="CanViewFinancialData" :initial-data="initialData">
        <financial-filter-component @filter-changed="applyFinancialFilter" />
      </permission-gate>
    </div>

    <div class="items-grid">
      <data-table 
        :data="items" 
        :columns="tableColumns"
        @row-action="handleRowAction">
        <template #actions="{ item }">
          <permission-gate permission="CanEditItems" :initial-data="initialData">
            <button @click="editItem(item)" class="btn btn-sm btn-outline-primary">
              Edit
            </button>
          </permission-gate>
          
          <permission-gate permission="CanDeleteItems" :initial-data="initialData">
            <button @click="deleteItem(item)" class="btn btn-sm btn-outline-danger">
              Delete
            </button>
          </permission-gate>
          
          <permission-gate 
            :permissions="['CanActivateItems', 'CanDeactivateItems']"
            :initial-data="initialData">
            <button 
              @click="toggleActiveState(item)" 
              :class="['btn', 'btn-sm', item.isActive ? 'btn-warning' : 'btn-success']">
              {{ item.isActive ? 'Deactivate' : 'Activate' }}
            </button>
          </permission-gate>
        </template>
      </data-table>
    </div>

    <!-- Modals -->
    <permission-gate permission="CanEditItems" :initial-data="initialData">
      <item-edit-modal 
        v-if="showEditModal"
        :item="selectedItem"
        :permissions="permissions"
        @save="saveItem"
        @cancel="closeEditModal" />
    </permission-gate>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted } from 'vue';
import { fetchAeonJson } from '../../service/AeonFetchBuilder';
import { usePermissions } from '../../composables/usePermissions';
import PermissionGate from '../../components/PermissionGate.vue';

const initialData = ref(null);
const items = ref([]);
const selectedItem = ref(null);
const showEditModal = ref(false);

const permissions = usePermissions(computed(() => initialData.value));

const tableColumns = computed(() => {
  const columns = [
    { field: 'name', header: 'Name' },
    { field: 'description', header: 'Description' }
  ];
  
  // Add financial columns if user has permission
  if (permissions.canViewFinancial.value) {
    columns.push(
      { field: 'unitCost', header: 'Unit Cost' },
      { field: 'salePrice', header: 'Sale Price' }
    );
  }
  
  return columns;
});

onMounted(async () => {
  const response = await fetchAeonJson('/ItemList/LoadInitialData', {});
  initialData.value = response;
  
  const itemsResponse = await fetchAeonJson('/ItemList/LoadItems', {});
  items.value = itemsResponse.items;
});

const createItem = () => {
  selectedItem.value = { id: 0, name: '', description: '' };
  showEditModal.value = true;
};

const editItem = (item) => {
  selectedItem.value = { ...item };
  showEditModal.value = true;
};

const deleteItem = async (item) => {
  if (confirm(`Are you sure you want to delete ${item.name}?`)) {
    await fetchAeonJson('/ItemList/DeleteItem', { itemId: item.id });
    // Refresh items list
    const itemsResponse = await fetchAeonJson('/ItemList/LoadItems', {});
    items.value = itemsResponse.items;
  }
};

const saveItem = async (item) => {
  await fetchAeonJson('/ItemList/SaveItem', { item });
  showEditModal.value = false;
  
  // Refresh items list
  const itemsResponse = await fetchAeonJson('/ItemList/LoadItems', {});
  items.value = itemsResponse.items;
};

const closeEditModal = () => {
  showEditModal.value = false;
  selectedItem.value = null;
};
</script>
```

### Permission-Aware Form Components

```vue
<!-- File: src/components/ItemEditModal.vue -->
<template>
  <div class="modal-overlay" @click.self="$emit('cancel')">
    <div class="modal-content">
      <div class="modal-header">
        <h3>{{ item.id ? 'Edit Item' : 'Create Item' }}</h3>
        <button @click="$emit('cancel')" class="btn-close">&times;</button>
      </div>
      
      <div class="modal-body">
        <form @submit.prevent="handleSubmit">
          <!-- Basic fields - always visible -->
          <div class="form-group">
            <label>Name *</label>
            <input v-model="formData.name" type="text" required class="form-control">
          </div>
          
          <div class="form-group">
            <label>Description</label>
            <textarea v-model="formData.description" class="form-control"></textarea>
          </div>
          
          <!-- Financial fields - permission gated -->
          <permission-gate 
            permission="CanEditFinancialData" 
            :initial-data="permissions.initialData.value">
            <div class="form-section">
              <h4>Financial Information</h4>
              <div class="form-row">
                <div class="form-group">
                  <label>Unit Cost</label>
                  <input v-model="formData.unitCost" type="number" step="0.01" class="form-control">
                </div>
                <div class="form-group">
                  <label>Sale Price</label>
                  <input v-model="formData.salePrice" type="number" step="0.01" class="form-control">
                </div>
              </div>
            </div>
          </permission-gate>
          
          <!-- Inventory fields - permission gated -->
          <permission-gate 
            permission="CanEditInventoryData" 
            :initial-data="permissions.initialData.value">
            <div class="form-section">
              <h4>Inventory Information</h4>
              <div class="form-row">
                <div class="form-group">
                  <label>PAR Level</label>
                  <input v-model="formData.parLevel" type="number" class="form-control">
                </div>
                <div class="form-group">
                  <label>Current Stock</label>
                  <input v-model="formData.currentStock" type="number" class="form-control">
                </div>
              </div>
            </div>
          </permission-gate>
          
          <!-- Advanced fields - multiple permissions required -->
          <permission-gate 
            :permissions="['CanEditAdvancedSettings', 'CanEditItemCategories']"
            :require-all="false"
            :initial-data="permissions.initialData.value">
            <div class="form-section">
              <h4>Advanced Settings</h4>
              
              <permission-gate 
                permission="CanEditItemCategories" 
                :initial-data="permissions.initialData.value">
                <div class="form-group">
                  <label>Category</label>
                  <select v-model="formData.categoryId" class="form-control">
                    <option value="">Select Category</option>
                    <option v-for="category in categories" :key="category.id" :value="category.id">
                      {{ category.name }}
                    </option>
                  </select>
                </div>
              </permission-gate>
              
              <permission-gate 
                permission="CanEditAdvancedSettings" 
                :initial-data="permissions.initialData.value">
                <div class="form-group">
                  <label>
                    <input v-model="formData.isSpecialOrder" type="checkbox">
                    Special Order Item
                  </label>
                </div>
              </permission-gate>
            </div>
          </permission-gate>
        </form>
      </div>
      
      <div class="modal-footer">
        <button @click="$emit('cancel')" type="button" class="btn btn-secondary">
          Cancel
        </button>
        <button @click="handleSubmit" type="button" class="btn btn-primary">
          {{ item.id ? 'Update' : 'Create' }}
        </button>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, watch } from 'vue';
import { usePermissions } from '../composables/usePermissions';
import PermissionGate from './PermissionGate.vue';

interface Props {
  item: any;
  permissions: any;
}

interface Emits {
  (e: 'save', item: any): void;
  (e: 'cancel'): void;
}

const props = defineProps<Props>();
const emit = defineEmits<Emits>();

const formData = ref({
  id: 0,
  name: '',
  description: '',
  unitCost: 0,
  salePrice: 0,
  parLevel: 0,
  currentStock: 0,
  categoryId: '',
  isSpecialOrder: false
});

const categories = ref([]);

// Watch for item changes to populate form
watch(() => props.item, (newItem) => {
  if (newItem) {
    formData.value = { ...newItem };
  }
}, { immediate: true });

const handleSubmit = () => {
  // Validate required fields
  if (!formData.value.name) {
    alert('Name is required');
    return;
  }
  
  // Create submission data based on permissions
  const submissionData: any = {
    id: formData.value.id,
    name: formData.value.name,
    description: formData.value.description
  };
  
  // Include financial data if user has permission
  if (props.permissions.hasPermission('CanEditFinancialData')) {
    submissionData.unitCost = formData.value.unitCost;
    submissionData.salePrice = formData.value.salePrice;
  }
  
  // Include inventory data if user has permission
  if (props.permissions.hasPermission('CanEditInventoryData')) {
    submissionData.parLevel = formData.value.parLevel;
    submissionData.currentStock = formData.value.currentStock;
  }
  
  // Include category if user has permission
  if (props.permissions.hasPermission('CanEditItemCategories')) {
    submissionData.categoryId = formData.value.categoryId;
  }
  
  // Include advanced settings if user has permission
  if (props.permissions.hasPermission('CanEditAdvancedSettings')) {
    submissionData.isSpecialOrder = formData.value.isSpecialOrder;
  }
  
  emit('save', submissionData);
};
</script>
```

---

*Implementation guide continues with Testing, Advanced Scenarios, and Troubleshooting in next chunk...*
