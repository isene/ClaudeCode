---
name: ralph-wiggum
description: Iterative, self-referential AI development loops. Enables autonomous agents to work on tasks, identify failures, and continuously improve until completion via Stop hook-based feedback loops.
invocation:
  - name: ralph-loop
    description: Start an iterative Ralph loop
  - name: cancel-ralph
    description: Cancel active Ralph loop
  - name: ralph-help
    description: Show Ralph usage examples
---

# Ralph Wiggum Plugin

## SKILL PROCESSING INSTRUCTIONS

When `/ralph-loop` is invoked:
1. Parse the arguments to extract: prompt, --max-iterations (default 10), --completion-promise (default "COMPLETE")
2. Run the init script: `~/.claude/skills/ralph-wiggum/scripts/init-ralph.sh "<prompt>" <max_iterations> "<completion_promise>"`
3. Start working on the task immediately
4. When the task is complete, output the completion promise exactly as specified
5. The Stop hook will detect completion or re-inject the prompt for next iteration

When `/cancel-ralph` is invoked:
1. Run: `~/.claude/skills/ralph-wiggum/scripts/cancel-ralph.sh`
2. Confirm cancellation to user

When `/ralph-help` is invoked:
Output this exactly:
```
# Start a Ralph loop
/ralph-loop "Build a REST API. Output DONE when complete." --max-iterations 20 --completion-promise "DONE"

# Cancel active loop
/cancel-ralph

# Check status (via bash)
~/.claude/skills/ralph-wiggum/scripts/ralph-status.sh
```

**Helper Scripts:**
- `scripts/init-ralph.sh "<prompt>" [max_iterations] [completion_promise]` - Initialize loop
- `scripts/cancel-ralph.sh` - Cancel active loop
- `scripts/ralph-status.sh` - Show current status

**IMPORTANT**: After setting up the Ralph loop state, immediately begin working on the task. The Stop hook handles iteration logic automatically.

## Overview

Ralph is a development methodology for continuous AI agent loops. Named after Ralph Wiggum from The Simpsons, it embodies persistent iteration despite setbacks.

**Core Concept**: A Stop hook intercepts Claude's exit attempts, feeding the same prompt back to create a self-referential feedback loop.

## How It Works

```
/ralph-loop "Your task" --completion-promise "DONE"

# Then Claude Code automatically:
# 1. Works on the task
# 2. Tries to exit
# 3. Stop hook blocks exit
# 4. Stop hook feeds the SAME prompt back
# 5. Repeat until completion promise found or max iterations reached
```

The loop happens **inside your current session**. The Stop hook creates the self-referential feedback loop by blocking normal session exit.

## Commands

### `/ralph-loop`

Start a Ralph loop in your current session.

**Usage:**
```bash
/ralph-loop "<prompt>" --max-iterations <n> --completion-promise "<text>"
```

**Parameters:**
- `<prompt>` - The task description (REQUIRED)
- `--max-iterations <n>` - Stop after N iterations (default: 10)
- `--completion-promise "<text>"` - Phrase that signals completion (default: "COMPLETE")

**Examples:**
```bash
# Build a REST API
/ralph-loop "Build a REST API for todos. CRUD operations, validation, tests. Output <promise>COMPLETE</promise> when done." --max-iterations 50

# Fix failing tests
/ralph-loop "Run tests, fix all failures. Output DONE when all pass." --completion-promise "DONE" --max-iterations 20
```

### `/cancel-ralph`

Cancel the active Ralph loop immediately.

```bash
/cancel-ralph
```

## State File

Ralph state is stored in `~/.claude/ralph-state.json`:

```json
{
  "active": true,
  "prompt": "Your task...",
  "completion_promise": "COMPLETE",
  "max_iterations": 50,
  "current_iteration": 3,
  "started_at": "2025-01-15T10:00:00Z"
}
```

## Prompt Writing Best Practices

### 1. Clear Completion Criteria

Bad: "Build a todo API and make it good."

Good:
```
Build a REST API for todos.

When complete:
- All CRUD endpoints working
- Input validation in place
- Tests passing (coverage > 80%)
- README with API docs
- Output: <promise>COMPLETE</promise>
```

### 2. Incremental Goals

Bad: "Create a complete e-commerce platform."

Good:
```
Phase 1: User authentication (JWT, tests)
Phase 2: Product catalog (list/search, tests)
Phase 3: Shopping cart (add/remove, tests)

Output <promise>COMPLETE</promise> when all phases done.
```

### 3. Self-Correction Instructions

Good:
```
Implement feature X following TDD:
1. Write failing tests
2. Implement feature
3. Run tests
4. If any fail, debug and fix
5. Refactor if needed
6. Repeat until all green
7. Output: <promise>COMPLETE</promise>
```

### 4. Always Use Safety Limits

Always set `--max-iterations` as a safety net:

```bash
/ralph-loop "Try to implement feature X" --max-iterations 20
```

Include fallback instructions in your prompt:
```
After 15 iterations, if not complete:
- Document what's blocking progress
- List what was attempted
- Suggest alternative approaches
```

## Philosophy

1. **Iteration > Perfection** - Don't aim for perfect on first try
2. **Failures Are Data** - Use failures to improve the approach
3. **Operator Skill Matters** - Success depends on good prompts
4. **Persistence Wins** - Keep trying until success

## When to Use Ralph

**Good for:**
- Well-defined tasks with clear success criteria
- Tasks requiring iteration (getting tests to pass)
- Greenfield projects where you can walk away
- Tasks with automatic verification (tests, linters)

**Not good for:**
- Tasks requiring human judgment
- One-shot operations
- Tasks with unclear success criteria
- Production debugging

## Troubleshooting

### Loop Not Starting
- Ensure `/ralph-loop` command was run with valid parameters
- Check `~/.claude/ralph-state.json` exists and has `"active": true`

### Loop Not Stopping
- Check that your completion promise matches exactly
- Use `/cancel-ralph` to force stop
- Delete `~/.claude/ralph-state.json` manually if needed

### Infinite Loop
- Always use `--max-iterations` as safety net
- Check iteration count in state file
- Use `/cancel-ralph` to stop

## Learn More

- Original technique: https://ghuntley.com/ralph/
- Ralph Orchestrator: https://github.com/mikeyobrien/ralph-orchestrator
