#!/bin/bash

set -e

echo "=========================================="
echo "Neovim IDE 설정 시작"
echo "=========================================="
echo ""

# OS 감지
OS="$(uname -s)"
case "${OS}" in
    Linux*)     MACHINE=Linux;;
    Darwin*)    MACHINE=Mac;;
    *)          MACHINE="UNKNOWN:${OS}"
esac

echo "감지된 OS: $MACHINE"
echo ""

# 셸 RC 파일 감지
# 이 스크립트는 bash 로 실행되므로 $BASH_VERSION 은 항상, $ZSH_VERSION 은 절대
# 세팅되지 않는다. 따라서 실행 셸이 아니라 사용자의 로그인 셸($SHELL)로 판별한다.
detect_shell_rc() {
  case "$(basename "${SHELL:-}")" in
    zsh)  echo "$HOME/.zshrc" ;;
    bash) echo "$HOME/.bashrc" ;;
    *)    echo "$HOME/.profile" ;;
  esac
}

SHELL_RC="$(detect_shell_rc)"
echo "셸 설정 파일: $SHELL_RC"
echo ""

# ========================================
# 1. Neovim 설치 (0.12+ 필수 - rustaceanvim v9 요구사항)
# ========================================

echo "=========================================="
echo " 1. Neovim 설치 (0.12+ 필수)"
echo "=========================================="

REQUIRED_NVIM_VERSION="0.12.0"

check_nvim_version() {
  if command -v nvim &> /dev/null; then
    CURRENT_VERSION=$(nvim --version | head -n 1 | grep -oE '[0-9]+\.[0-9]+\.[0-9]+')
    if [ -n "$CURRENT_VERSION" ]; then
      if printf '%s\n' "$REQUIRED_NVIM_VERSION" "$CURRENT_VERSION" | sort -V | head -n1 | grep -q "^${REQUIRED_NVIM_VERSION}$"; then
        return 0
      fi
    fi
  fi
  return 1
}

install_neovim_linux() {
  echo "Neovim 최신 버전 설치 중 (tar.gz, FUSE 불필요)..."

  ARCH=$(uname -m)
  case $ARCH in
    x86_64) NVIM_ARCH="linux-x86_64" ;;
    aarch64|arm64) NVIM_ARCH="linux-arm64" ;;
    *)
      echo "지원하지 않는 아키텍처: $ARCH"
      echo "https://github.com/neovim/neovim/releases 에서 수동 설치해주세요."
      exit 1
      ;;
  esac

  # 기존 apt로 설치된 구버전 nvim 제거 (충돌 방지)
  if command -v apt-get &> /dev/null; then
    if dpkg -l 2>/dev/null | grep -qE "^ii\s+neovim\s"; then
      echo "  apt 버전 Neovim 제거 중 (구버전 충돌 방지)..."
      sudo apt-get remove -y neovim neovim-runtime 2>/dev/null || true
    fi
  fi

  # 기존 /usr/local 설치분 제거
  sudo rm -f /usr/local/bin/nvim 2>/dev/null || true
  sudo rm -rf /opt/nvim 2>/dev/null || true

  NVIM_TARBALL="nvim-${NVIM_ARCH}.tar.gz"
  TEMP_DIR=$(mktemp -d)
  cd "$TEMP_DIR"

  echo "  다운로드 중: $NVIM_TARBALL"
  if ! curl -fLO "https://github.com/neovim/neovim/releases/latest/download/${NVIM_TARBALL}"; then
    echo "  다운로드 실패. 네트워크 또는 릴리스 URL을 확인하세요."
    exit 1
  fi

  tar -xzf "$NVIM_TARBALL"
  EXTRACTED_DIR=$(find . -maxdepth 1 -type d -name "nvim-${NVIM_ARCH}*" | head -n1)
  if [ -z "$EXTRACTED_DIR" ]; then
    echo "  압축 해제 실패"
    exit 1
  fi

  sudo mv "$EXTRACTED_DIR" /opt/nvim
  sudo ln -sf /opt/nvim/bin/nvim /usr/local/bin/nvim
  echo "Neovim tar.gz 설치 완료 (/opt/nvim)"

  cd - > /dev/null
  rm -rf "$TEMP_DIR"
}

install_build_tools_linux() {
  # treesitter 파서는 런타임에 C로 컴파일되므로 gcc/make 필수
  if command -v gcc &> /dev/null && command -v make &> /dev/null; then
    return 0
  fi

  echo "  C 컴파일러 설치 중 (treesitter 파서 빌드용)..."
  if command -v apt-get &> /dev/null; then
    sudo apt-get install -y build-essential
  elif command -v yum &> /dev/null; then
    sudo yum groupinstall -y "Development Tools"
  elif command -v dnf &> /dev/null; then
    sudo dnf groupinstall -y "Development Tools"
  else
    echo "  경고: 패키지 매니저 감지 실패. gcc를 수동으로 설치하세요."
  fi
}

# Linux에서는 nvim 버전과 무관하게 treesitter 파서 빌드 도구가 필요
if [ "$MACHINE" = "Linux" ]; then
  install_build_tools_linux
fi

if check_nvim_version; then
  NVIM_VERSION=$(nvim --version | head -n 1)
  echo "Neovim 이미 설치됨: $NVIM_VERSION"
else
  if command -v nvim &> /dev/null; then
    CURRENT=$(nvim --version | head -n 1)
    echo "현재 Neovim 버전이 너무 낮습니다: $CURRENT"
    echo "0.12+ 버전으로 업그레이드합니다..."
  else
    echo "Neovim 설치 중..."
  fi

  if [ "$MACHINE" = "Mac" ]; then
    if command -v brew &> /dev/null; then
      brew install neovim || brew upgrade neovim
    else
      echo "Homebrew가 설치되어 있지 않습니다."
      exit 1
    fi
  elif [ "$MACHINE" = "Linux" ]; then
    install_neovim_linux
  fi

  if check_nvim_version; then
    echo "Neovim 설치 완료: $(nvim --version | head -n 1)"
  else
    echo "Neovim 0.12+ 설치에 실패했습니다."
    exit 1
  fi
fi

echo ""

# ========================================
# 2. 설정 배포 (심볼릭 링크)
# ========================================

echo "=========================================="
echo " 2. 설정 배포 (심볼릭 링크)"
echo "=========================================="

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
NVIM_CONFIG_DIR="$HOME/.config/nvim"

# 필수 파일 검증 (링크 걸기 전에)
for required in "$SCRIPT_DIR/init.lua" "$SCRIPT_DIR/lua/config" "$SCRIPT_DIR/lua/plugins"; do
  if [ ! -e "$required" ]; then
    echo "필수 경로를 찾을 수 없습니다: $required"
    exit 1
  fi
done

mkdir -p "$HOME/.config"

if [ -L "$NVIM_CONFIG_DIR" ]; then
  # 이미 심볼릭 링크 → 타겟만 갱신
  CURRENT_TARGET="$(readlink "$NVIM_CONFIG_DIR")"
  if [ "$CURRENT_TARGET" = "$SCRIPT_DIR" ]; then
    echo "이미 올바른 심볼릭 링크입니다: $NVIM_CONFIG_DIR -> $SCRIPT_DIR"
  else
    echo "심볼릭 링크 타겟 변경: $CURRENT_TARGET -> $SCRIPT_DIR"
  fi
elif [ -e "$NVIM_CONFIG_DIR" ]; then
  # 실제 디렉토리/파일 → 백업 후 치움
  BACKUP_DIR="${NVIM_CONFIG_DIR}.backup.$(date +%Y%m%d_%H%M%S)"
  echo "기존 설정 백업: $BACKUP_DIR"
  mv "$NVIM_CONFIG_DIR" "$BACKUP_DIR"
fi

ln -sfn "$SCRIPT_DIR" "$NVIM_CONFIG_DIR"

echo "설정 배포 완료: $NVIM_CONFIG_DIR -> $SCRIPT_DIR"
echo "  (repo를 수정하면 install.sh 재실행 없이 즉시 반영됩니다)"
echo ""

# ========================================
# 3. 터미널 커서 설정
# ========================================

echo "터미널 커서 설정 수정 중..."

if ! grep -q "export TERM=" "$SHELL_RC" 2>/dev/null; then
    echo "" >> "$SHELL_RC"
    echo "# Neovim 커서 문제 해결" >> "$SHELL_RC"
    echo "export TERM=xterm-256color" >> "$SHELL_RC"
fi

if [ -f "$HOME/.tmux.conf" ]; then
    if ! grep -q "set -g default-terminal" "$HOME/.tmux.conf"; then
        echo "" >> "$HOME/.tmux.conf"
        echo "# Neovim 커서 문제 해결" >> "$HOME/.tmux.conf"
        echo "set -g default-terminal \"screen-256color\"" >> "$HOME/.tmux.conf"
        echo "set -s escape-time 0" >> "$HOME/.tmux.conf"
    fi
fi

echo "터미널 설정 완료"
echo ""

# ========================================
# 4. 필수 종속성 설치
# ========================================

echo "=========================================="
echo " 3. 필수 종속성 설치"
echo "=========================================="

# ripgrep (Telescope)
if ! command -v rg &> /dev/null; then
    echo "  ripgrep 설치 중..."
    if [ "$MACHINE" = "Mac" ]; then
        brew install ripgrep
    elif command -v apt-get &> /dev/null; then
        sudo apt-get install -y ripgrep
    elif command -v yum &> /dev/null; then
        sudo yum install -y ripgrep
    fi
fi

# fd (Telescope)
if ! command -v fd &> /dev/null; then
    echo "  fd 설치 중..."
    if [ "$MACHINE" = "Mac" ]; then
        brew install fd
    elif command -v apt-get &> /dev/null; then
        sudo apt-get install -y fd-find
        sudo ln -sf "$(which fdfind)" /usr/local/bin/fd 2>/dev/null || true
    fi
fi

# lazygit
if ! command -v lazygit &> /dev/null; then
    echo "  lazygit 설치 중..."
    if [ "$MACHINE" = "Mac" ]; then
        brew install lazygit
    elif [ "$MACHINE" = "Linux" ]; then
        LAZYGIT_VERSION=$(curl -s "https://api.github.com/repos/jesseduffield/lazygit/releases/latest" | grep -Po '"tag_name": "v\K[^"]*' 2>/dev/null || echo "0.44.1")
        LG_ARCH=$(uname -m)
        case $LG_ARCH in
          x86_64) LG_ARCH="x86_64" ;;
          aarch64|arm64) LG_ARCH="arm64" ;;
        esac
        curl -Lo lazygit.tar.gz "https://github.com/jesseduffield/lazygit/releases/latest/download/lazygit_${LAZYGIT_VERSION}_Linux_${LG_ARCH}.tar.gz"
        tar xf lazygit.tar.gz lazygit
        sudo install lazygit /usr/local/bin
        rm -f lazygit lazygit.tar.gz
        echo "  lazygit 설치 완료"
    fi
fi

# ShellCheck 린터 (주석이 "# shellcheck" 로 시작하면 shellcheck 가 지시자로 오인해
# 파일 전체 린팅이 중단되므로 대문자로 표기한다)
if ! command -v shellcheck &> /dev/null; then
    echo "  shellcheck 설치 중..."
    if [ "$MACHINE" = "Mac" ]; then
        brew install shellcheck
    elif command -v apt-get &> /dev/null; then
        sudo apt-get install -y shellcheck
    fi
fi

# shfmt
if ! command -v shfmt &> /dev/null; then
    echo "  shfmt 설치 중..."
    if [ "$MACHINE" = "Mac" ]; then
        brew install shfmt
    elif command -v go &> /dev/null; then
        go install mvdan.cc/sh/v3/cmd/shfmt@latest
    fi
fi

# tree-sitter CLI (nvim-treesitter main 브랜치 파서 컴파일용, 0.26.1+ 필수)
if ! command -v tree-sitter &> /dev/null; then
    echo "  tree-sitter CLI 설치 중..."
    if [ "$MACHINE" = "Mac" ]; then
        brew install tree-sitter-cli
    elif [ "$MACHINE" = "Linux" ]; then
        # apt/npm 버전은 0.26.1 미만이 흔함 → GitHub prebuilt 바이너리 사용
        TS_ARCH=$(uname -m)
        case $TS_ARCH in
          x86_64) TS_ARCH="x64" ;;
          aarch64|arm64) TS_ARCH="arm64" ;;
        esac
        TMP_TS=$(mktemp -d)
        if curl -fL "https://github.com/tree-sitter/tree-sitter/releases/latest/download/tree-sitter-linux-${TS_ARCH}.gz" -o "$TMP_TS/ts.gz"; then
            gunzip "$TMP_TS/ts.gz"
            chmod +x "$TMP_TS/ts"
            sudo install "$TMP_TS/ts" /usr/local/bin/tree-sitter
            echo "  tree-sitter CLI 설치 완료"
        else
            echo "  경고: tree-sitter CLI 다운로드 실패 → treesitter 파서 컴파일 불가."
        fi
        rm -rf "$TMP_TS"
    fi
fi

# Node.js/npm 확인
if ! command -v npm &> /dev/null; then
    echo ""
    echo "npm이 설치되어 있지 않습니다."
    echo "LSP 서버 설치를 위해 Node.js를 설치하는 것을 권장합니다."
fi

echo "필수 종속성 설치 완료"
echo ""

# ========================================
# Nerd Font 설치 (아이콘 표시용)
# ========================================

echo "=========================================="
echo " Nerd Font 설치 (아이콘 표시용)"
echo "=========================================="

install_nerd_font() {
  local FONT_NAME="JetBrainsMono"
  local FONT_DIR

  if [ "$MACHINE" = "Mac" ]; then
    FONT_DIR="$HOME/Library/Fonts"
  else
    FONT_DIR="$HOME/.local/share/fonts"
  fi

  mkdir -p "$FONT_DIR"

  # 이미 설치 확인
  if ls "$FONT_DIR"/*${FONT_NAME}*Nerd* 1>/dev/null 2>&1; then
    echo "  Nerd Font 이미 설치됨 ($FONT_NAME)"
    return 0
  fi

  echo "  $FONT_NAME Nerd Font 다운로드 중..."
  TEMP_DIR=$(mktemp -d)
  curl -fsSL -o "$TEMP_DIR/font.zip" \
    "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/${FONT_NAME}.zip"

  if [ $? -eq 0 ]; then
    unzip -qo "$TEMP_DIR/font.zip" -d "$TEMP_DIR/fonts"
    # ttf/otf 파일만 복사
    find "$TEMP_DIR/fonts" -name "*.ttf" -exec cp {} "$FONT_DIR/" \;
    find "$TEMP_DIR/fonts" -name "*.otf" -exec cp {} "$FONT_DIR/" \;

    # Linux에서 폰트 캐시 갱신
    if [ "$MACHINE" = "Linux" ] && command -v fc-cache &> /dev/null; then
      fc-cache -fv "$FONT_DIR" > /dev/null 2>&1
    fi

    echo "  $FONT_NAME Nerd Font 설치 완료"
    echo ""
    echo "  [중요] 터미널 설정에서 폰트를 'JetBrainsMono Nerd Font'로 변경하세요!"
    echo "  - iTerm2: Preferences > Profiles > Text > Font"
    echo "  - Terminal.app: 환경설정 > 프로파일 > 텍스트 > 서체"
    echo "  - WezTerm/Alacritty: 설정 파일에서 font_family 변경"
  else
    echo "  Nerd Font 다운로드 실패. 수동 설치가 필요합니다."
    echo "  https://www.nerdfonts.com/font-downloads"
  fi

  rm -rf "$TEMP_DIR"
}

install_nerd_font
echo ""

# ========================================
# 5. npm 설정
# ========================================

if command -v npm &> /dev/null; then
  echo "npm 캐시 권한 확인 중..."
  NPM_CACHE_DIR="$HOME/.npm"
  if [ -d "$NPM_CACHE_DIR" ]; then
    USER_ID=$(id -u)
    GROUP_ID=$(id -g)

    if [ "$MACHINE" = "Mac" ]; then
      CACHE_OWNER=$(stat -f "%u" "$NPM_CACHE_DIR" 2>/dev/null || echo "unknown")
    else
      CACHE_OWNER=$(stat -c "%u" "$NPM_CACHE_DIR" 2>/dev/null || echo "unknown")
    fi

    if [ "$CACHE_OWNER" != "$USER_ID" ] && [ "$CACHE_OWNER" != "unknown" ]; then
      echo "  npm 캐시 권한 수정 중..."
      sudo chown -R "$USER_ID:$GROUP_ID" "$NPM_CACHE_DIR"
      echo "  npm 캐시 권한 수정 완료"
    fi
  fi

  NPM_PREFIX="$HOME/.npm-global"
  if [ ! -d "$NPM_PREFIX" ]; then
    mkdir -p "$NPM_PREFIX"
    npm config set prefix "$NPM_PREFIX"

    if ! grep -q "npm-global/bin" "$SHELL_RC" 2>/dev/null; then
      echo "" >> "$SHELL_RC"
      echo "# npm global packages" >> "$SHELL_RC"
      echo "export PATH=\"$NPM_PREFIX/bin:\$PATH\"" >> "$SHELL_RC"
      echo "  PATH 업데이트됨. 터미널을 재시작하거나 'source $SHELL_RC' 실행하세요."
    fi
  fi
fi

echo ""

# ========================================
# 6. 플러그인 설치
# ========================================

echo "=========================================="
echo " 4. 플러그인 설치"
echo "=========================================="
echo ""

echo "Neovim을 처음 실행하면 lazy.nvim이 자동으로 플러그인을 설치합니다."
echo "Mason이 LSP 서버, DAP 어댑터, 린터, 포맷터를 자동 관리합니다."
echo ""

read -p "지금 Neovim을 실행하여 플러그인을 설치하시겠습니까? (Y/n): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Nn]$ ]]; then
  echo "Neovim 실행 중... 플러그인 설치가 완료되면 자동으로 종료됩니다."
  sleep 2
  # 여기서 :Lazy sync 를 쓰면 안 된다.
  #
  #   sync = clean + install + update 인데, update 는 lazy-lock.json 을 보지 않고
  #   브랜치 tip 으로 올린 뒤 lock 을 덮어쓴다 (lazy.nvim 소스에서 lockfile=true 를
  #   넘기는 건 restore 뿐이다). 즉 설치 스크립트를 돌리는 것만으로 검증된 버전
  #   조합이 날아가고, 심볼릭 링크 배포라서 repo 의 lock 까지 더럽혀진다.
  #
  # 필요한 건 이것뿐이다:
  #   - 미설치 플러그인 : nvim 시작 시 lazy 가 자동 설치한다.
  #                       이 경로는 lockfile=true 로 호출되므로 lock 리비전이 설치된다.
  #   - restore         : 이미 설치돼 있던 것들을 lock 리비전으로 정렬
  #   - clean           : 설정에서 빠진 플러그인 제거
  #
  # 업데이트는 의도적으로 할 때만 한다 (nvim/COMPATIBILITY.md 의 업데이트 절차).
  nvim --headless "+Lazy! restore" +qa
  nvim --headless "+Lazy! clean" +qa
  echo "플러그인 설치 완료 (lazy-lock.json 리비전 기준)"

  # treesitter 파서는 nvim-treesitter 가 lock 리비전으로 정렬되기 *전에* config 가
  # 실행되면서 구 리비전으로 빌드될 수 있다. 그러면 파서와 쿼리 버전이 어긋나
  # 하이라이팅이 조용히 죽는다 (treesitter.lua 의 pcall 이 에러를 삼킴).
  # restore 이후 리비전을 다시 맞춘다.
  echo "treesitter 파서 리비전 동기화 중... (수 분 걸릴 수 있습니다)"
  nvim --headless -c "lua require('nvim-treesitter').update():wait(600000)" -c "qa" || true
  echo "treesitter 파서 동기화 완료"

  # Mason 도구 설치.
  #  - codelldb : Rust/C/C++ 디버그 어댑터. rustaceanvim 이 mason 레지스트리에서
  #               절대경로로 찾아 rt_lldb 어댑터를 자동 구성한다.
  #  - 포매터/린터 : conform.nvim 과 nvim-lint 가 참조하는 것들.
  #               이걸 안 깔면 저장해도 포맷이 안 되고 린트가 조용히 실패한다.
  #               (rust 는 rust-analyzer 가 rustfmt/clippy 를 직접 물고 있어 제외)
  MASON_TOOLS="codelldb gofumpt goimports golangci-lint stylua shfmt shellcheck hadolint yamllint tflint prettier black isort ruff"
  echo "Mason 도구 설치 중: $MASON_TOOLS"
  echo "  (처음이면 몇 분 걸립니다)"
  # shellcheck disable=SC2086
  nvim --headless "+MasonInstall $MASON_TOOLS" +qa \
    || echo "일부 Mason 도구 설치 실패 - nvim 에서 :Mason 으로 확인하세요"
fi

echo ""
echo "=========================================="
echo "설치 완료!"
echo "=========================================="
echo ""
echo "설치된 내용:"
echo "  - Neovim (0.12+)"
echo "  - 모듈 구조 설정 (심볼릭 링크 배포)"
echo "  - 필수 종속성 (ripgrep, fd, lazygit, shellcheck, shfmt, tree-sitter CLI)"
echo ""
echo "주요 기능:"
echo "  - LSP (자동완성, 정의로 이동, 에러 표시) - Mason 자동 관리"
echo "  - blink.cmp (빠른 자동완성 엔진)"
echo "  - Telescope (파일 검색: <leader>ff)"
echo "  - Oil (파일 관리: <leader>e 또는 -)"
echo "  - Aerial (심볼 아웃라인: <leader>co)"
echo "  - DAP (디버거: F5, F9, F10, F11)"
echo "  - Neotest (테스트 러너: <leader>tn)"
echo "  - LazyGit (<leader>gg)"
echo "  - conform.nvim (자동 포맷) + nvim-lint (린팅)"
echo "  - Flash (빠른 점프: s)"
echo "  - Git 통합 (gitsigns, diffview, lazygit)"
echo "  - Rust 개발 (rustaceanvim + crates.nvim)"
echo ""
echo "Tip:"
echo "  - Leader 키는 Space입니다"
echo "  - :checkhealth 로 설정 확인"
echo "  - :Mason 으로 LSP/DAP/린터/포맷터 관리"
echo "  - :ConformInfo 로 포매터 상태 확인"
echo "  - :checkhealth rustaceanvim 으로 Rust 환경 점검"
echo ""
echo "테스트:"
echo "  nvim"
echo ""

# 설치 로그 저장
# repo 를 심볼릭 링크로 쓰므로 로그는 repo 밖(state 디렉토리)에 남긴다
LOG_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/nvim"
mkdir -p "$LOG_DIR"
LOG_FILE="$LOG_DIR/dotfile-install.log"
echo "설치 완료: $(date)" > "$LOG_FILE"
echo "OS: $MACHINE" >> "$LOG_FILE"
echo "Neovim: $(nvim --version | head -n 1)" >> "$LOG_FILE"
echo "배포: 심볼릭 링크 $NVIM_CONFIG_DIR -> $SCRIPT_DIR" >> "$LOG_FILE"

echo "설치 로그: $LOG_FILE"
echo ""
echo "모든 설정이 완료되었습니다!"
echo "터미널을 재시작한 후 nvim을 실행해보세요."
echo ""
