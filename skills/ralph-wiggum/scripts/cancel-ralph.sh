#!/bin/bash
# Cancel active Ralph loop

STATE_FILE="$HOME/.claude/ralph-state.json"

if [ ! -f "$STATE_FILE" ]; then
    echo "No active Ralph loop found."
    exit 0
fi

STATE=$(cat "$STATE_FILE")
ACTIVE=$(echo "$STATE" | jq -r '.active // false')

if [ "$ACTIVE" != "true" ]; then
    echo "No active Ralph loop found."
    exit 0
fi

# Get current status before canceling
CURRENT_ITERATION=$(echo "$STATE" | jq -r '.current_iteration // 1')
MAX_ITERATIONS=$(echo "$STATE" | jq -r '.max_iterations // 10')

# Cancel the loop
echo "$STATE" | jq '.active = false | .stopped_reason = "cancelled"' > "$STATE_FILE"

echo "Ralph loop cancelled."
echo "  - Completed iterations: $CURRENT_ITERATION/$MAX_ITERATIONS"
echo "  - State file: $STATE_FILE"
