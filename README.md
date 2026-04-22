# ClaudeCode

<img src="logo.svg" align="left" width="150" height="150"> Custom skills, commands, and configurations for [Claude Code](https://claude.com/claude-code) - Anthropic's official CLI for Claude.

Skills extend Claude's capabilities with specialized knowledge, workflows, and domain expertise. Each skill provides context and instructions that activate automatically based on user needs.
<br clear="left"/>

---

## Included Skills

### Domain Knowledge

| Skill | Description |
|-------|-------------|
| [Amar RPG](skills/amar/) | Campaign world mythology, kingdom lore, 3-tier game system, adventure/NPC generation |
| [HyperList](skills/hyperlist/) | Hierarchical list format (.hl files), syntax, PDF/HTML conversion |
| [Lovdata](skills/lovdata/) | Norwegian legal database navigation and citation |
| [XRPN](skills/xrpn/) | Stack-based programming, HP-41 FOCAL compatibility |

### Development Tools

| Skill | Description |
|-------|-------------|
| [rcurses](skills/rcurses/) | Ruby TUI library for terminal interfaces |
| [rsh](skills/rsh/) | Ruby SHell project knowledge: architecture, config, tab completion, release workflow |
| [x86_64-asm](skills/x86_64-asm/) | x86_64 Linux assembly (NASM, pure syscalls), terminal I/O, mmap, X11 wire protocol |
| [mcp-builder](skills/mcp-builder/) | Building MCP (Model Context Protocol) servers in Python or TypeScript |
| [skill-creator](skills/skill-creator/) | Guide for creating new Claude Code skills |
| [skill-developer](skills/skill-developer/) | Advanced skill development with hooks and triggers |
| [webapp-testing](skills/webapp-testing/) | Playwright-based web application testing |

### Document Processing

| Skill | Description |
|-------|-------------|
| [PDF](skills/pdf/) | PDF manipulation: extract, create, merge, split, forms |
| [PPTX](skills/pptx/) | PowerPoint creation, editing, OOXML structure |
| [DOCX](skills/docx/) | Word documents: creation, editing, tracked changes, comments |
| [XLSX](skills/xlsx/) | Excel spreadsheets with formulas, formatting, analysis |

### Automation

| Skill | Description |
|-------|-------------|
| [Music Composer](skills/music-composer/) | Music theory, composition, arrangement, orchestration |
| [Ralph Wiggum](skills/ralph-wiggum/) | Iterative self-improving AI development loops |

## Included Commands

Slash commands for quick actions in Claude Code. Install to `~/.claude/commands/`.

| Command | Description |
|---------|-------------|
| `/bm` | Bookmark current session with tags (requires [CC-sessions](https://github.com/isene/CC-sessions)) |
| `/rel` | Ruby gem release workflow |
| `/chrome` | Launch Chromium with remote debugging |
| `/ralph-loop` | Start iterative development loop |
| `/cancel-ralph` | Cancel running Ralph loop |
| `/ralph-help` | Ralph loop documentation |
| `/superpowers` | Toggle [obra/superpowers](https://github.com/obra/superpowers) skills on/off (see `hooks/` for toggle script) |

## Included Agents

Specialized agents for complex tasks. Install to `~/.claude/agents/`.

| Agent | Description |
|-------|-------------|
| [code-refactor-master](agents/code-refactor-master.md) | Refactoring, file reorganization, dependency tracking |
| [documentation-architect](agents/documentation-architect.md) | Comprehensive documentation creation and updates |
| [plan-reviewer](agents/plan-reviewer.md) | Review implementation plans before execution |
| [web-research-specialist](agents/web-research-specialist.md) | Creative multi-source web research |

## Statusline

`statusline.sh` provides a custom Claude Code statusline showing session context %, model, branch, cwd, and daily/weekly rate-limit percentages with reset time.

Configure via `settings.json`:
```json
"statusLine": {
  "type": "command",
  "command": "$HOME/.claude/statusline.sh"
}
```

## Installation

### Installing Skills

```bash
# Clone the repository
git clone https://github.com/isene/ClaudeCode.git
cd ClaudeCode

# Copy individual skill
cp -r skills/pdf ~/.claude/skills/

# Or symlink for live updates
ln -s $(pwd)/skills/pdf ~/.claude/skills/
```

### Installing Commands

```bash
# Copy individual command
cp commands/bm.md ~/.claude/commands/

# Or copy all commands
cp commands/*.md ~/.claude/commands/
```

### Activating Skills

Skills activate automatically based on context. You can also invoke them explicitly:

```bash
# In Claude Code CLI
/pdf

# Or via natural language
"Help me extract text from this PDF"
```

### Configuration

See [CLAUDE.md](CLAUDE.md) for example global configuration including:
- Anti-overcomplication rules
- Development workflow
- Deployment protocols
- Verification requirements

## Creating Your Own Skills

Each skill is a directory containing:
- `SKILL.md` - Main skill definition with YAML frontmatter
- Supporting files (documentation, examples, scripts)

```
skills/myskill/
├── SKILL.md           # Core skill definition
├── reference.md       # Extended documentation
└── scripts/           # Helper scripts
```

See [skill-creator](skills/skill-creator/) and [skill-developer](skills/skill-developer/) for guidance.

## Hooks

Custom hooks for Claude Code events in `hooks/`:
- `post_tool_verification.py` — post-tool execution validation
- `bookmark-auto-restore.sh` — restore session bookmark on prompt submit
- `git-dirty-check.sh` — warn on dirty git state before Bash tool use
- `no-emoji-reminder.sh` — reminder to avoid emojis
- `post-tool-use-tracker.sh` — track tool usage events
- `ralph-stop-hook.sh` — Ralph loop stop hook
- `skill-activation-prompt.sh` / `.ts` — skill activation via UserPromptSubmit

Place hooks in `~/.claude/hooks/` and make executable. See `settings.example.json` for wiring them up.

## Example Settings

See [settings.example.json](settings.example.json) for a reference `~/.claude/settings.json` including permissions, hooks, statusLine, and enabled plugins.

## License

Individual skills may have different licenses. Check each skill's directory.

Most content: MIT License

## Resources

- [Claude Code Documentation](https://docs.anthropic.com/en/docs/claude-code)
- [HyperList](https://isene.com/hyperlist/)
- [XRPN](https://isene.com/xrpn/)
- [CC-sessions](https://github.com/isene/CC-sessions)

---

<p align="center">
  <sub>Built with Claude Code | <a href="https://isene.com">isene.com</a></sub>
</p>
