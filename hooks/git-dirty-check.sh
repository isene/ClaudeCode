#!/bin/bash
# PreToolUse hook: Warn before destructive bash commands if git is dirty
# Checks for uncommitted changes when dangerous git/rm commands are run

# Only check Bash tool calls
if [ "$CLAUDE_TOOL_NAME" != "Bash" ]; then
  exit 0
fi

INPUT="$CLAUDE_TOOL_INPUT"

# Extract the command from JSON input
CMD=$(echo "$INPUT" | python3 -c "import sys,json; print(json.load(sys.stdin).get('command',''))" 2>/dev/null)

# Only check destructive commands
case "$CMD" in
  *"git reset"*|*"git checkout ."*|*"git restore ."*|*"git clean"*|*"git stash"*|*"rm -rf"*|*"git push --force"*|*"git rebase"*)
    ;;
  *)
    exit 0
    ;;
esac

# Check if we're in a git repo
if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  exit 0
fi

# Check for uncommitted changes
if [ -n "$(git status --porcelain 2>/dev/null)" ]; then
  echo "WARNING: Uncommitted changes detected! Command: $CMD"
  echo "Consider committing or stashing before running destructive commands."
  exit 2  # Non-zero = block the tool use
fi

exit 0
