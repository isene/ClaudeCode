#!/bin/bash
# UserPromptSubmit hook: Auto-restore bookmark when session ID changes
# Uses CC_SESSION_ID env var set by the `cc` wrapper.
# Detects context continuations by comparing newest .jsonl against stamp.

# No env vars = not launched via `cc` wrapper, nothing to do
[ -z "$CC_SESSION_ID" ] && exit 0

STAMP_DIR="${HOME}/.cc-sessions/stamps"
mkdir -p "$STAMP_DIR" 2>/dev/null

STAMP_FILE="${STAMP_DIR}/${CC_SESSION_ID}"

# Detect the project dir (walk up from cwd to find matching .claude/projects/ entry)
PROJECT_BASE="$HOME/.claude/projects"
DIR="$PWD"
PROJ=""
while [ "$DIR" != "/" ]; do
  ENCODED=$(echo "$DIR" | tr '/' '-')
  if [ -d "${PROJECT_BASE}/${ENCODED}" ]; then
    PROJ="${PROJECT_BASE}/${ENCODED}"
    break
  fi
  DIR=$(dirname "$DIR")
done

# Find newest .jsonl session ID in project dir
CURRENT_ID=""
if [ -n "$PROJ" ]; then
  NEWEST=$(ls -t "$PROJ"/*.jsonl 2>/dev/null | head -1)
  [ -n "$NEWEST" ] && CURRENT_ID=$(basename "$NEWEST" .jsonl)
fi

# Compare against stamp — skip if same session ID as last check
if [ -f "$STAMP_FILE" ]; then
  STAMPED_ID=$(cat "$STAMP_FILE")
  [ "$CURRENT_ID" = "$STAMPED_ID" ] && exit 0
fi

# New session ID detected (or first run) — update stamp and run migration
echo "$CURRENT_ID" > "$STAMP_FILE"

OUTPUT=$(cc-bookmark 2>/dev/null)

if echo "$OUTPUT" | grep -q "^Bookmark migrated:"; then
  TAGS=$(echo "$OUTPUT" | sed 's/Bookmark migrated: //')
  echo "{\"additionalContext\": \"Bookmark auto-migrated: $TAGS\"}"
elif echo "$OUTPUT" | grep -q "^Current bookmark:"; then
  TAGS=$(echo "$OUTPUT" | sed 's/Current bookmark: //')
  echo "{\"additionalContext\": \"Bookmark restored: $TAGS\"}"
fi

exit 0
