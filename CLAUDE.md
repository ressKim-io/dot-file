# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository Overview

This is a Korean-language personal dotfiles repository for automated Cloud Native DevOps environment setup. It targets Mac, Linux (Ubuntu/Debian), and WSL environments with a focus on Kubernetes, Terraform, and AWS tooling.

## Module Architecture

The repository is organized into modules, each with its own `install.sh` and `README.md`.
Install scripts share helpers from `lib/common.sh` (see Script Conventions), so run them
from a full clone:

| Module | Purpose |
|--------|---------|
| `lib/` | `common.sh`: shared helpers sourced by every `install.sh` (not a module) |
| `prerequisites/` | Runtimes (Go, Node.js, Python, Rust via rustup) and tools (kubectl, helm 4, terraform, OpenTofu, jq, yq, tflint, trivy, gh, AWS CLI v2, modern CLI) |
| `zsh/` | Oh-My-Zsh with platform-aware configuration (Mac/WSL/Linux detection) |
| `nvim/` | Neovim IDE with modular config (`lua/config/` + `lua/plugins/` + `after/ftplugin/`), Mason-managed LSP/DAP, blink.cmp, rustaceanvim, debugger, test runner, conform/lint, ~45 plugins |
| `kubectl/` | kubectl aliases and shell completion (bash only - zsh gets them from `zsh/.zshrc`) |
| `kubectx/` | Context/namespace switching with safety prompts for production |
| `git/` | Global git config + shell aliases |
| `tmux/` | tmux + TPM config |
| `docker/` | Docker shell aliases and cleanup functions |
| `aws/` | AWS CLI shortcuts and EC2/cost management functions |
| `ai/` | Local LLM assistant (ollama + aider) |
| `font/` | Terminal font (JetBrainsMono Nerd Font Mono + D2Coding) installed where the screen is drawn, plus Ghostty / Windows Terminal settings |
| `vim/` | Legacy Vim configuration for remote servers (self-contained, does not use `lib/`) |

**This repo is public.** Do not commit personal infrastructure details - home or
remote-access topology, ports, VPN/LAN ranges, host aliases, key file names, security
decisions, daily routines - not even with `<placeholder>`s. Commit messages count too.
Keep such notes and machine-specific scripts outside the repo.

## Installation Order (Mandatory)

Prerequisites must be installed first, then zsh, then other modules:
```bash
cd prerequisites && ./install.sh && cd ..
cd zsh && ./install.sh && cd ..
cd kubectl && ./install.sh && cd ..
cd kubectx && ./install.sh && cd ..
cd nvim && ./install.sh && cd ..
# Optional
cd git && ./install.sh && cd ..
cd tmux && ./install.sh && cd ..
cd aws && ./install.sh && cd ..
cd docker && ./install.sh && cd ..
cd vim && ./install.sh && cd ..
cd font && ./install.sh && cd ..   # on the machine that draws the screen (see Fonts)
```

`ASSUME_YES=1` answers every prompt with its default (also when stdin is not a
terminal). Destructive prompts (reinstall/overwrite) default to N.

## Script Conventions

All installation scripts follow this pattern:
1. OS detection via `uname -s` (Darwin for Mac, Linux with WSL check)
2. Tool existence check before installation
3. Platform-appropriate package manager (brew, apt-get, yum)
4. Backup existing config to `.backup.TIMESTAMP`
5. Shell RC: module alias hooks are appended to the **login shell's** rc
   (`login_shell_rc`, read from passwd via `getent`/`dscl`) - never `$SHELL`, which
   still says bash right after `chsh` in the same session. PATH for zsh is owned by
   `zsh/.zshrc`; installers only add PATH lines to `~/.bashrc`
6. Version verification at script completion (`check_installed`, not an
   unconditional "done" message)

Rules from `lib/common.sh` (each one was a real bug):
- **bash 3.2 compatible** - macOS runs `#!/bin/bash` scripts with 3.2.57. No
  `declare -A`, `${v,,}`, `mapfile`, `[[ -v ]]`. Write `${var}한글`, not `$var한글`:
  bash 3.2 eats the first Hangul byte into the variable name (zsh: empty value).
- **Remote installers**: `run_remote URL cmd {} args` (download to a temp file, then
  run). Never `curl ... | sh`: without `-f` it executes a 404 page, with `-f` it
  "succeeds" on empty input. Global `pipefail` is off on purpose (`| grep -q`).
- **Failure isolation**: `try NAME cmd` runs in a `set -e` subshell and records
  failures; `report_failures` summarizes and exits non-zero. Never call `try` in a
  condition (`if try`, `try ||`) - bash ignores `set -e` there, even in subshells.
  Exports inside `try` do not escape; keep a runtime and its follow-up in one unit.
- **Prompts**: `ask "question" Y|N`. A bare `read` returns 1 at EOF and `set -e`
  silently ends the script when there is no terminal.
- **zsh prompts**: use `printf ...; read -r var`. zsh's `read -p` means "read from
  coprocess" (`-p: no coprocess`), so `prod()` used to always cancel.
- **apt**: `apt_install pkg...` refreshes the package lists once per process. A bare
  `apt-get install` on a fresh system or container fails with "Unable to locate package".
- **Backups**: `backup_file FILE` picks a unique name. Chained installers used to back
  up `~/.zshrc` in the same second and overwrite each other's backup.
- **C toolchain**: `ensure_c_toolchain` before `cargo install` or treesitter builds
  (clean Ubuntu has no `cc`). Node.js binaries from nvm also need `libatomic1`.

## Deployment: nvim is symlinked, zsh is sourced, the rest is copied/appended

`zsh/install.sh` never overwrites `~/.zshrc`. It keeps one managed block at the top
(`# >>> dot-file >>>` ... `# <<< dot-file <<<`) that sources the repo's
`zsh/.zshrc`. Editing `zsh/.zshrc` takes effect in the next shell; machine-local
settings and lines appended by other installers live below the block and survive
re-runs. A legacy full copy is backed up and converted, and the lines not found in
the repo file are printed so they can be moved below the block.

### nvim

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

## Fonts: install where the screen is drawn

A font is used by the terminal that **draws** the screen, not by the machine running
the shell: Mac = Ghostty, WSL = Windows Terminal on the Windows host, SSH = the client's
terminal. `font/install.sh` is the only place that installs fonts (prerequisites and
nvim used to carry duplicate copies). The earlier attempt failed because those copies
only dropped font files on the machine running the script and never changed a terminal
setting - no terminal used the installed Nerd Font, and Ghostty's built-in
"Symbols Nerd Font" fallback hid that on the Mac.

- Families and versions are defined once at the top of `font/install.sh`
  (`FONT_PRIMARY`, `FONT_HANGUL`, pinned URL + SHA256). Never download `latest`:
  machines installed on different days ended up on 3.3.0 / 3.4.0 / 3.5.1.
  `font/ghostty.conf` must use the same family names (the installer checks).
- Mono variant, to match blink.cmp `nerd_font_variant = 'mono'`.
- Ghostty: a managed block in the user's config adds `config-file = ?"<repo>/font/ghostty.conf"`.
  Included files apply after the whole main file, and `font-family` is an accumulating
  list, so `ghostty.conf` starts with `font-family = ""`. Verified with `+show-face`.
- Windows Terminal: only `profiles.defaults.font.face` is set. The WSL fragment gives
  the Ubuntu profile `Ubuntu Sans Mono`, but `profiles.defaults` outranks fragment
  profiles (`SettingsLoader::FinalizeLayering` adds it via `AddMostImportantParent`;
  checked in the WT source). Writing the font into a profile entry would make that
  profile ignore later changes to the defaults.
- WSL interop: give Windows executables `< /dev/null` (they read WSL's stdin and
  swallowed a heredoc); pass PowerShell code via `-EncodedCommand` with progress off and
  UTF-8 output (otherwise CLIXML + CP949 on stderr); keep `.ps1` files ASCII-only
  (PowerShell 5.1 reads BOM-less files in the ANSI code page).
- Ghostty CLI (`+show-config`, `+show-face`) makes stdout non-blocking; write its output
  to a file, or later output in the same pipe is lost.

## Key Configuration Files

- **`zsh/.zshrc`**: Sourced from the `~/.zshrc` managed block. Platform detection functions (`is_mac()`, `is_wsl()`, `is_linux()`), 2-line prompt with git branch, kubernetes integration, PATH (Go, nvm, `~/.cargo/env`, krew). `TERM` is only replaced when its terminfo is missing (forcing it broke `tmux-256color`). WSL sets `BROWSER=/mnt/c/Windows/explorer.exe` outside SSH sessions
- **`lib/common.sh`**: Shared installer helpers - `login_shell_rc`, `ask`, `fetch`/`run_remote`, `try`/`report_failures`, `check_installed`
- **`nvim/init.lua`** (~80 lines): Entry point - config module loading, `vim.g.rustaceanvim` (rust-analyzer settings), lazy.nvim bootstrap, fixed `catppuccin` colorscheme
- **`nvim/lua/config/`**: Core settings split into `options.lua`, `keymaps.lua`, `autocmds.lua`, `devops.lua`
- **`nvim/lua/dotfile/health.lua`**: `:checkhealth dotfile` - version-constraint checker (see Version compatibility below)
- **`nvim/after/ftplugin/rust.lua`**: Rust buffer-local keymaps (`<leader>r*`, `K` hover actions). Deployed only because the config is symlinked - see Deployment below
- **`nvim/lua/plugins/`**: 13 plugin modules - `lsp.lua` (Mason + 7 LSP servers: gopls, pyright, terraformls, yamlls, bashls, dockerls, lua_ls), `rust.lua` (rustaceanvim + crates.nvim), `completion.lua` (blink.cmp), `dap.lua` (Go debugger; Rust via rustaceanvim/codelldb), `testing.lua` (neotest: Go + Rust), `formatting.lua` (conform + nvim-lint), `telescope.lua`, `treesitter.lua`, `git.lua`, `editor.lua`, `ui.lua`, `navigation.lua`, `devops.lua`
- **`aws/aws-aliases.sh`**: EC2 management functions, cost optimization helpers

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
- Helm is 4 on both platforms (`get-helm-4` on Linux, brew on macOS).
- tflint: Linux = release zip + `checksums.txt`, macOS = `brew install --cask
  terraform-linters/tap/tflint` (no longer in homebrew-core).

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
- rustup runs with `--no-modify-path`; zsh gets `~/.cargo/bin` from `zsh/.zshrc`
  (`. "$HOME/.cargo/env"`). Without it, a clean install had no cargo or
  rust-analyzer in zsh even though they were installed.
- `codelldb` (the debug adapter) *is* installed via Mason - it is unrelated to
  the Rust toolchain. `nvim/install.sh` bulk-installs it together with every
  formatter/linter that `conform.nvim` and `nvim-lint` reference (gofumpt,
  goimports, golangci-lint, stylua, shfmt, shellcheck, hadolint, yamllint,
  tflint, prettier, black, isort, ruff). `nvim-lint` skips linters whose binary
  is missing and warns once per filetype instead of erroring on every save.
- The same `MasonInstall` also installs the LSP servers listed in `lsp.lua`'s
  mason-lspconfig `ensure_installed` (mason package names: gopls, pyright,
  terraform-ls, yaml-language-server, bash-language-server,
  dockerfile-language-server, lua-language-server) - keep both lists in sync.
  `ensure_installed` alone only runs asynchronously on the first file open, so a
  fresh machine had no LSP servers after install. `install.sh` prepends the go/npm
  install locations to PATH first (Mason's go/npm packages fail silently without
  them) and reports packages missing from `mason-registry` afterwards.
- mason.nvim is lazy-loaded and adds `mason/bin` to PATH only when loaded, so
  `health.lua` also looks in `stdpath("data")/mason/bin`.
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

lazy.nvim itself is bootstrapped by `init.lua`, outside lazy's install pipeline,
so the lockfile did not apply to it, and the first auto-install's `Lock.update()`
recorded the bootstrapped `stable` commit over the lock entry. The bootstrap now
checks out the `lazy.nvim` commit from `lazy-lock.json` right after cloning.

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
