# Neovim Cloud Native DevOps IDE

Rust / Go / 인프라(Kubernetes, Terraform) 작업에 맞춘 Neovim 설정.
LSP, 디버거, 테스트 러너, 코드 네비게이션을 갖추되 Neovim 코어가 이미
제공하는 것은 다시 구현하지 않는 방향으로 정리했습니다.

> **키맵 전체 목록은 [CHEATSHEET.md](CHEATSHEET.md) 에 있습니다.**
> **버전 호환성 기록은 [COMPATIBILITY.md](COMPATIBILITY.md)** — 플러그인을 올린
> 뒤에는 `:checkhealth dotfile` 을 돌리세요.
> 이 문서는 구조와 설치, 설정 근거를 다룹니다.

---

## 특징

### 언어 지원

| 언어 | LSP | 포맷 | 린트 | 테스트 | 디버그 |
|---|---|---|---|---|---|
| **Rust** | rust-analyzer (rustaceanvim) | rustfmt (LSP) | clippy | neotest + nextest | codelldb |
| **Go** | gopls | goimports + gofumpt | golangci-lint | neotest-golang | delve |
| Python | pyright | black + isort | ruff | - | - |
| Terraform | terraformls | terraform fmt | tflint | - | - |
| YAML | yamlls (+schemastore) | prettier | yamllint | - | - |
| Bash | bashls | shfmt | shellcheck | - | - |
| Dockerfile | dockerls | - | hadolint | - | - |
| Lua | lua_ls | stylua | - | - | - |
| Java | (읽기 전용 - treesitter 하이라이팅만. 편집은 IntelliJ) | | | | |

Python은 LSP/lint/format 만 둡니다. 검증 스크립트를 읽고 고치는 용도라
테스트 러너와 디버거는 제외했습니다.

### Rust
- **rustaceanvim**: rust-analyzer 고유 기능 전부 (runnables, testables,
  debuggables, 매크로 전개, HIR/MIR, cargo 형식 진단 렌더링)
- **crates.nvim**: `Cargo.toml` 버전 표시 · 업그레이드 · 의존성 자동완성
- 저장 시 `cargo clippy` 로 진단

### IDE 핵심
- **blink.cmp**: Rust 기반 자동완성 엔진
- **Mason**: LSP/DAP/린터/포맷터 설치 관리
- **nvim-dap**: 디버거 (Rust는 rustaceanvim 경유 codelldb, Go는 delve)
- **neotest**: 테스트 러너 (Rust + Go)
- **conform.nvim** / **nvim-lint**: 저장 시 자동 포맷 · 린팅
- **Treesitter**: `main` 브랜치 + Neovim 네이티브 highlight
- **Aerial**: 심볼 아웃라인

### Cloud Native / IaC
- **YAML 스키마**: Kubernetes, Helm, ArgoCD, Kustomize, Docker Compose, GitHub Actions
- **kubectl**: apply/delete/get/describe + kubectl UI
- **Helm**: template 미리보기, lint
- **Terraform**: fmt / validate / plan + LSP + tflint
- **Docker**: build, compose up/down

### 편집 · UI
- **Telescope**: 파일/내용/심볼 검색 + frecency
- **oil.nvim**: 디렉토리를 버퍼로 열어 편집 (파일 트리 대체)
- **Git**: gitsigns(헝크·blame) + Diffview(리뷰·머지) + LazyGit(그 외 전부)
- **grug-far**: 프로젝트 전체 검색/치환
- **Flash**: 빠른 점프 + Treesitter 노드 선택
- **Lualine / Bufferline / indent-blankline / which-key**
- 테마: catppuccin 고정

---

## 설계 원칙

**1. Neovim 코어가 하는 일을 다시 만들지 않는다.**
0.11+ 는 LSP·진단·주석 키맵을 기본 제공합니다 (`grn` `gra` `grr` `gri`
`grt` `grx` `gO` `K` `<C-]>` `gq` `]d` `[d` `gc` `gcc`). 이 설정은 코어에
없는 `gd` `gD` `<leader>cf` 만 추가합니다.

특히 `gr` 을 references 로 매핑하면 `gr*` prefix 전체가 가려집니다.
절대 하지 마세요.

**2. Rust 설정 키는 바이너리 스키마로 검증한 것만 쓴다.**
rust-analyzer 는 **모르는 키를 경고 없이 무시**합니다. 설정했는데 아무 일도
안 일어나면 키 이름부터 의심하세요:

```bash
rust-analyzer --print-config-schema | grep -i <키이름>
```

1.96.0 기준으로 존재하지 않는 키 (옛날 글에 자주 나옴):
`cargo.allFeatures`(→ `cargo.features = "all"`),
`files.excludeDirs`(→ `files.exclude`),
`cargo.loadOutDirsFromCheck`(제거됨),
`checkOnSave.command`(→ `check.command`).

**3. rust-analyzer 는 rustup 으로, codelldb 는 Mason 으로.**
Mason 이 관리하는 rust-analyzer 는 프로젝트 toolchain 과 버전이 어긋나면서
미묘한 문제를 만듭니다. codelldb 는 toolchain 과 무관하므로 Mason 으로 깝니다.

**4. 기능이 겹치는 플러그인을 두지 않는다.**
파일 탐색기 1개(oil), git 프론트엔드 3개 역할 분리, 테마 1개.

---

## 파일 구조

```
nvim/
├── init.lua                    # config 로드 → vim.g.rustaceanvim → lazy 부트스트랩
├── lua/
│   ├── config/
│   │   ├── options.lua         # vim.opt 설정
│   │   ├── keymaps.lua         # 일반 키맵 (코어 기본값은 건드리지 않음)
│   │   ├── autocmds.lua        # 자동 명령
│   │   └── devops.lua          # DevOps 키맵 (대문자 <leader> 네임스페이스)
│   └── plugins/
│       ├── lsp.lua             # mason + mason-lspconfig + lspconfig (7개 서버)
│       ├── rust.lua            # rustaceanvim + crates.nvim
│       ├── completion.lua      # blink.cmp + friendly-snippets
│       ├── dap.lua             # nvim-dap + dap-ui + Go 어댑터
│       ├── telescope.lua       # telescope + frecency
│       ├── treesitter.lua      # treesitter (main 브랜치) + 파서
│       ├── git.lua             # gitsigns + diffview
│       ├── editor.lua          # surround, autopairs, flash, grug-far, toggleterm(+lazygit)
│       ├── ui.lua              # catppuccin, lualine, bufferline, notify, dressing
│       ├── navigation.lua      # oil, aerial
│       ├── testing.lua         # neotest + Go/Rust 어댑터
│       ├── formatting.lua      # conform.nvim + nvim-lint
│       └── devops.lua          # helm, kubectl, yaml, todo, trouble, which-key
├── after/
│   └── ftplugin/
│       └── rust.lua            # Rust 버퍼 전용 키맵 (<leader>r*)
├── install.sh
└── lazy-lock.json
```

---

## 설치

```bash
./install.sh
```

자동으로:
1. Neovim **0.12+** 설치/업그레이드 (rustaceanvim v9 요구사항)
2. `~/.config/nvim` → 이 디렉토리로 **심볼릭 링크** 생성 (기존 설정은 백업)
3. 필수 도구 설치 (ripgrep, fd, lazygit, shellcheck, shfmt, tree-sitter CLI)
4. 플러그인 설치 (lazy.nvim) + treesitter 파서 동기화
5. `codelldb` 설치 (Mason)

Rust 툴체인은 `prerequisites/install-runtimes.sh` 가 담당합니다
(rustup + rust-analyzer/rust-src/clippy/rustfmt + cargo-nextest).

### 배포가 복사가 아니라 심볼릭 링크입니다

```bash
ln -sfn "$SCRIPT_DIR" "$HOME/.config/nvim"
```

- repo 를 고치면 **즉시 반영**됩니다. 배포하려고 `install.sh` 를 다시 돌릴
  필요가 없습니다
- `~/.config/nvim/lazy-lock.json` 이 곧 `nvim/lazy-lock.json` 입니다.
  `:Lazy sync` 결과가 repo 에 남으므로 **커밋 대상**입니다
- `after/ftplugin/` 이 배포됩니다 (예전 `cp` 방식은 조용히 빠뜨렸습니다)
- `$SCRIPT_DIR` 기준이라 repo 위치가 머신마다 달라도 되고 OS 분기도 없습니다
- **WSL 주의**: `/mnt/c/...` 가 아니라 `~/` 아래에 clone 하세요

---

## 주요 단축키

**Leader 키: Space** · 전체 목록은 [CHEATSHEET.md](CHEATSHEET.md)

### 네임스페이스 규칙

| prefix | 영역 |
|---|---|
| `g*` `[d` `]d` `gc` | **Neovim 코어 기본값** (건드리지 않음) |
| `<leader>f` | find (telescope) |
| `<leader>g` | git |
| `<leader>b` | buffer |
| `<leader>c` | code (format, 진단 목록, 아웃라인) |
| `<leader>d` | debug |
| `<leader>t` | test |
| `<leader>e` | explorer (oil) |
| `<leader>s` | search/replace |
| `<leader>p` | session |
| `<leader>y` | yank / 변환 |
| `<leader>x` | quick run |
| **`<leader>r`** | **Rust (버퍼 로컬)** |
| `<leader>K` | Kubectl |
| `<leader>H` | Helm |
| `<leader>T` | Terraform |
| `<leader>D` | Docker |

소문자는 편집·개발 상시 사용, 대문자는 DevOps 도구 액션입니다.

### Rust 자주 쓰는 것

| 키 | 동작 |
|---|---|
| `<leader>rr` | runnables |
| `<leader>rl` | **직전 runnable 재실행** (커서 위치 무관) |
| `<leader>rt` | testables |
| `<leader>rd` | debuggables (codelldb) |
| `<leader>rD` | 진단을 cargo 출력 형식으로 렌더링 |
| `<leader>re` | 위 + error index 설명 |
| `<leader>rm` | 매크로 전개 |
| `K` | hover actions (두 번 눌러야 창 진입) |

---

## 문제 해결

```vim
:checkhealth dotfile        " 이 설정의 버전 제약 + 툴체인 일괄 검사
:checkhealth rustaceanvim   " Rust 환경 일괄 점검 (충돌 플러그인 포함)
:checkhealth                " 전체
:Lazy                       " 플러그인 상태
:Mason                      " LSP/포매터 설치 상태
:ConformInfo                " 어떤 포매터가 붙었는지
:lsp                        " LSP 클라이언트 상태 (0.12에서 LspInfo 대체)
:RustLsp logFile            " rust-analyzer 로그
:RustAnalyzer restart       " rust-analyzer 재시작
```

포매터/린터는 `install.sh` 가 Mason 으로 일괄 설치합니다. 저장했는데 포맷이
안 되면 `:ConformInfo` 로 어떤 포매터가 붙었는지 확인하세요.
린터가 빠져 있으면 해당 파일종류를 처음 열 때 한 번 경고가 뜹니다.
