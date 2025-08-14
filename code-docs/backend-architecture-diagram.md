# Cantaloupe Backend Architecture

```mermaid
flowchart TB
    subgraph "Frontend"
        VueApp[Vue 3 + TypeScript Application]-->|API Calls|APIControllers
    end

    subgraph "ASP.NET Core Web Application"
        WebApp[ASP.NET Core Web App]-->|Contains|MVCControllers
        WebApp-->|Contains|APIControllers[API Controllers]
        WebApp-->|Contains|RazorViews[Razor Views]
        MVCControllers[MVC Controllers]-->|Use|RazorViews
    end

    subgraph "Business Layer"
        Services[Service Layer]-->|Uses|Repositories
        Services-->|Uses|ComponentModel
        MVCControllers-->|Use|Services
        APIControllers-->|Use|Services
    end

    subgraph "Data Access Layer"
        Repositories[Repositories]-->|Query|Database[(Database)]
        EntityDataAccess[Entity Data Access]-->|Accesses|Database
        Repositories-->|Use|EntityDataAccess
        DataAccessCreator[DataAccessCreator]-->|Creates|EntityDataAccess
    end

    subgraph "Domain Layer"
        ComponentModel[Cantaloupe.ComponentModel]-->|Validates|Business[Business Rules]
        SeedMasterSchema[SeedMaster Schema]-->|Defines|Entities[Domain Entities]
    end

    subgraph "Test Layer"
        direction TB
        UnitTests[Unit Tests]-->|Test|Services
        UnitTests-->|Mock|Repositories
        UnitTests-->|Use|NUnit
        UnitTests-->|Use|Moq
        UnitTests-->|Use|FluentAssertions

        IntegrationTests[Integration Tests]-->|Test|Repositories
        IntegrationTests-->|Test|EntityDataAccess
        IntegrationTests-->|Use|NUnit
        IntegrationTests-->|Use|FluentAssertions
        IntegrationTests-->|Extend|BaseTester[BaseTester]

        BaseTester-->|Resolves|DataAccessCreator
        BaseTester-->|Sets Up|TestEnvironment[Test Environment]

        DatabaseTests[Database Tests]-->|Validate|Database
        DatabaseTests-->|Test|BusinessRules["Business Rules (DB Layer)"]
        DatabaseTests-->|Extend|BaseTester
        FirmwareDowngradeTester[FirmwareDowngradeTester]-->|Extends|DatabaseTests
    end

    subgraph "Cross-Cutting Concerns"
        Logging[Logging Services]
        Configuration[Configuration Services]
        Telemetry[Telemetry]
    end

    Database-->|Enforces|DataIntegrity[Data Integrity Rules]
```

## Key Components

### Web Layer
- **ASP.NET Core Web App**: Hosts both MVC controllers with Razor views and API controllers
- **MVC Controllers**: Handle server-rendered pages
- **API Controllers**: Provide REST endpoints for the Vue frontend

### Business Layer
- **Service Layer**: Implements business logic and orchestrates operations
- **ComponentModel**: Provides validation and business rules

### Data Access Layer
- **Repositories**: Abstract data access operations
- **Entity Data Access**: Direct database access components
- **DataAccessCreator**: Factory for creating data access contexts
- **SeedMaster Schema**: Database schema definitions

### Test Layer
- **Unit Tests**: Test services in isolation with mocked dependencies
- **Integration Tests**: Test repositories and data access with real database
- **Database Tests**: Validate business rules at database level
- **BaseTester**: Base class for integration tests, handles setup
- **FirmwareDowngradeTester**: Tests firmware downgrade rules and constraints

## Technology Stack
- **.NET Framework 4.8**: Legacy components
- **.NET 8**: Modern components
- **ASP.NET Core MVC/Razor**: Web framework
- **NUnit**: Test framework
- **Moq**: Mocking library
- **FluentAssertions**: Assertion library

## Database Interaction Flow
1. Controllers/API endpoints call service methods
2. Services use repositories to access data
3. Repositories use EntityDataAccess for database operations
4. Database enforces data integrity rules (constraints, triggers, etc.)

## Testing Strategy
- Unit tests verify service logic with mocked repositories
- Integration tests verify repository implementations against real database
- Database tests verify business rules enforced at database level
