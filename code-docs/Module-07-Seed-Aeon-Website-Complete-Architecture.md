# Module 07: Seed.Aeon.Website - Complete Architecture Documentation

## 1. Overview and Purpose

The **Seed.Aeon.Website** module represents Cantaloupe's modern, full-stack web application that serves as the primary operator portal for managing vending operations. This sophisticated system combines a robust .NET Framework 4.8 backend with a cutting-edge Vue.js 3 frontend, delivering a seamless, responsive user experience for vending machine operators worldwide.

**Key Responsibilities:**
- **Operator Portal**: Comprehensive web interface for vending machine management and operations
- **Modern Frontend**: Vue.js 3 SPA with TypeScript, Vite, and modern tooling
- **Full-Stack Architecture**: .NET MVC backend with Vue.js frontend integration
- **Feature-Rich Modules**: 15+ specialized feature areas covering all aspects of vending operations
- **Multi-Language Support**: Comprehensive localization and internationalization
- **Real-Time Operations**: Live data updates, notifications, and monitoring capabilities

**Business Context:**
This application serves as the central command center for vending operators, providing tools for machine management, inventory control, sales analytics, maintenance scheduling, customer management, and comprehensive reporting. It represents the modern evolution of Cantaloupe's operator-facing systems.

## 2. Technical Architecture

### 2.1 Hybrid Architecture Overview

```mermaid
graph TB
    A[Vue.js 3 Frontend] --> B[.NET MVC Backend]
    A --> C[TypeScript Services]
    B --> D[Feature Controllers]
    B --> E[MVC Views/Pages]
    D --> F[Business Logic]
    D --> G[Data Access Layer]
    C --> H[Auto-Generated APIs]
    
    subgraph "Frontend Stack"
        I[Vite Build System]
        J[Pinia State Management]
        K[Vue Router]
        L[Tailwind CSS]
        M[Component Library]
    end
    
    subgraph "Backend Stack"
        N[ASP.NET MVC 4.8]
        O[Feature-Based Architecture]
        P[Localization System]
        Q[Security & Authorization]
    end
```

### 2.2 Project Structure

```
Seed.Aeon.Website/
├── Backend (.NET Framework 4.8)
│   ├── Controllers/                     # MVC Controllers for API endpoints
│   ├── Models/                          # Data models and ViewModels
│   ├── Views/                           # Razor views for hybrid pages
│   ├── Features/                        # Feature-based organization
│   │   ├── DeliveryFeatures/           # Delivery management functionality
│   │   ├── MachineFeatures/            # Machine management and monitoring
│   │   ├── CashlessFeatures/           # Payment and cashless operations
│   │   ├── SetupFeatures/              # System configuration and setup
│   │   ├── ReportsFeatures/            # Analytics and reporting
│   │   ├── SchedulingFeatures/         # Scheduling and route management
│   │   └── [10+ other feature areas]
│   ├── Common/                         # Shared backend utilities
│   ├── Scripts/                        # TypeScript definitions and legacy JS
│   └── Web.config                      # Application configuration
├── VueJS Frontend/
│   ├── src/
│   │   ├── components/                 # Reusable Vue components
│   │   ├── pages/                      # Page-level components
│   │   ├── routes/                     # Vue Router configuration
│   │   ├── service/                    # API services and utilities
│   │   ├── auto-generated/             # Generated TypeScript from backend
│   │   └── assets/                     # Static assets and styling
│   ├── package.json                    # Node.js dependencies
│   ├── vite.config.ts                  # Vite configuration
│   └── tsconfig.json                   # TypeScript configuration
└── Integration/
    ├── Combres.config                  # Resource bundling
    ├── Site.Master                     # Master page template
    └── Web.sitemap                     # Navigation structure
```

### 2.3 Feature-Based Architecture

**Backend Feature Organization:**
```csharp
// Feature-based controller organization
namespace Cantaloupe.Seed.Aeon.Website.DeliveryFeatures.DeliveryOrderEditFeature;

public class DeliveryOrderEditController : BaseController
{
    // Delivery order management endpoints
    [HttpPost]
    public JsonResult LoadInitialData(LoadInitialDataRequest request) => /* ... */;
    
    [HttpPost]
    public JsonResult Save(SaveModel model) => /* ... */;
}
```

## 3. Frontend Architecture (Vue.js 3)

### 3.1 Modern Frontend Stack

**Core Technologies:**
```json
{
  "dependencies": {
    "@cantaloupe/vue-app": "file:../../Npm/vue-app",
    "@microsoft/applicationinsights-web": "^3.3.9",
    "@vueuse/components": "^13.6.0",
    "chart.js": "^4.5.0",
    "pinia": "^3.0.3",
    "vue": "^3.5.13",
    "vue-router": "^4.5.0",
    "mapbox-gl": "^3.13.0",
    "tabulator-tables": "^6.3.1"
  },
  "devDependencies": {
    "@cantaloupe/developer-config": "file:../../Npm/developer-config",
    "vite": "^6.0.7",
    "typescript": "~5.7.2",
    "vue-tsc": "^2.1.10"
  }
}
```

### 3.2 Vue Application Entry Point

```tsx
// main.tsx - Application bootstrap
import { createApp, watch } from 'vue';
import { createPinia } from 'pinia';
import { initTabulator } from '@cantaloupe/vue-app/grid';

import { allRoutes, createRouter } from './routes';
import App from './App.vue';
import useLoginStore from './service/login-store';
import { usePhrasesStore } from './service/phrases-store';
import { initializeAppInsights } from './service/app-insights-service';
import initializeGoogleTagManager from './service/google-tag-manager-service';

const router = createRouter(allRoutes);
const app = createApp(App);
const pinia = createPinia();

app.use(router);
app.use(pinia);

// Global error handling
app.config.errorHandler = (error: any, component, info) => {
  if (error instanceof UserFriendlyError) {
    addAlert({ message: error.message });
  } else if (error instanceof Error) {
    trackException(error, info);
    void trackExceptionInAeon(error);
  }
};

app.mount('#app');
```

### 3.3 State Management with Pinia

**Store Architecture:**
```typescript
// service/login-store.ts
import { defineStore } from 'pinia';

const useLoginStore = defineStore('login', () => {
  const isAuthenticated = ref(false);
  const currentUser = ref<UserInfo | null>(null);
  
  const login = async (credentials: LoginCredentials) => {
    const response = await fetchAeonJson(AuthController.LoginUrl, credentials);
    if (response.success) {
      isAuthenticated.value = true;
      currentUser.value = response.user;
    }
  };

  const refresh = async () => {
    try {
      const user = await fetchAeonJson(AuthController.GetCurrentUserUrl);
      currentUser.value = user;
      isAuthenticated.value = true;
    } catch {
      isAuthenticated.value = false;
    }
  };

  return { isAuthenticated, currentUser, login, refresh };
});
```

### 3.4 Modern Build System

**Vite Configuration:**
```typescript
// vite.config.ts
import { defineConfig, mergeConfig } from 'vite';
import defaultConfig from './node_modules/@cantaloupe/developer-config/vite.config';
import aeonProxyPlugin from './vite.proxy';

export default defineConfig((env) => {
  return mergeConfig(defaultConfig(env), {
    base: '',
    plugins: [
      aeonProxyPlugin({
        indexPage: IndexPage,
        targetServer: iisServerUrl,
        cdnServer: 'https://qacdn.mycantaloupe.com',
      }),
    ],
    build: {
      rollupOptions: {
        external: ['@cantaloupe/vue-app'],
        output: {
          manualChunks: {
            vendor: ['vue', 'vue-router', 'pinia'],
            charts: ['chart.js'],
            maps: ['mapbox-gl'],
          }
        }
      }
    },
    server: {
      port: 5173,
      host: true,
      strictPort: true,
      fs: { strict: false }
    }
  });
});
```

## 4. Backend Architecture (.NET Framework 4.8)

### 4.1 MVC Controller Architecture

**Base Controller Pattern:**
```csharp
// Controllers/BaseController.cs
public abstract class BaseController : Controller
{
    protected IApplicationManager ApplicationManager => Resolve<IApplicationManager>();
    protected ISessionManager SessionManager => Resolve<ISessionManager>();
    
    protected static T Resolve<T>() where T : class => 
        DependencyResolver.Current.GetService<T>();

    protected override void OnException(ExceptionContext filterContext)
    {
        // Global exception handling
        Logger.Error(filterContext.Exception, "Controller exception");
        base.OnException(filterContext);
    }
}
```

**Feature Controller Example:**
```csharp
// DeliveryFeatures/DeliveryOrderEditController.cs
[Authorize(Roles = PermissionNames.AeonDeliveryOrderEdit)]
public class DeliveryOrderEditController : BaseController
{
    [HttpPost]
    [VueJsonMethod(typeof(LoadInitialDataResponse))]
    public JsonResult LoadInitialData(LoadInitialDataRequest request)
    {
        var initialData = new LoadInitialDataResponse
        {
            Order = deliveryOrderManager.LoadOrder(request.OrderId),
            Localization = localizationManager.GetLocalizedResources(),
            Permissions = permissionManager.GetUserPermissions()
        };
        
        return Json(initialData);
    }
    
    [HttpPost]
    [ValidateAntiForgeryToken]
    public JsonResult Save(DeliveryOrderSaveModel model)
    {
        var result = deliveryOrderManager.SaveOrder(model);
        return Json(new { success = result.IsSuccessful, errors = result.Errors });
    }
}
```

### 4.2 Feature-Based Organization

**15+ Feature Areas:**
```csharp
// Feature structure example
namespace Cantaloupe.Seed.Aeon.Website.MachineFeatures.MachineListFeature
{
    public class MachineListController : BaseController { /* ... */ }
    public class MachineListRepository { /* ... */ }
    
    namespace Models
    {
        public class MachineListModel { /* ... */ }
        public class MachineSearchCriteria { /* ... */ }
    }
}
```

**Major Feature Areas:**
- **DeliveryFeatures**: Order management, routing, delivery tracking
- **MachineFeatures**: Machine monitoring, configuration, maintenance  
- **CashlessFeatures**: Payment processing, cashless transactions
- **ReportsFeatures**: Analytics, dashboards, business intelligence
- **SetupFeatures**: System configuration, customer/location setup
- **SchedulingFeatures**: Route planning, delivery scheduling
- **FinanceFeatures**: Billing, invoicing, financial management
- **MicromarketFeatures**: Micromarket-specific operations
- **WarehouseFeatures**: Inventory management, stock control
- **PricingFeatures**: Price management, pricing plans

### 4.3 Localization and Internationalization

**Localization Architecture:**
```csharp
// LocalizationConfiguration.cs
public class LocalizationConfiguration
{
    public bool LocalizationEnabled { get; set; } = true;
    public string DefaultCulture { get; set; } = "en-US";
    public List<string> SupportedCultures { get; set; } = new()
    {
        "en-US", "es-MX", "fr-FR", "de-DE", "pt-BR"
    };
}

// Controller localization
[HttpPost]
public JsonResult LoadLocalizedResources()
{
    var resources = new LocalizedResources
    {
        CommonMessages = translator.GetCommonMessages(),
        FeatureSpecificMessages = translator.GetFeatureMessages(),
        ValidationMessages = translator.GetValidationMessages()
    };
    return Json(resources);
}
```

## 5. Integration Architecture

### 5.1 Frontend-Backend Integration

**Type-Safe API Integration:**
```typescript
// auto-generated/Controllers/DeliveryOrderEditController.ts
export class DeliveryOrderEditController {
  static readonly LoadInitialDataUrl = '/DeliveryOrderEdit/LoadInitialData';
  static readonly SaveUrl = '/DeliveryOrderEdit/Save';
}

// Usage in Vue components
import { DeliveryOrderEditController } from '@/auto-generated/...';

const loadOrderData = async (orderId: number) => {
  const response = await fetchAeonJson<LoadInitialDataResponse>(
    DeliveryOrderEditController.LoadInitialDataUrl,
    { orderId }
  );
  return response;
};
```

**Auto-Generated TypeScript Models:**
```typescript
// auto-generated/Models/DeliveryOrderModels/DeliveryOrderModel.ts
export interface IDeliveryOrderModel {
  id: number;
  machineId: number;
  orderDate: string;
  totalAmount: number;
  status: DeliveryOrderStatus;
  packs: IDeliveryOrderPackModel[];
}
```

### 5.2 Hybrid Page Architecture

**Master Page Integration:**
```html
<!-- Site.Master - Shared layout -->
<!DOCTYPE html>
<html>
<head>
    <asp:ContentPlaceHolder ID="TitleContent" runat="server" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <link href="~/Dist/assets/main.css" rel="stylesheet" />
</head>
<body>
    <div id="app">
        <asp:ContentPlaceHolder ID="MainContent" runat="server" />
    </div>
    <script src="~/Dist/assets/main.js"></script>
</body>
</html>
```

### 5.3 Security and Authentication

**Permission-Based Authorization:**
```csharp
// Security/PermissionNames.cs
public static class PermissionNames
{
    public const string AeonHomePage = "Aeon.HomePage";
    public const string AeonDeliveryOrderEdit = "Aeon.DeliveryOrderEdit";
    public const string AeonMachineManagement = "Aeon.MachineManagement";
    public const string AeonReportsAccess = "Aeon.ReportsAccess";
}

// Controller authorization
[Authorize(Roles = PermissionNames.AeonDeliveryOrderEdit)]
public class DeliveryOrderEditController : BaseController
```

**Frontend Route Protection:**
```typescript
// routes/auth-guard.ts
export const requiresAuth = (to: RouteLocationNormalized) => {
  const loginStore = useLoginStore();
  if (!loginStore.isAuthenticated) {
    return { name: 'login', query: { redirect: to.fullPath } };
  }
  return true;
};

// Route configuration
{
  path: '/delivery/orders/:id',
  component: DeliveryOrderEditPage,
  beforeEnter: requiresAuth,
  meta: { permission: 'AeonDeliveryOrderEdit' }
}
```

## 6. Advanced Features

### 6.1 Real-Time Data and Notifications

**SignalR Integration:**
```csharp
// Hubs/AeonNotificationHub.cs
public class AeonNotificationHub : Hub
{
    public async Task JoinMachineGroup(int machineId)
    {
        await Groups.AddToGroupAsync(Context.ConnectionId, $"machine-{machineId}");
    }
    
    public async Task NotifyMachineStatusUpdate(int machineId, MachineStatus status)
    {
        await Clients.Group($"machine-{machineId}")
            .SendAsync("MachineStatusChanged", new { machineId, status });
    }
}
```

**Frontend SignalR Client:**
```typescript
// service/signalr-service.ts
import { HubConnectionBuilder } from '@microsoft/signalr';

const connection = new HubConnectionBuilder()
  .withUrl('/aeonNotificationHub')
  .build();

export const subscribeToMachineUpdates = (machineId: number, callback: (data: any) => void) => {
  connection.invoke('JoinMachineGroup', machineId);
  connection.on('MachineStatusChanged', callback);
};
```

### 6.2 Advanced UI Components

**Data Grid Integration:**
```typescript
// components/AeonDataGrid.vue
<script lang="ts" setup>
import { Tabulator } from 'tabulator-tables';
import { onMounted, ref } from 'vue';

interface Props {
  data: any[];
  columns: any[];
  options?: any;
}

const props = defineProps<Props>();
const tableRef = ref<HTMLElement>();
const tabulator = ref<Tabulator>();

onMounted(() => {
  tabulator.value = new Tabulator(tableRef.value!, {
    data: props.data,
    columns: props.columns,
    layout: 'fitColumns',
    responsiveLayout: 'hide',
    pagination: 'local',
    paginationSize: 50,
    ...props.options
  });
});
</script>
```

**Interactive Maps:**
```typescript
// components/MachineLocationMap.vue
<script lang="ts" setup>
import mapboxgl from 'mapbox-gl';
import { onMounted, ref, watch } from 'vue';

interface MachineLocation {
  id: number;
  name: string;
  latitude: number;
  longitude: number;
  status: 'online' | 'offline' | 'maintenance';
}

const props = defineProps<{ machines: MachineLocation[] }>();
const mapContainer = ref<HTMLElement>();
const map = ref<mapboxgl.Map>();

onMounted(() => {
  map.value = new mapboxgl.Map({
    container: mapContainer.value!,
    style: 'mapbox://styles/mapbox/streets-v12',
    center: [-98.5795, 39.8283], // Center of US
    zoom: 4
  });
  
  addMachineMarkers();
});

const addMachineMarkers = () => {
  props.machines.forEach(machine => {
    const marker = new mapboxgl.Marker({
      color: machine.status === 'online' ? '#22c55e' : 
             machine.status === 'offline' ? '#ef4444' : '#f59e0b'
    })
    .setLngLat([machine.longitude, machine.latitude])
    .setPopup(new mapboxgl.Popup().setHTML(`
      <h3>${machine.name}</h3>
      <p>Status: ${machine.status}</p>
    `))
    .addTo(map.value!);
  });
};
</script>
```

### 6.3 Performance Optimization

**Code Splitting and Lazy Loading:**
```typescript
// routes/index.ts
const DeliveryOrderEditPage = () => import('@/pages/Delivery/DeliveryOrderEditPage.vue');
const MachineListPage = () => import('@/pages/Machine/MachineListPage.vue');
const ReportsDashboard = () => import('@/pages/Reports/ReportsDashboard.vue');

export const routes: RouteRecordRaw[] = [
  {
    path: '/delivery/orders/:id',
    component: DeliveryOrderEditPage,
    meta: { title: 'Edit Delivery Order' }
  },
  {
    path: '/machines',
    component: MachineListPage,
    meta: { title: 'Machine Management' }
  }
];
```

**Bundle Optimization:**
```typescript
// vite.config.ts build configuration
build: {
  rollupOptions: {
    output: {
      manualChunks: {
        'vendor': ['vue', 'vue-router', 'pinia'],
        'charts': ['chart.js'],
        'maps': ['mapbox-gl', 'supercluster'],
        'grid': ['tabulator-tables'],
        'utils': ['lodash-es', 'luxon', 'big.js']
      }
    }
  },
  chunkSizeWarningLimit: 1000
}
```

## 7. Development Workflow

### 7.1 Development Environment Setup

**Prerequisites:**
```bash
# Backend requirements
.NET Framework 4.8
IIS Express or IIS
SQL Server

# Frontend requirements
Node.js 18+
npm or yarn
TypeScript 5.7+

# Development tools
Visual Studio 2022
VS Code with Vue/TypeScript extensions
```

**Development Commands:**
```bash
# Frontend development
npm run dev                    # Start Vite dev server with HMR
npm run dev:externals         # Use externals for faster builds
npm run build:local           # Build for local development
npm run deploy-local          # Build and deploy to backend dist folder

# Testing and quality
npm run test                  # Run Vitest unit tests
npm run lint:check            # ESLint validation
npm run type-check            # TypeScript compilation check
npm run format                # Prettier formatting
```

### 7.2 Build and Deployment

**Build Pipeline:**
```xml
<!-- Seed.Aeon.Website.csproj -->
<Target Name="BuildVueApp" BeforeTargets="Build" Condition="'$(Configuration)' == 'Release'">
  <Exec Command="npm ci" WorkingDirectory="$(MSBuildProjectDirectory)\..\Seed.Aeon.Website.VueJS" />
  <Exec Command="npm run build:prod" WorkingDirectory="$(MSBuildProjectDirectory)\..\Seed.Aeon.Website.VueJS" />
</Target>
```

**Deployment Process:**
1. **Frontend Build**: Vite compiles Vue.js app to optimized bundles
2. **Asset Integration**: Built assets copied to backend `Dist/` folder
3. **Backend Compilation**: .NET application compiled with integrated assets
4. **Package Creation**: Complete application packaged for deployment
5. **IIS Deployment**: Published to IIS with proper configuration

## 8. Testing Architecture

### 8.1 Frontend Testing

**Unit Testing with Vitest:**
```typescript
// components/SearchBar.spec.ts
import { describe, expect, it } from 'vitest';
import { mount } from '@vue/test-utils';
import SearchBar from './SearchBar.vue';
import { createPinia } from 'pinia';

describe('SearchBar', () => {
  it('renders search input correctly', async () => {
    const wrapper = mount(SearchBar, {
      propsData: { type: 'field' },
      global: { plugins: [createPinia()] }
    });
    
    expect(wrapper.find('input[type="search"]').exists()).toBe(true);
    expect(wrapper.find('.search-button').exists()).toBe(true);
  });

  it('emits search event when submitted', async () => {
    const wrapper = mount(SearchBar, {
      global: { plugins: [createPinia()] }
    });
    
    await wrapper.find('input').setValue('test query');
    await wrapper.find('form').trigger('submit');
    
    expect(wrapper.emitted('search')).toHaveLength(1);
    expect(wrapper.emitted('search')![0]).toEqual(['test query']);
  });
});
```

**Integration Testing:**
```typescript
// pages/DeliveryOrderEdit.spec.ts
describe('DeliveryOrderEditPage', () => {
  it('loads order data on mount', async () => {
    const mockFetch = vi.fn().mockResolvedValue({
      order: { id: 1, status: 'pending' },
      localization: { title: 'Edit Order' }
    });
    
    global.fetch = mockFetch;
    
    const wrapper = mount(DeliveryOrderEditPage, {
      props: { orderId: 1 },
      global: { plugins: [createPinia(), router] }
    });
    
    await flushPromises();
    
    expect(mockFetch).toHaveBeenCalledWith(
      DeliveryOrderEditController.LoadInitialDataUrl,
      expect.objectContaining({ orderId: 1 })
    );
  });
});
```

### 8.2 Backend Testing

**Controller Testing:**
```csharp
[TestFixture]
public class DeliveryOrderEditControllerTest : BaseAeonWebsiteControllerTester
{
    [Test]
    public void LoadInitialData_ValidOrderId_ReturnsOrderData()
    {
        // Arrange
        var orderId = CreateTestDeliveryOrder();
        var request = new LoadInitialDataRequest { OrderId = orderId };
        
        // Act
        var result = Controller.LoadInitialData(request);
        
        // Assert
        result.Should().NotBeNull();
        result.Data.Should().BeOfType<LoadInitialDataResponse>();
        var response = (LoadInitialDataResponse)result.Data;
        response.Order.Id.Should().Be(orderId);
    }
}
```

## 9. Monitoring and Analytics

### 9.1 Application Insights Integration

**Backend Telemetry:**
```csharp
// Global.asax.cs
protected void Application_Start()
{
    TelemetryConfiguration.Active.InstrumentationKey = 
        ConfigurationManager.AppSettings["ApplicationInsights:InstrumentationKey"];
    
    TelemetryConfiguration.Active.TelemetryInitializers.Add(
        new AeonTelemetryInitializer());
}

// Custom telemetry
public class AeonTelemetryInitializer : ITelemetryInitializer
{
    public void Initialize(ITelemetry telemetry)
    {
        telemetry.Context.Properties["ApplicationName"] = "Aeon";
        telemetry.Context.Properties["Environment"] = Environment;
    }
}
```

**Frontend Analytics:**
```typescript
// service/app-insights-service.ts
import { ApplicationInsights } from '@microsoft/applicationinsights-web';

const appInsights = new ApplicationInsights({
  config: {
    connectionString: process.env.APPINSIGHTS_CONNECTION_STRING,
    enableAutoRouteTracking: true,
    enableRequestHeaderTracking: true,
    enableResponseHeaderTracking: true,
  }
});

appInsights.loadAppInsights();

export const trackException = (error: Error, properties?: Record<string, any>) => {
  appInsights.trackException({ exception: error, properties });
};

export const trackEvent = (name: string, properties?: Record<string, any>) => {
  appInsights.trackEvent({ name, properties });
};
```

### 9.2 Google Tag Manager Integration

```typescript
// service/google-tag-manager-service.ts
import { createGtm } from '@gtm-support/vue-gtm';

export default function initializeGoogleTagManager(app: App, containerId: string) {
  app.use(createGtm({
    id: containerId,
    defer: false,
    compatibility: false,
    enabled: true,
    debug: false,
    loadScript: true,
    vueRouter: router,
    trackOnNextTick: false,
  }));
}

// Usage in components
const gtm = useGtm();

const trackUserAction = (action: string, category: string) => {
  gtm.trackEvent({
    event: 'user_action',
    action,
    category,
    timestamp: new Date().toISOString()
  });
};
```

## 10. Implementation Guidelines

### 10.1 Adding New Features

**Frontend Feature Development:**
```typescript
// 1. Create page component
// pages/NewFeature/NewFeaturePage.vue
<template>
  <Page>
    <div class="new-feature-container">
      <!-- Feature UI -->
    </div>
  </Page>
</template>

// 2. Add route
// routes/NewFeatureRoute.ts
export const newFeatureRoutes: RouteRecordRaw[] = [
  {
    path: '/new-feature',
    component: () => import('@/pages/NewFeature/NewFeaturePage.vue'),
    meta: { title: 'New Feature', permission: 'NewFeatureAccess' }
  }
];

// 3. Create store
// stores/new-feature-store.ts
export const useNewFeatureStore = defineStore('newFeature', () => {
  const data = ref<FeatureData[]>([]);
  const loading = ref(false);
  
  const loadData = async () => {
    loading.value = true;
    try {
      data.value = await fetchAeonJson(NewFeatureController.LoadDataUrl);
    } finally {
      loading.value = false;
    }
  };
  
  return { data, loading, loadData };
});
```

**Backend Feature Development:**
```csharp
// 1. Create feature controller
namespace Cantaloupe.Seed.Aeon.Website.NewFeatures.NewFeatureFeature
{
    [Authorize(Roles = PermissionNames.NewFeatureAccess)]
    public class NewFeatureController : BaseController
    {
        [HttpPost]
        [VueJsonMethod(typeof(LoadDataResponse))]
        public JsonResult LoadData()
        {
            var data = newFeatureService.GetFeatureData();
            return Json(new LoadDataResponse { Data = data });
        }
    }
}

// 2. Create models
public class LoadDataResponse
{
    public List<FeatureDataModel> Data { get; set; }
}

// 3. Add permission
public static class PermissionNames
{
    public const string NewFeatureAccess = "Aeon.NewFeatureAccess";
}
```

### 10.2 Performance Best Practices

**Frontend Optimization:**
- Use lazy loading for routes and heavy components
- Implement virtual scrolling for large lists
- Utilize computed properties and memoization
- Optimize bundle size with tree shaking
- Implement proper caching strategies

**Backend Optimization:**
- Use async/await for database operations
- Implement proper caching mechanisms
- Optimize database queries and indexes
- Use compression for API responses
- Implement request throttling and rate limiting

### 10.3 Security Best Practices

**Frontend Security:**
- Sanitize user inputs and display
- Implement CSP (Content Security Policy)
- Use HTTPS for all communications
- Validate data on both client and server
- Implement proper authentication flows

**Backend Security:**
- Use parameterized queries to prevent SQL injection
- Implement proper authorization checks
- Validate all inputs server-side
- Use anti-forgery tokens for state-changing operations
- Implement proper session management

---

## Summary

The **Seed.Aeon.Website** module represents a sophisticated, modern web application that successfully bridges legacy .NET infrastructure with cutting-edge frontend technologies. This comprehensive system delivers:

**Technical Excellence:**
- **Modern Architecture**: Vue.js 3 SPA with TypeScript, Vite, and modern tooling integrated with robust .NET Framework 4.8 backend
- **Feature-Rich Platform**: 15+ specialized feature areas covering comprehensive vending operations management
- **Type-Safe Integration**: Auto-generated TypeScript APIs ensure compile-time safety between frontend and backend
- **Performance Optimized**: Advanced code splitting, lazy loading, and bundle optimization strategies
- **Developer Experience**: Modern development workflow with hot module replacement, comprehensive testing, and automated builds

**Business Impact:**
- **Operator Efficiency**: Streamlined interface for managing all aspects of vending operations from a single platform
- **Real-Time Operations**: Live updates, notifications, and monitoring capabilities for immediate operational awareness  
- **Global Reach**: Comprehensive localization and internationalization support for worldwide deployment
- **Scalable Architecture**: Feature-based organization supports continued expansion and maintenance
- **Analytics Integration**: Built-in monitoring, analytics, and business intelligence capabilities

This module exemplifies modern web application architecture, successfully combining the reliability and maturity of .NET Framework with the flexibility and user experience advantages of modern JavaScript frameworks, creating a powerful platform for vending industry operations management.
