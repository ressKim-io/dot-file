# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository Overview

This is a Korean-language personal dotfiles repository for automated Cloud Native DevOps environment setup. It targets Mac, Linux (Ubuntu/Debian), and WSL environments with a focus on Kubernetes, Terraform, and AWS tooling.

## Module Architecture

The repository is organized into independent modules, each with its own `install.sh` and `README.md`:

| Module | Purpose |
|--------|---------|
| `prerequisites/` | Foundational runtimes (Go, Node.js, Python) and DevOps tools (kubectl, helm, terraform, jq, yq) |
| `zsh/` | Oh-My-Zsh with platform-aware configuration (Mac/WSL/Linux detection) |
| `nvim/` | Neovim IDE with modular config (`lua/config/` + `lua/plugins/` + `after/ftplugin/`), Mason-managed LSP/DAP, blink.cmp, rustaceanvim, debugger, test runner, conform/lint, ~45 plugins |
| `kubectl/` | kubectl aliases and shell completion |
| `kubectx/` | Context/namespace switching with safety prompts for production |
| `aws/` | AWS CLI shortcuts and EC2/cost management functions |
| `vim/` | Legacy Vim configuration for remote servers |

## Installation Order (Mandatory)

Prerequisites must be installed first, then zsh, then other modules:
```bash
cd prerequisites && ./install.sh && cd ..
cd zsh && ./install.sh && cd ..
cd kubectl && ./install.sh && cd ..
cd kubectx && ./install.sh && cd ..
cd nvim && ./install.sh && cd ..
# Optional
cd aws && ./install.sh && cd ..
cd vim && ./install.sh && cd ..
```

## Script Conventions

All installation scripts follow this pattern:
1. OS detection via `uname -s` (Darwin for Mac, Linux with WSL check)
2. Tool existence check before installation
3. Platform-appropriate package manager (brew, apt-get, yum)
4. Backup existing config to `.backup.TIMESTAMP`
5. Append to shell RC files (`~/.zshrc` or `~/.bashrc`)
6. Version verification at script completion

## Deployment: nvim is symlinked, everything else is copied

`nvim/install.sh` does **not** copy config files. It creates a single symlink:

```bash
ln -sfn "$SCRIPT_DIR" "$HOME/.config/nvim"
```

Consequences to keep in mind when editing:
- Editing anything under `nvim/` takes effect immediately - **do not re-run
  `install.sh` just to deploy a change**
- `~/.config/nvim/lazy-lock.json` *is* `nvim/lazy-lock.json`. Running
  `:Lazy sync` modifies the repo, so lock changes must be committed
- `nvim/after/ftplugin/*.lua` is deployed because the whole directory is linked.
  The previous `cp`-based deploy silently skipped `after/`
- Since `$SCRIPT_DIR` is resolved at run time, the repo can live anywhere and no
  OS branch is needed
- WSL caveat: clone under `~/`, not `/mnt/c/...`, or the symlink breaks

## Key Configuration Files

- **`zsh/.zshrc`** (508 lines): Platform detection functions (`is_mac()`, `is_wsl()`, `is_linux()`), 2-line prompt with git branch, kubernetes integration
- **`nvim/init.lua`** (~80 lines): Entry point - config module loading, `vim.g.rustaceanvim` (rust-analyzer settings), lazy.nvim bootstrap, fixed `catppuccin` colorscheme
- **`nvim/lua/config/`**: Core settings split into `options.lua`, `keymaps.lua`, `autocmds.lua`, `devops.lua`
- **`nvim/lua/dotfile/health.lua`**: `:checkhealth dotfile` - version-constraint checker (see Version compatibility below)
- **`nvim/after/ftplugin/rust.lua`**: Rust buffer-local keymaps (`<leader>r*`, `K` hover actions). Deployed only because the config is symlinked - see Deployment below
- **`nvim/lua/plugins/`**: 13 plugin modules - `lsp.lua` (Mason + 7 LSP servers: gopls, pyright, terraformls, yamlls, bashls, dockerls, lua_ls), `rust.lua` (rustaceanvim + crates.nvim), `completion.lua` (blink.cmp), `dap.lua` (Go debugger; Rust via rustaceanvim/codelldb), `testing.lua` (neotest: Go + Rust), `formatting.lua` (conform + nvim-lint), `telescope.lua`, `treesitter.lua`, `git.lua`, `editor.lua`, `ui.lua`, `navigation.lua`, `devops.lua`
- **`aws/aws-aliases.sh`** (110 lines): EC2 management functions, cost optimization helpers

## Production Safety Features

- `prod()` shell function requires confirmation before switching context
- `ec2rm` shows instance details and requires confirmation before deletion
- All installation scripts create backups before overwriting config files

## Platform Detection

The codebase uses these detection patterns:
```bash
is_mac()   # uname -s == "Darwin"
is_wsl()   # uname -r contains "microsoft" or "WSL"
is_linux() # uname -s == "Linux" and not WSL
```

## Version Management

- `nvim/lazy-lock.json` pins Neovim plugin versions for reproducibility.
  Because `~/.config/nvim` is a symlink, `:Lazy sync` writes this file in the
  repo directly - commit the result.
- `rustaceanvim` is pinned to `version = "^9"` (requires Neovim >= 0.12).
  If you ever need Neovim 0.11, pin `^8` instead.
- Prerequisites scripts auto-detect latest stable versions from:
  - Go: `https://go.dev/VERSION?m=text`
  - kubectl: `https://dl.k8s.io/release/stable.txt`
  - yq/hadolint: GitHub Releases API

## Rust toolchain (nvim Rust support)

`prerequisites/install-runtimes.sh` installs Rust via **rustup**, not brew:

```bash
rustup component add rust-analyzer rust-src clippy rustfmt
cargo install --locked cargo-nextest
```

- `rust-analyzer` must come from rustup, **not Mason**. A Mason-installed server
  drifts from the project toolchain and causes subtle failures. rustaceanvim's
  author warns about this explicitly.
- `rust-src` is required for go-to-definition into std.
- `codelldb` (the debug adapter) *is* installed via Mason - it is unrelated to
  the Rust toolchain. `nvim/install.sh` bulk-installs it together with every
  formatter/linter that `conform.nvim` and `nvim-lint` reference (gofumpt,
  goimports, golangci-lint, stylua, shfmt, shellcheck, hadolint, yamllint,
  tflint, prettier, black, isort, ruff). `nvim-lint` skips linters whose binary
  is missing and warns once per filetype instead of erroring on every save.
- rust-analyzer **silently ignores unknown settings keys** - no warning at all.
  Validate any new key against the binary before trusting it:
  `rust-analyzer --print-config-schema | grep <key>`.
  Keys that do *not* exist as of 1.96.0: `cargo.allFeatures` (use
  `cargo.features = "all"`), `files.excludeDirs` (use `files.exclude`),
  `cargo.loadOutDirsFromCheck` (removed), `checkOnSave.command` (use
  `check.command`).

## Version compatibility

There is **no central compatibility registry** for Neovim plugins (no npm-style
`peerDependencies`). Only 21 of 45 installed plugins declare a minimum Neovim
version at all, and `lazy-lock.json` records what *is* installed, not what is
*compatible*.

`nvim/COMPATIBILITY.md` is the record; `nvim/lua/dotfile/health.lua` makes it
executable:

```vim
:checkhealth dotfile
```

It verifies the Neovim version against each plugin's documented minimum, the
core APIs this config depends on (`vim.lsp.config`, `vim.diagnostic.jump`, ...),
that no built-in `gr*` keymap has been shadowed, external toolchain presence,
and whether the config is deployed as a symlink.

**Never use `:Lazy sync`.** Verified against lazy.nvim's source and by
experiment: only the startup auto-install path (`lua/lazy/core/loader.lua`) and
`:Lazy restore` pass `lockfile = true`. `:Lazy update` and `:Lazy sync` ignore
`lazy-lock.json`, move every plugin to its branch tip, and then overwrite the
lockfile - and because the config is symlinked, that dirties the repo. Use
`:Lazy update` deliberately, verify, then commit the lockfile; use
`:Lazy restore` to go back. `install.sh` uses `restore` + `clean`, and
`:checkhealth dotfile` guards against that regression.

Reproducibility is already guaranteed by `lazy-lock.json` (all 45 plugins pinned
to a commit). An explicit `version =` pin bounds how far `:Lazy update` may
jump, so it is only worth adding where a major version actually broke things
(`rustaceanvim ^9`, `blink.cmp 1.*`, `nvim-treesitter branch=main`). When
updating this config's constraints, record the source of each claim in
`health.lua` so it can be re-verified later.

## Keymap policy (nvim)

Neovim 0.11+ ships LSP/diagnostic/comment keymaps in core. The config
deliberately does **not** re-implement them:

- `grn` `gra` `grr` `gri` `grt` `grx` `gO` `<C-s>` `K` `<C-]>` `gq`
- `]d` `[d` `]D` `[D` `<C-w>d`
- `gc` `gcc` and the `gc` text object

Only `gd`, `gD` and `<leader>cf` are added on `LspAttach`. Do not add a `gr`
mapping - it shadows the entire built-in `gr*` prefix.

Namespaces: lowercase `<leader>` = everyday editing, uppercase `<leader>` =
DevOps tool actions (`K`ubectl / `H`elm / `T`erraform / `D`ocker).
`<leader>r` is reserved for Rust and is only bound buffer-locally.

## No Build/Test Process

This is a configuration distribution system without compilation or automated tests. Verification is manual: each install script outputs version checks at completion.
