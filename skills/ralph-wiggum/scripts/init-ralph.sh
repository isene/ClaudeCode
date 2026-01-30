#!/bin/bash
# Initialize Ralph loop state
# Usage: init-ralph.sh "<prompt>" [max_iterations] [completion_promise]

PROMPT="${1:-}"
MAX_ITERATIONS="${2:-10}"
COMPLETION_PROMISE="${3:-COMPLETE}"

if [ -z "$PROMPT" ]; then
    echo "Error: Prompt is required"
    echo "Usage: init-ralph.sh \"<prompt>\" [max_iterations] [completion_promise]"
    exit 1
fi

STATE_FILE="$HOME/.claude/ralph-state.json"
TIMESTAMP=$(date -Iseconds)

cat > "$STATE_FILE" << EOF
{
    "active": true,
    "prompt": $(echo "$PROMPT" | jq -Rs '.'),
    "completion_promise": "$COMPLETION_PROMISE",
    "max_iterations": $MAX_ITERATIONS,
    "current_iteration": 1,
    "started_at": "$TIMESTAMP"
}
EOF

echo "Ralph loop initialized:"
echo "  - Max iterations: $MAX_ITERATIONS"
echo "  - Completion promise: $COMPLETION_PROMISE"
echo "  - State file: $STATE_FILE"
