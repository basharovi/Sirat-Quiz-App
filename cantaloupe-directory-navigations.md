# Cantaloupe Directory Navigation Guide

## Purpose
Fast navigation and directory information for the Cantaloupe monorepo, optimized for efficient codebase exploration by developers and AI agents.

## 🗺️ Quick Navigation Map

### Core Locations (Most Important)
```
C:\Cantaloupe\
├── Versioned/main/Src/           🎯 MAIN CODEBASE
│   ├── Aeon/Seed.Aeon.Website/   🌐 AEON Web Application
│   ├── SeedRoot/                 🌱 SeedRoot Platform  
│   └── Libraries/                📚 Shared Libraries
├── Helper/                       📖 Documentation & Utilities
│   ├── code-docs/               📚 Architecture & Business Logic Docs
│   └── cantaloupe-directory-navigations.md (this file)
└── Websites/                     🌐 Additional Web Projects
```

### Feature-Based Organization Pattern
```
DeliveryFeatures/
├── DeliveryOrderEditFeature/
│   ├── DeliveryOrderEditController.cs    🎮 API Controller
│   ├── Repository.cs                     💾 Data Access  
│   ├── Models/                           📋 Request/Response Models
│   └── Scripts/                          💻 Frontend (TypeScript/Vue)
├── DeliveryMasterInvoiceEditFeature/     
└── [Other Features]/                     
```

## 🚀 Fast Exploration Shortcuts

### When You Need To Find...

**🎮 Controllers (API Endpoints)**
```
Versioned/main/Src/Aeon/Seed.Aeon.Website/*/
└── *Controller.cs files
```

**💾 Data Access (Repositories)**  
```
Versioned/main/Src/Aeon/Seed.Aeon.Website/*/
└── Repository.cs files
```

**🗄️ Database Entities**
```
Versioned/main/Src/Libraries/Business/Data/
├── Data.OperatorSchema/Entities/     (Branch, Machine, DeliveryOrder, etc.)
└── Data.SeedMasterSchema/Entities/   (User, Permission, etc.)
```

**💻 Frontend Components (Vue.js)**
```
Versioned/main/Src/Aeon/Seed.Aeon.Website/Scripts/Cantaloupe.Seed.Aeon/
└── DeliveryFeatures/*/              (TypeScript + Vue components)
```

**📊 Database Scripts**
```
Versioned/main/DBScripts/
├── Core/                            (Schema changes)
├── Data/                            (Data updates)  
└── [Environment]/                   (Environment-specific)
```

**🧪 Tests**
```
Versioned/testcasesintegration/      (Integration tests by feature)
Versioned/testcasesbrowser/          (Browser tests by feature)
```

## 🔍 Common File Patterns & Examples

### Business Feature Implementation
**Example: Delivery Order Management**
```
DeliveryOrderEditFeature/
├── DeliveryOrderEditController.cs           # API: GET/POST/PUT/DELETE endpoints
├── Repository.cs                            # Data: LoadOrder(), SaveOrder(), etc.
├── Models/
│   ├── DeliveryOrderModel.cs               # Response model
│   ├── CreateDeliveryOrderModel.cs         # Request model  
│   └── UpdateDeliveryOrderModel.cs         # Update model
└── Scripts/Cantaloupe.Seed.Aeon/DeliveryOrderEditScripts/
    ├── RootViewModel.ts                     # Main Vue component logic
    ├── DeliveryOrderEdit.vue                # Vue component
    └── [Supporting TypeScript files]
```

### Entity Relationship Pattern
**Example: Delivery System Entities**  
```
Data.OperatorSchema/Entities/
├── DeliveryOrder.cs                         # Main delivery entity
├── DeliveryOrderPack.cs                     # Line items  
├── DeliveryMasterInvoice.cs                 # Grouped invoices
├── DeliveryPayment.cs                       # Payment records
└── Branch.cs, Machine.cs, etc.             # Related entities
```

### Database Script Pattern
**Example: Adding New Feature**
```
DBScripts/Core/
└── 2025.08.17.14.30.00-AddDeliveryFeatureX-ABC.sql
    # Naming: YYYY.MM.DD.HH.MM.SS-Description-InitialsDev.sql
```

## 🎯 AI Fast Exploration Tips

### For Quick File Discovery
1. **Use semantic_search**: Search for concepts across codebase
2. **Use file_search**: Find files by name patterns (`*Controller.cs`, `*Repository.cs`)
3. **Use grep_search**: Find code patterns within specific directories

### For Understanding Business Logic
1. **Start with Controllers**: Find the API endpoints for a feature
2. **Follow to Repository**: See how data is accessed/saved
3. **Check Entities**: Understand the data model
4. **Review Frontend**: See how users interact with the feature

### For Database Changes
1. **Check DBScripts**: Look for existing patterns
2. **Review Entities**: See current schema structure  
3. **Follow naming conventions**: Use Helper/code-docs/Technical-Patterns/database-script-patterns.md

## 📚 Integration with Documentation System

**This file connects to:**
- [Code Documentation](code-docs/0-SEARCH-INDEX.md) - Organized docs by category
- [Technical Patterns](code-docs/Technical-Patterns/) - Implementation patterns
- [Business Domains](code-docs/Business-Domains/) - Business logic explanations
- [GitHub Navigation](.github/copilot-initialization.md) - AI routing system

**Usage Pattern:**
1. **Quick file location** → Use this file
2. **Understand what files do** → Use code-docs system
3. **Implement similar patterns** → Use Technical-Patterns docs
