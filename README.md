# 🛠️ My Dotfiles

개인 개발 환경 설정 모음입니다.

---

## 📁 디렉토리 구조

```
dotfiles/
├── README.md                    # 이 파일
├── lib/
│   └── common.sh               # 설치 스크립트 공통 헬퍼 (rc 판별, 질문, 다운로드, 실패 요약)
├── prerequisites/               # ✅ 필수 프로그램 설치 (최우선!)
│   ├── README.md
│   ├── install.sh              # 전체 자동 설치
│   ├── install-runtimes.sh     # Go, Node.js, Python, Rust(rustup)
│   ├── install-docker.sh       # Docker
│   ├── install-k8s-tools.sh    # kubectl, helm 4, k9s, stern, kustomize, krew, argocd
│   ├── install-devops-tools.sh # terraform, opentofu, gh, jq, yq, tflint, trivy, AWS CLI 등
│   └── install-modern-cli.sh   # fzf, bat, eza, ripgrep, fd, lazygit, lazydocker, dive, tldr 등
├── zsh/                         # ✅ Zsh + Oh-My-Zsh 설정
│   ├── README.md
│   ├── install.sh              # 자동 설치 (Mac/Ubuntu), ~/.zshrc 에 관리 블록만 추가
│   └── .zshrc                  # K8s 통합 설정 (~/.zshrc 가 source)
├── kubectl/                     # ✅ kubectl 생산성 설정
│   ├── README.md
│   ├── install.sh              # 자동 설치 (zsh/bash)
│   └── aliases                 # alias 목록
├── kubectx/                     # ✅ kubectx + kubens
│   ├── README.md
│   └── install.sh              # 자동 설치 (Mac/Linux)
├── aws/                         # ✅ AWS CLI 생산성 설정
│   ├── README.md
│   ├── install.sh              # 자동 설치 (zsh/bash)
│   └── aws-aliases.sh          # 단축어/함수
├── nvim/                        # ✅ Neovim DevOps 설정
│   ├── README.md
│   ├── install.sh              # 자동 설치 + LSP
│   ├── init.lua                # 설정 파일
│   └── lazy-lock.json          # 플러그인 버전 고정
├── vim/                         # ✅ Vim Go 개발 설정
│   ├── README.md
│   ├── install.sh              # 자동 설치 + 플러그인
│   └── .vimrc                  # 설정 파일
├── tmux/                        # ✅ tmux + TPM 설정
│   ├── README.md
│   ├── install.sh              # tmux + TPM + 플러그인 자동 설치
│   └── .tmux.conf              # 메인 설정
├── git/                         # ✅ Git 글로벌 설정 + 셸 alias
│   ├── README.md
│   ├── install.sh              # config 적용 + alias 등록
│   └── git-aliases.sh          # 셸 단축어 (gst/gco/gp 등)
├── docker/                      # ✅ Docker 셸 단축어 + 정리 함수
│   ├── README.md
│   ├── install.sh              # alias 등록
│   └── docker-aliases.sh       # d/dc/dps/dsh/drmall 등
├── font/                        # ✅ 터미널 폰트 통일 (화면을 그리는 쪽에서 실행)
│   ├── README.md
│   ├── install.sh              # 설치 + Ghostty / Windows Terminal 설정, --test 로 확인
│   ├── ghostty.conf            # Ghostty 가 config-file 로 불러오는 폰트 설정
│   ├── install-windows-fonts.ps1  # Windows 현재 사용자용 설치 (WSL 에서 호출)
│   └── wt_font.py              # Windows Terminal settings.json 글꼴 변경
└── ai/                          # 로컬 LLM 비서 (ollama + aider)
```

---

## 🚀 빠른 시작

### ⚠️ 중요: 설치 순서를 반드시 따르세요!

#### 0. Prerequisites 설치 (최우선!)

```bash
cd prerequisites
./install.sh
```

**왜 먼저?**
- Go, Node.js, Python, **Rust(rustup)** 등 런타임 설치
- nvim의 LSP 서버들이 이 런타임들을 필요로 함
  (rust-analyzer 는 Mason 이 아니라 rustup 컴포넌트로 설치됩니다)
- Docker, kubectl, helm 등 필수 도구 설치
- 없으면 nvim에서 자동완성, 에러 검증 등이 작동하지 않음

자세한 내용은 [prerequisites/README.md](prerequisites/README.md) 참고

---

#### 1. Zsh 설정

```bash
cd zsh
./install.sh
```

쉘 환경을 설정해야 다른 도구들이 제대로 작동합니다.
`~/.zshrc` 를 덮어쓰지 않고, 맨 위에 레포 `zsh/.zshrc` 를 불러오는 관리 블록만 넣습니다.
레포를 고치면 새 셸부터 바로 반영되고, 이 머신 전용 설정은 블록 아래에 적으면 됩니다.
자세한 내용은 [zsh/README.md](zsh/README.md) 참고

#### 2. kubectl 설정

```bash
cd kubectl
./install.sh
```

Kubernetes CLI 생산성 향상
자세한 내용은 [kubectl/README.md](kubectl/README.md) 참고

#### 3. kubectx + kubens

```bash
cd kubectx
./install.sh
```

컨텍스트/네임스페이스 빠른 전환
자세한 내용은 [kubectx/README.md](kubectx/README.md) 참고

#### 4. Neovim (Rust / Go / 인프라)

```bash
cd nvim
./install.sh
```

Neovim 0.12+ 가 필요합니다 (rustaceanvim v9 요구사항).
`~/.config/nvim` 을 이 repo 로 **심볼릭 링크**하므로, 설치 후에는 repo 를
고치면 바로 반영됩니다 — 배포하려고 `install.sh` 를 다시 돌리지 마세요.

키맵은 [nvim/CHEATSHEET.md](nvim/CHEATSHEET.md),
구조와 설계 근거는 [nvim/README.md](nvim/README.md) 참고

#### 5. 선택사항

```bash
# AWS CLI 사용 시
cd aws
./install.sh

# Vim 사용 시
cd vim
./install.sh

# tmux 사용 시
cd tmux
./install.sh

# git 글로벌 설정 사용 시
cd git
./install.sh

# Docker 단축어 사용 시
cd docker
./install.sh

# 터미널 폰트 (화면을 그리는 쪽에서: 맥, WSL 이면 WSL 안에서 → Windows 에 설치)
cd font
./install.sh
```

폰트는 셸이 도는 머신이 아니라 **화면을 그리는 터미널**이 씁니다. 맥에서 SSH 로 서버에
접속한다면 맥에서만 실행하면 됩니다. 자세한 내용은 [font/README.md](font/README.md) 참고

---

### 한 번에 설치

```bash
# 빈 우분투에서 실행 (권장)
# 질문 없이 기본값으로 설치하려면 각 줄 앞에 ASSUME_YES=1 을 붙인다
#   예) cd prerequisites && ASSUME_YES=1 ./install.sh && cd ..
cd ~/dotfiles
cd prerequisites && ./install.sh && cd ..
cd zsh && ./install.sh && cd ..
cd kubectl && ./install.sh && cd ..
cd kubectx && ./install.sh && cd ..
cd nvim && ./install.sh && cd ..

# 선택사항
cd aws && ./install.sh && cd ..  # AWS CLI 사용 시
cd vim && ./install.sh && cd ..  # Vim 사용 시
cd tmux && ./install.sh && cd .. # tmux 사용 시
cd git && ./install.sh && cd ..  # git 글로벌 설정 사용 시
cd docker && ./install.sh && cd ..  # Docker 단축어 사용 시
cd font && ./install.sh && cd ..    # 터미널 폰트 (화면을 그리는 쪽에서)
```

---

## ✅ 완료된 설정

### prerequisites (최우선!)
- ✅ Go (최신 stable 버전 자동 감지)
- ✅ Node.js + npm (nvm으로 LTS 설치)
- ✅ Python3 + pip
- ✅ Docker (Mac/Linux 자동 설치)
- ✅ kubectl + helm (최신 버전)
- ✅ terraform, jq, yq, yamllint, hadolint
- ✅ Mac/Linux 자동 감지
- ✅ 공식 설치 방법 사용 (최신 버전 자동 감지)

### zsh
- ✅ Zsh + Oh-My-Zsh 자동 설치
- ✅ kubectl/kubectx 통합
- ✅ Mac/WSL 자동 분기
- ✅ 커스텀 프롬프트 (Git 브랜치 표시)
- ✅ zsh-syntax-highlighting 지원

### kubectl
- ✅ kubectl 자동완성 (Tab)
- ✅ `k` alias 및 단축 명령어
- ✅ zsh/bash 자동 감지

### kubectx + kubens
- ✅ 컨텍스트 빠른 전환
- ✅ 네임스페이스 빠른 전환
- ✅ Mac/Linux 자동 설치

### aws (선택사항)
- ✅ AWS CLI 단축어 20+ 개
- ✅ EC2 관리 (ls, ssh, rm, find)
- ✅ 비용 최적화 (eip-unused, ebs-orphan, cost)
- ✅ 안전한 삭제 (확인 메시지)

### nvim
- ✅ Rust 주력 (rustaceanvim + crates.nvim + codelldb + nextest)
- ✅ Go (gopls, delve, neotest-golang)
- ✅ Kubernetes/Helm/Terraform/Docker 통합
- ✅ LSP 7종 (Go, Python, Terraform, YAML, Bash, Docker, Lua)
- ✅ 저장 시 자동 포맷/린트 (conform + nvim-lint)
- ✅ kubectl UI, Git(gitsigns/diffview/lazygit), TODO 관리
- ✅ Neovim 0.12 코어 기본 키맵을 그대로 사용 (재구현하지 않음)
- ✅ 심볼릭 링크 배포 (repo 수정 즉시 반영)

### vim
- ✅ Go 개발 환경
- ✅ CoC, vim-go 플러그인
- ✅ fzf, NERDTree
- ✅ 레거시 서버 대응

### tmux
- ✅ TPM + sensible/yank/resurrect/continuum 플러그인
- ✅ vim 친화 키바인딩 (h/j/k/l 페인 이동)
- ✅ 직관적 분할 (`prefix + |` / `-`)
- ✅ kubectl 컨텍스트 상태바 표시
- ✅ 세션 자동 저장/복원 (15분 주기)

### git
- ✅ pull.rebase=true, push.autoSetupRemote, fetch.prune 등 합리적 기본값
- ✅ delta 자동 pager 통합 (설치된 경우)
- ✅ rerere(충돌 학습), zdiff3 충돌 표시
- ✅ git alias (st, co, br, lg, lga, last, amend, fixup, aliases)
- ✅ 셸 alias 30+ (gst, gco, gp, gpf, gpu, gmain, gprune 등)
- ✅ user.name/email은 보존 (덮어쓰지 않음)

### docker
- ✅ 셸 alias 40+ (`d`, `dps`, `dex`, `dl`, `di` 등)
- ✅ Docker Compose v2 단축어 (`dc`, `dcup`, `dcdown`, `dclf` 등)
- ✅ 안전 정리 함수 (`drmall`, `drmidangling` — 확인 메시지 포함)
- ✅ 진단 함수 (`dsh`, `dip`, `ddive`, `ddisk`)
- ✅ lazydocker / dive / trivy / hadolint와의 통합 안내
- Docker Compose alias
- 자주 쓰는 Docker 명령어 단축

### font
- ✅ JetBrainsMono Nerd Font Mono + D2Coding(한글), 버전·SHA256 고정
- ✅ 화면을 그리는 쪽에 설치 (맥 / WSL 이면 Windows / Linux 데스크톱)
- ✅ Ghostty·Windows Terminal 설정까지 바꾸고 실제로 그 폰트로 그리는지 확인

---

## 🔧 사용 환경

- **OS**: macOS, Linux (Ubuntu/WSL)
- **Shell**: zsh, bash
- **최종 업데이트**: 2026.12

---

## 📝 업데이트 내역

- **2026.12.01**: font 모듈 추가 - 맥·Windows(WSL)·Linux 데스크톱의 터미널 폰트 통일.
  예전에는 폰트 파일만 스크립트가 도는 머신에 설치하고 터미널 설정은 바꾸지 않아,
  설치한 폰트를 쓰는 터미널이 없었다 (prerequisites·nvim 의 중복 설치 함수 제거)
- **2026.12.01**: 새 Windows PC(WSL2 + Ubuntu 26.04) 설치에서 나온 문제 수정
  - prerequisites: unzip 누락, tflint 설치 스크립트 404(맥은 cask 로), AWS CLI v2 추가,
    도구 하나가 실패해도 나머지는 계속 설치하고 마지막에 실패 목록 요약, `ASSUME_YES=1`
  - zsh: `~/.zshrc` 를 덮어쓰지 않고 관리 블록으로 레포 `.zshrc` 를 source,
    TERM 강제 설정 제거, Rust(cargo) PATH, WSL 브라우저(`BROWSER`)
  - 모듈 alias 가 `~/.bashrc` 로 들어가던 문제 (로그인 셸 기준으로 판별)
  - zsh 에서 `prod()` 등 확인 프롬프트가 항상 취소되던 문제
  - nvim: 새 PC 에서 `lazy-lock.json` 이 바뀌던 문제 (lazy.nvim 부트스트랩),
    설치 직후 LSP 서버가 없던 문제
- **2024.10.23**: prerequisites 모듈 추가 (필수 프로그램 자동 설치)
  - Go, Node.js, Python 런타임 (최신 버전 자동 감지)
  - Docker (Mac/Linux 자동 설치)
  - kubectl, helm (최신 stable)
  - terraform, jq, yq, yamllint, hadolint
  - 공식 설치 방법 사용, 최신 버전 자동 감지
- 2024.10.23: nvim, vim 모듈 추가 (DevOps 특화, Go 개발)
- 2024.10.23: aws 모듈 추가 (zsh에서 분리, 선택적 설치)
- 2024.10.23: zsh 설정 추가 (K8s 통합, Mac/WSL 분기)
- 2024.10.15: kubectx + kubens 설치 스크립트 추가
- 2024.10.15: kubectl 설정 추가
- 2024.10.15: 레포지토리 초기 생성

---

## 📚 참고

각 디렉토리의 README.md에서 상세한 설명을 확인할 수 있습니다.
