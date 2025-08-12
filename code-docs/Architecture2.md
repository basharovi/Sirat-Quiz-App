# Seed.Aeon.Website Architecture Documentation

## Overview

Seed.Aeon.Website is a comprehensive vending machine management system built on ASP.NET Framework 4.8. The application provides a complete solution for managing vending operations, including machine management, delivery services, cashless transactions, warehouse operations, and financial management.

## Technology Stack

- **Framework**: ASP.NET Framework 4.8
- **Architecture**: MVC (Model-View-Controller) with Web Forms
- **Database**: SQL Server with Entity Framework
- **UI**: Razor Views, Web Forms, Vue.js components
- **Dependency Injection**: Microsoft.Extensions.DependencyInjection
- **Build System**: MSBuild
- **Package Management**: NuGet

## Project Structure

### Core Application Files
- `Global.asax.cs` - Application startup and configuration
- `ApplicationConfiguration.cs` - Application settings and configuration
- `Web.config` - Web application configuration
- `Seed.Aeon.Website.csproj` - Project file with dependencies

### Key Directories

#### Controllers
- `Controllers/` - MVC Controllers handling HTTP requests
- `BaseController.cs` - Base controller with common functionality
- `AccountController.cs` - Authentication and user management
- `SearchController.cs` - Search functionality
- `VueDataController.cs` - Vue.js data endpoints
- `VueLandingController.cs` - Landing page controller

#### Models
- `Models/` - Data models and view models
- `Models/VueDataModels/` - Vue.js data models
- `Models/Controls/` - UI control models
- `Models/SharedModels/` - Shared data models

#### Features
The application is organized into feature-based modules:

##### Machine Management
- `MachineFeatures/` - Machine management functionality
  - `MachineEditFeature/` - Machine editing
  - `MachineListFeature/` - Machine listing
  - `MachineDetailHistoryFeature/` - Machine history
  - `MachineMapFeature/` - Machine mapping
  - `MachineCommon/` - Shared machine functionality

##### Delivery Services
- `DeliveryFeatures/` - Delivery management
  - `DeliveryOrderEditFeature/` - Order editing
  - `DeliveryOrderListFeature/` - Order listing
  - `DeliveryPointFeature/` - Delivery points
  - `DeliveryPaymentFeature/` - Payment processing
  - `DeliveryCommon/` - Shared delivery functionality

##### Cashless Transactions
- `CashlessFeatures/` - Cashless payment processing
  - `CashlessTransactionFeature/` - Transaction management
  - `CashlessSalesAnalysisFeature/` - Sales analysis
  - `CashlessReconciliationFeature/` - Reconciliation
  - `CashlessCalculatorFeature/` - Calculator functionality
  - `CashlessMachinesFeature/` - Machine cashless features

##### Warehouse Management
- `WarehouseFeatures/` - Warehouse operations
  - `WarehouseFeature/` - Core warehouse functionality
  - `WarehouseReceiveFeature/` - Receiving operations
  - `WarehouseTransferFeature/` - Transfer operations
  - `WarehouseInventoryFeature/` - Inventory management
  - `WarehousePurchaseOrderFeature/` - Purchase orders

##### Financial Management
- `FinanceFeatures/` - Financial operations
  - `SalesAdjustmentsFeature/` - Sales adjustments
  - `SubsidyPlanEditFeature/` - Subsidy management
  - `CommissionPlansFeature/` - Commission plans
  - `TaxJurisdictionsFeature/` - Tax management

##### Setup and Configuration
- `SetupFeatures/` - System setup and configuration
  - `CustomerFeature/` - Customer management
  - `LocationFeature/` - Location management
  - `RouteFeature/` - Route management
  - `ItemFeature/` - Item management
  - `UserFeature/` - User management

##### Alerts and Monitoring
- `AlertsFeatures/` - Alert system
  - `MachineAlertsFeature/` - Machine alerts
  - `ServiceTicketEditFeature/` - Service ticket management
  - `ServiceTicketDispatchFeature/` - Ticket dispatch
  - `SmartCoolerAlertFeature/` - Smart cooler alerts

##### Reports and Analytics
- `ReportsFeatures/` - Reporting system
  - `ReportsEditFeature/` - Report editing
  - `DashboardsFeature/` - Dashboard functionality
  - `SimpleSqlFeature/` - SQL query interface
  - `ReportsListFeature/` - Report listing

##### Micromarket Management
- `MicromarketFeatures/` - Micromarket operations
  - `MicromarketEditFeature/` - Micromarket editing
  - `MicromarketListFeature/` - Micromarket listing
  - `MicromarketDetailFeature/` - Micromarket details
  - `MicromarketSaleFeature/` - Sales management

##### Scheduling
- `SchedulingFeatures/` - Scheduling system
  - `SchedulingFeature/` - Core scheduling
  - `MultiRouteSchedulingFeature/` - Multi-route scheduling
  - `DriverCheckInFeature/` - Driver check-in
  - `DynamicParFeature/` - Dynamic PAR management

##### Cash Management
- `CashFeatures/` - Cash handling
  - `CashInputFeature/` - Cash input
  - `CashImportFeature/` - Cash import
  - `CashTicketEditFeature/` - Ticket editing
  - `CashHistoryFeature/` - Cash history

#### Common Components
- `Common/` - Shared functionality
  - `Controls/` - Custom controls
  - `Device/` - Device management
  - `GroupCommon/` - Group functionality
  - `MachineCommon/` - Machine common functionality
  - `SearchCommon/` - Search functionality

#### Views and Templates
- `Views/` - MVC Views
- `ViewTemplates/` - View templates
- `App_Code/` - Code-behind files
- `Content/` - CSS, JavaScript, and static content
- `Images/` - Image assets

#### Configuration
- `App_Data/` - Application data
- `App_Themes/` - Theme definitions
- `Properties/` - Assembly properties
- `Scripts/` - JavaScript files

## Architecture Patterns

### Dependency Injection
The application uses Microsoft.Extensions.DependencyInjection for dependency management. Services are registered in `Global.asax.cs` using extension methods for each feature module.

### Repository Pattern
Data access is implemented using the Repository pattern with Entity Framework. Each feature module has its own repository classes for data access.

### MVC Pattern
The application follows the Model-View-Controller pattern with:
- **Models**: Data models and view models
- **Views**: Razor views and Web Forms
- **Controllers**: HTTP request handlers

### Feature-Based Organization
The application is organized into feature modules, each containing:
- Controllers for the feature
- Models specific to the feature
- Views for the feature
- Repository classes for data access
- Service classes for business logic

## Key Dependencies

### Internal Libraries
- `Cantaloupe.Seed` - Core Seed functionality
- `Cantaloupe.Aeon.Core` - Aeon core functionality
- `Cantaloupe.Aeon.NetFramework` - Aeon .NET Framework components
- `Cantaloupe.Data` - Data access layer
- `Cantaloupe.Web` - Web framework components

### Business Libraries
- `Cantaloupe.Alerts` - Alert system
- `Cantaloupe.Billing` - Billing functionality
- `Cantaloupe.Cashless` - Cashless payment processing
- `Cantaloupe.Delivery` - Delivery management
- `Cantaloupe.Finance` - Financial operations
- `Cantaloupe.Scheduling` - Scheduling system
- `Cantaloupe.Warehousing` - Warehouse operations

### Platform Libraries
- `Cantaloupe.CustomFields` - Custom field system
- `Cantaloupe.ImportExport` - Import/export functionality
- `Cantaloupe.Reports` - Reporting system
- `Cantaloupe.TimeManagement` - Time management

## Configuration

### Application Settings
The application uses a centralized configuration system in `ApplicationConfiguration.cs` with settings for:
- Feature toggles
- External service URLs
- Timeout values
- Feature-specific configurations

### Web Configuration
`Web.config` contains:
- Database connection strings
- Authentication settings
- Session configuration
- Custom sections for various features

## Security

### Authentication
- Custom authentication system
- User session management
- Role-based access control

### Authorization
- Feature-based permissions
- Location-based access control
- User attribute management

## Performance Considerations

### Caching
- Application-level caching
- Session-based caching
- Database query optimization

### Scalability
- Stateless design where possible
- Database connection pooling
- Asynchronous operations for long-running tasks

## Integration Points

### External Services
- SeedSync for device synchronization
- ServiceBus for messaging
- External payment processors
- Third-party device providers

### APIs
- RESTful APIs for Vue.js components
- SOAP services for legacy integration
- WebSocket connections for real-time updates

## Deployment

### Build Configuration
- Debug and Release configurations
- Precompilation for production
- Assembly signing

### Deployment Targets
- IIS web servers
- Load balancer configuration
- Database server separation

## Monitoring and Logging

### Application Insights
- Performance monitoring
- Error tracking
- Usage analytics

### Logging
- Structured logging
- Error reporting
- Audit trails

## Development Workflow

### Code Organization
- Feature-based module organization
- Shared common components
- Consistent naming conventions

### Testing
- Unit testing framework
- Integration testing
- Browser testing support

### Build Process
- MSBuild-based compilation
- NuGet package management
- Automated deployment scripts 