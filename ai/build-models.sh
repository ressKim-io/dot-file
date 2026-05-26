#!/bin/bash
#
# 커스텀 ollama 모델(assist, coder) 빌드/재빌드.
# PROFILE.md 또는 CONVENTIONS.md, Modelfile 을 수정한 뒤 다시 실행하면
# 비서가 최신 선호를 반영해 "업그레이드"된다.
#
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
OLLAMA_BIN="$(command -v ollama || echo "$HOME/.local/bin/ollama")"

TMPL="$SCRIPT_DIR/modelfiles/assist.Modelfile.tmpl"
PROFILE="$SCRIPT_DIR/PROFILE.md"
ASSIST_OUT="$SCRIPT_DIR/modelfiles/assist.Modelfile"
CODER_MF="$SCRIPT_DIR/modelfiles/coder.Modelfile"

echo "=========================================="
echo "🔧 로컬 비서 모델 빌드"
echo "=========================================="

# 베이스 모델 확인
for base in qwen2.5:7b qwen2.5-coder:7b; do
  if ! "$OLLAMA_BIN" list | awk '{print $1}' | grep -qx "$base"; then
    echo "⚠️  베이스 모델 $base 이(가) 없습니다. 먼저 받습니다..."
    "$OLLAMA_BIN" pull "$base"
  fi
done

# 1) assist: 템플릿의 {{PROFILE}} 자리에 PROFILE.md 를 끼워 넣어 Modelfile 생성
echo "📝 PROFILE.md 를 주입해 assist.Modelfile 생성..."
# <<<PROFILE>>> 자리에 PROFILE.md 를 끼워 넣되, HTML 주석(<!-- -->)은 제외해 SYSTEM 프롬프트를 깔끔히 유지
awk -v pf="$PROFILE" '
  /<<<PROFILE>>>/ {
    incomment = 0
    while ((getline line < pf) > 0) {
      if (line ~ /<!--/) incomment = 1
      else if (incomment && line ~ /-->/) { incomment = 0; continue }
      if (!incomment) print line
    }
    next
  }
  { print }
' "$TMPL" > "$ASSIST_OUT"

echo "🛠  assist 모델 생성..."
"$OLLAMA_BIN" create assist -f "$ASSIST_OUT"

# 2) coder: aider 전용 (컨텍스트 확장)
echo "🛠  coder 모델 생성..."
"$OLLAMA_BIN" create coder -f "$CODER_MF"

echo ""
echo "✅ 완료. 현재 모델 목록:"
"$OLLAMA_BIN" list
echo ""
echo "🧪 테스트: ollama run assist \"Go에서 context 취소 패턴 알려줘\""
