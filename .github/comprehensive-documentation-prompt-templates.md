# Cantaloupe Codebase: Comprehensive Documentation Prompt Templates

These prompt templates are designed to help you generate large-scale, end-to-end documentation for complex systems (like the Cantaloupe Permission System) while handling length constraints and ensuring maximum coverage. They are based on best practices and lessons learned from previous documentation efforts.

---

## 1. General Comprehensive Documentation Template

```
Document the [SYSTEM/FEATURE] in the Cantaloupe codebase end-to-end (frontend + backend + database).
- Cover high-level architecture and low-level implementation details.
- Map the full workflow: UI → Backend → Database.
- Include real code examples, diagrams (Mermaid if possible), and step-by-step guides.
- Save the documentation as Markdown files under Helper/code-docs/.
- If the documentation is too large, split it into logical chunks/files and continue automatically until complete.
- Use chunked delivery to handle length constraints, and organize files intelligently.
- Do not wait for confirmation between steps—continue through each phase until the documentation is fully complete.
- Provide both a quick start guide and deep-dive reference sections.
- Summarize the documentation structure at the end.
```

---

## 2. Permission System Documentation Template (Example)

```
Document the Permission System in the Cantaloupe codebase, covering:
- High-level architecture (with diagrams)
- Database schema and relationships
- Backend authorization logic and patterns
- Frontend permission integration (Vue.js, etc.)
- End-to-end flow mapping (SeedRoot → DB → Controllers → UI)
- Implementation guide for adding new permissions
- Testing strategies and advanced scenarios
- Debugging, migration, and deployment best practices
- Save as multiple Markdown files in Helper/code-docs/ if needed
- Continue automatically, chunking as required for length
- Summarize all generated documentation at the end
```

---

## 3. Large-Scale Documentation with Chunked Output

```
Create comprehensive documentation for [FEATURE/SUBSYSTEM] in the Cantaloupe codebase:
- Cover all layers: UI, Backend, Database, Security, Testing, Deployment
- Use real code and config examples from the codebase
- If the documentation exceeds length limits, split into multiple logically named Markdown files
- Continue automatically through all phases (architecture, implementation, testing, maintenance)
- For each chunk, include a summary and table of contents
- At the end, provide a master summary of all documentation files created
```

---

## 4. Troubleshooting and Best Practices for Large Documentation Generation

- **Chunking:** Always split large documentation into logical sections/files (e.g., Architecture, Implementation, Testing, Debugging) to avoid length errors.
- **Automatic Continuation:** Instruct the agent to continue through all steps without waiting for confirmation.
- **File Organization:** Save files in `Helper/code-docs/` with clear, descriptive names.
- **Summarization:** After all chunks, generate a summary listing all files and their contents.
- **Real Examples:** Use real code, config, and schema examples from the codebase for authenticity.
- **Diagrams:** Use Mermaid for architecture and flow diagrams where possible.
- **Error Handling:** If a tool or file creation fails, retry or split the chunk further.
- **Prompt Reusability:** Use these templates as a base for any large documentation effort in the Cantaloupe codebase.

---

## 5. Example: Full Prompt for a New Subsystem

```
Document the [NEW SUBSYSTEM] in the Cantaloupe codebase end-to-end:
- High-level and low-level details
- UI, Backend, Database, Security, Testing, Deployment
- Real code and config examples
- Diagrams for architecture and flows
- Save as Markdown files in Helper/code-docs/
- Use chunked output for length constraints
- Continue automatically until complete
- Summarize all documentation at the end
```

---

**Tip:**
For any large documentation task, copy one of these templates, fill in the [SYSTEM/FEATURE] or [NEW SUBSYSTEM], and paste it as your prompt. The agent will handle chunking, file organization, and automatic continuation for you.
