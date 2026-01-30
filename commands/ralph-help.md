# Ralph Help

Display help information for the Ralph development loop system.

## Instructions

Output the following help text exactly:

```
Ralph - Continuous AI Agent Loop System
========================================

COMMANDS:

  /ralph-loop "<prompt>" [options]
      Start a Ralph development loop

      Options:
        --max-iterations <n>       Stop after N iterations (default: 10)
        --completion-promise "<t>" Phrase that signals completion (default: "COMPLETE")

      Example:
        /ralph-loop "Build a REST API. Output DONE when complete." --max-iterations 20 --completion-promise "DONE"

  /cancel-ralph
      Cancel the active Ralph loop immediately

  /ralph-help
      Show this help message

STATUS CHECK (via bash):
  ~/.claude/skills/ralph-wiggum/scripts/ralph-status.sh

TIPS:
  - Include clear completion criteria in your prompt
  - Always specify a completion promise the task can output
  - Use --max-iterations as a safety limit
  - The Stop hook handles iteration logic automatically

PHILOSOPHY:
  Named after Ralph Wiggum - persistent iteration despite setbacks.
  Failures are data. Keep trying until success.
```
