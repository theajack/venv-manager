# VENV Manager

[中文文档](./README.cn.md)

Interactive terminal selectors for **Conda environments** and **Python venvs**, with arrow-key navigation, creation, deletion, and activation — all in one command.

```bash
npm i -g venv-manager

cvem  # Conda env selector
pvem  # Python venv selector

# Or use directly without install:

source <(curl -fsSL https://cdn.jsdelivr.net/gh/theajack/venv-manager/scripts/cvem.sh)
source <(curl -fsSL https://cdn.jsdelivr.net/gh/theajack/venv-manager/scripts/pvem.sh)
```

| Command | Description |
|---------|-------------|
| `cvem`  | Conda environment selector — list / create / delete / activate conda envs |
| `pvem`  | Python venv selector — find / create / delete / activate venvs |

## Quick Start (CDN — No Install)

Run directly via [jsDelivr](https://www.jsdelivr.com/) CDN — nothing to install:

```bash
# Conda environment selector
source <(curl -fsSL https://cdn.jsdelivr.net/gh/theajack/venv-manager/scripts/cvem.sh)

# Python venv selector
source <(curl -fsSL https://cdn.jsdelivr.net/gh/theajack/venv-manager/scripts/pvem.sh)
```

## Install via npm

```bash
npm install -g venv-manager
```

After installation, the `postinstall` script automatically adds `cvem` and `pvem` shell functions to your `~/.zshrc` or `~/.bashrc`.

Open a **new terminal** (or run `source ~/.zshrc`) and then:

```bash
# Conda environment selector
cvem

# Python venv selector
pvem
```

### Manual Setup

If the auto-setup didn't run, you can trigger it manually:

```bash
vem-setup
```

Or add the functions yourself:

```bash
# Add to ~/.zshrc or ~/.bashrc
cvem() { source "$(npm prefix -g)/lib/node_modules/venv-manager/scripts/cvem.sh"; }
pvem() { source "$(npm prefix -g)/lib/node_modules/venv-manager/scripts/pvem.sh"; }
```

## Usage

### cvem — Conda Environment Selector

```
↑/↓  Navigate
Enter  Activate selected environment
n  Create new environment (with Python version selector)
d  Delete selected environment
q  Quit
```

### pvem — Python Venv Selector

Searches for venvs in the current directory (depth 3) and common locations (`~/.venvs`, `~/venvs`, `~/.virtualenvs`).

```
↑/↓  Navigate
Enter  Activate selected venv
n  Create new venv (with Python interpreter selector)
d  Delete selected venv
q  Quit
```

## Requirements

- **bash** or **zsh**
- `cvem`: [conda](https://docs.conda.io/) installed and available in PATH
- `pvem`: Python 3 with `venv` module

## License

MIT
