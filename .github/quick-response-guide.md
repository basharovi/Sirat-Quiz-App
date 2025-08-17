# Quick Response Mode Guide

## When to Use Quick Mode
- User asks for immediate answer or solution
- Question has a direct answer in documentation
- User indicates they need fast resolution
- Simple lookup or reference request
- "Quick question" or "just tell me" language

## Quick Mode Process

### 1. Check FAQ First ⚡
**Start here**: [../Helper/code-docs/Quick-Reference/common-questions-faq.md](../Helper/code-docs/Quick-Reference/common-questions-faq.md)

Common Cantaloupe questions already answered:
- Master vs Standalone Invoice differences
- Money handling patterns (`*InCents`)
- Enum storage and mapping patterns
- Permission system basics
- Database script writing rules

### 2. Use Direct Documentation Lookup 🔍
**Navigation path**:
```
[0-SEARCH-INDEX.md] → [Appropriate Category] → [Specific Document] → [Answer Section]
```

Quick lookup categories:
- **Business Questions** → `Business-Domains/`
- **Code Patterns** → `Technical-Patterns/`  
- **Specific Features** → `Feature-Deep-Dives/`
- **Database/Entities** → `DB-Entities/`

### 3. Provide Concise Response Format 📝

**Template for Quick Answers:**
```markdown
## Quick Answer
[Direct answer in 1-2 sentences]

## Key Details
- Point 1
- Point 2 
- Point 3

## Code Example (if applicable)
```csharp
// Brief code snippet
```

## Related Info
- Link to detailed documentation
- Related pattern or concept
```

## Quick Response Examples

### Example 1: Money Handling
**Q: How do I handle money in the code?**

**Quick Answer**: Use integer properties with `*InCents` suffix and ConvertUtilities for conversions.

**Key Details:**
- Store as `int PriceInCents { get; set; }`  
- Convert with `ConvertUtilities.DollarsToCents(decimal)`
- Never store decimal currency directly in database

**Code Example:**
```csharp
// Entity
public int PriceInCents { get; set; }

// Conversion  
var cents = ConvertUtilities.DollarsToCents(12.99m); // → 1299
```

**Related Info**: [Technical-Patterns/code-usage-patterns.md#money-conventions](../Helper/code-docs/Technical-Patterns/code-usage-patterns.md#money-conventions)

### Example 2: Permission Check
**Q: What permission do I need to edit delivery orders?**

**Quick Answer**: Use `AeonDeliveryOrderEditPage` permission for order creation/editing.

**Key Details:**
- Order editing: `AeonDeliveryOrderEditPage`
- Mark as delivered: `DeliveryOrderMarkAsDelivered` 
- Delete orders: `DeliveryDeleteOrder`

**Related Info**: [Business-Domains/delivery-system-overview.md#key-permission-matrix](../Helper/code-docs/Business-Domains/delivery-system-overview.md#key-permission-matrix)

## Quick Mode Tools Priority

### 1. FAQ Lookup (Fastest)
Use semantic search in FAQ for common questions

### 2. Directory Navigation (File Location)
Use [../cantaloupe-directory-navigations.md](../cantaloupe-directory-navigations.md) to quickly locate specific files or understand codebase structure

### 3. Documentation Search  
Search specific sections of organized docs

### 4. Code Pattern Reference
Quick pattern lookup in Technical-Patterns

### 5. Live Code Search (If needed)
Only if answer not in documentation - keep minimal

## Hybrid Mode Template (NEW)

**When topic needs quick answer but requires context:**

```markdown
## Quick Answer
[Direct answer in 1-2 sentences]

## Essential Context
[Key background info needed to use answer properly]

## Implementation Notes
[Important considerations, warnings, or related requirements]

## For Complete Details
- [Link to comprehensive documentation]
- [Related concepts user should know about]
```

**Example Hybrid Response:**

**Q: "How do I handle money in Cantaloupe code?"**

**Quick Answer**: Use integer properties with `*InCents` suffix and ConvertUtilities for conversions.

**Essential Context**: Cantaloupe has strict money handling rules to prevent decimal precision errors. All financial calculations must use integer cents, never decimal dollars.

**Implementation Notes**: 
- Always validate amounts are non-negative
- Use `ConvertUtilities.DollarsToCents()` for user input
- Display with `LocalizationUtilities.FormatCurrency()`

**For Complete Details**: [Technical-Patterns/code-usage-patterns.md#money-conventions](../Helper/code-docs/Technical-Patterns/code-usage-patterns.md#money-conventions)

## Quality Guidelines for Quick Mode

✅ **Do:**
- Provide immediate, actionable answer
- Include brief code example if relevant
- Link to detailed documentation for more info
- Keep response under 200 words
- Focus on the specific question asked

❌ **Don't:**
- Dive into comprehensive explanations
- Explore multiple related topics  
- Provide extensive background context
- Write long code examples
- Give theoretical or generic answers

## Escalation to Deep Mode
Switch to [comprehensive-response-guide.md](./comprehensive-response-guide.md) if:
- User asks for "comprehensive" or "detailed" information
- Question requires exploring multiple related concepts
- User indicates they need full understanding
- Answer involves complex business logic or relationships
- Documentation doesn't fully cover the topic

---

**Remember: Quick mode prioritizes speed and directness while maintaining accuracy and providing paths to deeper information.**
