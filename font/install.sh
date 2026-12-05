#!/bin/bash
# ========================================
# 터미널 폰트 통일: JetBrainsMono Nerd Font Mono + D2Coding(한글)
# ========================================
# 폰트는 "화면을 그리는 쪽"에 있어야 쓰인다. 이 스크립트도 그쪽에서 실행한다.
#  - 맥:     Ghostty 가 그린다          → 맥에 설치 + Ghostty 설정
#  - WSL:    Windows Terminal 이 그린다 → Windows 에 설치 + WT 설정 (WSL 안에 설치하면 아무도 안 쓴다)
#  - Linux:  데스크톱이면 그 터미널이 그린다 → 설치 + Ghostty 설정
#  - SSH 로 접속했다면 접속한 쪽(클라이언트) 터미널이 그린다 → 서버에는 폰트가 필요 없다
#
# 예전에 통일이 실패한 이유 (2026-12 확인, 맥 + Windows/WSL):
#  1. prerequisites·nvim 설치기가 폰트 파일만 복사하고 터미널 설정은 바꾸지 않았다. 맥에 설치된
#     Nerd Font 를 쓰는 터미널이 없었는데, Ghostty 가 내장 "Symbols Nerd Font" 로 아이콘을 그려서
#     아무도 몰랐다.
#  2. 스크립트가 도는 머신에 설치했다. WSL 에는 233MB 가 ~/.local/share/fonts 에 들어갔지만
#     Windows Terminal 은 그 폰트를 못 쓰고, Windows 에는 폰트가 없었다.
#  3. releases/latest 를 받아서 설치한 날짜마다 버전이 달랐다 (맥 3.4.0, WSL 3.5.1, winget 3.3.0).
#  4. 한글 폰트를 지정하지 않아 OS 마다 다른 폴백 폰트로 그려졌다.

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
. "$SCRIPT_DIR/../lib/common.sh" || { echo "❌ lib/common.sh 를 찾을 수 없습니다. 레포 전체를 clone 해서 실행하세요." >&2; exit 1; }

# ---------- 폰트 정의 (바꿀 때는 여기와 ghostty.conf 만) ----------
# 패밀리 이름: Ghostty 설정(ghostty.conf), Windows Terminal font.face, 안내 문구가 모두 이 값을 쓴다.
# Mono 변형: 아이콘이 한 칸에 맞는다. nvim blink.cmp 의 nerd_font_variant = 'mono' 와 짝이다.
FONT_PRIMARY="JetBrainsMono Nerd Font Mono"
FONT_HANGUL="D2Coding"   # JetBrains Mono 에는 한글이 없다. 한글은 두 칸 폭으로 맞춰진 D2Coding 으로

# 버전 고정: latest 를 받으면 머신마다 버전이 달라진다. 올릴 때는 URL 과 SHA256 을 같이 바꾼다.
NERD_FONTS_VERSION="v3.5.1"
NERD_FONTS_URL="https://github.com/ryanoasis/nerd-fonts/releases/download/$NERD_FONTS_VERSION/JetBrainsMono.tar.xz"
NERD_FONTS_SHA256="04d5e8f903693f9dd13e16f867e994834e681eb3c72c0d337a770dcda09010cf"  # 릴리스의 SHA-256.txt 와 같다
# tar.xz(7MB)를 쓴다. 같은 내용의 zip 은 134MB 다. 안의 96개 중 Mono 변형 16개(굵기·기울임)만 설치한다.
NERD_FONTS_MEMBER_RE='^JetBrainsMonoNerdFontMono-[A-Za-z]+\.ttf$'

D2CODING_VERSION="1.4.0"
D2CODING_URL="https://github.com/naver/d2codingfont/releases/download/VER1.4.0/D2Coding-Ver1.4.0-20261003.zip"
D2CODING_SHA256="17e2da5e2879006eb725b87943f7988736ef8b6c9f8b84bc8e3bdbcb8dd46744"  # GitHub 릴리스 asset digest 와 같다

STAMP_ID="nerd-fonts-$NERD_FONTS_VERSION d2coding-$D2CODING_VERSION"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/dot-file"

GHOSTTY_CONF="$SCRIPT_DIR/ghostty.conf"
GHOSTTY_BEGIN="# >>> dot-file font >>>"
GHOSTTY_END="# <<< dot-file font <<<"

usage() {
  cat <<EOF
사용법: ./install.sh [옵션]
  (없음)    폰트 설치 + 터미널 설정 (화면을 그리는 쪽에서 실행)
  --test    확인용 글자 출력. SSH 로 접속한 셸에서는 접속한 쪽 터미널의 폰트를 확인하게 된다
  --clean   예전 설치기가 남긴 폰트를 묻지 않고 지운다
  --force   Linux 에서 화면이 없거나 SSH 접속이어도 이 머신에 설치한다
EOF
}

OPT_TEST=0
OPT_CLEAN=0
OPT_FORCE=0
for arg in "$@"; do
  case "$arg" in
    --test)  OPT_TEST=1 ;;
    --clean) OPT_CLEAN=1 ;;
    --force) OPT_FORCE=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "알 수 없는 옵션: $arg" >&2; usage >&2; exit 2 ;;
  esac
done

# ---------- 확인용 출력 ----------
# 터미널은 자기가 쓰는 폰트를 알려 주지 않는다. 특히 원격 셸에서는 눈으로 보는 것이 유일한 확인 방법이다.
# 아이콘은 UTF-8 바이트(8진수)로 적는다. bash 3.2 의 printf 는 \u 이스케이프를 모른다.
print_test() {
  echo "아래가 모두 제대로 보이면 이 화면을 그리는 터미널의 폰트가 맞습니다."
  echo "(SSH 로 접속했다면 접속한 쪽 터미널을 확인하는 것입니다)"
  echo ""
  echo "  영문    The quick brown fox  0O 1lI {}[]()"
  echo "  리거처  -> => != === <= >=   (JetBrains Mono 면 화살표·부호가 이어져 보임)"
  # U+E0A0 브랜치, U+F07B 폴더, U+F09B github, U+E702 git, U+E7A8 rust, U+E627 go,
  # U+E620 lua, U+F308 docker, U+F10FE kubernetes
  printf '  아이콘  \356\202\240 \357\201\273 \357\202\233 \356\234\202 \356\236\250 \356\230\247 \356\230\240 \357\214\210 \363\261\203\276   (네모·물음표가 없어야 함)\n'
  # U+E0B0 U+E0B2 powerline 구분자, 상자 그리기
  printf '  선      \356\202\260\356\202\262 ┌─┬─┐ └─┴─┘\n'
  echo "  한글    |한글정렬|  ← 두 줄의 | 가 같은 열에 있어야 함"
  echo "          |abcdefgh|"
}

if [ "$OPT_TEST" = "1" ]; then
  print_test
  exit 0
fi

# ---------- 다운로드 ----------
sha256_of() {
  if has sha256sum; then
    sha256sum "$1" | awk '{print $1}'
  else
    shasum -a 256 "$1" | awk '{print $1}'
  fi
}

download_verified() {  # URL DEST SHA256
  local got
  echo "📥 $1"
  fetch "$1" "$2" || { echo "❌ 다운로드 실패: $1" >&2; return 1; }
  got="$(sha256_of "$2")"
  if [ "$got" != "$3" ]; then
    echo "❌ SHA256 불일치: $(basename "$2")" >&2
    echo "   기대 $3" >&2
    echo "   실제 $got" >&2
    return 1
  fi
}

# Linux 의 GNU tar 는 .xz 를 풀 때 xz 명령을 부른다. unzip 은 클린 Ubuntu 에 없다.
ensure_extract_tools() {
  local missing=""
  if is_mac; then
    return 0
  fi
  has unzip || missing="$missing unzip"
  has xz || missing="$missing xz-utils"
  if [ -z "$missing" ]; then
    return 0
  fi
  if has apt-get; then
    # shellcheck disable=SC2086 # 패키지 이름 목록
    apt_install $missing
  elif has dnf; then
    sudo dnf install -y unzip xz
  elif has yum; then
    sudo yum install -y unzip xz
  else
    echo "❌ unzip 과 xz 가 필요합니다." >&2
    return 1
  fi
}

# 받은 폰트는 $WORK/fonts 에 모은다
fetch_fonts() {
  local out="$WORK/fonts" members
  if [ -d "$out" ]; then
    return 0
  fi
  ensure_extract_tools
  mkdir -p "$out"

  download_verified "$NERD_FONTS_URL" "$WORK/JetBrainsMono.tar.xz" "$NERD_FONTS_SHA256"
  members="$(tar -tJf "$WORK/JetBrainsMono.tar.xz" | grep -E "$NERD_FONTS_MEMBER_RE" || true)"
  if [ -z "$members" ]; then
    echo "❌ 압축 안에 JetBrainsMonoNerdFontMono-*.ttf 가 없습니다." >&2
    return 1
  fi
  # shellcheck disable=SC2086 # 파일 이름에 공백이 없다
  tar -xJf "$WORK/JetBrainsMono.tar.xz" -C "$out" $members

  download_verified "$D2CODING_URL" "$WORK/d2coding.zip" "$D2CODING_SHA256"
  unzip -j -o -q "$WORK/d2coding.zip" 'D2Coding/D2Coding-Ver*.ttf' 'D2Coding/D2CodingBold-Ver*.ttf' -d "$out"

  echo "✅ 받은 폰트: $(find "$out" -type f | wc -l | tr -d ' ')개 ($STAMP_ID)"
}

# ---------- 설치 상태 ----------
# Nerd Fonts 파일 이름에는 버전이 없어서, 설치한 버전은 따로 기록해 둔다.
stamp_file() { echo "$STATE_DIR/fonts-$1"; }   # $1: mac | linux | windows

is_current() {  # 대상 폰트디렉토리
  local stamp
  stamp="$(stamp_file "$1")"
  [ -f "$stamp" ] && [ "$(cat "$stamp")" = "$STAMP_ID" ] &&
    [ -f "$2/JetBrainsMonoNerdFontMono-Regular.ttf" ] &&
    ls "$2/D2Coding-Ver$D2CODING_VERSION"-*.ttf > /dev/null 2>&1
}

write_stamp() {
  mkdir -p "$STATE_DIR"
  echo "$STAMP_ID" > "$(stamp_file "$1")"
}

# 맥·Linux: 이 머신의 폰트 디렉토리에 설치
install_fonts_local() {  # 대상 폰트디렉토리
  if is_current "$1" "$2"; then
    echo "✅ 폰트가 이미 설치돼 있습니다 ($STAMP_ID): $2"
    return 0
  fi
  fetch_fonts
  mkdir -p "$2"
  cp "$WORK"/fonts/*.ttf "$2"/
  if [ "$1" = "linux" ] && has fc-cache; then
    fc-cache -f "$2" > /dev/null 2>&1 || true
  fi
  write_stamp "$1"
  is_current "$1" "$2" || { echo "❌ 설치 확인 실패: $2" >&2; return 1; }
  echo "✅ 폰트 설치: $FONT_PRIMARY, $FONT_HANGUL → $2"
}

# ---------- 예전 폰트 정리 ----------
# 예전 prerequisites·nvim 설치기는 zip 안의 6개 패밀리(Nerd Font / Mono / Propo × 리거처 유무)
# 96개를 모두 복사했다. 다른 버전의 D2Coding 이 같이 있으면 패밀리 이름이 같아 어느 쪽이 쓰일지 모른다.
legacy_fonts() {  # 디렉토리 [지금 설치하는 디렉토리]
  local dir="$1" keep_dir="$2" f name
  for f in "$dir"/JetBrainsMono*NerdFont*.ttf "$dir"/JetBrainsMono*NerdFont*.otf \
           "$dir"/D2Coding*-Ver*.ttf "$dir"/D2Coding*-Ver*.ttc; do
    [ -e "$f" ] || continue
    name="$(basename "$f")"
    if [ "$dir" = "$keep_dir" ]; then
      case "$name" in
        JetBrainsMonoNerdFontMono-*.ttf) continue ;;
        D2Coding-Ver"$D2CODING_VERSION"-*.ttf|D2CodingBold-Ver"$D2CODING_VERSION"-*.ttf) continue ;;
      esac
    fi
    echo "$f"
  done
}

cleanup_legacy() {  # 디렉토리 지금설치디렉토리 이유
  local list count
  list="$(legacy_fonts "$1" "$2")"
  if [ -z "$list" ]; then
    return 0
  fi
  count="$(printf '%s\n' "$list" | wc -l | tr -d ' ')"
  echo "🧹 예전에 설치된 폰트 ${count}개: $1"
  printf '%s\n' "$list" | head -8 | sed 's|.*/|     |'
  if [ "$count" -gt 8 ]; then
    echo "     ... 외 $((count - 8))개"
  fi
  echo "   $3"
  if [ "$OPT_CLEAN" = "1" ] || ask "   이 파일들을 지울까요?" N; then
    printf '%s\n' "$list" | while IFS= read -r f; do rm -f "$f"; done
    if has fc-cache && ! is_mac; then
      fc-cache -f "$1" > /dev/null 2>&1 || true
    fi
    echo "🗑️  ${count}개 삭제"
  else
    echo "⏭️  남겨 둡니다 (지우려면 --clean 으로 다시 실행)"
  fi
}

# ---------- Ghostty ----------
ghostty_bin() {
  if has ghostty; then
    command -v ghostty
  elif [ -x /Applications/Ghostty.app/Contents/MacOS/ghostty ]; then
    echo /Applications/Ghostty.app/Contents/MacOS/ghostty
  elif [ -x "$HOME/Applications/Ghostty.app/Contents/MacOS/ghostty" ]; then
    echo "$HOME/Applications/Ghostty.app/Contents/MacOS/ghostty"
  else
    return 1
  fi
}

# Ghostty 가 읽는 설정 파일 중 이미 있는 것. 없으면 모든 버전이 읽는 XDG 의 config 를 새로 만든다.
# (1.4 문서는 config.ghostty 를 기본 이름으로 안내하지만 config 도 계속 읽는다 - 실제 설정으로 확인)
ghostty_config_path() {
  local xdg="${XDG_CONFIG_HOME:-$HOME/.config}/ghostty" f
  for f in "$xdg/config.ghostty" "$xdg/config" \
           "$HOME/Library/Application Support/com.mitchellh.ghostty/config.ghostty" \
           "$HOME/Library/Application Support/com.mitchellh.ghostty/config"; do
    if [ -f "$f" ]; then
      echo "$f"
      return 0
    fi
  done
  echo "$xdg/config"
}

ghostty_block() {
  cat <<EOF
$GHOSTTY_BEGIN (font/install.sh 가 관리 - 이 블록은 직접 고치지 마세요)
# 레포의 font/ghostty.conf 를 불러온다. config-file 은 이 파일을 다 읽은 뒤에 적용되므로
# 이 파일에 적힌 font-family 보다 이쪽이 이긴다.
config-file = ?"$GHOSTTY_CONF"
$GHOSTTY_END
EOF
}

# Ghostty 의 CLI 는 stdout 을 non-blocking 으로 바꿔서, 같은 파이프에 이어서 쓰는 다른 명령의
# 출력이 사라진다 (실험으로 확인). 출력은 항상 파일로 받는다.
ghostty_run() {  # 결과파일 인자...
  local out="$1"
  shift
  "$GHOSTTY" "$@" > "$out" 2>&1 < /dev/null
}

# Ghostty 에게 이 글자를 어떤 폰트로 그리는지 물어본다
ghostty_face_is() {  # 코드포인트 기대패밀리
  local out="$WORK/ghostty-face"
  ghostty_run "$out" +show-face --cp="$1" || true
  # 출력 형식: U+41 « A » found in face “JetBrains Mono”.
  # shellcheck disable=SC1111 # Ghostty 가 출력하는 따옴표 그대로 찾는다
  if grep -qF "“$2”" "$out"; then
    return 0
  fi
  echo "❌ Ghostty 가 $1 을(를) $2 가 아닌 폰트로 그립니다:" >&2
  sed 's/^/   /' "$out" >&2
  return 1
}

configure_ghostty() {
  local cfg tmp block_file backup out="$WORK/ghostty-validate"
  if ! grep -qF "\"$FONT_PRIMARY\"" "$GHOSTTY_CONF" || ! grep -qF "\"$FONT_HANGUL\"" "$GHOSTTY_CONF"; then
    echo "❌ ghostty.conf 의 패밀리 이름이 install.sh 의 FONT_PRIMARY / FONT_HANGUL 과 다릅니다." >&2
    return 1
  fi

  cfg="$(ghostty_config_path)"
  mkdir -p "$(dirname "$cfg")"
  [ -f "$cfg" ] || : > "$cfg"
  tmp="$(mktemp)"
  block_file="$(mktemp)"
  ghostty_block > "$block_file"
  if grep -qF "$GHOSTTY_BEGIN" "$cfg"; then
    awk -v begin="$GHOSTTY_BEGIN" -v end="$GHOSTTY_END" -v bf="$block_file" '
      index($0, begin) == 1 { while ((getline line < bf) > 0) print line; skip = 1; next }
      skip && index($0, end) == 1 { skip = 0; next }
      !skip { print }
    ' "$cfg" > "$tmp"
  else
    {
      cat "$cfg"
      if [ -s "$cfg" ]; then
        [ -z "$(tail -c 1 "$cfg")" ] || echo ""   # 마지막 줄에 줄바꿈이 없을 때
        echo ""
      fi
      cat "$block_file"
    } > "$tmp"
  fi
  rm -f "$block_file"

  if cmp -s "$tmp" "$cfg"; then
    echo "✅ Ghostty 설정이 이미 최신입니다: $cfg"
  else
    if [ -s "$cfg" ]; then
      backup="$(backup_file "$cfg")"
      echo "💾 기존 Ghostty 설정 백업: $backup"
    fi
    cat "$tmp" > "$cfg"
    echo "📝 Ghostty 설정이 font/ghostty.conf 를 불러오게 했습니다: $cfg"
  fi
  rm -f "$tmp"

  if ! ghostty_run "$out" +validate-config; then
    echo "❌ Ghostty 설정 검증 실패:" >&2
    sed 's/^/   /' "$out" >&2
    return 1
  fi
  # 영문, 아이콘(U+F07B 폴더), 한글(U+D55C 한)
  ghostty_face_is 0x41 "$FONT_PRIMARY"
  ghostty_face_is 0xf07b "$FONT_PRIMARY"
  ghostty_face_is 0xd55c "$FONT_HANGUL"
  echo "✅ Ghostty 확인: 영문·아이콘 → $FONT_PRIMARY, 한글 → $FONT_HANGUL"
  if is_mac; then
    echo "   열려 있는 창은 설정 다시 읽기(Cmd+Shift+,) 또는 Ghostty 재시작 후 바뀝니다."
  else
    echo "   열려 있는 창은 설정 다시 읽기 또는 Ghostty 재시작 후 바뀝니다."
  fi
}

setup_ghostty() {
  if ! GHOSTTY="$(ghostty_bin)"; then
    echo "⏭️  Ghostty 가 없어 Ghostty 설정은 건너뜁니다."
    return 0
  fi
  try "Ghostty 설정" configure_ghostty
}

# ---------- Windows (WSL 에서) ----------
# Windows 프로그램은 WSL 쪽 stdin 을 읽는다. 스크립트가 heredoc·파이프로 실행되면 남은 입력을
# 먹거나 멈춘다 (조사 중 reg.exe 가 heredoc 을 먹고 멈춘 것을 확인). 그래서 항상 /dev/null 을 준다.
find_windows_powershell() {
  local p
  p="$(wslpath -u 'C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe' 2>/dev/null || true)"
  if [ -n "$p" ] && [ -f "$p" ]; then
    echo "$p"
  elif has powershell.exe; then
    command -v powershell.exe
  else
    return 1
  fi
}

# PowerShell 코드를 -EncodedCommand(UTF-16LE base64)로 넘긴다. 따옴표·공백이 WSL → Windows
# 명령줄 변환을 거치지 않으므로 경로에 공백이 있어도 안전하다.
# 출력을 리다이렉트하면 PowerShell 5.1 은 진행률·오류를 CLIXML 로 stderr 에 쓰고, 한국어 메시지는
# CP949 라서 깨진다 (실제로 Add-Type 의 진행률이 설치 출력에 섞였다). 그래서 진행률은 끄고,
# 출력은 UTF-8 로, 오류는 catch 해서 stdout 에 한 줄로 쓴다.
win_ps() {  # PowerShell코드
  local enc out="$WORK/ps.out" err="$WORK/ps.err" rc=0 code
  code="\$ProgressPreference = 'SilentlyContinue'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
\$ErrorActionPreference = 'Stop'
try {
$1
} catch {
  Write-Output (\"ERROR: \" + \$_.Exception.Message)
  exit 1
}"
  enc="$(printf '%s' "$code" | iconv -f UTF-8 -t UTF-16LE | base64 -w0)"
  "$WIN_PS" -NoProfile -NonInteractive -ExecutionPolicy Bypass -EncodedCommand "$enc" \
    < /dev/null > "$out" 2> "$err" || rc=$?
  tr -d '\r' < "$out"
  if [ "$rc" -ne 0 ] && [ -s "$err" ]; then
    tr -d '\r' < "$err" >&2
  fi
  return "$rc"
}

ps_quote() { printf "'%s'" "$(printf '%s' "$1" | sed "s/'/''/g")"; }

# 임시 폴더는 %LOCALAPPDATA%\Temp 를 쓴다. GetTempPath() 는 8.3 짧은 이름(C:\Users\ABCDEF~1\...)을
# 줄 수 있는데, 그 경로는 /mnt/c 에서 열리지 않을 수 있다.
setup_windows() {
  local out
  WIN_PS="$(find_windows_powershell)" || return 1
  out="$(win_ps '[Environment]::GetFolderPath("LocalApplicationData")')" || return 1
  WIN_LOCALAPPDATA="$(wslpath -u "$out")" || return 1
  [ -d "$WIN_LOCALAPPDATA" ]
}

windows_manual_hint() {
  echo "   Windows 에 직접 설치하려면:"
  echo "   1. 아래 두 파일을 받아 압축을 푼다"
  echo "      $NERD_FONTS_URL"
  echo "      $D2CODING_URL"
  echo "   2. JetBrainsMonoNerdFontMono-*.ttf 와 D2Coding/*.ttf 를 선택 → 우클릭 → 설치"
  echo "   (winget 의 DEVCOM.JetBrainsMonoNerdFont 는 버전이 늦어 맥과 달라질 수 있다)"
}

wt_manual_hint() {
  echo "   Windows Terminal → 설정 → 프로필 → 기본값 → 모양 → 글꼴:"
  echo "      $FONT_PRIMARY, $FONT_HANGUL"
  echo "   (쉼표로 적은 목록은 폴백 순서다. Windows Terminal 1.21 이상)"
}

# GDI+ 로 Windows 에 설치된 폰트 목록을 본다 (새 프로세스에서 보이는지 = 등록됐는지)
windows_fonts_visible() {
  local names
  # shellcheck disable=SC2016 # $_ 는 PowerShell 변수
  names="$(win_ps 'Add-Type -AssemblyName System.Drawing; (New-Object System.Drawing.Text.InstalledFontCollection).Families | ForEach-Object { $_.Name }')" || return 1
  printf '%s\n' "$names" | grep -q '^JetBrainsMono N' && printf '%s\n' "$names" | grep -qx "$FONT_HANGUL"
}

install_fonts_windows() {
  local fonts_dir="$WIN_LOCALAPPDATA/Microsoft/Windows/Fonts" stage stage_w out rc=0
  if is_current windows "$fonts_dir"; then
    echo "✅ Windows 에 폰트가 이미 설치돼 있습니다 ($STAMP_ID)"
    return 0
  fi
  fetch_fonts
  stage="$WIN_LOCALAPPDATA/Temp/dot-file-fonts.$$"
  rm -rf "$stage"
  mkdir -p "$stage"
  cp "$WORK"/fonts/*.ttf "$SCRIPT_DIR/install-windows-fonts.ps1" "$stage"/
  stage_w="$(wslpath -w "$stage")"
  echo "📦 Windows 에 설치 중 (현재 사용자, 관리자 권한 불필요)..."
  out="$(win_ps "& $(ps_quote "$stage_w\\install-windows-fonts.ps1") -Path $(ps_quote "$stage_w")")" || rc=$?
  rm -rf "$stage"
  printf '%s\n' "$out" | sed 's/^/   /'
  if [ "$rc" -ne 0 ]; then
    echo "❌ Windows 폰트 설치 실패 (exit $rc)" >&2
    return 1
  fi
  if ! windows_fonts_visible; then
    echo "❌ 설치 후에도 Windows 폰트 목록에 $FONT_PRIMARY / $FONT_HANGUL 이 없습니다." >&2
    return 1
  fi
  write_stamp windows
  is_current windows "$fonts_dir" || { echo "❌ 설치 확인 실패: $fonts_dir" >&2; return 1; }
  echo "✅ Windows 에 폰트 설치: $FONT_PRIMARY, $FONT_HANGUL"
}

wt_settings_files() {
  local f
  for f in "$WIN_LOCALAPPDATA/Packages/Microsoft.WindowsTerminal_8wekyb3d8bbwe/LocalState/settings.json" \
           "$WIN_LOCALAPPDATA/Packages/Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe/LocalState/settings.json" \
           "$WIN_LOCALAPPDATA/Microsoft/Windows Terminal/settings.json"; do
    if [ -f "$f" ]; then
      echo "$f"
    fi
  done
}

configure_wt() {
  local f files rc backup face="$FONT_PRIMARY, $FONT_HANGUL" tmp="$WORK/wt-settings.json"
  files="$(wt_settings_files)"
  if [ -z "$files" ]; then
    echo "⏭️  Windows Terminal 설정 파일이 없습니다 (한 번 실행하면 생긴다)."
    wt_manual_hint
    return 0
  fi
  if ! has python3; then
    echo "⚠️  python3 가 없어 Windows Terminal 설정을 바꾸지 못했습니다." >&2
    wt_manual_hint
    return 1
  fi
  while IFS= read -r f; do
    rc=0
    python3 -I "$SCRIPT_DIR/wt_font.py" "$f" "$face" "$tmp" || rc=$?
    case "$rc" in
      0)
        backup="$(backup_file "$f")"
        cat "$tmp" > "$f"
        echo "💾 백업: $backup"
        echo "📝 Windows Terminal 글꼴 설정: $f"
        ;;
      1)
        echo "✅ Windows Terminal 글꼴이 이미 \"$face\" 입니다: $f"
        ;;
      *)
        echo "⚠️  Windows Terminal 설정을 바꾸지 않았습니다: $f" >&2
        wt_manual_hint
        return 1
        ;;
    esac
  done <<EOF
$files
EOF
  echo "   Windows Terminal 을 완전히 닫았다가 다시 열어야 새 폰트가 보입니다."
}

# ========================================
# 실행
# ========================================

echo "=========================================="
echo "🔤 터미널 폰트: $FONT_PRIMARY + $FONT_HANGUL (한글)"
echo "=========================================="
echo ""

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

if is_mac; then
  echo "📍 macOS: 이 맥의 터미널에 설치합니다."
  install_fonts_local mac "$HOME/Library/Fonts"
  echo ""
  setup_ghostty
  if [ -d /Applications/iTerm.app ]; then
    echo ""
    echo "💡 iTerm2 를 쓴다면 직접 바꾸세요: Settings → Profiles → Text"
    echo "   Font: $FONT_PRIMARY / 'Use a different font for non-ASCII text' → $FONT_HANGUL"
  fi
  echo ""
  try "예전 폰트 정리" cleanup_legacy "$HOME/Library/Fonts" "$HOME/Library/Fonts" \
    "지금 설치한 Mono 변형·D2Coding $D2CODING_VERSION 외의 같은 계열 폰트입니다. 어떤 터미널도 쓰지 않습니다."

elif is_wsl; then
  echo "📍 WSL: 화면은 Windows Terminal 이 그립니다 → Windows 에 설치합니다."
  echo "   (맥에서 SSH 로 접속할 때는 맥 터미널의 폰트가 쓰입니다. 맥에서도 이 스크립트를 실행하세요)"
  if setup_windows; then
    install_fonts_windows
    echo ""
    try "Windows Terminal 설정" configure_wt
  else
    echo "⚠️  WSL 에서 Windows 프로그램을 실행할 수 없습니다 (interop 꺼짐?)." >&2
    windows_manual_hint
    wt_manual_hint
    DOTFILE_FAILED="${DOTFILE_FAILED:+$DOTFILE_FAILED, }Windows 폰트 설치"
  fi
  echo ""
  try "예전 폰트 정리" cleanup_legacy "$HOME/.local/share/fonts" "" \
    "WSL 안의 폰트는 Windows Terminal 이 쓰지 않습니다."

elif is_linux; then
  if [ "$OPT_FORCE" = "1" ] ||
     { [ -z "${SSH_CONNECTION:-}" ] && [ -z "${SSH_TTY:-}" ] && { [ -n "${DISPLAY:-}" ] || [ -n "${WAYLAND_DISPLAY:-}" ]; }; }; then
    echo "📍 Linux 데스크톱: 이 머신의 터미널에 설치합니다."
    install_fonts_local linux "$HOME/.local/share/fonts/dot-file"
    echo ""
    setup_ghostty
    echo ""
    echo "💡 다른 터미널(GNOME Terminal 등)은 직접 바꾸세요: 프로필 → 글꼴 → $FONT_PRIMARY"
  elif [ -n "${SSH_CONNECTION:-}" ] || [ -n "${SSH_TTY:-}" ]; then
    echo "📍 SSH 접속입니다. 화면은 접속한 쪽 터미널이 그리므로 여기에는 설치하지 않습니다."
    echo "   접속한 쪽(맥, Windows 의 WSL 등)에서 이 스크립트를 실행하세요."
    echo "   이 머신의 데스크톱에서도 쓸 거라면: ./install.sh --force"
  else
    echo "📍 화면(DISPLAY/WAYLAND_DISPLAY)이 없는 환경이라 설치하지 않습니다."
    echo "   이 머신의 화면에서 쓸 거라면: ./install.sh --force"
  fi
  echo ""
  try "예전 폰트 정리" cleanup_legacy "$HOME/.local/share/fonts" "" \
    "예전 prerequisites·nvim 설치기가 넣은 폰트입니다. 이 스크립트는 하위 디렉토리 dot-file/ 에 설치합니다."

else
  echo "❌ 지원하지 않는 OS: $(uname -s)" >&2
  exit 1
fi

echo ""
if ! report_failures; then
  exit 1
fi
echo "=========================================="
echo "✅ 폰트 설정 완료"
echo "=========================================="
echo "확인: $SCRIPT_DIR/install.sh --test"
echo "      (새 창에서 실행. 원격 셸에서 실행하면 지금 보고 있는 쪽 터미널을 확인합니다)"
echo ""
