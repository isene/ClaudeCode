# Cancel Ralph Loop

Cancel any active Ralph development loop.

## Instructions

1. **Run the cancel script:**
   ```bash
   ~/.claude/skills/ralph-wiggum/scripts/cancel-ralph.sh
   ```

2. **Report the result** to the user:
   - Whether a loop was active
   - How many iterations were completed
   - Confirmation that the loop is now cancelled

## Notes
- This immediately stops the Ralph loop
- The Stop hook will no longer re-inject prompts
- Any work in progress is preserved but iteration stops
