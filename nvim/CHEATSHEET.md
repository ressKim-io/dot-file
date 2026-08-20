# Neovim 치트시트

> Leader = `Space` | 저장 = `Space w` | 전체저장 = `Space W` | 종료 = `Space q` | 강제종료 = `Space Q`

**키맵 규칙**
- `g` 계열 / `[` `]` 계열 — **Neovim 코어 기본값**. 설정에서 건드리지 않는다.
- 소문자 `Space` — 편집·개발 상시 사용
- 대문자 `Space` — DevOps 도구 액션 (Kubectl / Helm / Terraform / Docker)
- `Space r` — **Rust 전용**. Rust 파일과 `Cargo.toml`에서만 살아난다.

---

## 코어 기본값 (플러그인 아님)

Neovim 0.11+ 가 기본 제공한다. 옛날 글의 `Space rn`·`Space ca` 같은 매핑을
따로 만들지 말 것 — 이미 있다.

| 키 | 동작 |
|---|---|
| `grn` | 이름 변경 (rename) |
| `gra` | 코드 액션 |
| `grr` | 참조 목록 (누가 쓰는지) |
| `gri` | 구현으로 이동 |
| `grt` | 타입 정의로 이동 |
| `grx` | codelens 실행 |
| `gO` | 문서 내 심볼 목록 |
| `K` | 문서 팝업 (hover) |
| `Ctrl+s` | 시그니처 도움말 (insert 모드) |
| `Ctrl+]` | 정의로 이동 (tagfunc) |
| `]d` / `[d` | 다음/이전 진단 |
| `]D` / `[D` | 마지막/첫 진단 |
| `Ctrl+w d` | 커서 위치 진단 팝업 |
| `gcc` | 현재 줄 주석 토글 |
| `gc{motion}` | 범위 주석 토글 (`gcap` = 문단) |
| `gc` (visual) | 선택 영역 주석 토글 |
| `gq{motion}` | LSP 포맷 |
| `gx` | 커서 위 링크/문서 열기 |

확인: `:help lsp-defaults`, `:help diagnostic-defaults`

---

## 프로젝트 열기

```bash
nvim                      # 현재 디렉토리 (oil 파일 목록으로 열림)
nvim main.rs              # 파일 직접 열기
nvim +42 main.rs          # 42번째 줄에서 열기
```

---

## 파일 찾기 & 검색 — `Space f`

| 키 | 동작 |
|---|---|
| `Space ff` | 파일 이름 검색 |
| `Space fg` | 코드 내용 검색 (live grep) |
| `Space fb` | 열린 버퍼 목록 |
| `Space fr` | 최근 파일 (frecency) |
| `Space fh` | 도움말 검색 |
| `Space fd` | 진단 목록 |
| `Space fs` | 현재 파일 심볼 |
| `Space fS` | 워크스페이스 심볼 |
| `Space ft` | TODO/FIXME 검색 |

## 파일 관리 — oil

| 키 | 동작 |
|---|---|
| `Space e` | 현재 디렉토리 열기 |
| `-` | 상위 디렉토리로 |

oil은 디렉토리를 **일반 버퍼**로 연다. 파일 이름을 그냥 편집하고 `:w` 하면
생성·삭제·이름변경이 반영된다. `dd` 로 지우고 `p` 로 옮길 수도 있다.

## 검색/치환 — `Space s`

| 키 | 동작 |
|---|---|
| `Space ss` | 커서 단어를 현재 버퍼에서 치환 |
| `Space sr` | 프로젝트 전체 검색/치환 (grug-far) |

---

## 코드 읽기 & 이동

| 키 | 동작 |
|---|---|
| `gd` | 정의로 이동 |
| `gD` | 선언으로 이동 |
| `grr` `gri` `grt` | 참조 / 구현 / 타입 (코어) |
| `Space co` | 함수·타입 아웃라인 (Aerial) |
| `[a` / `]a` | 이전/다음 심볼 |
| `Ctrl+o` / `Ctrl+i` | 이전/다음 위치 |
| `s` | Flash 점프 (화면 내) |
| `S` | Flash treesitter 노드 선택 |
| `%` | 괄호 짝 |
| `zz` | 현재 줄 화면 중앙 |
| `*` / `#` | 커서 단어 다음/이전 |

## 코드 액션 — `Space c`

| 키 | 동작 |
|---|---|
| `gra` | 코드 액션 (코어) |
| `Space cf` | LSP 포맷 |
| `Space cd` | 진단 목록 - 워크스페이스 (Trouble) |
| `Space cD` | 진단 목록 - 현재 버퍼 |
| `Space cq` | quickfix 목록 |
| `Space co` | 심볼 아웃라인 |
| `Space cm` | Mason (LSP/포매터 설치 관리) |

저장하면 conform.nvim이 자동 포맷한다. `:ConformInfo` 로 어떤 포매터가
붙었는지 확인.

---

## Rust — `Space r`

`.rs` 버퍼에서만 동작한다 (버퍼 로컬).

### 실행 & 테스트

| 키 | 동작 |
|---|---|
| `Space rr` | runnables (main, 예제, 테스트 목록에서 선택) |
| `Space rt` | testables (커서 위치 기준 테스트) |
| `Space rd` | debuggables (codelldb 디버깅) |
| `Space rl` | **직전 runnable 재실행** (커서 위치 무관) |
| `Space rL` | 직전 testable 재실행 |

`Space rl` 이 실사용 빈도 1등이다. 한 번 `Space rr` 로 고른 뒤에는
파일 어디에 있든 `Space rl` 로 "방금 그거 다시" 가 된다.

### 진단 읽기

| 키 | 동작 |
|---|---|
| `Space rD` | **진단을 cargo 출력 형식으로 렌더링** |
| `Space re` | 위 + error index 설명 |
| `Space rR` | 관련 진단으로 이동 (여러 개면 quickfix) |

borrow checker / lifetime 에러는 한 줄짜리 virtual text로는 못 읽는다.
파일을 넘나들며 흩어진 정보를 `Space rD` 가 한 곳에 모아준다.

### 매크로 & 내부 표현

| 키 | 동작 |
|---|---|
| `Space rm` | 매크로 재귀 전개 |
| `Space rH` | HIR 보기 |
| `Space rM` | MIR 보기 |
| `Space rP` | proc macro 재빌드 (매크로만 깨졌을 때) |

### 기타

| 키 | 동작 |
|---|---|
| `K` | hover actions (**두 번** 눌러야 창 안으로 진입) |
| `Space ra` | 그룹화된 코드 액션 |
| `Space rc` | Cargo.toml 열기 |
| `Space rp` | 부모 모듈로 |
| `Space ro` | docs.rs 열기 |

### Cargo.toml 버퍼에서

| 키 | 동작 |
|---|---|
| `Space rv` | 버전 목록 팝업 |
| `Space rf` | feature 목록 팝업 |
| `Space rD` | 의존성 팝업 |
| `Space ru` | crate 업데이트 (semver 범위 내) |
| `Space rU` | crate 업그레이드 (최신으로) |
| `Space rA` | 전체 업그레이드 |
| `Space ro` | docs.rs 열기 |
| `Space rr` | crate 데이터 새로고침 |

### 문제 생기면

```vim
:checkhealth rustaceanvim   " ra/cargo/rustc/DAP/treesitter/충돌 플러그인 일괄 점검
:RustLsp logFile            " rust-analyzer 로그
:RustAnalyzer restart       " 서버 재시작
:lsp                        " 클라이언트 상태 (0.12에서 LspInfo 대체)
```

rust-analyzer는 **모르는 설정 키를 경고 없이 무시한다.** 설정을 바꿨는데
아무 일도 안 일어나면 키 이름부터 의심할 것:
```bash
rust-analyzer --print-config-schema | grep -i <키이름>
```

---

## 테스트 — `Space t`

| 키 | 동작 |
|---|---|
| `Space tn` | 커서 위치 테스트 실행 |
| `Space tf` | 현재 파일 전체 테스트 |
| `Space ta` | 전체 테스트 |
| `Space tl` | 직전 테스트 재실행 |
| `Space td` | 커서 위치 테스트 디버깅 |
| `Space ts` | 테스트 요약 패널 토글 |
| `Space to` | 테스트 출력 |
| `Space tP` | 출력 패널 토글 |
| `Space tS` | 실행 중단 |

Rust는 rustaceanvim 자체 어댑터, Go는 neotest-golang이 처리한다.
`cargo-nextest` 가 있으면 Rust 테스트 러너로 자동 사용된다.

---

## 디버깅 — `Space d`

| 키 | 동작 |
|---|---|
| `F5` | 계속 / 시작 |
| `F9` | 브레이크포인트 토글 |
| `F10` | step over |
| `F11` | step into |
| `Shift+F11` | step out |
| `Space du` | 디버그 UI 토글 |
| `Space dB` | 조건부 브레이크포인트 |
| `Space dr` | REPL 열기 |
| `Space dl` | 직전 세션 재실행 |
| `Space dt` | 종료 |

Rust는 `Space rd` (debuggables) 로 시작하는 게 편하다 — Cargo 타겟을
자동으로 잡아준다. Go는 `F5`.

---

## Git — `Space g`

| 키 | 동작 |
|---|---|
| `Space gg` | **LazyGit** (커밋·브랜치·리베이스 전부) |
| `Space gd` | diff 보기 (Diffview) |
| `Space gh` | 현재 파일 히스토리 |
| `Space gH` | 브랜치 히스토리 |
| `Space gq` | Diffview 닫기 |
| `]c` / `[c` | 다음/이전 변경 헝크 |
| `Space gs` | 헝크 stage |
| `Space gr` | 헝크 되돌리기 |
| `Space gp` | 헝크 미리보기 |
| `Space gS` | 파일 전체 stage |
| `Space gR` | 파일 전체 되돌리기 |
| `Space gb` | 현재 줄 blame (상세) |
| `Space gB` | 인라인 blame 토글 |

머지 충돌은 `Space gd` (Diffview) 에서 해결한다.

---

## 버퍼 & 창

| 키 | 동작 |
|---|---|
| `Tab` / `Shift+Tab` | 다음/이전 버퍼 |
| `Space bn` / `Space bp` | 다음/이전 버퍼 |
| `Space bd` | 버퍼 닫기 |
| `Ctrl+h/j/k/l` | 창 이동 |
| `:vs` / `:sp` | 세로/가로 분할 |
| `Ctrl+\` | 터미널 토글 (플로팅) |
| `Space w` / `Space W` | 저장 / 전체 저장 |
| `Space q` / `Space Q` | 종료 / 강제 전체 종료 |

## 세션 — `Space p`

| 키 | 동작 |
|---|---|
| `Space ps` | 이 디렉토리 세션 복원 |
| `Space pl` | 마지막 세션 복원 |
| `Space pS` | 세션 선택 |
| `Space pd` | 세션 저장 끄기 |

---

## 편집

| 키 | 동작 |
|---|---|
| `gcc` / `gc{motion}` | 주석 토글 (코어) |
| `ysiw"` | 단어를 `"` 로 감싸기 (surround) |
| `cs"'` | `"` 를 `'` 로 바꾸기 |
| `ds"` | `"` 제거 |
| `Alt+j` / `Alt+k` | 줄 이동 |
| `<` / `>` (visual) | 들여쓰기 (선택 유지) |
| `p` (visual) | 붙여넣기 (레지스터 안 덮음) |
| `Space a` | 전체 선택 |
| `u` / `Ctrl+r` | 실행취소 / 재실행 |

---

## 복사 & 변환 — `Space y`

| 키 | 동작 |
|---|---|
| `Space yp` | 파일 절대경로 복사 |
| `Space yr` | 파일 상대경로 복사 |
| `Space ye` (visual) | base64 인코딩 |
| `Space yd` (visual) | base64 디코딩 |
| `Space yy` (visual) | JSON → YAML |
| `Space yj` (visual) | YAML → JSON |
| `Space yq` (visual) | JSON 포맷 (jq) |
| `Space yQ` | JSON 포맷 (파일 전체) |
| `Space yv` | YAML 키 경로 보기 |

---

## DevOps (대문자)

### Kubernetes — `Space K`

| 키 | 동작 |
|---|---|
| `Space Kk` | kubectl UI |
| `Space Ka` | 현재 파일 apply |
| `Space Kd` | 현재 파일 delete |
| `Space KD` | 커서 단어 describe |
| `Space Kg` | 커서 단어 get |

### Helm — `Space H`

| 키 | 동작 |
|---|---|
| `Space Ht` | helm template |
| `Space Hl` | helm lint |

### Terraform — `Space T`

| 키 | 동작 |
|---|---|
| `Space Tf` | terraform fmt |
| `Space Tv` | terraform validate |
| `Space Tp` | terraform plan |

### Docker — `Space D`

| 키 | 동작 |
|---|---|
| `Space Db` | docker build |
| `Space Dc` | docker compose up -d |
| `Space DC` | docker compose down |

### 빠른 실행

| 키 | 동작 |
|---|---|
| `Space x` | 현재 파일 실행 (sh / py / go / rs) |

Cargo 프로젝트의 Rust 코드는 `Space rr` (runnables) 가 낫다.
`Space x` 는 단일 파일 스크립트용이다.

---

## 실전 워크플로우

### 처음 보는 Rust 프로젝트

```
nvim                  # oil 로 구조 훑기
Space rc              # Cargo.toml 로 의존성 파악
Space ff  lib.rs      # 진입점 열기
Space co              # 파일 아웃라인
gd / Ctrl+o           # 정의로 들어갔다 나오기
Space fg  "fn main"   # 전체 검색
```

### 컴파일 에러 잡기

```
]d                    # 다음 에러로
Space rD              # cargo 형식으로 전문 보기
Space re              # error index 설명까지
Space rR              # 관련 위치들 오가기
gra                   # 코드 액션으로 자동 수정
```

### 수정 후 검증

```
:w                    # 저장 (conform 자동 포맷 + clippy check)
Space rl              # 직전 runnable 재실행
Space tn              # 커서 위치 테스트
Space cd              # 남은 진단 전체 목록
Space gd              # 변경 diff 확인
Space gg              # 커밋
```

### 매크로가 뭘 만드는지 확인

```
Space rm              # 매크로 전개
Space rH              # HIR
Space rM              # MIR
Space rP              # proc macro 깨졌을 때 재빌드
```

### Kubernetes YAML

```
Space ff  deploy      # 매니페스트 열기
Space yv              # 키 경로 확인
Space Ka              # apply
Space Kg  (커서: pod) # 리소스 조회
```

---

## which-key

키를 누르고 멈추면 다음에 뭘 누를 수 있는지 뜬다.

```
Space   →  전체 그룹 목록
Space r →  Rust (rust 버퍼에서만)
Space g →  Git
Space K →  Kubectl
```

외우려 하지 말고 `Space` 를 누르고 기다리면 된다.
