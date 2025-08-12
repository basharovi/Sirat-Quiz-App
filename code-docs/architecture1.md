# Seed.Aeon.Website Architecture Documentation

## Overview
Seed.Aeon.Website is a comprehensive ASP.NET MVC web application built on .NET Framework 4.8 that serves as the primary management interface for Cantaloupe's vending machine operations platform. The application follows a feature-based architecture with extensive business logic for managing vending operations, scheduling, reporting, and financial transactions.

## File + Folder Structure

### Root Level Structure
```
Seed.Aeon.Website/
├── Controllers/                 # MVC Controllers
├── Models/                     # View Models and DTOs
├── Views/                      # Razor Views
├── Common/                     # Shared utilities and helpers
├── App_Code/                   # Shared Razor helpers and code files
├── Scripts/                    # JavaScript/TypeScript files
├── Content/                    # CSS and static content
├── Images/                     # Image assets
├── Controls/                   # Web User Controls
├── Features/                   # Feature-based modules
│   ├── AlertsFeatures/
│   ├── AssetTrackingFeature/
│   ├── CashFeatures/
│   ├── CashlessFeatures/
│   ├── DeliveryFeatures/
│   ├── FinanceFeatures/
│   ├── MachineFeatures/
│   ├── MicromarketFeatures/
│   ├── PantryFeatures/
│   ├── PricingFeatures/
│   ├── ReportsFeatures/
│   ├── SchedulingFeatures/
│   ├── SetupFeatures/
│   ├── TruckSettingsFeature/
│   └── WarehouseFeatures/
├── Properties/                 # Assembly properties
├── bin/                       # Compiled binaries
├── obj/                       # Build artifacts
├── Web/                       # Web-specific configurations
├── Translation/               # Localization resources
├── LocalizationResources/     # Additional localization files
└── _BinDeployableAssemblies/  # SQL Server Compact assemblies
```

### Companion Projects
```
Seed.Aeon.Website.Tests/       # Unit and integration tests
Seed.Aeon.Website.VueJS/       # Modern Vue.js frontend components
```

## What Each Part Does

### Core Application Components

#### Controllers (`/Controllers/`)
- **BaseController.cs**: Base class for all controllers, handles common functionality like redirect models and last action management
- **HomeController.cs**: Main dashboard and landing page logic
- **AccountController.cs**: User authentication and account management
- **SearchController.cs**: Global search functionality across entities
- **VueDataController.cs**: API endpoints for Vue.js components
- **SpaController.cs**: Single Page Application routing support
- **MediaController.cs**: File and media handling

#### Models (`/Models/`)
- **SharedModels/**: Common view models used across features
- **VueDataModels/**: Models specifically for Vue.js integration
- **AccountModels/**: User account and authentication models
- **SearchModels/**: Search functionality models
- **RouteChoosing/**: Route selection and navigation models
- **Controls/**: Models for reusable UI components

#### Common Utilities (`/Common/`)
- **CommonManager.cs**: Central business logic coordinator
- **RepositoryHelper.cs**: Data access abstraction layer
- **UrlHelperExtensions.cs**: URL generation helpers for various features
- **TranslationHelper.cs**: Localization support
- **Utilities.cs**: General utility functions
- **Device/**: Device management utilities
- **Controls/**: Shared UI control components

### Feature Modules

Each feature module follows a consistent pattern:
- **Controllers/**: Feature-specific MVC controllers
- **Models/**: Feature-specific view models and DTOs
- **Views/**: Razor views for the feature
- **Common/**: Shared utilities within the feature
- **Controls/**: Reusable UI components for the feature

#### Key Features:
- **AlertsFeatures**: Machine alerts, service tickets, and notification management
- **CashFeatures**: Cash collection, reconciliation, and reporting
- **CashlessFeatures**: Cashless payment processing and analytics
- **DeliveryFeatures**: Delivery scheduling, invoicing, and tracking
- **MachineFeatures**: Vending machine configuration and management
- **ReportsFeatures**: Business intelligence and reporting system
- **SchedulingFeatures**: Route and maintenance scheduling
- **WarehouseFeatures**: Inventory and warehouse management

### Frontend Architecture

#### Traditional ASP.NET MVC
- **Views/**: Razor views with server-side rendering
- **Scripts/**: jQuery-based JavaScript with TypeScript
- **Content/**: CSS styling and themes
- **Controls/**: Server-side web controls

#### Modern Vue.js Integration (`Seed.Aeon.Website.VueJS/`)
- **src/components/**: Vue.js components for modern UI
- **src/views/**: Vue.js page components
- **src/stores/**: Pinia state management
- **src/composables/**: Reusable Vue composition functions

## Database Model Relations

The application uses Entity Framework with the following data access patterns:

### Data Access Layer
- **Repository Pattern**: Implemented through `RepositoryHelper.cs`
- **Unit of Work**: Transaction management across repositories
- **Entity Framework**: ORM for database operations
- **SQL Server**: Primary database backend
- **SQL Server Compact**: For local/embedded scenarios

### Key Entity Relationships
Based on the codebase structure, the main entities include:

#### Core Entities
- **Machine**: Central entity representing vending machines
- **Location**: Physical locations where machines are deployed
- **Customer**: Clients who own or lease machines
- **User**: System users with various roles and permissions
- **Branch**: Organizational units for multi-branch operations

#### Operational Entities
- **DeliveryOrder**: Product delivery scheduling and tracking
- **CashTicket**: Cash collection records
- **ServiceTicket**: Maintenance and service requests
- **Schedule**: Route and maintenance scheduling
- **Inventory**: Product and stock management

#### Financial Entities
- **Commission**: Sales commission calculations
- **Tax**: Tax jurisdiction and calculation rules
- **Pricing**: Product pricing and markup rules
- **Invoice**: Billing and invoicing records

### Entity Relationships
```
Customer 1:* Location 1:* Machine
Machine 1:* CashTicket
Machine 1:* ServiceTicket
Machine 1:* DeliveryOrder
Location 1:* Schedule
User *:* Machine (assignments)
Branch 1:* Customer
```

## Service Layers

### Core Services
- **CommonManager**: Central service coordinator
- **SessionManager**: User session management
- **UserCacheManager**: User-specific data caching
- **LastMadeActionManager**: User action tracking
- **SignInUrlResolver**: Authentication URL management

### Feature-Specific Services
Each feature module contains its own service layer:
- **AlertsManager**: Alert processing and notification
- **DeliveryManager**: Delivery scheduling and tracking
- **CashManager**: Cash handling and reconciliation
- **ReportsManager**: Report generation and data aggregation
- **SchedulingManager**: Route and schedule optimization

### External Integrations
- **SalesForce Integration**: CRM system connectivity
- **Email Services**: Automated email notifications
- **Payment Processing**: Cashless payment integration
- **Reporting Services**: Business intelligence platform

## Testing Framework

### Test Structure (`Seed.Aeon.Website.Tests/`)
- **Unit Tests**: Feature-specific unit tests
- **Integration Tests**: Cross-component integration testing
- **Mock Framework**: Comprehensive mocking for isolated testing
- **BaseAeonTester.cs**: Common test infrastructure

### Test Categories
- **Controller Tests**: MVC controller testing
- **Service Tests**: Business logic validation
- **Model Tests**: View model and data validation
- **Import/Export Tests**: Data migration testing
- **Localization Tests**: Multi-language support testing

### Testing Patterns
- **Arrange-Act-Assert**: Standard test structure
- **Mocked Dependencies**: Isolated unit testing
- **Test Data Builders**: Consistent test data creation
- **Database Integration**: Real database testing scenarios

## State Management

### Server-Side State
- **Session State**: User session data in `SessionManager`
- **Cache State**: Application-level caching for performance
- **User Cache**: User-specific cached data via `UserCacheManager`
- **Request State**: Per-request state in MVC controllers

### Client-Side State
- **ViewState**: ASP.NET WebForms controls state
- **JavaScript State**: jQuery-based component state
- **Vue.js State**: Pinia stores for modern components
- **Local Storage**: Browser-based persistent state

### State Flow
```
Database → Repository → Service Layer → Controller → View Model → View
                                                               ↓
                                                    JavaScript/Vue.js
```

## How Services Connect

### Dependency Injection
- **DependencyResolver**: ASP.NET MVC dependency resolution
- **Service Locator Pattern**: Runtime service resolution
- **Constructor Injection**: Primary DI pattern

### Service Communication
- **Direct Dependencies**: Services inject required dependencies
- **Event-Driven**: Some features use event-based communication
- **API Layer**: RESTful APIs for Vue.js component communication
- **Message Passing**: Internal messaging for decoupled communication

### Integration Points
1. **Authentication**: Single sign-on integration
2. **Data Access**: Shared repository layer
3. **Caching**: Centralized cache management
4. **Logging**: Unified logging infrastructure
5. **Localization**: Shared translation services

### External Service Integration
- **Payment Gateways**: Cashless payment processing
- **Email Services**: Notification and communication
- **Reporting Platform**: Business intelligence integration
- **Mobile APIs**: Mobile application backend services

## Technology Stack

### Backend
- **.NET Framework 4.8**: Core runtime
- **ASP.NET MVC**: Web framework
- **Entity Framework**: ORM
- **SQL Server**: Primary database
- **IIS**: Web server

### Frontend
- **Razor Views**: Server-side templating
- **jQuery**: JavaScript framework
- **TypeScript**: Type-safe JavaScript
- **Vue.js 3**: Modern frontend framework
- **Vite**: Build tool for Vue.js
- **Tailwind CSS**: Utility-first CSS

### Development Tools
- **Visual Studio**: Primary IDE
- **MSBuild**: Build system
- **NuGet**: Package management
- **npm**: Frontend package management

## Architecture Patterns

### Primary Patterns
- **Model-View-Controller (MVC)**: Main architectural pattern
- **Repository Pattern**: Data access abstraction
- **Service Layer Pattern**: Business logic encapsulation
- **Feature-Based Organization**: Modular code organization

### Cross-Cutting Concerns
- **Localization**: Multi-language support throughout
- **Authentication/Authorization**: Role-based security
- **Logging**: Comprehensive application logging
- **Caching**: Performance optimization
- **Exception Handling**: Centralized error management

## Deployment Architecture

### Build Process
- **MSBuild**: Compilation and packaging
- **Web Deploy**: Deployment automation
- **SQL Server Compact**: Embedded database deployment
- **Asset Bundling**: CSS/JS optimization

### Environment Support
- **Development**: Local development environment
- **Testing**: Automated testing environment
- **Staging**: Pre-production validation
- **Production**: Live deployment environment
