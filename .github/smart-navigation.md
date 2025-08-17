# Smart Navigation Assistant

## Purpose
This file helps GitHub Copilot automatically choose the right response mode and navigation path for Cantaloupe-related questions.

## Response Mode Decision Logic

### Quick Mode Indicators 🚀
**User Language Patterns:**
- "quick question"
- "just tell me"  
- "what's the difference between"
- "how do I [simple action]"
- "what permission do I need"
- "quick example"
- "fast answer"

**Question Characteristics:**
- Single concept lookup
- Direct answer exists in FAQ
- Simple code pattern request
- Permission or configuration query
- Basic "what is" or "how to" questions

**→ Use**: [quick-response-guide.md](./quick-response-guide.md)

### Deep Mode Indicators 🔬
**User Language Patterns:**
- "comprehensive"
- "detailed analysis" 
- "explain everything"
- "all aspects"
- "how does this all work together"
- "new developer guide"
- "full understanding"
- "complete overview"

**Question Characteristics:**
- Multiple related concepts
- Business process analysis
- Architecture or design questions
- Feature implementation planning
- Complex relationships or workflows
- "Why" questions requiring context

**→ Use**: [comprehensive-response-guide.md](./comprehensive-response-guide.md)

## Cantaloupe-Specific Navigation

### Always Start With Documentation
**For ANY Cantaloupe question:**
1. Check [../Helper/code-docs/0-SEARCH-INDEX.md](../Helper/code-docs/0-SEARCH-INDEX.md) first
2. Look for existing answers in organized documentation
3. Enhance with live codebase exploration if needed
4. Document gaps found during exploration

### Navigation Shortcuts

#### Business Questions
**Start**: [Business-Domains/](../Helper/code-docs/Business-Domains/)
- Delivery system processes
- Customer/operator relationships  
- User workflows and permissions

#### Technical Questions
**Start**: [Technical-Patterns/](../Helper/code-docs/Technical-Patterns/)
- Code usage patterns
- Database script patterns
- API controller patterns

#### Feature Questions
**Start**: [Feature-Deep-Dives/](../Helper/code-docs/Feature-Deep-Dives/)
- Specific feature implementations
- Complex business logic
- Integration patterns

#### Database Questions  
**Start**: [DB-Entities/](../Helper/code-docs/DB-Entities/)
- Entity relationships
- Schema patterns
- Data model understanding

#### Quick Lookup
**Start**: [Quick-Reference/](../Helper/code-docs/Quick-Reference/)
- Common questions FAQ
- Code snippets
- Troubleshooting guide

## Question Routing Examples

### Example Routing Decisions

**Q: "What's the difference between master invoice and standalone invoice?"**
- **Mode**: Quick (direct factual question)
- **Route**: FAQ → Business-Domains/delivery-system-overview.md
- **Response**: Direct comparison with key details

**Q: "Give me a comprehensive overview of the delivery pricing system"**
- **Mode**: Deep (comprehensive request)
- **Route**: Business-Domains → Feature-Deep-Dives → Technical-Patterns → DB-Entities
- **Response**: Complete analysis with business context, technical implementation, code examples

**Q: "How do I handle money in code?"**
- **Mode**: Quick (pattern lookup)
- **Route**: FAQ → Technical-Patterns/code-usage-patterns.md#money-conventions
- **Response**: Direct pattern with code example

**Q: "Explain how the entire AEON permission system works for a new developer"**
- **Mode**: Deep (new developer + comprehensive)
- **Route**: Feature-Deep-Dives/aeon-permissions-system.md + live code exploration
- **Response**: Tutorial + reference guide with examples

## Quality Control Indicators

### Success Signals (from recognize-my-pattern.md)
- User says "you just nailed it"
- "this is exactly what I needed"  
- "great comprehensive coverage"
- "win my heart"

### Need Improvement Signals
- Requests for more detail
- Frustration with generic responses
- Need to re-explain requirements
- "bored from AI" comments

## Documentation Gap Handling

### When Documentation is Incomplete
1. **Note the gap** in response
2. **Explore live codebase** thoroughly  
3. **Create comprehensive answer** based on actual implementation
4. **Suggest documentation update** for the gap found

### When Documentation is Wrong/Outdated
1. **Validate against actual code**
2. **Provide correct information** based on current implementation
3. **Note the discrepancy** 
4. **Recommend documentation fix**

## User Pattern Adaptation

Based on [recognize-my-pattern.md](./recognize-my-pattern.md), this user:

### Prefers:
- **Real codebase examples** over theoretical ones
- **Complete coverage** when requesting comprehensive info
- **Both tutorial AND reference** value in documentation
- **Actionable checklists** and step-by-step guidance
- **Professional but accessible** communication

### Expects:
- **Deep codebase exploration** before responding
- **Pattern extraction** from actual implementations  
- **Cross-references** between related concepts
- **Business context** explaining technical decisions

### Quality Standards:
- **Immediately usable** by developers
- **Comprehensive when requested** - truly comprehensive, not surface-level
- **Context-rich** - explains WHY behind technical decisions
- **Properly organized** with clear structure and hierarchy

---

## Usage Instructions for GitHub Copilot

1. **Read this file** to understand navigation patterns
2. **Identify response mode** using language indicators
3. **Follow appropriate guide** (quick-response-guide.md or comprehensive-response-guide.md)
4. **Start with documentation** library for all Cantaloupe questions
5. **Enhance with live code** exploration when needed
6. **Adapt to user patterns** based on recognize-my-pattern.md
7. **Provide quality response** that meets established standards
