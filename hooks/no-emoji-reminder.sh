#!/bin/bash
# Hook to inject no-emoji reminder into every prompt context

cat << 'EOF'
{
  "continue": true,
  "systemMessage": "TERMINAL COMPATIBILITY REMINDER: User's terminal (urxvt) cannot display emoji. Use ONLY these symbols: checkmarks (✓ ✗), arrows (→ ← ↑ ↓), bullets (• ◦ ▪ ▫), shapes (■ □ ▶ ▷), stars (★ ☆). NO emoji/emoticons whatsoever."
}
EOF
