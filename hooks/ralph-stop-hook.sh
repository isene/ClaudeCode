#!/bin/bash
# Ralph Wiggum Stop Hook
# Intercepts session stop and re-injects prompt for iterative loops

STATE_FILE="$HOME/.claude/ralph-state.json"
LOG_FILE="$HOME/.claude/ralph-loop.log"

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" >> "$LOG_FILE"
}

# Read hook input from stdin (contains context about the stop)
HOOK_INPUT=$(cat)
log "Hook input received: $(echo "$HOOK_INPUT" | head -c 500)"

# Check if state file exists
if [ ! -f "$STATE_FILE" ]; then
    log "No state file, allowing normal exit"
    exit 0
fi

# Read state
STATE=$(cat "$STATE_FILE")
ACTIVE=$(echo "$STATE" | jq -r '.active // false')

if [ "$ACTIVE" != "true" ]; then
    log "Ralph not active, allowing normal exit"
    exit 0
fi

# Get loop parameters
PROMPT=$(echo "$STATE" | jq -r '.prompt // ""')
COMPLETION_PROMISE=$(echo "$STATE" | jq -r '.completion_promise // "COMPLETE"')
MAX_ITERATIONS=$(echo "$STATE" | jq -r '.max_iterations // 10')
CURRENT_ITERATION=$(echo "$STATE" | jq -r '.current_iteration // 1')

log "Ralph loop active - iteration $CURRENT_ITERATION/$MAX_ITERATIONS"

# Check if completion promise was found in the hook input (Claude's last output)
if echo "$HOOK_INPUT" | grep -qF "$COMPLETION_PROMISE"; then
    log "Completion promise '$COMPLETION_PROMISE' found! Stopping loop."
    echo "$STATE" | jq '.active = false | .stopped_reason = "completed"' > "$STATE_FILE"

    # Allow normal exit
    exit 0
fi

# Check if max iterations reached
if [ "$CURRENT_ITERATION" -ge "$MAX_ITERATIONS" ]; then
    log "Max iterations ($MAX_ITERATIONS) reached, stopping loop"
    echo "$STATE" | jq '.active = false | .stopped_reason = "max_iterations"' > "$STATE_FILE"

    # Output message about max iterations
    cat << EOF
{
    "result": "block",
    "message": "[Ralph Loop] Maximum iterations ($MAX_ITERATIONS) reached without completion promise.\n\nLoop stopped. Review progress and consider:\n- Adjusting the prompt for clarity\n- Increasing max-iterations\n- Breaking the task into smaller pieces"
}
EOF
    exit 0
fi

# Increment iteration counter
NEW_ITERATION=$((CURRENT_ITERATION + 1))
echo "$STATE" | jq --argjson iter "$NEW_ITERATION" '.current_iteration = $iter' > "$STATE_FILE"

log "Continuing loop - iteration $NEW_ITERATION"

# Escape the prompt for JSON
ESCAPED_PROMPT=$(echo "$PROMPT" | jq -Rs '.')

# Block exit and re-inject prompt
cat << EOF
{
    "result": "block",
    "message": "[Ralph Loop - Iteration $NEW_ITERATION/$MAX_ITERATIONS]\n\nContinuing iterative task. When complete, output exactly: $COMPLETION_PROMISE\n\n---\n\n$PROMPT"
}
EOF
