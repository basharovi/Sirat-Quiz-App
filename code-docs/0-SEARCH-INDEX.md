# Cantaloupe Codebase Documentation Library

## How to Use This Library

This documentation serves as your **"Google Maps"** for the Cantaloupe codebase. When you have questions, start here to find the right document, then dive deeper into the actual code if needed.

**Search Strategy:**
1. 🔍 **Start with FAQ** - Check [Quick Reference](#quick-reference) for immediate answers
2. 🗂️ **Find Files/Directories** - Use [cantaloupe-directory-navigations.md](../cantaloupe-directory-navigations.md) for codebase structure
3. 🏢 **Business Questions** - Check [Business Domains](#business-domains) for user flows and business logic
4. ⚙️ **Technical Questions** - Check [Technical Patterns](#technical-patterns) for code patterns and architecture
5. 🔬 **Feature Details** - Check [Feature Deep Dives](#feature-deep-dives) for specific feature implementations
6. 🗄️ **Database Questions** - Check [DB Entities](#db-entities) for entity relationships and schemas

---

## Business Domains
*Domain overviews, user workflows, and business relationships*

- **[delivery-system-overview.md](Business-Domains/delivery-system-overview.md)** - Master vs standalone invoices, delivery workflow, pricing system
- **[core-business-relationships.md](Business-Domains/core-business-relationships.md)** - Branch, Operator, Customer entity relationships
- **[seed-system-overview.md](Business-Domains/seed-system-overview.md)** - SeedRoot system interconnections and data flow
- **[aeon-website-overview.md](Business-Domains/aeon-website-overview.md)** - AEON website architecture and business processes

---

## Technical Patterns
*Code patterns, API conventions, and architectural guidelines*

- **[code-usage-patterns.md](Technical-Patterns/code-usage-patterns.md)** - C# patterns, enums, money handling, mapping conventions
- **[database-script-patterns.md](Technical-Patterns/database-script-patterns.md)** - SQL script writing rules, naming conventions, validation requirements
- **[backend-architecture-patterns.md](Technical-Patterns/backend-architecture-patterns.md)** - .NET architecture patterns and design decisions
- **[system-architecture-patterns.md](Technical-Patterns/system-architecture-patterns.md)** - Overall system architecture and component relationships
- **[api-controller-patterns.md](Technical-Patterns/api-controller-patterns.md)** - REST API patterns, request/response conventions
- **[frontend-integration-patterns.md](Technical-Patterns/frontend-integration-patterns.md)** - Vue.js integration patterns, TypeScript conventions
- **[sync-integration-patterns.md](Technical-Patterns/sync-integration-patterns.md)** - SeedRoot-AEON sync patterns and data exchange

---

## Feature Deep Dives
*Comprehensive feature implementation details*

- **[pricing-plan-calculation-system.md](Feature-Deep-Dives/pricing-plan-calculation-system.md)** - Complete pricing calculation engine, branch costs, rule precedence
- **[pricing-plan-integration-tests.md](Feature-Deep-Dives/pricing-plan-integration-tests.md)** - Comprehensive integration test documentation with examples
- **[pricing-plan-test-analysis.md](Feature-Deep-Dives/pricing-plan-test-analysis.md)** - Auto-generated analysis of all test cases with detailed breakdown
- **[pricing-plan-user-flow-diagrams.md](Feature-Deep-Dives/pricing-plan-user-flow-diagrams.md)** - Visual workflow diagrams and decision trees
- **[delivery-pricing-plan-editing.md](Feature-Deep-Dives/delivery-pricing-plan-editing.md)** - Pricing plan CRUD operations, business rules, validation
- **[delivery-warehouse-sync.md](Feature-Deep-Dives/delivery-warehouse-sync.md)** - Warehouse synchronization process and data flow
- **[aeon-permissions-system.md](Feature-Deep-Dives/aeon-permissions-system.md)** - RBAC implementation, permission bundles, user groups
- **[sync-checkout-system.md](Feature-Deep-Dives/sync-checkout-system.md)** - Checkout synchronization between systems
- **[delivery-workflow-parts/](Feature-Deep-Dives/delivery-workflow-parts/)** - Detailed delivery workflow implementation (9 parts)

---

## DB Entities
*Database entity specifications and relationships*

- **[operator-schema-entities.md](DB-Entities/operator-schema-entities.md)** - OperatorSchema entity mappings and business examples
- **[operator-relationships.md](DB-Entities/operator-relationships.md)** - Entity relationships with business context
- **[seedmaster-core-entities.md](DB-Entities/seedmaster-core-entities.md)** - Core SeedMaster entities and their purpose
- **[seedmaster-user-entities.md](DB-Entities/seedmaster-user-entities.md)** - User management entities and permissions
- **[seedmaster-business-entities.md](DB-Entities/seedmaster-business-entities.md)** - Business logic entities and relationships
- **[entity-relationship-overview.md](DB-Entities/entity-relationship-overview.md)** - Cross-schema entity relationships and data flow

---

## Quick Reference
*FAQs, code snippets, and troubleshooting guides*

- **[common-questions-faq.md](Quick-Reference/common-questions-faq.md)** - Frequently asked questions with direct answers
- **[pricing-plan-tests-guide.md](Quick-Reference/pricing-plan-tests-guide.md)** - Fast commands and troubleshooting for pricing plan integration tests
- **[code-snippets-recipes.md](Quick-Reference/code-snippets-recipes.md)** - Copy-paste code patterns and utility functions
- **[db-script-quick-guide.md](Quick-Reference/db-script-quick-guide.md)** - Quick DB script writing checklist and examples
- **[delivery-user-workflows.md](Quick-Reference/delivery-user-workflows.md)** - User workflow diagrams and process flows
- **[troubleshooting-guide.md](Quick-Reference/troubleshooting-guide.md)** - Common issues and solutions

---

## Common Questions - Quick Answers

**🏢 Business Questions:**
- *What's the difference between master invoice and standalone invoice?* → [delivery-system-overview.md](Business-Domains/delivery-system-overview.md#invoice-types)
- *How do permissions work in AEON?* → [aeon-permissions-system.md](Feature-Deep-Dives/aeon-permissions-system.md)
- *What's the relationship between Branch, Operator, and Customer?* → [core-business-relationships.md](Business-Domains/core-business-relationships.md)

**⚙️ Technical Questions:**
- *How should I handle money values in code?* → [code-usage-patterns.md](Technical-Patterns/code-usage-patterns.md#money-conventions)
- *What are the enum usage patterns?* → [code-usage-patterns.md](Technical-Patterns/code-usage-patterns.md#enums-end-to-end)
- *How do I write a new DB script?* → [database-script-patterns.md](Technical-Patterns/database-script-patterns.md)

**🗄️ Database Questions:**
- *What entities are in OperatorSchema?* → [operator-schema-entities.md](DB-Entities/operator-schema-entities.md)
- *How are delivery entities related?* → [entity-relationship-overview.md](DB-Entities/entity-relationship-overview.md)

---

## Contributing to This Library

When adding new documentation:
1. **Choose the right category** based on content type (Business/Technical/Feature/DB/Quick)
2. **Follow the standard format** outlined in each category
3. **Update this index** with a brief description and cross-references
4. **Use kebab-case filenames** and keep them descriptive but concise
5. **Include repo-relative file paths** in your "Files to Check" sections

---

*Last Updated: August 17, 2025*
