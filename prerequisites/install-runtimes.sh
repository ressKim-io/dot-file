#!/bin/bash

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
. "$SCRIPT_DIR/../lib/common.sh" || { echo "❌ lib/common.sh 를 찾을 수 없습니다. 레포 전체를 clone 해서 실행하세요." >&2; exit 1; }

echo "=========================================="
echo "🔧 런타임 설치 (Go, Node.js, Python, Rust)"
echo "=========================================="
echo ""

# 필수 도구 체크
check_prerequisites() {
  local missing=""
  for cmd in curl git; do
    if ! command -v $cmd &> /dev/null; then
      missing="$missing $cmd"
    fi
  done
  if [ -n "$missing" ]; then
    echo "❌ 필수 도구가 없습니다:$missing"
    echo ""
    echo "💡 해결 방법:"
    echo "   1. prerequisites/install.sh를 먼저 실행하세요 (권장)"
    echo "      cd prerequisites && ./install.sh"
    echo ""
    echo "   2. 또는 수동 설치:"
    echo "      Ubuntu/Debian: sudo apt-get update && sudo apt-get install -y curl git"
    echo "      CentOS/RHEL:   sudo yum install -y curl git"
    echo "      Mac:           brew install curl git"
    exit 1
  fi
}

check_prerequisites

# Fallback 버전 (API 실패 시 사용)
FALLBACK_NVM_VERSION="v0.40.4"
FALLBACK_GO_VERSION="go1.26.2"

# OS 감지
OS="$(uname -s)"
case "${OS}" in
    Linux*)     MACHINE=Linux;;
    Darwin*)    MACHINE=Mac;;
    *)          MACHINE="UNKNOWN:${OS}"
esac

# 아키텍처 감지
ARCH=$(uname -m)
case $ARCH in
  x86_64) ARCH_SUFFIX="amd64" ;;
  aarch64|arm64) ARCH_SUFFIX="arm64" ;;
  *) ARCH_SUFFIX="amd64" ;;
esac

echo "✅ 감지된 OS: $MACHINE ($ARCH)"
echo ""

section() {
  echo "=========================================="
  echo "$1"
  echo "=========================================="
  echo ""
}

# ========================================
# 런타임별 설치 함수 (try 로 하나씩 격리해서 호출한다)
# ========================================
# 예전에는 한 런타임이 실패하면 set -e 로 스크립트 전체가 멈췄다. 최소 설치 Ubuntu 에서
# node 가 실행되지 않자(libatomic 누락) 그 뒤의 Rust 설치까지 건너뛰었다.
# try 는 서브셸에서 돌기 때문에 PATH 변경은 밖으로 나오지 않는다. 그래서 런타임 설치와
# 그 런타임을 쓰는 후속 작업(GOTOOLCHAIN, rust 컴포넌트 등)은 같은 함수 안에 둔다.

install_go() {
  if command -v go &> /dev/null; then
    echo "✅ Go 이미 설치됨: $(go version)"
  else
    echo "📥 최신 Go 버전 확인 중..."

    if [ "$MACHINE" = "Mac" ]; then
      if command -v brew &> /dev/null; then
        echo "✅ Homebrew로 Go 설치 중..."
        brew install go
      else
        echo "❌ Homebrew가 설치되어 있지 않습니다."
        echo "   https://brew.sh 에서 Homebrew를 먼저 설치해주세요."
        return 1
      fi
    elif [ "$MACHINE" = "Linux" ]; then
      # 최신 버전 자동 감지 (실패 시 fallback 사용)
      local go_version go_archive
      go_version=$(curl -s --connect-timeout 10 https://go.dev/VERSION?m=text | head -n1)
      if [ -z "$go_version" ] || [[ ! "$go_version" =~ ^go ]]; then
        echo "⚠️  Go 버전 확인 실패, fallback 버전 사용: $FALLBACK_GO_VERSION"
        go_version="$FALLBACK_GO_VERSION"
      fi
      echo "📥 Go $go_version 다운로드 중..."

      cd /tmp
      go_archive="${go_version}.linux-${ARCH_SUFFIX}.tar.gz"
      if ! curl -LO --fail "https://go.dev/dl/${go_archive}"; then
        echo "❌ Go 다운로드 실패"
        echo "   수동 설치: https://go.dev/dl/"
        return 1
      fi

      # 기존 설치 제거 및 설치
      sudo rm -rf /usr/local/go
      sudo tar -C /usr/local -xzf "${go_archive}"
      rm "${go_archive}"

      # PATH 설정
      # zsh 는 레포 zsh/.zshrc 가 Go 경로를 넣으므로 ~/.zshrc 에는 쓰지 않는다.
      # bash 로 쓰는 경우를 위해 ~/.bashrc 에만 추가한다.
      if [ -f "$HOME/.bashrc" ] && ! grep -q "/usr/local/go/bin" "$HOME/.bashrc"; then
        echo "" >> "$HOME/.bashrc"
        echo "# Go" >> "$HOME/.bashrc"
        echo 'export PATH=$PATH:/usr/local/go/bin' >> "$HOME/.bashrc"
        echo 'export PATH=$PATH:$HOME/go/bin' >> "$HOME/.bashrc"
      fi

      # 이 함수 안에서 PATH 설정 (아래 GOTOOLCHAIN 고정에 필요)
      export PATH=$PATH:/usr/local/go/bin
      export PATH=$PATH:$HOME/go/bin

      echo "✅ Go 설치 완료: $(go version)"
    fi
  fi

  # GOTOOLCHAIN 고정
  # 기본값(auto)은 go.mod/go.work 의 go/toolchain 지시자가 로컬 버전보다 높으면
  # go 명령 실행 시(빌드뿐 아니라 IDE 의 gopls/인덱싱 호출 포함) 새 버전을 자동
  # 다운로드해서 전환한다. IDE 에서 프로젝트를 열 때마다 의도치 않게 다운로드가
  # 발생하며 방해가 되므로, 로컬에 설치된 버전으로 고정한다.
  # 참고: https://go.dev/doc/toolchain
  if command -v go &> /dev/null; then
    go env -w GOTOOLCHAIN=local
    echo "✅ GOTOOLCHAIN 고정: local ($(go version | awk '{print $3}'))"
  fi
}

install_node() {
  # Node.js 공식 리눅스 바이너리(nvm 이 받는 것)는 libatomic.so.1 을 동적 링크한다
  # (x86_64·arm64 모두 ldd 로 확인). 최소 설치 Ubuntu 에는 없어서 node 가
  # "error while loading shared libraries: libatomic.so.1" 로 실행되지 않았다.
  # 보통은 다른 패키지(libglib2.0, gcc 개발 라이브러리)의 의존성으로 우연히 깔려 있다.
  if [ "$MACHINE" = "Linux" ] && has apt-get && ! dpkg -s libatomic1 >/dev/null 2>&1; then
    echo "📦 libatomic1 설치 중 (Node.js 바이너리 의존성)..."
    apt_install libatomic1
  fi

  if command -v node &> /dev/null; then
    echo "✅ Node.js 이미 설치됨: $(node --version)"
    return 0
  fi

  echo "📥 nvm 설치 중..."

  # nvm 설치 확인
  if [ ! -d "$HOME/.nvm" ]; then
    # 최신 nvm 버전 자동 감지 (실패 시 fallback 사용)
    local nvm_version nvm_profile
    nvm_version=$(curl -s --connect-timeout 10 https://api.github.com/repos/nvm-sh/nvm/releases/latest | grep '"tag_name"' | sed -E 's/.*"([^"]+)".*/\1/')
    if [ -z "$nvm_version" ] || [[ ! "$nvm_version" =~ ^v ]]; then
      echo "⚠️  NVM 버전 확인 실패, fallback 버전 사용: $FALLBACK_NVM_VERSION"
      nvm_version="$FALLBACK_NVM_VERSION"
    fi
    echo "📥 nvm $nvm_version 설치 중..."

    # Linux: nvm 설치기가 ~/.bashrc 에만 로드 코드를 쓰게 한다. zsh 는 레포 .zshrc 가
    # nvm 을 로드하므로, ~/.zshrc 에도 쓰면 셸을 열 때마다 nvm 을 두 번 읽는다.
    # (PROFILE 이 빈 값이면 nvm 설치기가 기존처럼 자동 감지한다)
    nvm_profile=""
    if [ "$MACHINE" = "Linux" ]; then
      nvm_profile="$HOME/.bashrc"
    fi
    if ! run_remote "https://raw.githubusercontent.com/nvm-sh/nvm/${nvm_version}/install.sh" env "PROFILE=$nvm_profile" bash {}; then
      echo "❌ nvm 설치 실패"
      echo "   수동 설치: https://github.com/nvm-sh/nvm#installing-and-updating"
      return 1
    fi

    echo "✅ nvm 설치 완료"
  else
    echo "✅ nvm 이미 설치됨"
  fi

  # nvm 로드 (여러 번 시도)
  export NVM_DIR="$HOME/.nvm"
  # shellcheck source=/dev/null
  [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"

  # nvm 명령어 확인
  if ! command -v nvm &> /dev/null; then
    echo "   nvm 로딩 재시도 중..."
    sleep 2
    # shellcheck source=/dev/null
    [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
  fi

  if ! command -v nvm &> /dev/null; then
    echo "❌ nvm 로드 실패. 터미널을 재시작한 후 다시 시도해주세요."
    return 1
  fi

  # Node.js LTS 설치
  echo "📥 Node.js LTS 설치 중..."
  nvm install --lts
  nvm use --lts

  # 실제로 실행되는지 확인 (실행 안 되면 여기서 실패로 기록된다)
  echo "✅ Node.js 설치 완료: $(node --version)"
  echo "✅ npm 버전: $(npm --version)"
}

install_python() {
  if command -v python3 &> /dev/null; then
    echo "✅ Python3 이미 설치됨: $(python3 --version)"
  else
    echo "📥 Python3 설치 중..."

    if [ "$MACHINE" = "Mac" ]; then
      if command -v brew &> /dev/null; then
        brew install python3
      else
        echo "❌ Homebrew가 설치되어 있지 않습니다."
        return 1
      fi
    elif [ "$MACHINE" = "Linux" ]; then
      if command -v apt-get &> /dev/null; then
        sudo apt-get update
        sudo apt-get install -y python3 python3-pip python3-venv
      elif command -v yum &> /dev/null; then
        sudo yum install -y python3 python3-pip
      elif command -v pacman &> /dev/null; then
        sudo pacman -S --noconfirm python python-pip
      fi
    fi

    echo "✅ Python3 설치 완료: $(python3 --version)"
  fi

  # pip 확인
  if command -v pip3 &> /dev/null; then
    echo "✅ pip3 이미 설치됨: $(pip3 --version)"
  else
    echo "📥 pip3 설치 중..."

    if [ "$MACHINE" = "Linux" ]; then
      if command -v apt-get &> /dev/null; then
        apt_install python3-pip
      elif command -v yum &> /dev/null; then
        sudo yum install -y python3-pip
      elif command -v dnf &> /dev/null; then
        sudo dnf install -y python3-pip
      elif command -v pacman &> /dev/null; then
        sudo pacman -S --noconfirm python-pip
      else
        echo "⚠️  pip3 자동 설치 실패. 수동으로 설치해주세요."
      fi
    fi

    if command -v pip3 &> /dev/null; then
      echo "✅ pip3 설치 완료"
    fi
  fi
}

install_rust() {
  if command -v rustup &> /dev/null; then
    echo "✅ rustup 이미 설치됨: $(rustup --version 2>/dev/null | head -n1)"
  else
    echo "rustup 설치 중..."
    # brew 의 rust 포뮬러가 아니라 rustup 을 쓴다.
    # rust-analyzer 를 toolchain 컴포넌트로 붙여야 프로젝트 toolchain 과
    # 버전이 어긋나지 않기 때문이다.
    run_remote https://sh.rustup.rs sh {} -y --no-modify-path

    # 셸 RC 에 PATH 추가 (중복 방지)
    # zsh 는 레포 zsh/.zshrc 가 ~/.cargo/env 를 읽는다. 예전에는 "이미 있는" rc 에만 추가해서,
    # zsh 설치 전에 이 스크립트가 돌면 ~/.bashrc 에만 들어가고 zsh 에서는 cargo·rust-analyzer 가
    # PATH 에 없었다 (WSL 클린 설치에서 확인).
    if [ -f "$HOME/.bashrc" ] && ! grep -q '\.cargo/env' "$HOME/.bashrc"; then
      {
        echo ""
        echo "# Rust (rustup)"
        echo '[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"'
      } >> "$HOME/.bashrc"
      echo "PATH 추가: $HOME/.bashrc"
    fi
  fi

  # 이 함수 안에서 cargo 를 쓰기 위해 로드
  if ! command -v cargo &> /dev/null && [ -f "$HOME/.cargo/env" ]; then
    # shellcheck source=/dev/null
    . "$HOME/.cargo/env"
  fi

  if ! command -v rustup &> /dev/null; then
    echo "⚠️  rustup 설치에 실패했습니다. https://rustup.rs 를 참고하세요."
    return 1
  fi

  # rust-analyzer : Neovim rustaceanvim 이 쓰는 LSP 서버.
  #                 mason 이 아니라 rustup 으로 깔아야 toolchain 과 함께 올라간다.
  # rust-src      : std 내부로 go-to-definition 하려면 필수.
  # clippy/rustfmt: check.command = "clippy", LSP 포맷.
  echo "rust 컴포넌트 설치 중 (rust-analyzer, rust-src, clippy, rustfmt)..."
  rustup component add rust-analyzer rust-src clippy rustfmt || \
    echo "⚠️  일부 컴포넌트 설치 실패 - 'rustup component add rust-analyzer rust-src' 로 재시도하세요"

  # cargo-nextest: rustaceanvim 이 감지하면 기본 테스트 러너로 쓴다.
  #                cargo test 보다 병렬 실행이 빠르고 테스트별 결과 파싱이 정확해
  #                실패를 진단으로 띄우기 좋다. 없으면 cargo test 로 fallback.
  if command -v cargo-nextest &> /dev/null; then
    echo "✅ cargo-nextest 이미 설치됨"
  else
    echo "cargo-nextest 설치 중... (컴파일에 몇 분 걸릴 수 있습니다)"
    # cargo install 은 C 링커(cc)가 필요하다. 클린 Ubuntu 에는 없다.
    ensure_c_toolchain || true
    cargo install --locked cargo-nextest || \
      echo "⚠️  cargo-nextest 설치 실패 - cargo test 로 fallback 됩니다"
  fi
}

# mise (다중 런타임 매니저, opt-in)
# mise는 nvm + Go + Python 등을 .tool-versions/.mise.toml로 통합 관리합니다.
# 기존 nvm/Go 설치를 즉시 대체하지 않으며, 활성화는 ~/.zshrc 에서 옵트인입니다.
install_mise() {
  if command -v mise &> /dev/null; then
    echo "✅ mise 이미 설치됨: $(mise --version | awk '{print $1}')"
    return 0
  fi
  if [ "$MACHINE" = "Mac" ]; then
    if command -v brew &> /dev/null; then
      brew install mise
    fi
  elif [ "$MACHINE" = "Linux" ]; then
    # 공식 설치 스크립트 (~/.local/bin/mise에 배치)
    run_remote https://mise.run sh {}
  fi
  if command -v mise &> /dev/null || [ -x "$HOME/.local/bin/mise" ]; then
    echo "✅ mise 설치 완료"
    echo "💡 활성화: ~/.zshrc 의 관리 블록 아래에 eval \"\$(mise activate zsh)\" 추가"
    echo "   nvm 마이그레이션: mise use --global node@lts; mise use --global go@latest"
  fi
}

# ========================================
# 설치 실행
# ========================================

section "📦 Go 설치"
try "Go" install_go
echo ""

section "📦 Node.js 설치 (nvm)"
try "Node.js" install_node
echo ""

section "📦 Python3 & pip 설치"
try "Python" install_python
echo ""

section "🦀 Rust 설치 (rustup)"
try "Rust" install_rust
echo ""

section "📦 mise 설치 (다중 런타임 매니저, opt-in)"
try "mise" install_mise
echo ""

# ========================================
# 결과
# ========================================
# 각 설치는 서브셸에서 돌아서 PATH 변경이 여기까지 오지 않는다. 설치 위치를 직접 넣고 확인한다.
for d in /usr/local/go/bin "$HOME/go/bin" "$HOME/.cargo/bin" "$HOME/.local/bin" "$HOME"/.nvm/versions/node/*/bin; do
  if [ -d "$d" ]; then
    PATH="$d:$PATH"
  fi
done
export PATH

echo "=========================================="
echo "📚 설치된 버전"
echo "=========================================="
command -v go &> /dev/null && echo "   - Go: $(go version | awk '{print $3}')"
command -v node &> /dev/null && echo "   - Node.js: $(node --version 2>&1)"
command -v npm &> /dev/null && echo "   - npm: $(npm --version 2>&1)"
command -v python3 &> /dev/null && echo "   - Python3: $(python3 --version | awk '{print $2}')"
command -v rustc &> /dev/null && echo "   - Rust: $(rustc --version | awk '{print $2}')"
command -v rust-analyzer &> /dev/null && echo "   - rust-analyzer: $(rust-analyzer --version 2>/dev/null | awk '{print $2}')"
command -v cargo-nextest &> /dev/null && echo "   - cargo-nextest: installed"
command -v pip3 &> /dev/null && echo "   - pip3: $(pip3 --version | awk '{print $2}')"
command -v mise &> /dev/null && echo "   - mise: $(mise --version | awk '{print $1}') (opt-in)"
echo ""
echo "💡 주의:"
echo "   - 새 터미널을 열거나 'exec zsh' 를 실행하세요."
echo "   - PATH(Go, cargo, nvm)는 레포 zsh/.zshrc 가 설정합니다. bash 용으로는 ~/.bashrc 에 추가했습니다."
echo "   - Go: GOTOOLCHAIN=local 로 고정되어 IDE/빌드 시 자동 버전 업그레이드가 없습니다."
echo "     (go.mod 가 더 높은 go 버전을 요구하면 에러가 나며, 그때만 수동으로 Go 를 올리세요)"
echo "   - Node.js: nvm을 사용하여 설치되었습니다."
echo ""

if ! report_failures; then
  exit 1
fi
echo "✅ 런타임 설치 완료!"
