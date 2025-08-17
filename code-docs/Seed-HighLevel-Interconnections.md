# Cantaloupe Seed Platform - High-Level Project Interconnections and Architecture

## Table of Contents
1. [Executive Summary](#executive-summary)
2. [Solution Overview](#solution-overview)
3. [Core Architecture Layers](#core-architecture-layers)
4. [Project Categories and Types](#project-categories-and-types)
5. [Communication Patterns](#communication-patterns)
6. [Database Architecture](#database-architecture)
7. [Key Interconnection Maps](#key-interconnection-maps)
8. [Technology Stack Summary](#technology-stack-summary)
9. [Deployment and Infrastructure](#deployment-and-infrastructure)

## Executive Summary

The Cantaloupe Seed Platform is a comprehensive enterprise vending machine management system built as a large-scale .NET monorepo. The solution contains **93 main projects** organized across multiple architectural layers, supporting both legacy (.NET Framework 4.8) and modern (.NET 8.0) technologies. The architecture follows a service-oriented approach with clear separation between platform libraries, business logic, and specialized service processors.

### Key Statistics
- **Total Projects**: 93+ main projects (excluding test projects)
- **Framework Support**: Multi-target (.NET 8.0 and .NET Framework 4.8)
- **Primary Technologies**: ASP.NET Core, WCF Services, Entity Framework, SQL Server
- **Architecture Pattern**: Layered architecture with service-oriented communication
- **Communication Methods**: HTTP APIs, WCF Services, Service Bus messaging, Direct database access

## Solution Overview

The solution is structured around several major architectural pillars:

### 1. **SeedRoot** - Main Web Platform
- **Purpose**: Primary operator-facing web application and management portal
- **Technology**: ASP.NET Web Application (.NET Framework 4.8)
- **Role**: Central hub for operator management, machine configuration, and business operations

### 2. **Aeon** - Modern Web Interface
- **Purpose**: Modern web interface and API platform
- **Technology**: Multi-target (.NET 8.0 and .NET Framework 4.8)
- **Components**: Core libraries, SignIn website, main Aeon website with Vue.js frontend

### 3. **Libraries** - Shared Business Logic
- **Purpose**: Reusable business logic and platform services
- **Organization**: Platform/Business/Utilities hierarchy
- **Target**: Multi-target support for maximum compatibility

### 4. **Service Processors** - Background Processing
- **Purpose**: Automated business processes and integrations
- **Pattern**: Microservice-style processors for specific business functions
- **Examples**: Billing processors, Finance processors, Sync services

## Core Architecture Layers

```mermaid
graph TB
    subgraph "Presentation Layer"
        SW[SeedRoot Website]
        AW[Aeon Websites]
        API[REST APIs]
    end
    
    subgraph "Application Layer"
        BL[Business Libraries]
        PL[Platform Libraries]
    end
    
    subgraph "Service Layer"
        BP[Billing Processors]
        FP[Finance Processors]
        SP[Sync Processors]
        SB[Service Bus]
    end
    
    subgraph "Data Layer"
        DB[SQL Server Databases]
        CACHE[Caching Layer]
    end
    
    subgraph "Integration Layer"
        WCF[WCF Services]
        REST[REST Services]
        MSG[Message Queues]
    end
    
    SW --> BL
    AW --> BL
    API --> BL
    BL --> PL
    BP --> BL
    FP --> BL
    SP --> BL
    SB --> MSG
    BL --> DB
    PL --> DB
    WCF --> BL
    REST --> BL
```

## Project Categories and Types

### **Web Applications** (User-Facing)
| Project | Technology | Purpose | Framework |
|---------|------------|---------|-----------|
| `SeedRoot.Website` | ASP.NET Web App | Main operator portal | .NET 4.8 |
| `Aeon.SignIn.Website` | ASP.NET Core | Authentication portal | Multi-target |
| `Seed.Aeon.Website` | ASP.NET Core | Modern web interface | Multi-target |
| `Billing.Website` | ASP.NET Core | Billing management | .NET 8.0 |
| `Finance.*.Website` | ASP.NET Core | Finance modules | .NET 8.0 |

### **Core Libraries** (Foundation)
| Library Category | Projects | Purpose |
|------------------|----------|---------|
| **Common** | `Common`, `Delivery`, `Finance`, `Seed` | Shared foundation libraries |
| **Platform** | `Data`, `Web`, `TimeManagement`, `Wcf` | Platform infrastructure |
| **Business** | `Billing`, `Scheduling`, `Reporting` | Business logic libraries |

### **Service Processors** (Background Services)
| Service Category | Pattern | Purpose |
|------------------|---------|---------|
| **Billing** | `Billing.*.Processor` | Billing calculations and sync |
| **Finance** | `Finance.*.Processor` | Tax, commission, subsidy processing |
| **Sync Services** | `Sync*` | Third-party integrations |
| **ServiceBus** | `ServiceBus.*` | Message-driven processing |

### **Integration Services** (External Systems)
| Integration Type | Projects | Purpose |
|------------------|----------|---------|
| **Payment Systems** | `SyncUsaTech`, `SyncYoloPago` | Payment processor integrations |
| **Vending Systems** | `SyncVdiDex`, `SyncVdiMicromarkets` | Vending machine protocols |
| **ERP Systems** | `SyncSodexo`, `SyncCanteen` | Enterprise system integrations |

## Communication Patterns

### 1. **Direct Reference Communication**
- **Pattern**: Project-to-project references via `<ProjectReference>`
- **Usage**: Libraries and shared components
- **Example**: `SeedRoot.Website` → `Libraries.Business.*` → `Common.*`

### 2. **HTTP REST API Communication**
- **Pattern**: RESTful APIs with `[ApiController]` attributes
- **Usage**: Modern web services and external integrations
- **Technology**: ASP.NET Core Web API with HTTP clients

### 3. **WCF Service Communication**
- **Pattern**: SOAP-based services using `System.ServiceModel`
- **Usage**: Legacy integrations and internal services
- **Projects**: SeedSync processors, external system integrations

### 4. **Service Bus Messaging**
- **Pattern**: Asynchronous message-driven architecture
- **Technology**: Azure Service Bus with message queues
- **Usage**: Decoupled processing and event-driven workflows

### 5. **Database Communication**
- **Pattern**: Direct SQL Server connections and Entity Framework
- **Usage**: Data persistence and reporting
- **Technology**: ADO.NET, Entity Framework, stored procedures

## Database Architecture

### **Connection Patterns**
1. **Direct SQL Connections**: `SqlConnection` for performance-critical operations
2. **Entity Framework**: ORM for complex business logic
3. **Multi-Database Support**: SQL Server primary, with abstractions for other databases

### **Data Layer Organization**
- **Data Libraries**: `Libraries.Platform.Data.*` for data access abstractions
- **Schema Libraries**: `*.Schema` projects for database-specific implementations
- **Business Data**: Domain-specific data access in business libraries

## Key Interconnection Maps

### **SeedRoot Website Dependencies**
```mermaid
graph LR
    SRW[SeedRoot.Website] --> BL[Business Libraries]
    SRW --> PL[Platform Libraries]
    SRW --> CL[Common Libraries]
    
    BL --> |Uses| DS[Data Schemas]
    BL --> |Uses| SC[Scheduling]
    BL --> |Uses| BI[Billing]
    
    PL --> |Provides| WEB[Web Platform]
    PL --> |Provides| DATA[Data Access]
    
    CL --> |Foundation| SEED[Seed Common]
    CL --> |Foundation| DELIV[Delivery Common]
```

### **Service Processor Communication**
```mermaid
sequenceDiagram
    participant SB as Service Bus
    participant BP as Billing Processor
    participant DB as Database
    participant EXT as External System
    
    SB->>BP: Message Event
    BP->>DB: Query/Update Data
    BP->>EXT: API Call
    EXT-->>BP: Response
    BP->>DB: Update Results
    BP-->>SB: Completion Message
```

### **Cross-Platform Integration Flow**
```mermaid
flowchart TD
    A[Aeon Website] -->|HTTP API| B[Business Logic]
    C[SeedRoot Website] -->|Direct Reference| B
    B -->|WCF Service| D[SeedSync Processor]
    B -->|Service Bus| E[Background Processors]
    D -->|Database| F[SQL Server]
    E -->|Database| F
    E -->|REST API| G[External Systems]
```

## Technology Stack Summary

### **Backend Technologies**
- **.NET 8.0**: Modern processors and web services
- **.NET Framework 4.8**: Legacy web applications and services
- **ASP.NET Core**: Modern web applications and APIs
- **WCF**: Legacy service communication
- **Entity Framework**: ORM for data access
- **ADO.NET**: Direct database connections

### **Frontend Technologies**
- **Vue.js 3**: Modern web interface (Aeon websites)
- **ASP.NET Web Forms**: Legacy web interface (SeedRoot)
- **TypeScript**: Type-safe frontend development
- **Vite**: Modern build tooling

### **Data Technologies**
- **SQL Server**: Primary database platform
- **PostgreSQL**: Alternative database support
- **Azure Service Bus**: Message queuing
- **Redis/Memory Caching**: Performance optimization

### **Integration Technologies**
- **HTTP REST APIs**: Modern service communication
- **WCF SOAP Services**: Legacy service communication
- **Message Queues**: Asynchronous processing
- **File System Operations**: Batch processing and imports

## Deployment and Infrastructure

### **Deployment Patterns**
1. **Web Applications**: IIS or self-hosted executables
2. **Service Processors**: Windows Services or console applications
3. **Database Components**: SQL Server with schema deployment
4. **Message Processing**: Service Bus integration

### **Configuration Management**
- **YAML Configuration**: `appsettings.yaml` with environment overrides
- **Dependency Injection**: DryIoc container throughout the stack
- **Logging**: NLog with Application Insights integration
- **Monitoring**: Application Insights and custom diagnostics

### **Environment Support**
- **Development**: Local development with SQL Server LocalDB
- **QA**: Dedicated testing environment with full external integrations
- **Production**: Scalable deployment with load balancing and redundancy

## Project Interconnection Matrix

### **High-Dependency Projects** (Core Platform)
| Project | Dependencies | Dependents | Role |
|---------|--------------|------------|------|
| `Common.Common` | None | 50+ projects | Foundation library |
| `Libraries.Platform.Data` | Common | 30+ projects | Data access layer |
| `Common.Seed` | Common | 25+ projects | Business foundation |
| `Libraries.Business.Billing` | Platform, Common | Billing services | Billing logic |

### **Integration Hub Projects** (Communication Centers)
| Project | Input Sources | Output Targets | Purpose |
|---------|---------------|----------------|---------|
| `ServiceBus.ServiceBus` | Message queues | All processors | Message routing |
| `SeedSync.ProcessingServer` | WCF clients | Database, external APIs | Legacy sync hub |
| `SeedRoot.Website` | User interface | All business libraries | Primary UI |

### **Specialized Service Projects** (Domain-Specific)
| Service Category | Input Data | Processing | Output |
|------------------|------------|------------|--------|
| Finance Processors | Financial transactions | Tax/commission calculation | Updated financial records |
| Billing Processors | Usage data | Billing calculations | Invoices and charges |
| Sync Services | External system data | Data transformation | Internal system updates |

---

## Conclusion

The Cantaloupe Seed Platform represents a mature, enterprise-scale vending machine management system with a well-architected separation of concerns. The solution successfully balances legacy system support with modern development practices, providing a robust foundation for continued growth and evolution.

**Key Architectural Strengths:**
- **Modular Design**: Clear separation between platform, business, and application layers
- **Multi-Target Support**: Compatibility with both legacy and modern .NET frameworks  
- **Service-Oriented Architecture**: Decoupled processors and services for scalability
- **Comprehensive Integration**: Extensive third-party system connectivity

**Communication Patterns:**
- **Synchronous**: Direct references, HTTP APIs, WCF services
- **Asynchronous**: Service Bus messaging, background processors
- **Data Access**: Multi-layer data architecture with abstraction and optimization

This architecture supports Cantaloupe's complex business requirements while maintaining flexibility for future enhancements and technology migrations.
