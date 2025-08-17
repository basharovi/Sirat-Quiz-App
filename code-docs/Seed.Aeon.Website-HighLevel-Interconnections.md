# Seed.Aeon.Website - High-Level Architecture and Interconnections

## Table of Contents
1. [Executive Summary](#executive-summary)
2. [Project Overview](#project-overview)
3. [Architecture Layers](#architecture-layers)
4. [Dependencies and Project References](#dependencies-and-project-references)
5. [Feature Organization](#feature-organization)
6. [Communication Patterns](#communication-patterns)
7. [Database Architecture](#database-architecture)
8. [Frontend-Backend Integration](#frontend-backend-integration)
9. [Service Interconnections](#service-interconnections)
10. [Security and Authentication](#security-and-authentication)
11. [Technology Stack](#technology-stack)
12. [Deployment Architecture](#deployment-architecture)

## Executive Summary

**Seed.Aeon.Website** is the modern, feature-rich web application serving as the primary operator-facing portal in the Cantaloupe Seed Platform. It represents a hybrid architecture combining ASP.NET Web Forms (.NET Framework 4.8) backend with a modern Vue.js 3 frontend, providing comprehensive vending machine management capabilities across multiple business domains.

### Key Characteristics
- **Technology**: ASP.NET Web Application (.NET Framework 4.8) with Vue.js 3 SPA frontend
- **Architecture**: Feature-based modular design with 40+ project dependencies
- **Dependencies**: Extensive integration with 30+ business and platform libraries
- **Features**: 15+ major feature areas (Machine Management, Delivery, Reporting, Finance, etc.)
- **Communication**: Multi-layer data access, Service Bus messaging, and REST API patterns

## Project Overview

```mermaid
graph TB
    subgraph "Seed.Aeon.Website Structure"
        direction TB
        
        VUE[Vue.js 3 Frontend<br/>TypeScript + Vite + Tailwind]
        
        subgraph "ASP.NET Backend"
            CTRL[MVC Controllers<br/>- BaseController<br/>- VueDataController<br/>- Feature Controllers]
            
            FEAT[Feature Areas<br/>- MachineFeatures<br/>- DeliveryFeatures<br/>- ReportsFeatures<br/>- FinanceFeatures<br/>- etc.]
            
            GLOB[Global Application<br/>- Global.asax.cs<br/>- DI Container<br/>- Security Config]
        end
        
        VUE --> CTRL
        CTRL --> FEAT
        CTRL --> GLOB
    end
```

### Core Purpose
- **Primary Role**: Modern operator portal for vending machine management
- **Target Users**: Vending machine operators, route managers, business administrators
- **Business Domains**: Machine operations, delivery management, financial reporting, scheduling

## Architecture Layers

### 1. **Presentation Layer**
```mermaid
graph LR
    subgraph "Frontend (Vue.js 3)"
        SPA[Single Page Application]
        COMP[Vue Components]
        STORE[Pinia State Management]
        ROUT[Vue Router]
    end
    
    subgraph "Backend Controllers"
        BASE[BaseController]
        VUE_CTRL[VueDataController]
        FEAT_CTRL[Feature Controllers]
    end
    
    SPA --> BASE
    COMP --> VUE_CTRL
    STORE --> FEAT_CTRL
```

### 2. **Application Layer**
- **MVC Architecture**: ASP.NET MVC controllers handling HTTP requests
- **Feature-Based Organization**: Domain-specific controllers and logic
- **Dependency Injection**: Comprehensive IoC container configuration

### 3. **Business Logic Layer**
- **Direct Library References**: Immediate access to business libraries
- **Repository Pattern**: Data access abstraction in feature repositories
- **Service Integration**: Service Bus and external service communication

### 4. **Data Access Layer**
- **Multi-Schema Support**: Operator, SeedMaster, NoLogBackup schemas
- **Entity Data Access**: Abstracted database operations
- **Transaction Management**: Consistent transaction handling patterns

## Dependencies and Project References

### **Core Foundation Dependencies** (8 Projects)
| Dependency | Type | Purpose |
|------------|------|---------|
| `Aeon.Core` | Core Library | Aeon-specific core functionality and configuration |
| `Aeon.NetFramework` | Platform Adapter | .NET Framework-specific Aeon implementations |
| `Seed.Aeon.UserAttributes` | User Management | User attribute and permission system |
| `Common.Seed` | Foundation | Core Seed platform foundation |
| `Common.Delivery` | Business Common | Delivery domain shared functionality |
| `Common.Finance` | Business Common | Finance domain shared functionality |
| `Common.Reports` | Business Common | Reporting infrastructure |
| `Common.Storage` | Platform Common | File and data storage abstractions |

### **Business Logic Dependencies** (12 Projects)
| Business Area | Dependencies | Purpose |
|---------------|--------------|---------|
| **Asset Management** | `AssetTracking`, `DeviceManagement` | Machine and device lifecycle management |
| **Financial Operations** | `Billing`, `Finance`, `Subsidy` | Billing, financial calculations, subsidies |
| **Operations Management** | `Scheduling`, `DynamicPar`, `Alerts` | Scheduling, inventory optimization, alerting |
| **Payment Processing** | `Cashless`, `RemotePriceChange` | Cashless transactions, pricing management |
| **Data Management** | `ImportExport`, `CustomFields` | Data exchange, custom field management |

### **Data Schema Dependencies** (3 Projects)
```mermaid
graph TB
    subgraph "Database Schemas"
        OPS[Data.OperatorSchema<br/>Primary operator data]
        MASTER[Data.SeedMasterSchema<br/>Master reference data]
        BACKUP[Data.NoLogBackupSchema<br/>Backup and archival data]
    end
    
    subgraph "Data Access Layer"
        CORE[Data.Core<br/>Abstraction layer]
        SQLSRV[Data.SqlServer.NetFramework<br/>SQL Server implementation]
    end
    
    OPS --> CORE
    MASTER --> CORE
    BACKUP --> CORE
    CORE --> SQLSRV
```

### **Platform Infrastructure Dependencies** (8 Projects)
| Platform Area | Dependencies | Purpose |
|---------------|--------------|---------|
| **Web Platform** | `Web.Core`, `Web.NetFramework`, `Web.Website.Core` | Web framework and utilities |
| **Data Platform** | `Data`, `Data.SqlServer.NetFramework` | Data access abstractions and implementations |
| **Communication** | `Wcf.NetFramework`, `TimeManagement` | Service communication and time management |
| **Scripting** | `ScriptsExecution`, `SimpleSql` | Script execution and SQL operations |

### **Service Integration Dependencies** (6 Projects)
| Service Category | Dependencies | Purpose |
|------------------|--------------|---------|
| **Message Bus** | `ServiceBus`, `ServiceBus.Reports`, `ServiceBus.Sales` | Asynchronous messaging and processing |
| **External Services** | `SeedSync.ConfigurationServices` | Configuration and synchronization services |
| **Specialized Services** | `ServiceBus.RestockSummaryFreezing`, `ServiceBus.VisitCost` | Domain-specific processing services |

## Feature Organization

### **Major Feature Areas** (15+ Domains)
```mermaid
mindmap
  root((Seed.Aeon.Website<br/>Features))
    MachineFeatures
      MachineListFeature
      MachineEditFeature
      MachineMapFeature
      MerchandisingFeature
      MachineSaleFeature
    DeliveryFeatures
      DeliveryOrderListFeature
      DeliveryOrderEditFeature
      DeliveryInvoiceListFeature
      DeliveryPricingPlanEditFeature
      DeliveryWebOrderingFeature
    ReportsFeatures
      DashboardsFeature
      ReportsListFeature
      ReportsCopilotFeature
      SimpleSqlFeature
    FinanceFeatures
      FinanceReportsFeature
      BillingManagementFeature
    AdditionalFeatures
      AlertsFeatures
      CashFeatures
      CashlessFeatures
      SchedulingFeatures
      SetupFeatures
```

### **Feature Structure Pattern**
Each feature follows a consistent architectural pattern:

```mermaid
graph TB
    subgraph "Feature Architecture"
        CTRL[Controller<br/>- VueFeatureController<br/>- Request/Response models]
        REPO[Repository<br/>- Data access logic<br/>- Entity queries]
        MODELS[Models<br/>- Request models<br/>- Response models<br/>- View models]
        LOC[Localization<br/>- LocalizedResources<br/>- Multi-language support]
    end
    
    CTRL --> REPO
    CTRL --> MODELS
    CTRL --> LOC
```

**Example: MachineListFeature Structure**
- `VueMachineListController.cs` - API endpoints for machine listing
- `Repository.cs` - Database queries and data access
- `LoadMachinesRequest.cs` / `LoadMachinesResponse.cs` - API contracts
- `MachineListLocalizedResources.cs` - Localization support

## Communication Patterns

### 1. **Frontend-Backend Communication**
```mermaid
sequenceDiagram
    participant VUE as Vue.js Frontend
    participant CTRL as MVC Controller
    participant REPO as Repository
    participant DB as Database
    
    VUE->>CTRL: HTTP POST /LoadMachines
    CTRL->>REPO: LoadMachinesInternal()
    REPO->>DB: Entity Query
    DB-->>REPO: Data Results
    REPO-->>CTRL: Processed Data
    CTRL-->>VUE: JSON Response
```

### 2. **Service Bus Integration**
```mermaid
graph LR
    subgraph "Seed.Aeon.Website"
        FEAT[Feature Controllers]
    end
    
    subgraph "Service Bus Layer"
        SB_CORE[ServiceBus Core]
        SB_REPORTS[ServiceBus.Reports]
        SB_SALES[ServiceBus.Sales]
        SB_VISITS[ServiceBus.VisitCost]
        SB_RESTOCK[ServiceBus.RestockSummaryFreezing]
    end
    
    subgraph "External Processors"
        PROC[Background Processors]
        EXT[External Systems]
    end
    
    FEAT --> SB_CORE
    FEAT --> SB_REPORTS
    FEAT --> SB_SALES
    SB_CORE --> PROC
    SB_REPORTS --> EXT
```

### 3. **Database Communication Architecture**
```mermaid
graph TB
    subgraph "Application Layer"
        FEATURES[Feature Controllers]
    end
    
    subgraph "Data Access Layer"
        REPO[Feature Repositories]
        DATA_ACCESS[OldCurrentIdentityDataAccessCreator]
        ENTITY_ACCESS[IOperatorDataAccess]
    end
    
    subgraph "Database Schemas"
        OP_SCHEMA[(Operator Schema<br/>Primary operational data)]
        MASTER_SCHEMA[(SeedMaster Schema<br/>Reference data)]
        BACKUP_SCHEMA[(NoLogBackup Schema<br/>Archival data)]
    end
    
    FEATURES --> REPO
    REPO --> DATA_ACCESS
    DATA_ACCESS --> ENTITY_ACCESS
    ENTITY_ACCESS --> OP_SCHEMA
    ENTITY_ACCESS --> MASTER_SCHEMA
    ENTITY_ACCESS --> BACKUP_SCHEMA
```

## Database Architecture

### **Multi-Schema Data Access Pattern**
```csharp
// Example from DeliveryOrderListFeature/Repository.cs
using var dataAccess = OldCurrentIdentityDataAccessCreator.CreateOperatorEntityDataAccess();
using var dataAccessTransaction = dataAccess.BeginReadUncommittedTransaction();

var deliveryOrderQuery = CreateDeliveryOrderQuery(dataAccess)
    .Where(arg => arg.ScheduleDate >= requestModel.StartDate);
```

### **Schema Responsibilities**
| Schema | Purpose | Data Types |
|--------|---------|------------|
| **OperatorSchema** | Primary operational data | Machines, orders, transactions, schedules |
| **SeedMasterSchema** | Reference and configuration data | Master catalogs, configurations, templates |
| **NoLogBackupSchema** | Archival and backup data | Historical data, audit trails, backups |

### **Transaction Management Patterns**
- **Read Uncommitted**: For reporting and list operations
- **Transactional Operations**: For data modifications
- **Cross-Schema Queries**: Join operations across schemas

## Frontend-Backend Integration

### **Vue.js 3 Frontend Architecture**
```mermaid
graph TB
    subgraph "Vue.js Frontend"
        APP[App.vue<br/>Root component]
        
        subgraph "Pages"
            MACHINE[Machine Pages]
            DELIVERY[Delivery Pages]
            REPORTS[Reports Pages]
            FINANCE[Finance Pages]
        end
        
        subgraph "Core Services"
            HTTP[HTTP Client Service]
            AUTH[Authentication Service]
            STATE[Pinia State Management]
        end
        
        subgraph "UI Framework"
            TAILWIND[Tailwind CSS]
            COMPONENTS[Reusable Components]
            CHARTS[Chart.js Integration]
        end
    end
    
    APP --> MACHINE
    APP --> DELIVERY
    APP --> REPORTS
    APP --> FINANCE
    
    MACHINE --> HTTP
    DELIVERY --> HTTP
    REPORTS --> HTTP
    FINANCE --> HTTP
    
    HTTP --> AUTH
    HTTP --> STATE
    
    COMPONENTS --> TAILWIND
    REPORTS --> CHARTS
```

### **Technology Stack Integration**
| Layer | Technology | Purpose |
|-------|------------|---------|
| **Build System** | Vite + TypeScript | Fast development and optimized builds |
| **UI Framework** | Vue.js 3 + Composition API | Reactive component framework |
| **Styling** | Tailwind CSS + Typography | Utility-first styling system |
| **State Management** | Pinia | Centralized state management |
| **HTTP Client** | Built-in Fetch API | API communication |
| **Charts** | Chart.js | Data visualization |
| **Maps** | MapBox GL | Geographic visualization |

### **API Communication Patterns**
```typescript
// Frontend API call pattern
const response = await fetch('/VueMachineList/LoadMachines', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(loadMachinesRequest)
});
```

```csharp
// Backend API response pattern
[HttpPost]
[VueJsonMethod(typeof(LoadMachinesResponse))]
public JsonResult LoadMachines(LoadMachinesRequest request)
{
    var machines = LoadMachinesInternal(request);
    return Json(new LoadMachinesResponse(Data: machines, AllowedColumns: columns));
}
```

## Service Interconnections

### **External Service Communication**
```mermaid
graph TB
    subgraph "Seed.Aeon.Website"
        CONTROLLERS[Feature Controllers]
        SERVICES[Application Services]
    end
    
    subgraph "Service Layer"
        SEEDSYNC[SeedSync.ConfigurationServices<br/>Configuration management]
        WAREHOUSE[Warehouse.Processor.Client<br/>Warehouse operations]
        REPORTS_CLIENT[Reports.CopilotWebsite.Client<br/>Advanced reporting]
    end
    
    subgraph "Message Bus Services"
        SB_REPORTS[ServiceBus.Reports<br/>Report processing]
        SB_SALES[ServiceBus.Sales<br/>Sales data processing]
        SB_VISITS[ServiceBus.VisitCost<br/>Cost calculation]
        SB_RESTOCK[ServiceBus.RestockSummaryFreezing<br/>Inventory freezing]
    end
    
    subgraph "External Systems"
        BILLING_SYS[Billing Systems]
        ERP[ERP Systems]
        PAYMENT[Payment Processors]
    end
    
    CONTROLLERS --> SEEDSYNC
    CONTROLLERS --> WAREHOUSE
    CONTROLLERS --> REPORTS_CLIENT
    
    SERVICES --> SB_REPORTS
    SERVICES --> SB_SALES
    SERVICES --> SB_VISITS
    SERVICES --> SB_RESTOCK
    
    SB_REPORTS --> BILLING_SYS
    SB_SALES --> ERP
    SB_VISITS --> PAYMENT
```

### **Service Communication Patterns**

#### **1. Synchronous Communication**
- **Direct Library References**: Immediate method calls to business libraries
- **WCF Service Calls**: Legacy SOAP-based service communication
- **HTTP API Calls**: REST-style service communication

#### **2. Asynchronous Communication**
- **Service Bus Messages**: Event-driven processing
- **Background Processing**: Long-running operations
- **Scheduled Operations**: Time-based processing

#### **3. Database-Mediated Communication**
- **Shared Database Access**: Multiple applications accessing common schemas
- **Trigger-Based Events**: Database-triggered processing
- **Polling Mechanisms**: Periodic data checking

## Security and Authentication

### **Authentication Architecture**
```mermaid
graph TB
    subgraph "Authentication Flow"
        USER[User Login]
        AUTH[Authentication Service]
        PERMS[Permission Manager]
        CACHE[User Cache]
    end
    
    subgraph "Authorization"
        ROLES[Role-Based Access]
        FEATURES[Feature Permissions]
        DATA[Data Access Control]
    end
    
    USER --> AUTH
    AUTH --> PERMS
    PERMS --> CACHE
    
    CACHE --> ROLES
    ROLES --> FEATURES
    FEATURES --> DATA
```

### **Security Components**
| Component | Purpose | Implementation |
|-----------|---------|----------------|
| `UserCacheManager` | User session management | Caches user permissions and profile data |
| `AeonUserPermissionManager` | Permission evaluation | Evaluates feature and data access permissions |
| `CurrentIdentityDataAccessCreator` | Secure data access | Creates data access with user context |
| Authorization Attributes | Controller security | `[Authorize(Roles = PermissionNames.AeonMachinesPage)]` |

### **Permission System**
- **Feature-Level Permissions**: Access to specific application features
- **Data-Level Permissions**: Access to specific operator data
- **Route-Based Permissions**: Geographic data access restrictions
- **Role-Based Access Control**: Hierarchical permission inheritance

## Technology Stack

### **Backend Stack**
| Component | Technology | Version | Purpose |
|-----------|------------|---------|---------|
| **Framework** | .NET Framework | 4.8 | Application platform |
| **Web Framework** | ASP.NET MVC | 5.x | Web application framework |
| **Dependency Injection** | DryIoc | Latest | IoC container |
| **Logging** | NLog | Latest | Application logging |
| **Data Access** | Custom Entity Framework | Custom | Database operations |
| **Service Communication** | WCF | .NET 4.8 | Legacy service calls |

### **Frontend Stack**
| Component | Technology | Version | Purpose |
|-----------|------------|---------|---------|
| **Framework** | Vue.js | 3.x | Reactive UI framework |
| **Language** | TypeScript | Latest | Type-safe development |
| **Build Tool** | Vite | Latest | Fast build system |
| **Styling** | Tailwind CSS | Latest | Utility-first CSS |
| **State Management** | Pinia | Latest | Centralized state |
| **Charts** | Chart.js | 4.x | Data visualization |
| **Maps** | MapBox GL | Latest | Geographic visualization |

### **Development Tools**
| Tool | Purpose | Configuration |
|------|---------|---------------|
| **TypeScript Compiler** | Type checking | `tsconfig.json` |
| **ESLint** | Code linting | `eslint.config.ts` |
| **Prettier** | Code formatting | `@cantaloupe/developer-config` |
| **Vitest** | Unit testing | `vitest.config.ts` |
| **Tailwind** | CSS processing | `tailwind.config.ts` |

## Deployment Architecture

### **Build and Deployment Process**
```mermaid
graph LR
    subgraph "Development"
        DEV[Development Environment]
        LOCAL[Local Development Server]
    end
    
    subgraph "Build Process"
        VUE_BUILD[Vue.js Build<br/>npm run build]
        NET_BUILD[.NET Build<br/>MSBuild]
        ASSETS[Static Asset Processing]
    end
    
    subgraph "Deployment"
        IIS[IIS Web Server]
        APP_POOL[Application Pool]
        STATIC[Static File Serving]
    end
    
    DEV --> VUE_BUILD
    DEV --> NET_BUILD
    VUE_BUILD --> ASSETS
    NET_BUILD --> IIS
    ASSETS --> STATIC
    IIS --> APP_POOL
```

### **Environment Configuration**
- **Development**: Local IIS Express with SQL Server LocalDB
- **QA**: Dedicated testing environment with full external integrations
- **Production**: Load-balanced IIS deployment with SQL Server clusters

### **Asset Management**
- **Frontend Assets**: Built by Vite and deployed to `/Dist` folder
- **Backend Resources**: Embedded resources and localization files
- **Static Content**: Images, CSS, and JavaScript files served by IIS
- **API Endpoints**: MVC controllers handling AJAX requests

---

## Communication Flow Diagram

```mermaid
flowchart TD
    subgraph "User Interface Layer"
        BROWSER[Web Browser<br/>Vue.js SPA]
    end
    
    subgraph "Seed.Aeon.Website"
        CONTROLLERS[MVC Controllers<br/>- VueDataController<br/>- Feature Controllers]
        FEATURES[Feature Repositories<br/>- Data Access Logic<br/>- Business Rules]
    end
    
    subgraph "Business Libraries"
        BILLING[Billing Library]
        DELIVERY[Delivery Library]
        SCHEDULING[Scheduling Library]
        ALERTS[Alerts Library]
    end
    
    subgraph "Platform Libraries"
        DATA[Data Access Library]
        WEB[Web Platform Library]
        SECURITY[Security Library]
    end
    
    subgraph "Service Layer"
        SERVICE_BUS[Service Bus<br/>Message Queue]
        EXTERNAL_API[External APIs<br/>WCF Services]
    end
    
    subgraph "Data Layer"
        OP_DB[(Operator Database)]
        MASTER_DB[(Master Database)]
        BACKUP_DB[(Backup Database)]
    end
    
    BROWSER <--> CONTROLLERS
    CONTROLLERS --> FEATURES
    FEATURES --> BILLING
    FEATURES --> DELIVERY
    FEATURES --> SCHEDULING
    FEATURES --> ALERTS
    
    BILLING --> DATA
    DELIVERY --> DATA
    SCHEDULING --> WEB
    ALERTS --> SECURITY
    
    FEATURES --> SERVICE_BUS
    FEATURES --> EXTERNAL_API
    
    DATA --> OP_DB
    DATA --> MASTER_DB
    DATA --> BACKUP_DB
```

## Conclusion

**Seed.Aeon.Website** represents a sophisticated, modern web application that successfully bridges legacy enterprise systems with contemporary web development practices. Its architecture demonstrates:

### **Key Architectural Strengths**

1. **Modular Feature Design**: Clear separation of business domains into self-contained features
2. **Hybrid Technology Stack**: Optimal balance of proven enterprise backend with modern frontend
3. **Comprehensive Integration**: Deep integration with 30+ business and platform libraries
4. **Scalable Data Architecture**: Multi-schema database design with proper abstraction layers
5. **Service-Oriented Communication**: Multiple communication patterns supporting various integration needs

### **Integration Patterns**
- **Synchronous**: Direct library references, MVC controllers, Entity data access
- **Asynchronous**: Service Bus messaging, background processing
- **Real-time**: Vue.js reactive UI, live data updates
- **Batch**: Scheduled operations, data import/export

### **Business Value**
The application serves as the central hub for vending machine operators, providing:
- **Operational Efficiency**: Streamlined machine and route management
- **Financial Visibility**: Comprehensive reporting and billing management
- **Service Excellence**: Proactive alerting and maintenance scheduling
- **Business Intelligence**: Advanced analytics and decision support tools

This architecture enables Cantaloupe to deliver a comprehensive, scalable, and maintainable solution that meets the complex needs of the vending machine industry while positioning for future growth and technology evolution.
