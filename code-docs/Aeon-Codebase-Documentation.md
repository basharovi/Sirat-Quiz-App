# Aeon Codebase Documentation

*Last Updated: August 4, 2025*

## Overview

The Aeon system is a comprehensive .NET web application platform with both legacy (.NET Framework 4.8) and modern (.NET 8.0) components. It features a multi-layered architecture with ASP.NET Core backend services, Vue.js frontend applications, and extensive testing infrastructure. The system appears to be designed for user authentication, website management, and delivery web ordering functionality.

## Project Structure

### Solution Files
- `Aeon.slnf` - Main solution filter
- `Aeon.Core.slnf` - Core library components
- `Aeon.SignIn.Website.slnf` - Sign-in web application
- `Aeon.NetFramework.slnf` - Legacy .NET Framework components
- `Aeon.UnitTests.slnf` - Unit testing projects
- `Seed.Aeon.UserAttributes.slnf` - User attributes management
- `Seed.Aeon.Website.slnf` - Main Aeon website

### Core Projects

#### Aeon.Core
**Target Frameworks:** .NET Framework 4.8, .NET 8.0
**Purpose:** Core business logic and shared functionality

Key Components:
- `ApplicationConfiguration.cs` - Application-wide configuration management
- `LocalizationConfiguration.cs` - Internationalization setup
- `AeonCultureManager.cs` - Culture and localization management
- `IServiceCollectionExtensions.cs` - Dependency injection configuration
- `MissedTranslationCatcherConfiguration.cs` - Translation debugging

Features:
- **Security:** Authorization and authentication management
- **Banners:** Banner management system
- **Common:** Shared utilities and helpers
- **DeliveryWebOrdering:** E-commerce/ordering functionality
- **AeonWebsiteRedirecting:** URL redirection management

#### Aeon.SignIn.Website
**Target Framework:** .NET 8.0
**Purpose:** Modern ASP.NET Core web application for user authentication

Key Files:
- `Program.cs` - Application entry point
- `Startup.cs` - Service configuration and middleware pipeline
- `ApplicationConfiguration.cs` - App-specific configuration
- `Aeon.SignIn.Website_OpenAPI.json` - API documentation

Feature Organization:
- **SignInFeature/** - User authentication logic
- **ForgotPasswordFeature/** - Password recovery
- **ResetPasswordFeature/** - Password reset functionality
- **VerifyUserFeature/** - User verification processes
- **DeliveryWebOrderingFeature/** - Ordering system integration
- **BrowserTestsFeature/** - Browser automation testing
- **DataContextFeature/** - Data access layer

Configuration Files:
- `appsettings.yaml` - Base application settings
- `appsettings.prod.yaml` - Production environment settings
- `appsettings.qabt.yaml` - QA/BT environment settings

#### Aeon.NetFramework
**Target Framework:** .NET Framework 4.8
**Purpose:** Legacy support and compatibility layer

Key Components:
- `HttpApplication.cs` - Global application events
- `AeonWebsiteRedirectManager.cs` - URL redirection for legacy systems
- `CultureCookieManager.cs` - Culture management via cookies
- `IServiceCollectionExtensions.cs` - DI configuration for .NET Framework

Legacy Features:
- **Controllers/** - MVC controllers
- **Controls/** - Web controls
- **Models/** - Data models
- **Views/** - Razor views
- **Security/** - Authentication/authorization

#### Frontend Applications

##### Aeon.SignIn.Website.VueJS
**Framework:** Vue.js 3 with TypeScript
**Build Tool:** Vite
**Styling:** Tailwind CSS

Project Structure:
```
src/
├── components/          # Reusable Vue components
├── pages/              # Page-level components
├── router/             # Vue Router configuration
├── services/           # API service layer
├── stores/             # Pinia state management
├── types/              # TypeScript type definitions
└── utils/              # Utility functions
```

Key Files:
- `package.json` - Dependencies and scripts
- `vite.config.build.json` - Build configuration
- `tailwind.config.ts` - Tailwind CSS configuration
- `tsconfig.json` - TypeScript configuration
- `eslint.config.ts` - ESLint configuration
- `components.json` - Component library configuration

Features:
- Auto-generated TypeScript interfaces from C# models
- Modern Vue 3 Composition API
- Responsive design with Tailwind CSS
- Type-safe API communication
- Component-based architecture

##### Seed.Aeon.Website.VueJS
Similar Vue.js 3 application for the main Aeon website functionality.

### Test Projects

#### Aeon.SignIn.Website.Tests
**Framework:** NUnit with FluentAssertions and Moq

Testing Infrastructure:
- `BaseAeonSignInWebsiteTester.cs` - Base test class
- `BaseControllerTester.cs` - Controller testing utilities
- `MockedTranslator.cs` - Translation mocking
- `AntiForgeryStateTester.cs` - CSRF protection testing
- `LocalizedResourcesTester.cs` - Localization testing

Test Organization:
- Feature-based test folders matching main application structure
- Integration testing capabilities
- Mocked external dependencies
- Comprehensive assertion patterns

#### Testing Patterns
The codebase follows consistent testing patterns:

```csharp
// Example test structure found in codebase
public class BaseLocalizedImportExportTester<TModel>
{
    protected virtual void SetupMocks() { }
    protected virtual void AssertResults() { }
    protected virtual void PerformAction() { }
}
```

Common Testing Tools:
- **NUnit** - Test framework
- **FluentAssertions** - Readable assertions
- **Moq** - Mocking framework
- **Custom base classes** - Shared test functionality

## Architecture Patterns

### Dependency Injection
The system uses Microsoft.Extensions.DependencyInjection throughout:

```csharp
// Pattern found in IServiceCollectionExtensions
public static class IServiceCollectionExtensions
{
    public static IServiceCollection AddAeonCore(this IServiceCollection services)
    {
        // Service registrations
        return services;
    }
}
```

### Configuration Management
Configuration follows the ASP.NET Core patterns:
- YAML-based configuration files
- Environment-specific overrides
- Strongly-typed configuration classes
- Options pattern implementation

### Localization
Comprehensive internationalization support:
- `AeonCultureManager` for culture management
- Resource-based translations
- Missing translation detection
- Culture-specific routing and content

### Feature-Based Organization
Both backend and frontend follow feature-based folder organization:
- Each feature contains its own controllers, models, services, and tests
- Clear separation of concerns
- Modular architecture enabling independent development

## Technology Stack

### Backend
- **.NET 8.0** - Modern runtime
- **.NET Framework 4.8** - Legacy support
- **ASP.NET Core** - Web framework
- **Entity Framework** (likely, based on DataContext references)
- **OpenAPI/Swagger** - API documentation

### Frontend
- **Vue.js 3** - Frontend framework
- **TypeScript** - Type safety
- **Vite** - Build tool and dev server
- **Tailwind CSS** - Utility-first CSS framework
- **Vue Router** - Client-side routing
- **Pinia** - State management

### Testing
- **NUnit** - Unit testing framework
- **FluentAssertions** - Assertion library
- **Moq** - Mocking framework
- **Custom testing infrastructure** - Domain-specific test utilities

### Build & Development
- **MSBuild** - Build system
- **ESLint** - JavaScript/TypeScript linting
- **Prettier** (likely) - Code formatting
- **Solution filters** - Selective project building

## Key Features

### Authentication & Authorization
- User sign-in functionality
- Password reset and recovery
- User verification processes
- Role-based access control (inferred from Security folders)

### Internationalization
- Multi-language support
- Culture-based routing
- Resource file management
- Missing translation detection

### E-commerce Integration
- Delivery web ordering system
- Shopping cart functionality (inferred)
- Order management

### Content Management
- Banner management system
- Website redirection capabilities
- Dynamic content delivery

### User Management
- User attributes system
- Profile management
- Account verification

## Development Practices

### Code Organization
- Feature-driven development
- Clear separation between frontend and backend
- Consistent naming conventions
- Comprehensive test coverage

### Configuration Management
- Environment-specific configurations
- YAML-based settings
- Centralized configuration classes

### API Design
- RESTful API patterns
- OpenAPI documentation
- Type-safe client-server communication

### Testing Strategy
- Unit tests for individual components
- Integration tests for feature workflows
- Browser automation testing
- Mocked external dependencies

## File Naming Conventions

### Backend
- **Controllers:** `{Feature}Controller.cs`
- **Models:** `{Entity}Model.cs`
- **Services:** `{Service}Service.cs`
- **Tests:** `{Component}Tester.cs`
- **Configuration:** `{Purpose}Configuration.cs`

### Frontend
- **Components:** PascalCase `.vue` files
- **Pages:** PascalCase page components
- **Services:** `{service}.service.ts`
- **Types:** `{entity}.types.ts`
- **Stores:** `{feature}.store.ts`

## Notable Architectural Decisions

### Multi-Target Framework Support
The core library targets both .NET Framework 4.8 and .NET 8.0, enabling:
- Gradual migration from legacy systems
- Shared business logic across different runtimes
- Backward compatibility maintenance

### Separate Frontend Applications
Vue.js applications are separate projects, not embedded resources:
- Independent deployment capabilities
- Modern frontend tooling
- Clear API boundaries
- Type-safe client-server communication

### Feature-Based Organization
Both backend and frontend organize code by business features:
- Improved maintainability
- Clear ownership boundaries
- Easier parallel development
- Reduced coupling between features

### Comprehensive Testing Infrastructure
Extensive testing setup with custom base classes:
- Consistent testing patterns
- Reduced test setup overhead
- Comprehensive coverage expectations
- Integration testing capabilities

## Future Considerations

Based on the architecture analysis, potential areas for evolution:

1. **Full .NET 8.0 Migration** - Eventually phase out .NET Framework 4.8 components
2. **Microservices Architecture** - Feature modules could evolve into independent services
3. **API Versioning** - Implement versioning strategy for API evolution
4. **Performance Monitoring** - Add application performance monitoring
5. **Container Deployment** - Dockerize applications for modern deployment
6. **GraphQL Integration** - Consider GraphQL for complex data fetching scenarios

## Getting Started

### Prerequisites
- .NET 8.0 SDK
- .NET Framework 4.8 Developer Pack
- Node.js (for Vue.js applications)
- Visual Studio or VS Code

### Build Commands
```powershell
# Backend
dotnet build Aeon.slnf

# Frontend
cd Aeon.SignIn.Website.VueJS
npm install
npm run dev
```

### Test Execution
```powershell
# Run all tests
dotnet test Aeon.UnitTests.slnf

# Run specific test project
dotnet test Aeon.SignIn.Website.Tests
```

---

*This documentation provides a comprehensive overview of the Aeon codebase architecture. It should be updated as the system evolves and new features are added.*
