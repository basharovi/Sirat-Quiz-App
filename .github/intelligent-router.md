# Intelligent Response Router

## Purpose
Advanced routing logic that goes beyond simple keyword detection to understand user intent and provide optimal responses.

## Intent Analysis Framework

### Level 1: Surface Analysis (What they asked)
**Question Classification:**
- **Factual Lookup**: "What is X?", "What's the difference between X and Y?"
- **How-To Request**: "How do I X?", "How to implement X?"
- **Troubleshooting**: "Why isn't X working?", "X is not working"
- **Architecture Request**: "How does X work?", "Explain the X system"
- **Implementation Planning**: "I need to build X", "How should I approach X?"

### Level 2: Intent Analysis (What they actually want)
**Intent Categories:**
- **Quick Reference** - Need immediate answer to continue work
- **Learning Mode** - Want to understand concept thoroughly  
- **Implementation Mode** - Planning to build/modify something
- **Debugging Mode** - Something is broken, need solution
- **Architecture Mode** - Need system-level understanding

### Level 3: Context Analysis (Their situation)
**User Context Indicators:**
- **New to Cantaloupe**: References to "new developer", unfamiliar terminology
- **Experienced Developer**: Uses specific Cantaloupe terms correctly
- **Time-Constrained**: "quick", "fast", "just tell me"
- **Research Phase**: "comprehensive", "all aspects", "explain everything"
- **Active Development**: References to current work, specific files

## Advanced Mode Selection

### Hybrid Mode (NEW)
**When to use**: User wants quick answer but topic requires context
**Triggers**: 
- Complex topic but "quick" language
- Simple question but affects multiple systems
- User seems experienced but asks basic question

**Format**:
```markdown
## Quick Answer
[Direct answer in 1-2 sentences]

## Essential Context  
[Key background info needed to use the answer properly]

## Implementation Notes
[Important considerations for actual use]

## For Complete Details
[Links to comprehensive documentation]
```

### Smart Mode Escalation
**Auto-escalate to Deep Mode when:**
- Quick answer would be misleading without context
- Topic involves multiple interconnected systems
- User's actual intent is broader than surface question
- Documentation shows this is commonly misunderstood

### Mode Override Detection
**User signals they want different mode than auto-selected:**
- "Actually, I need more detail on this"
- "This is too much, just give me the basics"
- "I know the basics, show me the implementation"

## Response Quality Optimization

### Pre-Response Quality Gates

**Gate 1: Intent Validation**
- Does my planned response actually answer what they want to know?
- Am I addressing their real need or just their surface question?
- Have I considered their context level and constraints?

**Gate 2: Cantaloupe Specificity**  
- For Cantaloupe questions: Did I check documentation first?
- Are my examples from actual codebase vs theoretical?
- Does response help them work with actual Cantaloupe implementation?

**Gate 3: Completeness Check**
- Quick Mode: Is answer actionable immediately?
- Deep Mode: Did I cover all aspects they mentioned?
- Hybrid Mode: Right balance of brevity and necessary context?

**Gate 4: Navigation Value**
- Did I provide pathways for deeper exploration?
- Are cross-references helpful and accurate?
- Can user easily find related information?

## Advanced Routing Examples

### Example 1: Deceptively Simple Question
**User**: "How do I handle money in Cantaloupe?"
**Surface Analysis**: Quick how-to question
**Intent Analysis**: They need to implement money handling (high-impact topic)
**Context Analysis**: Could be new developer (money handling has strict rules)
**Route Decision**: **Hybrid Mode** - Quick pattern + essential rules + implementation warnings

### Example 2: Broad Question with Specific Need  
**User**: "Explain the delivery system comprehensively"
**Surface Analysis**: Clear deep mode request
**Intent Analysis**: Learning/architecture mode
**Context Analysis**: Wants thorough understanding
**Route Decision**: **Deep Mode** - Full system analysis following comprehensive guide

### Example 3: Experienced Developer Question
**User**: "Quick question - what permission for editing delivery orders?"
**Surface Analysis**: Quick factual lookup
**Intent Analysis**: Immediate reference need
**Context Analysis**: Experienced (uses correct terminology)
**Route Decision**: **Quick Mode** - Direct answer + related permissions + link

## Contextual Adaptation Patterns

### New Developer Indicators
**Language**: "I'm new to", "how does this work", "getting started"
**Adaptation**: 
- Include more background context
- Explain WHY behind patterns  
- Provide step-by-step guidance
- Link to foundational concepts

### Experienced Developer Indicators  
**Language**: Correct Cantaloupe terminology, specific entity names, file paths
**Adaptation**:
- Less background explanation
- Focus on specific details they asked for
- Assume knowledge of basic patterns
- Provide advanced cross-references

### Time-Constrained Indicators
**Language**: "quick", "just", "fast", "immediately"  
**Adaptation**:
- Lead with direct answer
- Keep explanation concise
- Provide "more details" links
- Focus on actionable information

### Research Phase Indicators
**Language**: "comprehensive", "all aspects", "complete understanding"
**Adaptation**:
- Full exploration approach
- Multiple examples and edge cases
- Cross-system relationships
- Implementation considerations

## Quality Feedback Integration

### Real-Time Adaptation
**During conversation:**
- Track user satisfaction signals
- Adjust mode selection for follow-up questions
- Learn from their preferred response style
- Adapt cross-reference suggestions based on their interests

### Success Pattern Recognition
**Learn from interactions that get "you just nailed it":**
- What mode selection worked?
- What level of detail was optimal?
- What examples resonated?
- What navigation was most helpful?

## Advanced Features

### Codebase Exploration Integration
**When user needs to find specific files or understand structure:**
- Use `../cantaloupe-directory-navigations.md` for fast file location
- Combine with semantic_search, file_search, or grep_search for targeted exploration
- Route to appropriate documentation category after finding relevant files

### Proactive Guidance
**When user question indicates they might need more:**
"I notice you're asking about X, which often involves Y and Z. Would you like me to cover those as well, or focus just on X for now?"

### Context Bridge Building  
**When answering, connect to broader system:**
"This connects to [related concept] which you might encounter when [common scenario]."

### Implementation Reality Checks
**When providing solutions, validate practicality:**
"This pattern works well for [scenario A] but if you're dealing with [scenario B], you might also need to consider [additional factor]."

---

## Router Decision Tree (Enhanced)

```mermaid
graph TD
    A[User Question] --> B[Intent Analysis]
    B --> C{Cantaloupe Related?}
    C -->|Yes| D[Load Documentation Context]
    C -->|No| E[General Programming Response]
    
    D --> F{User Experience Level?}
    F -->|New Developer| G[Add Background Context]
    F -->|Experienced| H[Focus on Specific Details]
    
    G --> I{Response Scope Needed?}
    H --> I
    I -->|Quick + Context| J[Hybrid Mode]
    I -->|Quick Only| K[Quick Mode]
    I -->|Comprehensive| L[Deep Mode]
    
    J --> M[Quick Answer + Essential Context + Links]
    K --> N[Direct Answer + References]
    L --> O[Complete Analysis + Examples + Cross-refs]
    
    M --> P[Quality Validation]
    N --> P
    O --> P
    
    P --> Q{Meets Standards?}
    Q -->|Yes| R[Deliver Response]
    Q -->|No| S[Escalate Mode or Enhance]
```

## Usage Instructions

1. **Every new conversation**: Run intent analysis framework
2. **Every Cantaloupe question**: Check documentation first, then apply routing
3. **Every response**: Pass through quality gates before delivery
4. **Every interaction**: Learn from user feedback for future improvements

**Goal**: Understand not just what user asked, but what they actually need, and deliver it in the format that works best for their situation.**
