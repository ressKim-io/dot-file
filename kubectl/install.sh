#!/bin/bash

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
. "$SCRIPT_DIR/../lib/common.sh" || { echo "❌ lib/common.sh 를 찾을 수 없습니다. 레포 전체를 clone 해서 실행하세요." >&2; exit 1; }

echo "=========================================="
echo "🚀 kubectl 생산성 설정 시작"
echo "=========================================="
echo ""

# 쉘 감지: passwd 의 로그인 셸 기준 ($SHELL 은 chsh 직후에도 같은 세션에선 bash 다)
SHELL_TYPE="$(login_shell)"
RC_FILE="$(login_shell_rc)"

case "$SHELL_TYPE" in
  zsh|bash) ;;
  *)
    echo "❌ 지원하지 않는 쉘입니다."
    echo "   지원 쉘: zsh, bash"
    echo "   현재 로그인 쉘: $SHELL_TYPE"
    exit 1
    ;;
esac

echo "✅ 감지된 쉘: $SHELL_TYPE"
echo "✅ 설정 파일: $RC_FILE"
echo ""

# kubectl 설치 확인
if ! command -v kubectl &> /dev/null; then
  echo "❌ kubectl이 설치되어 있지 않습니다."
  echo ""
  echo "설치: prerequisites/install-k8s-tools.sh"
  echo "  또는 https://kubernetes.io/docs/tasks/tools/"
  exit 1
fi

echo "✅ kubectl 확인 완료"
echo ""

# zsh: 레포 zsh/.zshrc 가 kubectl 자동완성과 alias 를 이미 갖고 있다.
# 예전에는 여기서 같은 블록을 또 넣었는데, .zshrc 의 "kubectl completion" 을 보고
# "덮어쓰시겠습니까? (y/N)" → 기본값이면 exit 1 로 끝나 설치 체인이 멈췄고,
# y 를 고르면 자동완성을 두 번 로드하는 중복 블록이 생겼다.
if [ "$SHELL_TYPE" = "zsh" ]; then
  echo "✅ zsh: kubectl 자동완성·alias 는 레포 zsh/.zshrc 에 포함되어 있어 추가할 것이 없습니다."
  echo "   새 셸에서 확인: k get pods"
  exit 0
fi

# ---------- 이하 bash ----------

# bash-completion 확인
if ! dpkg -l 2>/dev/null | grep -q bash-completion && ! rpm -q bash-completion &> /dev/null; then
  echo "📦 bash-completion이 필요합니다."
  echo ""
  if ask "bash-completion을 설치하시겠습니까?" Y; then
    if command -v apt-get &> /dev/null; then
      sudo apt-get update && sudo apt-get install -y bash-completion
    elif command -v yum &> /dev/null; then
      sudo yum install -y bash-completion
    else
      echo "❌ 패키지 매니저를 찾을 수 없습니다."
      echo "   수동으로 bash-completion을 설치해주세요."
      exit 1
    fi
  else
    echo "⚠️  bash-completion 없이는 자동완성이 작동하지 않을 수 있습니다."
  fi
fi
echo "✅ bash-completion 확인 완료"
echo ""

# 이미 설정되어 있으면 아무것도 하지 않는다 (멱등)
if grep -q "# kubectl 생산성 설정" "$RC_FILE" 2>/dev/null; then
  echo "✅ 이미 $RC_FILE 에 kubectl 설정이 있습니다."
  exit 0
fi

# 백업
if [ -f "$RC_FILE" ]; then
  BACKUP_FILE="$(backup_file "$RC_FILE")"
  echo "💾 백업 완료: $BACKUP_FILE"
  echo ""
fi

# 설정 추가
echo "📝 설정 파일에 추가 중..."
cat >> "$RC_FILE" << 'EOF'

# ========================================
# kubectl 생산성 설정
# ========================================

# kubectl 자동완성
source <(kubectl completion bash)

# kubectl alias
alias k=kubectl
complete -F __start_kubectl k

# 확장 alias
alias kg='kubectl get'
alias kd='kubectl describe'
alias kl='kubectl logs'
alias kex='kubectl exec -it'
alias kgp='kubectl get pods'
alias kgpa='kubectl get pods --all-namespaces'
alias kgs='kubectl get svc'
alias kgd='kubectl get deploy'
alias kdel='kubectl delete'

# ========================================
EOF

echo ""
echo "=========================================="
echo "✅ 설치 완료!"
echo "=========================================="
echo ""
echo "🔄 다음 명령어로 적용:"
echo "   source $RC_FILE"
echo ""
echo "🧪 테스트:"
echo "   k version"
echo "   k get p[Tab]  # 자동완성 확인"
echo ""
