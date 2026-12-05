# Neovim 사용법

설치 직후 확인할 것과, 실제로 일할 때의 흐름을 다룹니다.

> **키맵 전체 목록은 [CHEATSHEET.md](CHEATSHEET.md) 에 있습니다.**
> 설정 구조와 설계 근거는 [README.md](README.md) 를 보세요.
> 이 문서에는 키맵 표를 두지 않습니다 — 세 군데에 흩어지면 반드시 어긋납니다.

---

## 설치 후 확인

### 1. Nerd Font

아이콘이 네모(□)로 보이면 화면을 그리는 터미널의 폰트가 Nerd Font 가 아닙니다.
폰트는 nvim 이 도는 머신이 아니라 **화면을 그리는 쪽**(맥의 Ghostty, WSL 이면
Windows Terminal, SSH 접속이면 접속한 쪽 터미널)에 있어야 합니다.
그쪽에서 [font 모듈](../font/README.md)을 실행하면 설치와 Ghostty / Windows Terminal
설정까지 합니다.

```bash
font/install.sh          # JetBrainsMono Nerd Font Mono + D2Coding(한글)
font/install.sh --test   # 지금 화면의 폰트 확인 (SSH 셸에서도 접속한 쪽을 확인)
```

### 2. 상태 점검

```vim
:checkhealth dotfile        " 이 설정의 버전 제약 + 툴체인 + 코어 키맵 검사
:checkhealth rustaceanvim   " Rust 환경 (ra/cargo/DAP/treesitter/충돌 플러그인)
:checkhealth                " 전체
:Lazy                       " 플러그인 로드 상태
:Mason                      " LSP/포매터 설치 상태
```

`:checkhealth dotfile` 은 이 repo 가 직접 만든 검사입니다. nvim 생태계에는
중앙 호환성 레지스트리가 없어서 확인된 제약을 [COMPATIBILITY.md](COMPATIBILITY.md)
에 기록하고 실행 가능하게 만들어 뒀습니다.

`:checkhealth rustaceanvim` 의 **"conflicting plugins"** 항목이 특히 중요합니다.
`nvim-lspconfig` 로 `rust_analyzer` 를 따로 켜거나 `neotest-rust` 를 깔면
여기서 잡힙니다.

### 3. Rust 툴체인

```bash
rust-analyzer --version     # Unknown binary 가 나오면 컴포넌트 미설치
rustup component add rust-analyzer rust-src
```

`rust-src` 가 없으면 std 내부로 정의 이동(`gd`)이 안 됩니다. 자주 하는 실수입니다.

### 4. 포매터 / 린터

`install.sh` 가 Mason 으로 일괄 설치합니다 (codelldb, gofumpt, goimports,
golangci-lint, stylua, shfmt, shellcheck, hadolint, yamllint, tflint,
prettier, black, isort, ruff).

저장했는데 포맷이 안 되면:

```vim
:ConformInfo                " 이 파일에 어떤 포매터가 붙었고 실행 가능한지
:Mason                      " 설치 상태
```

린터가 빠져 있으면 그 파일종류를 처음 열 때 한 번 경고가 뜹니다
(매 저장마다 에러를 뿜지 않습니다). Rust 는 rust-analyzer 가 rustfmt 와
clippy 를 직접 물고 있어 Mason 이 필요 없습니다.

---

## 설정을 고칠 때

`~/.config/nvim` 은 이 repo 로의 **심볼릭 링크**입니다.

```bash
ls -la ~/.config/nvim
# nvim -> /path/to/dot-file/nvim
```

- repo 파일을 고치면 다음에 nvim 을 띄울 때 바로 반영됩니다.
  **배포하려고 `install.sh` 를 다시 돌릴 필요가 없습니다.**
- `:Lazy sync` 를 하면 `nvim/lazy-lock.json` 이 repo 에서 직접 바뀝니다.
  `git diff` 에 뜨면 커밋하세요.
- Rust 키맵은 `after/ftplugin/rust.lua` 에 있습니다. 심볼릭 링크라서
  자동으로 배포됩니다.
- rust-analyzer 설정(`vim.g.rustaceanvim`)은 **`init.lua`** 에 있습니다.
  `after/ftplugin/rust.lua` 에 두면 플러그인 초기화 이후에 읽히므로 무시됩니다.

---

## Neovim 코어 기본 키맵부터 익히세요

Neovim 0.11+ 는 LSP 키맵을 기본 제공합니다. 이 설정은 그걸 **재구현하지 않습니다.**
2024년 이전 글에서 배운 `<leader>rn`(rename), `<leader>ca`(code action) 같은
매핑은 여기 없습니다. 대신:

```
grn   이름 변경
gra   코드 액션
grr   참조 목록
gri   구현으로 이동
grt   타입 정의
grx   codelens 실행
gO    문서 내 심볼 목록
K     문서 팝업
gcc   줄 주석 토글
]d [d 다음/이전 진단
```

전체는 `:help lsp-defaults` 와 `:help diagnostic-defaults` 에 있습니다.

---

## 작업 흐름

### Rust: 에러 잡기

```
]d          다음 에러로 이동
Space rD    진단을 cargo 출력 형식 그대로 렌더링
Space re    위 + error index 설명
Space rR    관련 진단 위치들 오가기
gra         코드 액션으로 자동 수정
```

`Space rD` 가 핵심입니다. borrow checker 나 lifetime 에러는 한 줄짜리
virtual text 로는 못 읽습니다. 중요한 정보가 여러 파일에 흩어져 있을 때
한 곳에 모아줍니다.

### Rust: 실행과 테스트

```
Space rr    runnables 목록에서 선택 (main, 예제, 테스트)
Space rl    직전 runnable 재실행 — 커서 위치와 무관
Space rt    커서 위치 기준 테스트
Space rd    디버깅 시작 (codelldb)
```

한 번 `Space rr` 로 고른 뒤에는 `Space rl` 만 누르면 됩니다.
실사용 빈도 1등입니다.

### Rust: 매크로가 뭘 만드는지

```
Space rm    매크로 재귀 전개
Space rH    HIR
Space rM    MIR
Space rP    proc macro 재빌드 (매크로만 깨졌을 때)
```

derive 매크로나 직렬화 코드처럼 생성 결과를 확인해야 할 때 씁니다.
이게 없으면 추측만 하게 됩니다.

### 처음 보는 프로젝트

```
nvim              oil 로 디렉토리 구조 훑기
Space rc          Cargo.toml 로 의존성 파악 (Rust)
Space ff          진입점 파일 열기
Space co          파일 아웃라인
gd / Ctrl+o       정의로 들어갔다 나오기
Space fg          전체 검색
```

### 수정 후 검증

```
:w                저장 (자동 포맷 + clippy/린터 실행)
Space rl          직전 runnable 재실행
Space tn          커서 위치 테스트
Space cd          남은 진단 전체 목록 (Trouble)
Space gd          변경 diff 확인 (Diffview)
Space gg          커밋 (LazyGit)
```

### Kubernetes 매니페스트

```
Space ff          매니페스트 열기
Space yv          현재 위치의 YAML 키 경로 확인
Space Ka          apply
Space Kg          커서 리소스 get
```

스키마 검증과 자동완성은 yamlls 가 자동으로 합니다
(`k8s/`, `deployment*.yaml` 등 파일명 패턴으로 인식).

---

## 파일 관리 (oil)

파일 트리 사이드바가 없습니다. oil 이 디렉토리를 **일반 버퍼**로 엽니다.

```
Space e     현재 디렉토리 열기
-           상위 디렉토리로
```

버퍼 안에서 vim 편집 문법을 그대로 씁니다:

| 동작 | 방법 |
|---|---|
| 파일 생성 | `o` 로 줄 추가 후 이름 입력 → `:w` |
| 이름 변경 | 줄을 편집 → `:w` |
| 삭제 | `dd` → `:w` |
| 이동 | `dd` 후 다른 디렉토리에서 `p` → `:w` |
| 디렉토리 생성 | 이름 끝에 `/` → `:w` |

`:w` 전에 변경 내역을 확인시켜 줍니다. 실수로 지울 일이 적습니다.

---

## 자동완성 (blink.cmp)

| 키 | 동작 |
|---|---|
| 자동 | 입력하면 뜸 |
| `Ctrl+Space` | 수동으로 열기 |
| `Tab` / `Shift+Tab` | 다음/이전 항목 |
| `Enter` | 선택 |
| `Ctrl+e` | 닫기 |
| `Ctrl+d` / `Ctrl+u` | 문서 스크롤 |

`Cargo.toml` 에서는 crates.nvim 이 in-process LSP 로 붙어 crate 이름과
버전을 같은 방식으로 완성해 줍니다.

---

## 문제 해결

### rust-analyzer 가 안 붙음

```vim
:lsp                        " 클라이언트 상태 (0.12에서 LspInfo 대체)
:RustLsp logFile            " 로그
:RustAnalyzer restart
:checkhealth rustaceanvim
```

### 설정을 바꿨는데 아무 일도 안 일어남

rust-analyzer 는 **모르는 설정 키를 경고 없이 무시합니다.**
키 이름부터 확인하세요:

```bash
rust-analyzer --print-config-schema | grep -i <키이름>
```

옛날 글에 자주 나오는, 지금은 없는 키:
`cargo.allFeatures`(→ `cargo.features = "all"`),
`files.excludeDirs`(→ `files.exclude`),
`cargo.loadOutDirsFromCheck`(제거됨),
`checkOnSave.command`(→ `check.command`).

### 큰 workspace 에서 저장할 때마다 멈춤

지금은 저장 시 `cargo clippy` 로 workspace 전체를 검사합니다.
crate 수가 늘어 몇 초씩 멈추기 시작하면 순서대로 시도하세요:

1. `init.lua` 에서 `checkOnSave = false` 로 두고 `:RustLsp flyCheck` 를 수동 실행
2. 그래도 느리면 `bacon-ls` 도입 — 진단만 별도 LSP 로 분리하고
   완성·hover·정의 이동은 rust-analyzer 가 계속 담당

지금 규모에서는 둘 다 과합니다.

### 하이라이팅이 안 됨

```vim
:checkhealth vim.treesitter
:lua require("nvim-treesitter").install({ "rust" })
```

### 플러그인이 이상함

```vim
:Lazy restore     " lazy-lock.json 의 리비전으로 되돌리기 (가장 먼저 시도)
:Lazy log         " 최근 변경 내역
:Lazy update      " 의도적으로 업데이트할 때만
```

**`:Lazy sync` 는 쓰지 마세요.** sync 는 lazy-lock.json 을 보지 않고 모든
플러그인을 브랜치 tip 으로 올린 뒤 lock 을 덮어씁니다. 심볼릭 링크 배포라서
repo 의 lock 까지 바뀝니다.

업데이트 후에는 `:checkhealth dotfile` 을 돌리세요. 문제가 생기면:

```bash
git -C ~/my-file/dot-file checkout nvim/lazy-lock.json
nvim -c 'Lazy restore'
```

자세한 절차는 [COMPATIBILITY.md](COMPATIBILITY.md) 의 "업데이트 절차" 참고.
