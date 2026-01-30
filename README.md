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
| [skill-creator](skills/skill-creator/) | Guide for creating new Claude Code skills |
| [skill-developer](skills/skill-developer/) | Advanced skill development with hooks and triggers |
| [webapp-testing](skills/webapp-testing/) | Playwright-based web application testing |

### Document Processing

| Skill | Description |
|-------|-------------|
| [PDF](skills/pdf/) | PDF manipulation: extract, create, merge, split, forms |
| [PPTX](skills/pptx/) | PowerPoint creation, editing, OOXML structure |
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
- `post_tool_verification.py` - Post-tool execution validation

Place hooks in `~/.claude/hooks/` and make executable.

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
