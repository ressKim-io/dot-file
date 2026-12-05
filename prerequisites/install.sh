#!/bin/bash

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
# shellcheck source=../lib/common.sh
. "$SCRIPT_DIR/../lib/common.sh" || { echo "❌ lib/common.sh 를 찾을 수 없습니다. 레포 전체를 clone 해서 실행하세요." >&2; exit 1; }

echo "=========================================="
echo "🚀 Prerequisites 전체 설치"
echo "=========================================="
echo ""
echo "다음 도구들을 설치합니다:"
echo "   0. 기본 도구: curl, wget, git, gnupg, unzip (최초 설치 시)"
echo "   1. 런타임: Go, Node.js, Python, Rust"
echo "   2. Docker"
echo "   3. Kubernetes 도구: kubectl, helm, k9s, stern"
echo "   4. DevOps 도구: terraform, opentofu, jq, yq, yamllint, hadolint, tflint, trivy, gh, AWS CLI"
echo "   5. 모던 CLI: fzf, bat, eza, zoxide, git-delta, direnv, pipx"
echo ""
echo "⏱️  예상 시간: 10-20분"
echo "💡 모든 질문에 기본값으로 답하려면: ASSUME_YES=1 ./install.sh"
echo ""

if ! ask "계속하시겠습니까?" Y; then
  echo "설치를 취소했습니다."
  exit 0
fi

echo ""

# ========================================
# 0. Bootstrap: 기본 도구 설치 (최초 설치 시 필수)
# ========================================

echo ""
echo "=========================================="
echo "STEP 0/5: 기본 도구 확인 및 설치"
echo "=========================================="
echo ""

# OS 감지
OS="$(uname -s)"
case "${OS}" in
    Linux*)     MACHINE=Linux;;
    Darwin*)    MACHINE=Mac;;
    *)          MACHINE="UNKNOWN:${OS}"
esac

echo "✅ 감지된 OS: $MACHINE"
echo ""

# sudo 권한 확인 (Linux만)
if [ "$MACHINE" = "Linux" ]; then
  if ! command -v sudo &> /dev/null; then
    echo "❌ sudo가 설치되어 있지 않습니다."
    echo "   root로 로그인하여 다음을 실행하세요:"
    echo "   apt-get update && apt-get install -y sudo"
    echo "   usermod -aG sudo \$USER"
    exit 1
  fi

  # sudo 테스트 (비밀번호 필요 시 요청)
  if ! sudo -n true 2>/dev/null; then
    echo "📝 sudo 권한이 필요합니다. 비밀번호를 입력해주세요."
    sudo -v || { echo "❌ sudo 권한을 얻을 수 없습니다."; exit 1; }
  fi
fi

# 기본 도구 설치 함수
# unzip: OpenTofu, tflint, AWS CLI 가 zip 으로 배포된다.
#        클린 Ubuntu(26.04 확인)에는 없다.
install_basic_tools() {
  echo "📦 기본 도구 설치 중..."

  if [ "$MACHINE" = "Mac" ]; then
    # Mac: Homebrew 확인
    if ! command -v brew &> /dev/null; then
      echo "❌ Homebrew가 설치되어 있지 않습니다."
      echo ""
      echo "Homebrew 설치 (터미널에서 실행):"
      echo '  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"'
      echo ""
      exit 1
    fi

    # curl, wget, git 설치 (unzip 은 macOS 기본 포함)
    for tool in curl wget git; do
      if ! command -v $tool &> /dev/null; then
        echo "   📥 $tool 설치 중..."
        brew install $tool
      fi
    done

  elif [ "$MACHINE" = "Linux" ]; then
    # Linux: 패키지 매니저 감지 및 설치
    if command -v apt-get &> /dev/null; then
      echo "   📥 apt-get으로 기본 도구 설치 중..."
      sudo apt-get update -qq
      sudo apt-get install -y \
        curl \
        wget \
        git \
        gnupg \
        lsb-release \
        ca-certificates \
        software-properties-common \
        apt-transport-https \
        unzip \
        zip \
        2>/dev/null || sudo apt-get install -y curl wget git gnupg lsb-release ca-certificates unzip zip

    elif command -v yum &> /dev/null; then
      echo "   📥 yum으로 기본 도구 설치 중..."
      sudo yum install -y \
        curl \
        wget \
        git \
        gnupg2 \
        redhat-lsb-core \
        ca-certificates \
        unzip \
        zip

    elif command -v dnf &> /dev/null; then
      echo "   📥 dnf로 기본 도구 설치 중..."
      sudo dnf install -y \
        curl \
        wget \
        git \
        gnupg2 \
        redhat-lsb-core \
        ca-certificates \
        unzip \
        zip

    elif command -v pacman &> /dev/null; then
      echo "   📥 pacman으로 기본 도구 설치 중..."
      sudo pacman -Sy --noconfirm --needed \
        curl \
        wget \
        git \
        gnupg \
        lsb-release \
        ca-certificates \
        unzip \
        zip

    elif command -v zypper &> /dev/null; then
      echo "   📥 zypper로 기본 도구 설치 중..."
      sudo zypper install -y \
        curl \
        wget \
        git \
        gpg2 \
        lsb-release \
        ca-certificates \
        unzip \
        zip

    else
      echo "❌ 지원하지 않는 패키지 매니저입니다."
      echo "   수동으로 curl, wget, git, gnupg, lsb-release, unzip을 설치해주세요."
      exit 1
    fi
  fi
}

# 필수 도구 체크 함수
# 여기서 하나라도 빠지면 install_basic_tools 가 돈다. 클린 Ubuntu 에는 curl·wget·git·gpg 가
# 이미 있어서, 여기에 unzip 이 없으면 위 apt 목록에 넣어도 설치되지 않는다.
check_basic_tools() {
  local missing=""

  for tool in curl wget git unzip; do
    if ! command -v $tool &> /dev/null; then
      missing="$missing $tool"
    fi
  done

  # Linux 추가 체크
  if [ "$MACHINE" = "Linux" ]; then
    if ! command -v gpg &> /dev/null; then
      missing="$missing gnupg"
    fi
    # lsb_release는 선택사항 (없으면 대체 방법 사용)
  fi

  if [ -n "$missing" ]; then
    echo "   ⚠️  누락된 도구:$missing"
    return 1
  fi
  return 0
}

# 기본 도구 체크 및 설치
if check_basic_tools; then
  echo "✅ 기본 도구 확인 완료 (curl, wget, git, gnupg, unzip)"
else
  echo "⚠️  일부 기본 도구가 없습니다. 설치를 시작합니다..."
  install_basic_tools

  # 재확인
  if check_basic_tools; then
    echo "✅ 기본 도구 설치 완료"
  else
    echo "❌ 기본 도구 설치 실패. 수동으로 설치해주세요:"
    echo "   Ubuntu/Debian: sudo apt-get install curl wget git gnupg lsb-release unzip"
    echo "   CentOS/RHEL:   sudo yum install curl wget git gnupg2 unzip"
    echo "   Fedora:        sudo dnf install curl wget git gnupg2 unzip"
    exit 1
  fi
fi

echo ""

# ========================================
# 1~5. 하위 스크립트
# ========================================
# 하나가 실패해도 나머지는 계속 설치하고, 실패 목록은 마지막에 요약한다.
# (예전에는 set -e 때문에 DevOps 도구 하나가 실패하면 모던 CLI 단계까지 통째로 건너뛰었다)

echo ""
echo "=========================================="
echo "STEP 1/5: 런타임 설치"
echo "=========================================="
echo ""

try "런타임" bash "$SCRIPT_DIR/install-runtimes.sh"

echo ""
echo "=========================================="
echo "STEP 2/5: Docker 설치"
echo "=========================================="
echo ""

if ask "Docker를 설치하시겠습니까?" Y; then
  try "Docker" bash "$SCRIPT_DIR/install-docker.sh"
else
  echo "⏭️  Docker 설치를 건너뜁니다."
fi

echo ""
echo "=========================================="
echo "STEP 3/5: Kubernetes 도구 설치"
echo "=========================================="
echo ""

if ask "Kubernetes 도구 (kubectl, helm)를 설치하시겠습니까?" Y; then
  try "Kubernetes 도구" bash "$SCRIPT_DIR/install-k8s-tools.sh"
else
  echo "⏭️  Kubernetes 도구 설치를 건너뜁니다."
fi

echo ""
echo "=========================================="
echo "STEP 4/5: DevOps 도구 설치"
echo "=========================================="
echo ""

if ask "DevOps 도구 (terraform, jq, yq, AWS CLI 등)를 설치하시겠습니까?" Y; then
  try "DevOps 도구" bash "$SCRIPT_DIR/install-devops-tools.sh"
else
  echo "⏭️  DevOps 도구 설치를 건너뜁니다."
fi

echo ""
echo "=========================================="
echo "STEP 5/5: 모던 CLI 도구 설치"
echo "=========================================="
echo ""

if ask "모던 CLI (fzf, bat, eza, zoxide, delta, direnv, pipx)를 설치하시겠습니까?" Y; then
  try "모던 CLI" bash "$SCRIPT_DIR/install-modern-cli.sh"
else
  echo "⏭️  모던 CLI 도구 설치를 건너뜁니다."
fi

# ========================================
# 설치 결과
# ========================================

echo ""
echo "=========================================="
echo "📚 설치된 도구 확인"
echo "=========================================="
echo ""

# 하위 스크립트가 바꾼 PATH 는 이 셸에 남지 않는다 (자식 프로세스였으므로).
# 그대로 command -v 하면 방금 설치한 go/node/cargo 가 "설치 안됨"으로 나온다.
# 설치 위치를 직접 PATH 에 넣고 확인한다.
for d in /usr/local/go/bin "$HOME/go/bin" "$HOME/.cargo/bin" "$HOME/.local/bin" "$HOME/.atuin/bin" "$HOME/.krew/bin" "$HOME"/.nvm/versions/node/*/bin; do
  if [ -d "$d" ]; then
    PATH="$d:$PATH"
  fi
done
export PATH

# 런타임
echo "🔧 런타임:"
command -v go &> /dev/null && echo "   ✅ Go: $(go version | awk '{print $3}')" || echo "   ❌ Go: 설치 안됨"
command -v node &> /dev/null && echo "   ✅ Node.js: $(node --version)" || echo "   ❌ Node.js: 설치 안됨"
command -v npm &> /dev/null && echo "   ✅ npm: $(npm --version)" || echo "   ❌ npm: 설치 안됨"
command -v python3 &> /dev/null && echo "   ✅ Python3: $(python3 --version | awk '{print $2}')" || echo "   ❌ Python3: 설치 안됨"
command -v cargo &> /dev/null && echo "   ✅ Rust: $(rustc --version 2>/dev/null | awk '{print $2}')" || echo "   ❌ Rust: 설치 안됨"
command -v rust-analyzer &> /dev/null && echo "   ✅ rust-analyzer" || echo "   ❌ rust-analyzer: 설치 안됨"

echo ""

# 컨테이너
echo "🐳 컨테이너:"
command -v docker &> /dev/null && echo "   ✅ Docker: $(docker --version | awk '{print $3}' | sed 's/,//')" || echo "   ❌ Docker: 설치 안됨"

echo ""

# Kubernetes
echo "☸️  Kubernetes:"
command -v kubectl &> /dev/null && echo "   ✅ kubectl: $(kubectl version --client -o json 2>/dev/null | grep gitVersion | awk -F'\"' '{print $4}' || echo 'installed')" || echo "   ❌ kubectl: 설치 안됨"
command -v helm &> /dev/null && echo "   ✅ helm: $(helm version --short 2>/dev/null | awk '{print $1}')" || echo "   ❌ helm: 설치 안됨"
command -v k9s &> /dev/null && echo "   ✅ k9s: installed"
command -v stern &> /dev/null && echo "   ✅ stern: installed"

echo ""

# DevOps 도구
echo "🔧 DevOps:"
command -v terraform &> /dev/null && echo "   ✅ terraform: $(terraform --version | head -n 1 | awk '{print $2}')" || echo "   ❌ terraform: 설치 안됨"
command -v tofu &> /dev/null && echo "   ✅ opentofu: $(tofu --version | head -n 1 | awk '{print $2}')" || echo "   ❌ opentofu: 설치 안됨"
command -v jq &> /dev/null && echo "   ✅ jq: $(jq --version)" || echo "   ❌ jq: 설치 안됨"
command -v yq &> /dev/null && echo "   ✅ yq: $(yq --version 2>&1 | head -n 1 | awk '{print $NF}')" || echo "   ❌ yq: 설치 안됨"
command -v yamllint &> /dev/null && echo "   ✅ yamllint: $(yamllint --version | awk '{print $2}')" || echo "   ❌ yamllint: 설치 안됨"
command -v hadolint &> /dev/null && echo "   ✅ hadolint: installed" || echo "   ❌ hadolint: 설치 안됨"
command -v tflint &> /dev/null && echo "   ✅ tflint: $(tflint --version 2>/dev/null | head -n 1 | awk '{print $NF}')" || echo "   ❌ tflint: 설치 안됨"
command -v trivy &> /dev/null && echo "   ✅ trivy: installed" || echo "   ❌ trivy: 설치 안됨"
command -v gh &> /dev/null && echo "   ✅ gh: $(gh --version | head -n 1 | awk '{print $3}')" || echo "   ❌ gh: 설치 안됨"
command -v aws &> /dev/null && echo "   ✅ aws: $(aws --version 2>&1 | awk '{print $1}')" || echo "   ❌ aws: 설치 안됨"

echo ""

# 모던 CLI
echo "🎨 모던 CLI:"
command -v fzf    &> /dev/null && echo "   ✅ fzf"
(command -v bat &> /dev/null || command -v batcat &> /dev/null) && echo "   ✅ bat"
command -v eza    &> /dev/null && echo "   ✅ eza"
command -v zoxide &> /dev/null && echo "   ✅ zoxide"
command -v delta  &> /dev/null && echo "   ✅ git-delta"
command -v direnv &> /dev/null && echo "   ✅ direnv"
command -v pipx   &> /dev/null && echo "   ✅ pipx"

echo ""
echo "=========================================="
echo "🎯 다음 단계"
echo "=========================================="
echo ""
echo "1. dotfiles 모듈 설치 (zsh 가 먼저):"
echo "   cd $REPO_DIR/zsh && ./install.sh"
echo "   cd $REPO_DIR/kubectl && ./install.sh"
echo "   cd $REPO_DIR/kubectx && ./install.sh"
echo "   cd $REPO_DIR/nvim && ./install.sh"
echo ""
echo "2. 선택적 설치:"
echo "   cd $REPO_DIR/git && ./install.sh        # git 글로벌 설정 + 셸 alias"
echo "   cd $REPO_DIR/tmux && ./install.sh       # tmux"
echo "   cd $REPO_DIR/aws && ./install.sh        # AWS CLI 단축어"
echo "   cd $REPO_DIR/docker && ./install.sh     # Docker 단축어"
echo "   cd $REPO_DIR/vim && ./install.sh        # Vim 사용 시"
echo "   cd $REPO_DIR/font && ./install.sh       # 터미널 폰트 (화면을 그리는 쪽에서: 맥, WSL→Windows)"
echo ""
echo "3. 새 터미널을 열거나 'exec zsh' 로 셸을 다시 시작하세요."
echo ""
echo "📚 자세한 내용: $REPO_DIR/README.md"
echo ""

if ! report_failures; then
  exit 1
fi
echo "✅ Prerequisites 설치 완료!"
echo ""
