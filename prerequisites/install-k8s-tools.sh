#!/bin/bash

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
. "$SCRIPT_DIR/../lib/common.sh" || { echo "❌ lib/common.sh 를 찾을 수 없습니다. 레포 전체를 clone 해서 실행하세요." >&2; exit 1; }

echo "=========================================="
echo "☸️  Kubernetes 도구 설치 (kubectl, helm)"
echo "=========================================="
echo ""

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

# Fallback 버전 (API 실패 시 사용)
FALLBACK_KUBECTL_VERSION="v1.36.0"

# 필수 도구 체크 및 설치
if [ "$MACHINE" = "Linux" ]; then
  if ! command -v curl &> /dev/null; then
    echo "📦 curl 설치 중..."
    if command -v apt-get &> /dev/null; then
      sudo apt-get update -qq && sudo apt-get install -y curl
    elif command -v yum &> /dev/null; then
      sudo yum install -y curl
    elif command -v dnf &> /dev/null; then
      sudo dnf install -y curl
    else
      echo "❌ curl이 필요합니다. 먼저 설치해주세요."
      exit 1
    fi
  fi
fi

# ========================================
# 1. kubectl 설치
# ========================================

echo "=========================================="
echo "📦 kubectl 설치"
echo "=========================================="
echo ""

if command -v kubectl &> /dev/null; then
  KUBECTL_VERSION=$(kubectl version --client -o json 2>/dev/null | grep gitVersion | awk -F'"' '{print $4}')
  echo "✅ kubectl 이미 설치됨: $KUBECTL_VERSION"
else
  echo "📥 최신 kubectl 버전 확인 중..."

  if [ "$MACHINE" = "Mac" ]; then
    if command -v brew &> /dev/null; then
      echo "✅ Homebrew로 kubectl 설치 중..."
      brew install kubectl
    else
      echo "❌ Homebrew가 설치되어 있지 않습니다."
      exit 1
    fi
  elif [ "$MACHINE" = "Linux" ]; then
    # 최신 stable 버전 자동 감지 (실패 시 fallback 사용)
    KUBECTL_VERSION=$(curl -L -s --connect-timeout 10 https://dl.k8s.io/release/stable.txt)
    if [ -z "$KUBECTL_VERSION" ] || [[ ! "$KUBECTL_VERSION" =~ ^v ]]; then
      echo "⚠️  kubectl 버전 확인 실패, fallback 버전 사용: $FALLBACK_KUBECTL_VERSION"
      KUBECTL_VERSION="$FALLBACK_KUBECTL_VERSION"
    fi
    echo "📥 kubectl $KUBECTL_VERSION 다운로드 중..."

    cd /tmp
    if ! curl -LO --fail "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/${ARCH_SUFFIX}/kubectl"; then
      echo "❌ kubectl 다운로드 실패"
      echo "   수동 설치: https://kubernetes.io/docs/tasks/tools/install-kubectl-linux/"
      exit 1
    fi
    curl -LO --fail "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/${ARCH_SUFFIX}/kubectl.sha256"

    # 체크섬 검증
    echo "🔍 체크섬 검증 중..."
    if ! echo "$(cat kubectl.sha256)  kubectl" | sha256sum --check; then
      echo "❌ 체크섬 검증 실패"
      rm -f kubectl kubectl.sha256
      exit 1
    fi

    # 설치
    sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
    rm kubectl kubectl.sha256

    echo "✅ kubectl 설치 완료: $(kubectl version --client -o json 2>/dev/null | grep gitVersion | awk -F'\"' '{print $4}' || echo $KUBECTL_VERSION)"
  fi
fi

echo ""

# ========================================
# 2. Helm 설치
# ========================================

echo "=========================================="
echo "📦 Helm 설치"
echo "=========================================="
echo ""

if command -v helm &> /dev/null; then
  HELM_VERSION=$(helm version --short)
  echo "✅ Helm 이미 설치됨: $HELM_VERSION"
else
  echo "📥 최신 Helm 버전 설치 중..."

  if [ "$MACHINE" = "Mac" ]; then
    if command -v brew &> /dev/null; then
      echo "✅ Homebrew로 Helm 설치 중..."
      brew install helm
    else
      echo "❌ Homebrew가 설치되어 있지 않습니다."
      exit 1
    fi
  elif [ "$MACHINE" = "Linux" ]; then
    # 공식 설치 스크립트 (Helm 4). Mac 의 brew helm 과 같은 메이저 버전을 쓴다.
    # get-helm-3 은 v3 를 설치해서 Mac(v4)과 버전이 갈렸다.
    # 파일로 받아 실행해야 다운로드 실패가 설치 실패로 잡힌다 (`curl | bash` 는 빈 입력으로 성공).
    echo "📥 Helm 공식 설치 스크립트 실행 중..."
    if ! run_remote https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-4 bash {}; then
      echo "❌ Helm 설치 실패"
      echo "   수동 설치: https://helm.sh/docs/intro/install/"
      exit 1
    fi

    echo "✅ Helm 설치 완료: $(helm version --short)"
  fi
fi

echo ""

# ========================================
# 3. kubectx + kubens 설치 (선택)
# ========================================

echo "=========================================="
echo "📦 kubectx + kubens 설치 (선택사항)"
echo "=========================================="
echo ""

if command -v kubectx &> /dev/null && command -v kubens &> /dev/null; then
  echo "✅ kubectx + kubens 이미 설치됨"
else
  if ask "kubectx + kubens를 설치하시겠습니까?" Y; then
    if [ "$MACHINE" = "Mac" ]; then
      if command -v brew &> /dev/null; then
        echo "✅ Homebrew로 kubectx + kubens 설치 중..."
        brew install kubectx
      fi
    elif [ "$MACHINE" = "Linux" ]; then
      echo "📥 kubectx + kubens 다운로드 중..."

      # 임시 파일로 받은 뒤 설치한다. -f 없이 /usr/local/bin 에 바로 받으면
      # 404 페이지가 실행 파일로 설치된다.
      for tool in kubectx kubens; do
        tool_tmp="$(mktemp)"
        fetch "https://raw.githubusercontent.com/ahmetb/kubectx/master/$tool" "$tool_tmp"
        sudo install -m 0755 "$tool_tmp" "/usr/local/bin/$tool"
        rm -f "$tool_tmp"
      done

      echo "✅ kubectx + kubens 설치 완료"
    fi

    echo ""
    echo "💡 Tip:"
    echo "   - kubectx: 컨텍스트 빠른 전환"
    echo "   - kubens: 네임스페이스 빠른 전환"
    echo "   - 자세한 사용법은 ~/dotfiles/kubectx/README.md 참고"
  fi
fi

echo ""

# ========================================
# 4. k9s 설치 (터미널 Kubernetes UI)
# ========================================

echo "=========================================="
echo "📦 k9s 설치 (Kubernetes 터미널 UI)"
echo "=========================================="
echo ""

if command -v k9s &> /dev/null; then
  echo "✅ k9s 이미 설치됨: $(k9s version -s 2>/dev/null | head -n 1 || echo installed)"
else
  echo "📥 k9s 설치 중..."
  if [ "$MACHINE" = "Mac" ]; then
    if command -v brew &> /dev/null; then
      brew install k9s
    fi
  elif [ "$MACHINE" = "Linux" ]; then
    ARCH=$(uname -m)
    case $ARCH in
      x86_64) K9S_ARCH="amd64" ;;
      aarch64|arm64) K9S_ARCH="arm64" ;;
      *) K9S_ARCH="amd64" ;;
    esac
    K9S_VERSION=$(curl -s --connect-timeout 10 https://api.github.com/repos/derailed/k9s/releases/latest | grep '"tag_name"' | sed -E 's/.*"(v[^"]+)".*/\1/')
    [ -z "$K9S_VERSION" ] && K9S_VERSION="v0.50.18"
    tmp_dir=$(mktemp -d)
    if curl -fsSL "https://github.com/derailed/k9s/releases/download/${K9S_VERSION}/k9s_Linux_${K9S_ARCH}.tar.gz" -o "$tmp_dir/k9s.tar.gz"; then
      tar -xzf "$tmp_dir/k9s.tar.gz" -C "$tmp_dir"
      sudo install -m 0755 "$tmp_dir/k9s" /usr/local/bin/k9s
      echo "✅ k9s 설치 완료: $K9S_VERSION"
    else
      echo "⚠️  k9s 다운로드 실패, 수동 설치가 필요합니다."
    fi
    rm -rf "$tmp_dir"
  fi
fi

echo ""

# ========================================
# 5. stern 설치 (다중 Pod 로그 tail)
# ========================================

echo "=========================================="
echo "📦 stern 설치 (다중 Pod 로그 tail)"
echo "=========================================="
echo ""

if command -v stern &> /dev/null; then
  echo "✅ stern 이미 설치됨"
else
  echo "📥 stern 설치 중..."
  if [ "$MACHINE" = "Mac" ]; then
    if command -v brew &> /dev/null; then
      brew install stern
    fi
  elif [ "$MACHINE" = "Linux" ]; then
    ARCH=$(uname -m)
    case $ARCH in
      x86_64) STERN_ARCH="amd64" ;;
      aarch64|arm64) STERN_ARCH="arm64" ;;
      *) STERN_ARCH="amd64" ;;
    esac
    STERN_VERSION=$(curl -s --connect-timeout 10 https://api.github.com/repos/stern/stern/releases/latest | grep '"tag_name"' | sed -E 's/.*"v([^"]+)".*/\1/')
    [ -z "$STERN_VERSION" ] && STERN_VERSION="1.34.0"
    tmp_dir=$(mktemp -d)
    if curl -fsSL "https://github.com/stern/stern/releases/download/v${STERN_VERSION}/stern_${STERN_VERSION}_linux_${STERN_ARCH}.tar.gz" -o "$tmp_dir/stern.tar.gz"; then
      tar -xzf "$tmp_dir/stern.tar.gz" -C "$tmp_dir"
      sudo install -m 0755 "$tmp_dir/stern" /usr/local/bin/stern
      echo "✅ stern 설치 완료: v$STERN_VERSION"
    else
      echo "⚠️  stern 다운로드 실패, 수동 설치가 필요합니다."
    fi
    rm -rf "$tmp_dir"
  fi
fi

# ========================================
# 6. kustomize 설치 (K8s 매니페스트 합성)
# ========================================

echo ""
echo "=========================================="
echo "📦 kustomize 설치 (매니페스트 합성)"
echo "=========================================="

if command -v kustomize &> /dev/null; then
  echo "✅ kustomize 이미 설치됨: $(kustomize version | head -n 1)"
else
  echo "📥 kustomize 설치 중..."
  if [ "$MACHINE" = "Mac" ]; then
    if command -v brew &> /dev/null; then
      brew install kustomize
    fi
  elif [ "$MACHINE" = "Linux" ]; then
    # 공식 install_kustomize.sh 사용 (helm의 get_helm.sh와 동일한 패턴)
    tmp_dir=$(mktemp -d)
    # 설치 스크립트가 현재 디렉토리에 바이너리를 받으므로 임시 디렉토리에서 실행한다
    if (cd "$tmp_dir" && run_remote https://raw.githubusercontent.com/kubernetes-sigs/kustomize/master/hack/install_kustomize.sh bash {}); then
      sudo install -m 0755 "$tmp_dir/kustomize" /usr/local/bin/kustomize
      echo "✅ kustomize 설치 완료"
    else
      echo "⚠️  kustomize 다운로드 실패, 수동 설치가 필요합니다."
    fi
    rm -rf "$tmp_dir"
  fi
fi

# ========================================
# 7. krew 설치 (kubectl 플러그인 매니저) + 핵심 플러그인
# ========================================

echo ""
echo "=========================================="
echo "📦 krew 설치 (kubectl 플러그인 매니저)"
echo "=========================================="

if command -v kubectl &> /dev/null && kubectl krew version &> /dev/null; then
  echo "✅ krew 이미 설치됨"
else
  echo "📥 krew 설치 중..."
  tmp_dir=$(mktemp -d)
  if (
    cd "$tmp_dir" && \
    OS_LOWER="$(uname | tr '[:upper:]' '[:lower:]')" && \
    KREW_ARCH="$(uname -m | sed -e 's/x86_64/amd64/' -e 's/\(arm\)\(64\)\?.*/\1\2/' -e 's/aarch64$/arm64/')" && \
    KREW="krew-${OS_LOWER}_${KREW_ARCH}" && \
    curl -fsSLO "https://github.com/kubernetes-sigs/krew/releases/latest/download/${KREW}.tar.gz" && \
    tar zxf "${KREW}.tar.gz" && \
    "./${KREW}" install krew
  ); then
    echo "✅ krew 설치 완료"
    echo "ℹ️  PATH 설정: ~/.zshrc에 export PATH=\"\${KREW_ROOT:-\$HOME/.krew}/bin:\$PATH\" 추가 필요"
    echo "   (zsh 모듈 install.sh가 자동으로 처리합니다)"

    # 핵심 플러그인 자동 설치 (PATH 설정 후 동작하므로 직접 호출)
    KREW_BIN="$HOME/.krew/bin/kubectl-krew"
    if [ -x "$KREW_BIN" ]; then
      echo "📥 핵심 플러그인 설치 중 (tree, neat, who-can)..."
      "$KREW_BIN" install tree neat who-can 2>&1 | grep -E "Installed plugin|already installed" || true
    fi
  else
    echo "⚠️  krew 설치 실패"
  fi
  rm -rf "$tmp_dir"
fi

# ========================================
# 8. argocd CLI 설치 (GitOps)
# ========================================

echo ""
echo "=========================================="
echo "📦 argocd CLI 설치 (GitOps)"
echo "=========================================="

if command -v argocd &> /dev/null; then
  echo "✅ argocd 이미 설치됨: $(argocd version --client --short 2>/dev/null || echo 'installed')"
else
  echo "📥 argocd 설치 중..."
  if [ "$MACHINE" = "Mac" ]; then
    if command -v brew &> /dev/null; then
      brew install argocd
    fi
  elif [ "$MACHINE" = "Linux" ]; then
    case "$(uname -m)" in
      x86_64) ARGO_ARCH="amd64" ;;
      aarch64|arm64) ARGO_ARCH="arm64" ;;
      *) ARGO_ARCH="amd64" ;;
    esac
    ARGO_VERSION=$(curl -s --connect-timeout 10 https://api.github.com/repos/argoproj/argo-cd/releases/latest | grep '"tag_name"' | sed -E 's/.*"(v[^"]+)".*/\1/')
    [ -z "$ARGO_VERSION" ] && ARGO_VERSION="v3.3.9"
    if sudo curl -fsSL "https://github.com/argoproj/argo-cd/releases/download/${ARGO_VERSION}/argocd-linux-${ARGO_ARCH}" -o /usr/local/bin/argocd; then
      sudo chmod +x /usr/local/bin/argocd
      echo "✅ argocd 설치 완료: $ARGO_VERSION"
    else
      echo "⚠️  argocd 다운로드 실패"
    fi
  fi
fi

echo ""
echo "=========================================="
echo "✅ Kubernetes 도구 설치 완료!"
echo "=========================================="
echo ""
echo "📚 설치된 도구:"
command -v kubectl &> /dev/null && echo "   - kubectl: $(kubectl version --client -o json 2>/dev/null | grep gitVersion | awk -F'"' '{print $4}')"
command -v helm &> /dev/null && echo "   - helm: $(helm version --short)"
command -v kubectx &> /dev/null && echo "   - kubectx: $(kubectx --version 2>/dev/null || echo 'installed')"
command -v kubens &> /dev/null && echo "   - kubens: $(kubens --version 2>/dev/null || echo 'installed')"
command -v k9s &> /dev/null && echo "   - k9s: installed"
command -v stern &> /dev/null && echo "   - stern: installed"
command -v kustomize &> /dev/null && echo "   - kustomize: $(kustomize version | head -n 1)"
[ -x "$HOME/.krew/bin/kubectl-krew" ] && echo "   - krew: $("$HOME"/.krew/bin/kubectl-krew version 2>/dev/null | grep GitTag | awk '{print $2}' || echo 'installed')"
command -v argocd &> /dev/null && echo "   - argocd: $(argocd version --client --short 2>/dev/null || echo 'installed')"
echo ""
echo "🧪 테스트:"
echo "   kubectl version --client"
echo "   helm version"
echo ""
echo "💡 다음 단계:"
echo "   - kubectl 설정: ~/dotfiles/kubectl/install.sh"
echo "   - kubectx 설정: ~/dotfiles/kubectx/install.sh"
echo ""
