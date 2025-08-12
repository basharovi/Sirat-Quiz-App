# Cantaloupe Directory Navigation Guide

This document provides detailed navigation and directory information for the Cantaloupe codebase, helping new developers and AI agents find their way around the monorepo.

## Top-Level Structure
- All company code and data is under `C:/Cantaloupe`
- Core monorepo: `Versioned/main/Src/`
- Database scripts: `Versioned/main/DBScripts/`
- Integration tests: `Versioned/testcasesintegration/` (compare with `Versioned/ActualTestCases/`)
- Browser tests: `Versioned/testcasesbrowser/` (compare with `Versioned/BrowserTestOutput/`)
- Code documentation: `Versioned/code-docs/`

## Major Projects
- `Src/Aeon/`: Aeon platform (backend, frontend, tests, core libraries)
- `Src/SeedRoot/`: SeedRoot platform (backend, frontend, tests)

## Key Directories
- `DBScripts/`: All SQL and database scripts, organized by feature and environment
- `code-docs/`: Architecture, DB, and entity relationship documentation
- `testcasesintegration/`: Integration test sources (feature-based)
- `ActualTestCases/`: Actual test results for integration tests
- `testcasesbrowser/`: Browser test sources (feature-based)
- `BrowserTestOutput/`: Actual/expected/failure outputs for browser tests

## Git Repositories
- `Versioned/main`: Core code and projects
- `Versioned/testcasesintegration`: Integration tests
- `Versioned/testcasesbrowser`: Browser tests

## Navigation Tips
- Each major project (Aeon, SeedRoot) contains backend, frontend, and test subfolders
- Feature-based organization: look for `Features/`, `Controllers/`, `Models/`, `Views/`, `Services/` in backend; `components/`, `pages/`, `stores/` in frontend
- Use `code-docs/` for deep dives into architecture, DB, and entity relationships
- DB scripts follow conventions in `code-docs/DB-Scripts-Write-Info.md`
- Integration and browser tests are organized by feature and compared with actual/expected outputs

## Getting Help
- For high-level overview, see `.github/copilot-instructions.md`
- For architecture and business logic, see `code-docs/`
- For project-specific setup, see each project's `README.md`
- For questions, ask a team member or refer to internal documentation

---
This guide is maintained to help new developers and AI agents navigate the Cantaloupe codebase efficiently. Update as the structure evolves.
