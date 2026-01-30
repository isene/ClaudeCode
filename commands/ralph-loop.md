# Start a Ralph Loop

You are starting a Ralph development loop. Parse the arguments and initialize the loop.

## Arguments Provided
```
$ARGUMENTS
```

## Instructions

1. **Parse the arguments:**
   - Extract the prompt (the quoted string)
   - Extract `--max-iterations <n>` (default: 10)
   - Extract `--completion-promise "<text>"` (default: "COMPLETE")

2. **Initialize the Ralph loop** by running:
   ```bash
   ~/.claude/skills/ralph-wiggum/scripts/init-ralph.sh "<prompt>" <max_iterations> "<completion_promise>"
   ```

3. **Confirm initialization** - Show the user:
   - The task prompt
   - Max iterations setting
   - Completion promise text

4. **Start working immediately** on the task described in the prompt.

5. **When complete**, output the completion promise exactly as specified so the Stop hook can detect it.

## Example Usage
```
/ralph-loop "Build a REST API with CRUD. Output DONE when complete." --max-iterations 20 --completion-promise "DONE"
```

## Important
- The Stop hook handles iteration logic automatically
- Always include clear completion criteria in your prompt
- The loop continues until: completion promise is output, max iterations reached, or cancelled
