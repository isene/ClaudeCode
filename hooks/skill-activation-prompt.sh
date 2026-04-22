#!/bin/bash

# Skill activation prompt hook - pure bash, no npx/node dependency
# Reads user prompt from stdin (JSON), matches against skill-rules.json keywords

[ -n "$SUDO_USER" ] && export HOME="/home/$SUDO_USER"

RULES_FILE="${CLAUDE_HOME:-$HOME/.claude}/skills/skill-rules.json"
[ ! -f "$RULES_FILE" ] && exit 0

# Read stdin
INPUT=$(cat)
[ -z "$INPUT" ] && exit 0

# Extract prompt text (try userPrompt first, then prompt)
PROMPT=$(echo "$INPUT" | python3 -c "
import sys, json
try:
    d = json.load(sys.stdin)
    print((d.get('userPrompt') or d.get('prompt') or '').lower())
except:
    pass
" 2>/dev/null)

[ -z "$PROMPT" ] && exit 0

# Match keywords from skill-rules.json
MATCHES=$(python3 -c "
import json, re, sys

with open('$RULES_FILE') as f:
    rules = json.load(f)

prompt = '''$PROMPT'''
matched = []

for name, cfg in rules.get('skills', {}).items():
    triggers = cfg.get('promptTriggers', {})
    hit = False

    for kw in triggers.get('keywords', []):
        if kw.lower() in prompt:
            hit = True
            break

    if not hit:
        for pat in triggers.get('intentPatterns', []):
            try:
                if re.search(pat, prompt, re.IGNORECASE):
                    hit = True
                    break
            except:
                pass

    if hit:
        matched.append((name, cfg.get('priority', 'medium')))

if matched:
    print('SKILL ACTIVATION CHECK')
    for name, prio in sorted(matched, key=lambda x: {'critical':0,'high':1,'medium':2,'low':3}.get(x[1],9)):
        print(f'  -> {name} [{prio}]')
    print('ACTION: Use Skill tool BEFORE responding')
" 2>/dev/null)

if [ -n "$MATCHES" ]; then
  ESCAPED=$(echo "$MATCHES" | sed 's/\\/\\\\/g; s/"/\\"/g' | tr '\n' ' ')
  echo "{\"additionalContext\": \"$ESCAPED\"}"
fi
exit 0
