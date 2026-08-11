# plugins/ — Bundled Distribution for Teams

> Plugins package Skills + Agents + Commands into installable units.
> Teams install only what they need. Install scripts auto-detect 
> and copy to right locations.

## Available Plugins

| Plugin | Contents | Use case |
|---|---|---|
| `ios-core/` | 15 core skills + 3 agents | Every iOS project |
| `ios-release/` | 24 ASC skills + release commands | App Store pipeline |
| `ios-quality/` | 14 quality skills + 3 agents | Enterprise teams |

## Install a plugin

```bash
# Install all plugins (recommended)
bash plugins/install.sh --all

# Install specific plugin
bash plugins/install.sh ios-core
bash plugins/install.sh ios-release
bash plugins/install.sh ios-quality

# Install to custom location
bash plugins/install.sh --target /path/to/project ios-core
```

## Create a custom plugin

```bash
# Package your team's custom skills into a plugin
bash plugins/pack.sh --name my-team-plugin \
  --skills skills/core/my-skill \
  --agents .claude/agents/my-agent.md \
  --commands .claude/commands/my-command.md
```

## Plugin format
Each plugin is a directory containing:
- `manifest.json` — Plugin metadata
- `skills/` — Skill files to install
- `agents/` — Agent files to install  
- `commands/` — Command files to install
- `hooks/` — Hook scripts to install
