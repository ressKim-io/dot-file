#!/bin/bash
#
# 로컬 LLM 비서 (ollama + aider) 설치/설정.
# 멱등(idempotent): 여러 번 돌려도 안전하다. 세션이 끊겨도 다시 실행하면 이어서 진행된다.
#
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
. "$SCRIPT_DIR/../lib/common.sh" || { echo "❌ lib/common.sh 를 찾을 수 없습니다. 레포 전체를 clone 해서 실행하세요." >&2; exit 1; }
MARKER="# 로컬 LLM 비서 (ollama + aider) 환경"

# --- 쉘 감지: passwd 의 로그인 셸 기준 ($SHELL 은 chsh 직후에도 같은 세션에선 bash 다) ---
CURRENT_SHELL="$(login_shell)"
case "$CURRENT_SHELL" in
  zsh|bash) RC_FILE="$(login_shell_rc)" ;;
  *)
    echo "❌ 지원하지 않는 쉘: $CURRENT_SHELL (zsh/bash 만 지원)"
    exit 1
    ;;
esac

echo "=========================================="
echo "🤖 로컬 LLM 비서 설치  (쉘: $CURRENT_SHELL)"
echo "=========================================="

# --- 1) 의존 도구 확인 ---
command -v ollama >/dev/null 2>&1 || { echo "❌ ollama 가 없습니다. 먼저 설치하세요."; exit 1; }
command -v aider  >/dev/null 2>&1 || echo "⚠️  aider 가 없습니다 (uv tool install aider-chat). 모델 설정은 계속 진행합니다."

# ollama 서버 응답 확인
if ! curl -sf "http://127.0.0.1:11434/api/version" >/dev/null 2>&1; then
  echo "⚠️  ollama 서버(11434) 응답 없음. systemctl --user start ollama 후 다시 시도하세요."
fi

# --- 2) 커스텀 모델 빌드 (멱등) ---
echo ""
echo "▶ 모델 빌드..."
bash "$SCRIPT_DIR/build-models.sh"

# --- 3) aider 설정 복사 (백업 동반) ---
echo ""
echo "▶ aider 설정 설치..."
mkdir -p "$HOME/.aider"
backup_copy() {  # $1=src  $2=dst
  if [ -f "$2" ] && ! cmp -s "$1" "$2"; then
    backup_file "$2" >/dev/null
    echo "  💾 기존 $2 백업"
  fi
  cp "$1" "$2"
  echo "  ✅ $2"
}
backup_copy "$SCRIPT_DIR/aider/.aider.conf.yml"           "$HOME/.aider.conf.yml"
backup_copy "$SCRIPT_DIR/aider/.aider.model.settings.yml" "$HOME/.aider.model.settings.yml"
backup_copy "$SCRIPT_DIR/CONVENTIONS.md"                  "$HOME/.aider/CONVENTIONS.md"

# --- 4) zshrc 블록 추가 (멱등) ---
echo ""
echo "▶ $RC_FILE 설정..."
if grep -qF "$MARKER" "$RC_FILE" 2>/dev/null; then
  echo "  ⏩ 이미 설정되어 있음 (건너뜀)"
else
  if [ -f "$RC_FILE" ]; then
    backup_file "$RC_FILE" >/dev/null
  fi
  cat >> "$RC_FILE" << EOF

# ========================================
# 로컬 LLM 비서 (ollama + aider)
# ========================================
if [ -f "$SCRIPT_DIR/ai-aliases.sh" ]; then
  source "$SCRIPT_DIR/ai-aliases.sh"
fi
# ========================================
EOF
  echo "  ✅ 블록 추가 (ai-aliases.sh source)"
fi

echo ""
echo "=========================================="
echo "✅ 설치 완료!"
echo "=========================================="
echo "🔄 적용:  source $RC_FILE"
echo "🧪 테스트:"
echo "   assist \"Go에서 context 취소 패턴 알려줘\"   # 일반 지식 비서"
echo "   cd <코드디렉터리> && aider                   # 코드 구현 (coder 모델)"
echo "🔧 튜닝:  PROFILE.md / CONVENTIONS.md 수정 후  assist-rebuild"
