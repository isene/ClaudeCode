#!/bin/bash
# Claude Code Statusline Configuration

# Read JSON input from stdin
input=$(cat)

# Check if jq is available, if not try to parse with grep/sed as fallback
if command -v jq &> /dev/null; then
    cwd=$(echo "$input" | jq -r '.workspace.current_dir // empty')
    session_id=$(echo "$input" | jq -r '.session_id // empty')
    model_name=$(echo "$input" | jq -r '.model.display_name // "Claude"')

    # Extract context window usage information
    usage=$(echo "$input" | jq '.context_window.current_usage')
    context_size=$(echo "$input" | jq -r '.context_window.context_window_size // 0')

    # Calculate context percentage if usage is available
    context_pct=""
    if [ "$usage" != "null" ] && [ "$context_size" -gt 0 ]; then
        input_tokens=$(echo "$usage" | jq -r '.input_tokens // 0')
        cache_creation=$(echo "$usage" | jq -r '.cache_creation_input_tokens // 0')
        cache_read=$(echo "$usage" | jq -r '.cache_read_input_tokens // 0')
        current_total=$((input_tokens + cache_creation + cache_read))
        context_pct=$((current_total * 100 / context_size))
    fi

    # Extract rate limit percentages (5-hour and 7-day rolling windows)
    five_hour_pct=$(echo "$input" | jq -r '.rate_limits.five_hour.used_percentage // empty')
    seven_day_pct=$(echo "$input" | jq -r '.rate_limits.seven_day.used_percentage // empty')
    seven_day_resets=$(echo "$input" | jq -r '.rate_limits.seven_day.resets_at // empty')
else
    # Fallback parsing without jq
    cwd=$(echo "$input" | grep -o '"current_dir":"[^"]*"' | head -1 | cut -d'"' -f4)
    model_name=$(echo "$input" | grep -o '"display_name":"[^"]*"' | head -1 | cut -d'"' -f4)
    model_name=${model_name:-"Claude"}
    context_pct=""
fi

# Replace $HOME with ~
cwd=${cwd/#\/home\/geir/\~}
cwd=${cwd:-.}  # Use . if cwd is empty

user=$(whoami)
hostname=$(hostname -s)
current_time=$(date +%H:%M:%S)

# Match rsh prompt: red for root, green for normal user
if [ "$user" = "root" ]; then
    user_color="31"
else
    user_color="32"
fi

# Get Claude version from cache (refreshed every 10 minutes to avoid expensive spawns)
cc_version=""
version_cache="/tmp/claude-version-cache"
if [ -f "$version_cache" ] && [ "$(( $(date +%s) - $(stat -c %Y "$version_cache") ))" -lt 600 ]; then
    cc_version=$(cat "$version_cache" 2>/dev/null)
elif command -v claude &> /dev/null; then
    cc_version=$(claude --version 2>/dev/null | cut -d' ' -f1 || echo "")
    [ -n "$cc_version" ] && echo "$cc_version" > "$version_cache"
fi

# Determine path color based on directory.
# Customise these patterns to match your own directory hierarchy.
if [[ "$cwd" == *"Projects"* ]]; then
    path_color="171"
elif [[ "$cwd" == *"Work"* ]]; then
    path_color="72"
elif [[ "$cwd" == *"Notes"* ]]; then
    path_color="69"
elif [[ "$cwd" == *"G"* ]]; then
    path_color="172"
else
    path_color="245"
fi

# Build bookmark tags string (lookup by session ID in v2 bookmarks)
tags_str=""
bookmarks_file="$HOME/.cc-sessions/bookmarks.json"
if [ -f "$bookmarks_file" ] && command -v jq &> /dev/null; then
    tags=""
    # Try the session_id from Claude's status JSON first
    if [ -n "$session_id" ]; then
        tags=$(jq -r --arg sid "$session_id" '.sessions[$sid].tags // empty | join(" ")' "$bookmarks_file" 2>/dev/null)
    fi
    # Fallback to CC_SESSION_ID env var (survives context resets)
    if [ -z "$tags" ] && [ -n "$CC_SESSION_ID" ] && [ "$CC_SESSION_ID" != "$session_id" ]; then
        tags=$(jq -r --arg sid "$CC_SESSION_ID" '.sessions[$sid].tags // empty | join(" ")' "$bookmarks_file" 2>/dev/null)
    fi
    if [ -n "$tags" ]; then
        tags_str=$(printf " \033[38;5;13m#%s\033[0m" "$tags")
    fi
fi

# Build context usage string with color coding based on percentage
context_str=""
if [ -n "$context_pct" ]; then
    # Color code: green <50%, yellow 50-80%, red >80%
    if [ "$context_pct" -lt 50 ]; then
        context_color="78"  # green
    elif [ "$context_pct" -lt 80 ]; then
        context_color="220" # yellow
    else
        context_color="196" # red
    fi
    context_str=$(printf " \033[38;5;%sm[%d%%]\033[0m" "$context_color" "$context_pct")
fi

# Build rate limit string (5h/7d percentages)
rate_str=""
if [ -n "$five_hour_pct" ] || [ -n "$seven_day_pct" ]; then
    # Color helper: green <50, yellow 50-80, red >80
    rate_color() {
        local pct=${1%.*}  # strip decimals
        pct=${pct:-0}
        if [ "$pct" -lt 50 ]; then echo "65"
        elif [ "$pct" -lt 80 ]; then echo "136"
        else echo "124"; fi
    }
    parts=""
    if [ -n "$five_hour_pct" ]; then
        local_c=$(rate_color "$five_hour_pct")
        parts=$(printf "\033[38;5;%sm%.*f%%\033[0m" "$local_c" 0 "$five_hour_pct")
    fi
    if [ -n "$seven_day_pct" ]; then
        local_c=$(rate_color "$seven_day_pct")
        sep=""
        [ -n "$parts" ] && sep="/"
        parts=$(printf "%s%s\033[38;5;%sm%.*f%%\033[0m" "$parts" "$sep" "$local_c" 0 "$seven_day_pct")
    fi
    # Append weekly reset time if available
    reset_part=""
    if [ -n "$seven_day_resets" ]; then
        reset_day=$(date -d "@$seven_day_resets" '+%a' 2>/dev/null)
        reset_hour=$(date -d "@$seven_day_resets" '+%H:%M' 2>/dev/null)
        reset_part=$(printf " \033[38;5;240m%s %s\033[0m" "$reset_day" "$reset_hour")
    fi
    rate_str=$(printf " \033[38;5;242m[\033[0m%s%s\033[38;5;242m]\033[0m" "$parts" "$reset_part")
fi

model_display=$(printf "\033[1;34m[%s]\033[0m" "$model_name")

# Output with version before timestamp, version in blue (non-bold), timestamp in gray
if [ -n "$cc_version" ]; then
    printf "\033[%sm%s@%s\033[0m \033[38;5;%sm\033[1m%s\033[0m %b%b \033[38;5;33mv%s\033[0m%b%b   \033[38;5;242m%s\033[0m" "$user_color" "$user" "$hostname" "$path_color" "$cwd" "$model_display" "$tags_str" "$cc_version" "$context_str" "$rate_str" "$current_time"
else
    printf "\033[%sm%s@%s\033[0m \033[38;5;%sm\033[1m%s\033[0m %b%b%b%b   \033[38;5;242m%s\033[0m" "$user_color" "$user" "$hostname" "$path_color" "$cwd" "$model_display" "$tags_str" "$context_str" "$rate_str" "$current_time"
fi
