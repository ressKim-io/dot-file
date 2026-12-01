#!/bin/bash

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
. "$SCRIPT_DIR/../lib/common.sh" || { echo "❌ lib/common.sh 를 찾을 수 없습니다. 레포 전체를 clone 해서 실행하세요." >&2; exit 1; }

echo "=========================================="
echo "☁️  AWS CLI 생산성 설정 시작"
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

# AWS CLI 설치 확인 (바이너리 설치는 prerequisites 가 담당한다)
if ! command -v aws &> /dev/null; then
  echo "⚠️  AWS CLI가 설치되어 있지 않습니다."
  echo ""
  echo "AWS CLI v2 설치:"
  echo "  $(cd "$SCRIPT_DIR/.." && pwd)/prerequisites/install-devops-tools.sh"
  echo "  (또는 https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html)"
  echo ""
  if ! ask "AWS CLI 없이 설정만 진행하시겠습니까?" Y; then
    echo "❌ 설치 취소"
    exit 1
  fi
else
  AWS_VERSION=$(aws --version 2>&1 | cut -d' ' -f1)
  echo "✅ AWS CLI 확인 완료: $AWS_VERSION"
fi

echo ""

# aws-aliases.sh 경로 설정
AWS_ALIASES_FILE="$SCRIPT_DIR/aws-aliases.sh"

if [ ! -f "$AWS_ALIASES_FILE" ]; then
  echo "❌ aws-aliases.sh 파일을 찾을 수 없습니다."
  echo "   경로: $AWS_ALIASES_FILE"
  exit 1
fi

echo "✅ AWS aliases 파일 확인: $AWS_ALIASES_FILE"
echo ""

# 이미 설정되어 있으면 아무것도 하지 않는다 (멱등).
# 예전에는 "덮어쓰시겠습니까? (y/N)" 의 기본값이 exit 1 이라 재실행·자동 설치가 실패로 끝났다.
if grep -q "AWS CLI 생산성 설정" "$RC_FILE" 2>/dev/null; then
  echo "✅ 이미 $RC_FILE 에 AWS CLI 설정이 있습니다."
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
cat >> "$RC_FILE" << EOF

# ========================================
# AWS CLI 생산성 설정
# ========================================
if [ -f "$AWS_ALIASES_FILE" ]; then
  source "$AWS_ALIASES_FILE"
fi
# ========================================
EOF

echo ""
echo "=========================================="
echo "✅ 설치 완료!"
echo "=========================================="
echo ""
echo "🔄 다음 명령어로 적용:"
echo "   exec $SHELL_TYPE"
echo ""
echo "🧪 테스트:"
echo "   awswho          # AWS 계정 확인"
echo "   ec2ls           # EC2 목록"
echo "   eip-unused      # 사용 안 하는 EIP"
echo ""
echo "📚 전체 명령어 목록:"
echo "   cat $AWS_ALIASES_FILE"
echo ""
