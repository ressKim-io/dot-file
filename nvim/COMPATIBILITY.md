# 버전 호환성 기록

nvim 생태계에는 npm 의 `peerDependencies` 같은 **중앙 호환성 레지스트리가 없습니다.**
그래서 이 파일에 확인된 제약을 기록하고, `:checkhealth dotfile` 로 실행 가능하게
만들어 뒀습니다.

```vim
:checkhealth dotfile
```

정적 문서는 썩습니다. **플러그인을 올린 뒤에는 반드시 위 명령을 돌리세요.**

---

## 확인 방법 (이 표를 갱신할 때)

각 항목의 출처를 남기는 게 핵심입니다. 나중에 재확인이 가능해야 합니다.

```bash
# 설치본의 README 에서 요구사항 직접 확인 (가장 정확 — 설치된 버전 기준)
grep -riE 'neovim.{0,30}0\.1[0-9]' ~/.local/share/nvim/lazy/<플러그인>/README.md

# 체크아웃된 실제 태그
git -C ~/.local/share/nvim/lazy/<플러그인> describe --tags

# rust-analyzer 설정 키 (모르는 키를 경고 없이 무시하므로 반드시 대조)
rust-analyzer --print-config-schema | grep -i <키이름>
```

Neovim 코어 쪽 변경은 `:help news` 와 `:help deprecated` 를 봅니다.

---

## 현재 상태 (2026-08-20 확인)

**Neovim 0.12.4** (Homebrew) · 플러그인 45개

### nvim 버전 요구사항

45개 중 **21개만** 요구사항을 명시합니다. 나머지 24개는 아예 안 적어놨습니다.
명시된 것 중 최고치:

| 플러그인 | 요구 nvim | 출처 |
|---|---|---|
| `nvim-treesitter` (main) | **0.12.0** | README Requirements |
| `rustaceanvim` v9.2.0 | **0.12.0** | README |
| `nvim-surround` v4.0.5 | **0.12.0** | README 주석 |
| `telescope.nvim` | 0.11.7 | README |
| `crates.nvim` | 0.11.0 | README |
| `mason-lspconfig.nvim` | 0.11.0 | README |
| `mason.nvim` v2.3.1 | 0.10.0 | README |
| `trouble.nvim` | 0.10.0 | README |
| `nvim-lspconfig` | 0.10.0 | README |

**Neovim 0.12 미만으로는 이 설정이 동작하지 않습니다.**

### 외부 툴체인

| 도구 | 버전 | 설치 경로 | 비고 |
|---|---|---|---|
| Neovim | 0.12.4 | Homebrew | |
| rustc / cargo | 1.96.0 | rustup | |
| rust-analyzer | 1.96.0 | **rustup 컴포넌트** | Mason 아님. toolchain 과 같이 올라가야 함 |
| codelldb | Mason | `mason/bin/codelldb` | toolchain 무관이라 Mason 으로 OK |
| Go | 1.26.7 | Homebrew | |

---

## 버전 고정이 실제로 어떻게 동작하는가

**재현성은 `lazy-lock.json` 이 이미 보장합니다.** 45개 전부가 커밋 단위로
고정돼 있고, 새 머신에서도 그 리비전이 설치됩니다.

lazy.nvim 소스에서 확인한 내용 (`lua/lazy/manage/init.lua`,
`lua/lazy/core/loader.lua`) 과 격리 환경 실험으로 검증한 결과:

| 동작 | lock 사용? | 결과 |
|---|---|---|
| nvim 시작 시 미설치 플러그인 자동 설치 | ✅ | `loader.lua` 가 `install{ lockfile = true }` 로 호출 → **lock 리비전 설치** |
| `:Lazy restore` | ✅ | lock 리비전으로 정렬 |
| `:Lazy install` (수동) | ❌ | 단, startup 이 이미 lock 으로 깔아둔 뒤라 실질 영향 없음 |
| **`:Lazy update`** | ❌ | 브랜치 tip 으로 올리고 **lock 을 덮어씀** |
| **`:Lazy sync`** | ❌ | clean + install + **update**. 위와 동일 |

즉 `version = "..."` 핀은 재현성을 위한 게 아니라 **"update 가 어디까지
점프할 수 있는가" 를 제한하는 용도**입니다. 그래서 메이저 버전 경계가
실제로 깨진 적 있는 것에만 겁니다:

| 플러그인 | 핀 | 이유 |
|---|---|---|
| `rustaceanvim` | `version = "^9"` | v9 가 nvim 0.11 지원을 끊음. 0.11 로 내려가면 `^8` |
| `blink.cmp` | `version = "1.*"` | 메이저 업그레이드 차단 |
| `nvim-treesitter` | `branch = "main"` | `master` 는 아카이브됨 (아래 참고) |

나머지에 `version=` 을 붙이는 건 의미가 적습니다. 재현성은 이미 lock 이
보장하고, 상당수 플러그인은 릴리스 태그 자체를 내지 않습니다.

### 지뢰: 설치 스크립트가 `:Lazy sync` 를 쓰면 안 된다

`install.sh` 는 원래 `nvim --headless "+Lazy! sync" +qa` 를 호출했습니다.
그러면 새 머신에서:

1. nvim 이 시작하면서 lock 리비전으로 45개를 설치하고 (정상)
2. 곧바로 `sync` 의 `update` 단계가 전부 브랜치 tip 으로 올린 뒤
3. `lazy-lock.json` 을 덮어씁니다

심볼릭 링크 배포라서 **repo 의 lock 까지 더럽혀집니다.** 한쪽 머신에서
검증한 버전 조합이 다른 머신에서 재현되지 않는 실제 원인이 이것입니다.

지금은 `restore` + `clean` 을 씁니다. `:checkhealth dotfile` 이 이 회귀를
감시합니다.

### 지뢰: lazy.nvim 자신은 lock 대로 설치되지 않았다 (2026-12-01)

`sync` 를 없앤 뒤에도 새 PC(WSL)에서 `lazy-lock.json` 의 **`lazy.nvim` 한 줄만**
바뀌었습니다 (`306a055` → `85c7ff3`, stable 태그).

1. `init.lua` 부트스트랩이 lazy.nvim 을 `--branch=stable` 로 clone 합니다.
   lazy 의 install 파이프라인 밖이라 lockfile 이 적용되지 않습니다.
2. 첫 실행 자동 설치가 끝나면 `Lock.update()`(`lua/lazy/manage/lock.lua`)가
   설치된 **모든** 플러그인(lazy.nvim 포함)의 *현재* 커밋을 lock 에 씁니다.
3. 그래서 stable 커밋이 lock 을 덮어쓰고, `install.sh` 의 `Lazy! restore` 는
   이미 바뀐 lock 을 기준으로 "복원"합니다.

수정: 부트스트랩이 clone 직후 lock 의 `lazy.nvim` 커밋으로 checkout 합니다
(`init.lua`). 이미 바뀐 머신은 `git checkout nvim/lazy-lock.json` 후
`nvim --headless "+Lazy! restore" +qa`.

---

## 지뢰 목록 (실제로 당한 것들)

### nvim-treesitter: `master` 아카이브 → `main` 마이그레이션

`master` 브랜치는 아카이브됐고 Neovim 0.12 에서 크래시합니다
(highlighter injection 처리의 `node:range()` nil). `main` 브랜치는 구조가 다릅니다:

| | master (아카이브) | main (현재) |
|---|---|---|
| 설정 | `configs.setup{}` 모듈 | 모듈 없음 |
| highlight | 모듈 옵션 | `vim.treesitter.start()` 직접 호출 |
| indent | 모듈 옵션 | `require'nvim-treesitter'.indentexpr()` |
| injection | 모듈 옵션 | 자동 |
| `incremental_selection` | 있음 | **제거됨** (flash `S` 로 대체) |

**`main` 은 태그가 없는 이동 표적입니다.** 현재 `v0.9.3` 태그에서 846커밋 앞.
인터넷의 `configs.setup` 예제는 전부 master 용이라 그대로 쓰면 안 됩니다.

또한 nvim-treesitter 가 lock 리비전으로 정렬되기 *전에* config 가 실행되면
파서가 구 리비전으로 빌드돼 쿼리 버전이 어긋납니다(하이라이팅이 조용히 죽음).
`install.sh` 가 restore 이후 `require('nvim-treesitter').update()` 로 다시
맞추는 이유입니다.

### rust-analyzer: 모르는 설정 키를 **경고 없이 무시**

`:checkhealth rustaceanvim` 의 "No errors found in config" 는 **rustaceanvim 자체
옵션 스키마만** 검사합니다. rust-analyzer 설정 키는 검사하지 않습니다.
틀린 키를 넣으면 아무 일도 일어나지 않고, 아무 메시지도 안 뜹니다.

1.96.0 기준으로 **존재하지 않는 키** (옛날 글에 자주 나옴):

| 잘못된 키 | 올바른 키 |
|---|---|
| `cargo.allFeatures` | `cargo.features = "all"` |
| `files.excludeDirs` | `files.exclude` |
| `cargo.loadOutDirsFromCheck` | 제거됨. 대체 없음 |
| `checkOnSave.command` | `check.command` (`checkOnSave` 는 boolean) |

```bash
rust-analyzer --print-config-schema | grep -i <키이름>
```

`cargo.buildScripts.enable` 과 `procMacro.enable` 은 **기본값이 이미 `true`** 입니다.
"이걸 켜야 build.rs 생성 코드가 인식된다"는 설명은 옛날 이야기입니다.

### Neovim 0.11+ 코어 키맵을 재구현하면 안 됨

코어가 `grn` `gra` `grr` `gri` `grt` `grx` `gO` `K` `<C-]>` `gq`
`]d` `[d` `]D` `[D` `<C-w>d` `gc` `gcc` 를 이미 제공합니다.

특히 **`gr` 을 references 로 매핑하면 `gr*` prefix 전체가 가려집니다.**
2024년 이전 글의 `<leader>rn`(rename) · `<leader>ca`(code action) 같은 매핑도
전부 중복입니다.

`vim.diagnostic.goto_prev` / `goto_next` 는 deprecated 입니다
(`vim.diagnostic.jump` 사용).

### Neovim 0.12 에서 사라진 것

`:LspInfo` `:LspRestart` `:LspLog` 가 제거되고 `:lsp` 로 통합됐습니다.

### rustaceanvim 과 충돌하는 플러그인

| 충돌 | 이유 |
|---|---|
| `nvim-lspconfig` 의 `rust_analyzer` setup | 클라이언트 중복 |
| `simrat39/rust-tools.nvim` | 2024-01 아카이브. rustaceanvim 이 후계 |
| `rouge8/neotest-rust` | rustaceanvim 자체 어댑터와 충돌 (LSP 기반 vs tree-sitter 기반) |
| Mason 이 관리하는 `rust-analyzer` | 프로젝트 toolchain 과 버전 드리프트 |

`:checkhealth rustaceanvim` 의 "conflicting plugins" 항목이 이걸 잡아줍니다.

### mason-lspconfig v2

`automatic_installation` 이 제거되고 `automatic_enable` 이 생겼습니다.
이 설정은 `vim.lsp.enable()` 을 명시적으로 호출하므로
`automatic_enable = false` 로 중복을 막습니다.

---

## 업데이트 절차

`:Lazy sync` 를 쓰지 마세요. 업데이트는 `:Lazy update` 로 의도적으로 합니다.

```bash
# 1. 되돌릴 지점 확보
git -C ~/my-file/dot-file status --short nvim/lazy-lock.json   # 깨끗한지 확인

# 2. 업데이트 (lock 이 갱신됩니다)
nvim -c 'Lazy update'

# 3. 검증 — 이걸 건너뛰지 마세요
nvim -c 'checkhealth dotfile'
nvim -c 'checkhealth rustaceanvim'
nvim <rust파일>   # LSP attach, 진단, <leader>rr 확인
nvim <go파일>     # gopls attach 확인

# 4. 문제가 없으면 커밋
git -C ~/my-file/dot-file add nvim/lazy-lock.json && git commit

# 4'. 문제가 생기면 되돌리기
git -C ~/my-file/dot-file checkout nvim/lazy-lock.json
nvim -c 'Lazy restore'
```

`~/.config/nvim` 이 심볼릭 링크라서 `lazy-lock.json` 이 repo 에서 직접
갱신됩니다. `git diff` 가 곧 "무엇이 올라갔나" 의 기록입니다.
