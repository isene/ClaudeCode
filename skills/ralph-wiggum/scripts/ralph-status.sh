#!/bin/bash
# Show Ralph loop status

STATE_FILE="$HOME/.claude/ralph-state.json"

if [ ! -f "$STATE_FILE" ]; then
    echo "No Ralph state file found."
    exit 0
fi

STATE=$(cat "$STATE_FILE")
ACTIVE=$(echo "$STATE" | jq -r '.active // false')
CURRENT_ITERATION=$(echo "$STATE" | jq -r '.current_iteration // 0')
MAX_ITERATIONS=$(echo "$STATE" | jq -r '.max_iterations // 0')
COMPLETION_PROMISE=$(echo "$STATE" | jq -r '.completion_promise // "N/A"')
STARTED_AT=$(echo "$STATE" | jq -r '.started_at // "N/A"')
STOPPED_REASON=$(echo "$STATE" | jq -r '.stopped_reason // "N/A"')

echo "Ralph Loop Status"
echo "================="
echo "Active: $ACTIVE"
echo "Iteration: $CURRENT_ITERATION/$MAX_ITERATIONS"
echo "Completion promise: $COMPLETION_PROMISE"
echo "Started at: $STARTED_AT"
if [ "$ACTIVE" != "true" ] && [ "$STOPPED_REASON" != "N/A" ]; then
    echo "Stopped reason: $STOPPED_REASON"
fi
