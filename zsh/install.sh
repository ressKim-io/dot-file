#!/bin/bash

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
. "$SCRIPT_DIR/../lib/common.sh" || { echo "❌ lib/common.sh 를 찾을 수 없습니다. 레포 전체를 clone 해서 실행하세요." >&2; exit 1; }

REPO_ZSHRC="$SCRIPT_DIR/.zshrc"
ZSHRC="$HOME/.zshrc"
BLOCK_BEGIN="# >>> dot-file >>>"
BLOCK_END="# <<< dot-file <<<"

echo "=========================================="
echo "🚀 Zsh + Oh-My-Zsh 설치 시작"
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

# ========================================
# 1. Zsh 설치
# ========================================

if command -v zsh &> /dev/null; then
  echo "✅ Zsh 이미 설치됨: $(zsh --version | cut -d' ' -f2)"
else
  echo "📦 Zsh 설치 중..."

  if [ "$MACHINE" = "Linux" ]; then
    if command -v apt-get &> /dev/null; then
      sudo apt-get update
      sudo apt-get install -y zsh
    elif command -v dnf &> /dev/null; then
      sudo dnf install -y zsh
    elif command -v yum &> /dev/null; then
      sudo yum install -y zsh
    elif command -v pacman &> /dev/null; then
      sudo pacman -S --noconfirm zsh
    else
      echo "❌ 지원하지 않는 패키지 매니저입니다."
      echo "   수동으로 zsh를 설치해주세요."
      exit 1
    fi
  elif [ "$MACHINE" = "Mac" ]; then
    if command -v brew &> /dev/null; then
      brew install zsh
    else
      echo "⚠️  Mac에서는 zsh가 기본 설치되어 있습니다."
    fi
  fi

  echo "✅ Zsh 설치 완료"
fi

echo ""

# ========================================
# 2. ~/.zshrc 관리 블록
# ========================================
# ~/.zshrc 는 이 머신의 파일이다. 레포 설정은 맨 위 관리 블록 하나가 source 한다.
#  - 레포의 zsh/.zshrc 를 고치면 새 셸부터 바로 반영된다 (nvim 심볼릭 링크와 같은 방식)
#  - 머신별 설정, 다른 모듈이나 도구(rustup, Antigravity 등)가 추가한 줄은 블록 아래에
#    남고, 이 스크립트를 다시 실행해도 지워지지 않는다
# 예전에는 ~/.zshrc 를 통째로 복사해 덮어써서, 재실행할 때마다 그런 줄이 백업으로 밀려났다.

managed_block() {
  cat <<EOF
$BLOCK_BEGIN (zsh/install.sh 가 관리 - 이 블록은 직접 고치지 마세요)
# 레포의 zsh/.zshrc 를 불러온다. 이 머신에서만 쓰는 설정은 블록 아래에 적는다.
[ -f "$REPO_ZSHRC" ] && source "$REPO_ZSHRC"
$BLOCK_END
EOF
}

# 레포 zsh/.zshrc 의 현재 내용 + git 기록에 있는 모든 버전의 줄
known_repo_lines() {
  cat "$REPO_ZSHRC"
  if git -C "$SCRIPT_DIR" rev-parse --git-dir >/dev/null 2>&1; then
    git -C "$SCRIPT_DIR" log --format=%H -- .zshrc 2>/dev/null | while read -r rev; do
      git -C "$SCRIPT_DIR" show "$rev:./.zshrc" 2>/dev/null
    done
  fi
}

ensure_zshrc() {
  local tmp block_file backup extra

  if [ ! -f "$ZSHRC" ]; then
    managed_block > "$ZSHRC"
    echo "📝 ~/.zshrc 생성: 레포 zsh/.zshrc 를 source"
    return 0
  fi

  if grep -qF "$BLOCK_BEGIN" "$ZSHRC"; then
    # 블록이 이미 있으면 블록 안만 최신 내용으로 바꾼다 (레포 경로가 바뀐 경우 등)
    block_file="$(mktemp)"
    tmp="$(mktemp)"
    managed_block > "$block_file"
    awk -v begin="$BLOCK_BEGIN" -v end="$BLOCK_END" -v bf="$block_file" '
      index($0, begin) == 1 { while ((getline line < bf) > 0) print line; skip = 1; next }
      skip && index($0, end) == 1 { skip = 0; next }
      !skip { print }
    ' "$ZSHRC" > "$tmp"
    rm -f "$block_file"
    if cmp -s "$tmp" "$ZSHRC"; then
      rm -f "$tmp"
      echo "✅ ~/.zshrc 관리 블록이 이미 최신입니다."
    else
      backup="$(backup_file "$ZSHRC")"
      cat "$tmp" > "$ZSHRC"
      rm -f "$tmp"
      echo "💾 기존 ~/.zshrc 백업: $backup"
      echo "📝 ~/.zshrc 관리 블록 갱신 (블록 밖의 내용은 그대로)"
    fi
    return 0
  fi

  backup="$(backup_file "$ZSHRC")"
  echo "💾 기존 ~/.zshrc 백업: $backup"

  if grep -q 'oh-my-zsh\.sh' "$ZSHRC"; then
    # 예전 방식(레포 .zshrc 전체 사본) 또는 Oh-My-Zsh 템플릿.
    # 블록만 앞에 붙이면 Oh-My-Zsh 와 설정이 두 번 로드되므로 블록으로 교체한다.
    managed_block > "$ZSHRC"
    echo "📝 ~/.zshrc 를 관리 블록 구조로 바꿨습니다."
    # 현재 레포 파일만이 아니라 git 기록의 모든 버전과 비교한다. 현재 버전만 보면 일부러
    # 지운 줄(예: 예전의 export TERM=xterm-256color)까지 "옮길 줄"로 나와, 옮기면 고친 문제가 되살아난다.
    extra="$(grep -vxF -f <(known_repo_lines) "$backup" | grep -v '^[[:space:]]*$' | grep -v '^[[:space:]]*#' || true)"
    if [ -n "$extra" ]; then
      echo ""
      echo "⚠️  백업에 레포 zsh/.zshrc 에 없는 줄이 있습니다."
      echo "   이 머신에 필요한 것만 ~/.zshrc 의 관리 블록 아래로 옮기세요 (전체 맥락은 백업 파일에서):"
      echo "$extra" | sed 's/^/     /'
      echo ""
    fi
  else
    # 직접 만든 ~/.zshrc: 내용은 그대로 두고 맨 위에 블록만 추가한다
    { managed_block; echo ""; cat "$backup"; } > "$ZSHRC"
    echo "📝 ~/.zshrc 맨 위에 관리 블록을 추가했습니다 (기존 내용은 블록 아래에 그대로)."
  fi
}

ensure_zshrc
echo ""

# ========================================
# 3. Oh-My-Zsh 설치
# ========================================

SKIP_OMZ=false
if [ -d "$HOME/.oh-my-zsh" ]; then
  echo "✅ Oh-My-Zsh 이미 설치됨"
  if ask "Oh-My-Zsh를 재설치하시겠습니까?" N; then
    echo "🗑️  기존 Oh-My-Zsh 제거 중..."
    rm -rf "$HOME/.oh-my-zsh"
  else
    echo "⏭️  Oh-My-Zsh 설치 건너뛰기"
    SKIP_OMZ=true
  fi
fi

if [ "$SKIP_OMZ" != "true" ]; then
  echo "📦 Oh-My-Zsh 설치 중..."
  echo ""
  # KEEP_ZSHRC=yes: 설치기가 ~/.zshrc 를 자기 템플릿으로 바꾸지 않게 한다 (관리 블록 유지)
  # RUNZSH=no CHSH=no: 설치 후 zsh 실행·기본 셸 변경은 이 스크립트가 따로 한다
  # ZSH: 설치기는 $ZSH 가 export 돼 있으면 그 경로에 설치한다. zsh 세션에서 이 스크립트를
  #      돌리면 이미 있는 경로를 가리킬 수 있으므로, 위에서 확인한 경로로 고정한다.
  run_remote https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh \
    env ZSH="$HOME/.oh-my-zsh" RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh {}
  echo ""
  echo "✅ Oh-My-Zsh 설치 완료"
fi

echo ""

# ========================================
# 4. 추가 도구 설치 (선택)
# ========================================

echo "=========================================="
echo "📦 추가 도구 설치 (선택사항)"
echo "=========================================="
echo ""

# zsh-syntax-highlighting (레포 .zshrc 가 설치 위치를 찾아 자동으로 불러온다)
if [ "$MACHINE" = "Mac" ]; then
  if ! brew list zsh-syntax-highlighting &> /dev/null; then
    if ask "zsh-syntax-highlighting을 설치하시겠습니까?" Y; then
      brew install zsh-syntax-highlighting
      echo "✅ zsh-syntax-highlighting 설치 완료"
    fi
  else
    echo "✅ zsh-syntax-highlighting 이미 설치됨"
  fi
fi

if [ "$MACHINE" = "Linux" ]; then
  ZSH_SYNTAX_DIR="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/zsh-syntax-highlighting"

  if [ ! -d "$ZSH_SYNTAX_DIR" ]; then
    if ask "zsh-syntax-highlighting을 설치하시겠습니까?" Y; then
      git clone https://github.com/zsh-users/zsh-syntax-highlighting.git "$ZSH_SYNTAX_DIR"
      echo "✅ zsh-syntax-highlighting 설치 완료"
    fi
  else
    echo "✅ zsh-syntax-highlighting 이미 설치됨"
  fi
fi

echo ""

# ========================================
# 5. 기본 쉘 변경
# ========================================
# 판별은 passwd DB 기준 (login_shell). $SHELL 은 chsh 후에도 같은 세션에선 옛 값이다.

ZSH_PATH="$(command -v zsh)"

echo "=========================================="
echo "🔧 기본 쉘 설정"
echo "=========================================="
echo ""
echo "현재 로그인 쉘: $(login_shell)"
echo "Zsh 경로: $ZSH_PATH"
echo ""

if [ "$(login_shell)" != "zsh" ]; then
  if ask "기본 쉘을 zsh로 변경하시겠습니까?" Y; then
    # /etc/shells에 zsh 경로 추가 (없는 경우)
    if ! grep -qx "$ZSH_PATH" /etc/shells; then
      echo "📝 /etc/shells에 zsh 경로 추가 중..."
      echo "$ZSH_PATH" | sudo tee -a /etc/shells > /dev/null
    fi

    # 일반 사용자의 chsh 는 PAM 이 비밀번호를 따로 묻는다. sudo 로 대상 사용자를 지정하면
    # sudo 인증 하나로 끝나고, 터미널 없는 자동 설치에서도 멈추지 않는다.
    sudo chsh -s "$ZSH_PATH" "$(id -un)"
    echo "✅ 기본 쉘이 zsh로 변경되었습니다 (다음 로그인부터 적용)."
  fi
else
  echo "✅ 이미 zsh가 기본 쉘입니다."
fi

echo ""
echo "=========================================="
echo "✅ 설치 완료!"
echo "=========================================="
echo ""
echo "📚 구성:"
echo "   - ~/.zshrc 관리 블록 → $REPO_ZSHRC"
echo "   - 레포 zsh/.zshrc 를 고치면 새 셸부터 바로 반영됩니다 (재설치 불필요)"
echo "   - 이 머신에서만 쓰는 설정은 ~/.zshrc 의 관리 블록 아래에 적으세요"
echo ""
echo "🔄 지금 바로 적용: exec zsh"
echo ""
