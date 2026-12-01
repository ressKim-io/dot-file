#!/bin/bash
# shellcheck shell=bash
# ========================================
# dot-file 설치 스크립트 공통 헬퍼
# ========================================
# 각 install.sh 맨 위에서 이렇게 불러온다:
#
#   SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
#   # shellcheck source=../lib/common.sh
#   . "$SCRIPT_DIR/../lib/common.sh" || { echo "❌ lib/common.sh 를 찾을 수 없습니다. 레포 전체를 clone 해서 실행하세요." >&2; exit 1; }
#
# 지켜야 할 규칙 (어기면 에러 없이 조용히 잘못 동작한다)
#  1. bash 3.2 호환. macOS 의 /bin/bash 는 3.2.57 이다.
#     연관 배열(declare -A), ${v,,}, mapfile, [[ -v ]] 를 쓰지 않는다.
#  2. try 를 조건 문맥(`if try ...`, `try ... ||`, `try ... &&`)에서 부르지 않는다.
#     bash 는 조건 문맥에서 실행되는 모든 것(서브셸 포함)에서 set -e 를 무시하므로
#     실패한 명령 뒤도 계속 실행되고 결과는 성공처럼 보인다. (bash 3.2 에서 확인)
#  3. try 는 서브셸에서 돌기 때문에 그 안의 export(PATH 등)는 밖으로 나오지 않는다.
#     런타임 설치와 그 런타임을 쓰는 후속 단계는 같은 try 단위에 넣는다.
#  4. 전역 pipefail 은 켜지 않는다. `... | grep -q` 가 SIGPIPE 때문에 실패로 잡힌다.
#     원격 설치 스크립트는 `curl | sh` 대신 fetch_script 로 파일에 받은 뒤 실행한다.
#     `curl | sh` 는 -f 가 없으면 404 HTML 을 실행하고, -f 가 있으면 빈 입력으로 "성공"한다.
#  5. 이 파일의 마지막 문장은 반드시 성공해야 한다. source 의 반환값이 불러온
#     스크립트의 set -e 를 트리거한다.

# ---------- 플랫폼 ----------
is_mac() { [ "$(uname -s)" = "Darwin" ]; }

# WSL2 커널: ...-microsoft-standard-WSL2 / WSL1 커널: ...-Microsoft
is_wsl() {
  case "$(uname -r)" in
    *[Mm]icrosoft*|*WSL*) return 0 ;;
  esac
  return 1
}

is_linux() { [ "$(uname -s)" = "Linux" ] && ! is_wsl; }

has() { command -v "$1" >/dev/null 2>&1; }

# ---------- 셸 / rc 파일 ----------
# 로그인 셸 이름(zsh, bash, ...)을 passwd DB 에서 읽는다.
# $SHELL 을 쓰면 안 된다: zsh/install.sh 가 chsh 한 직후에도 같은 세션의 $SHELL 은
# 여전히 bash 라서, 그 뒤에 실행한 모듈들이 alias 를 ~/.bashrc 에 넣어 버렸다.
login_shell() {
  local user shell_path=""
  user="$(id -un)"
  if is_mac; then
    shell_path="$(dscl . -read "/Users/$user" UserShell 2>/dev/null | awk '{print $2}')"
  elif has getent; then
    shell_path="$(getent passwd "$user" | cut -d: -f7)"
  fi
  [ -n "$shell_path" ] || shell_path="${SHELL:-/bin/sh}"
  basename "$shell_path"
}

# 로그인 셸이 읽는 rc 파일 경로
login_shell_rc() {
  if [ "$(login_shell)" = "zsh" ]; then
    echo "$HOME/.zshrc"
  else
    echo "$HOME/.bashrc"
  fi
}

# ---------- 질문 ----------
# ask "질문" Y|N   → 0 = 예, 1 = 아니오
# ASSUME_YES=1 이거나 stdin 이 터미널이 아니면 묻지 않고 기본값으로 답한다.
# 파괴적인 질문(재설치, 덮어쓰기, 삭제)은 기본값을 N 으로 두면 자동 모드에서도 안전하다.
# (터미널이 없을 때 read 는 EOF 에서 1 을 반환하고, set -e 가 스크립트를 메시지 없이 끝낸다)
ask() {
  local question="$1" default="${2:-N}" hint reply
  case "$default" in
    [Yy]) default="Y"; hint="Y/n" ;;
    *)    default="N"; hint="y/N" ;;
  esac
  if [ "${ASSUME_YES:-0}" = "1" ] || [ ! -t 0 ]; then
    echo "$question ($hint): $default (자동 응답)"
    reply="$default"
  else
    printf '%s (%s): ' "$question" "$hint"
    read -r -n 1 reply || reply=""
    echo
    [ -n "$reply" ] || reply="$default"
  fi
  case "$reply" in
    [Yy]) return 0 ;;
  esac
  return 1
}

# ---------- 다운로드 ----------
# --retry 는 타임아웃·408·429·5xx 만 다시 시도한다. GitHub 릴리스 다운로드가 가끔 주는
# 비표준 응답(예: 618, 클린 설치 테스트에서 실제로 받음)까지 재시도하려면 --retry-all-errors
# 가 필요한데, curl 7.71 미만은 이 옵션을 모르고 모든 다운로드를 실패시키므로 지원할 때만 쓴다.
if curl --help all 2>/dev/null | grep -q -- '--retry-all-errors'; then
  DOTFILE_CURL_RETRY_ALL="--retry-all-errors"
else
  DOTFILE_CURL_RETRY_ALL=""
fi

# fetch URL DEST : 404 같은 HTTP 에러면 실패하고, 에러 페이지를 파일로 남기지 않는다.
fetch() {
  curl -fsSL --proto '=https' --proto-redir '=https' --tlsv1.2 \
    --retry 3 ${DOTFILE_CURL_RETRY_ALL:+"$DOTFILE_CURL_RETRY_ALL"} \
    --connect-timeout 15 -o "$2" "$1"
}

# fetch_script URL : 원격 설치 스크립트를 임시 파일로 받아 그 경로를 출력한다.
#   script="$(fetch_script URL)"
#   sudo sh "$script" --flag     # sudo 여부, 작업 디렉토리는 호출부가 정한다
#   rm -f "$script"
fetch_script() {
  local tmp
  tmp="$(mktemp /tmp/dotfile-script.XXXXXX)" || return 1
  if fetch "$1" "$tmp"; then
    echo "$tmp"
    return 0
  fi
  echo "❌ 다운로드 실패: $1" >&2
  rm -f "$tmp"
  return 1
}

# run_remote URL 명령 [인자...]
#   URL 의 스크립트를 임시 파일로 받아, 인자 중 {} 를 그 파일 경로로 바꿔 실행하고 지운다.
#   run_remote https://get.opentofu.org/install-opentofu.sh sh {} --install-method standalone
#   run_remote https://direnv.net/install.sh sudo bash {}
run_remote() {
  local url="$1" script arg rc=0
  local cmd=()
  shift
  script="$(fetch_script "$url")" || return 1
  for arg in "$@"; do
    if [ "$arg" = "{}" ]; then
      cmd+=("$script")
    else
      cmd+=("$arg")
    fi
  done
  "${cmd[@]}" || rc=$?
  rm -f "$script"
  return "$rc"
}

# check_installed 명령 [표시이름]
#   설치 직후 명령이 실제로 실행 가능한지 확인한다. 없으면 1 → try 가 실패로 기록한다.
#   (설치가 실패해도 "설치 완료"를 무조건 출력하던 문제 방지)
check_installed() {
  if has "$1"; then
    echo "✅ ${2:-$1} 설치 완료"
    return 0
  fi
  echo "❌ ${2:-$1} 설치 실패: '$1' 명령을 찾을 수 없습니다." >&2
  return 1
}

# ---------- 패키지 ----------
# apt_install 패키지... : apt 목록을 먼저 갱신하고 설치한다 (Debian/Ubuntu).
#   목록이 비어 있거나 오래되면 "Unable to locate package" 로 실패한다. 새로 설치한 시스템,
#   컨테이너에서 흔하다 (클린 설치 테스트에서 libatomic1·python3-pip·build-essential 이 이렇게 실패).
#   같은 프로세스에서는 한 번만 갱신한다 (try 서브셸마다는 다시 갱신할 수 있다).
DOTFILE_APT_UPDATED=""
apt_install() {
  if [ -z "$DOTFILE_APT_UPDATED" ]; then
    sudo apt-get update -qq || return 1
    DOTFILE_APT_UPDATED=1
  fi
  sudo apt-get install -y "$@"
}

# ---------- 빌드 도구 ----------
# ensure_c_toolchain : C 컴파일러(cc)와 make 가 없으면 설치한다.
#   cargo install(링커로 cc 사용)과 treesitter 파서 빌드에 필요하다. 클린 Ubuntu 에는 없어서,
#   예전에는 Rust 설치 단계의 cargo-nextest 가 "linker `cc` not found" 로 실패했다
#   (build-essential 은 나중의 nvim 설치 단계에서야 들어왔다).
ensure_c_toolchain() {
  if has cc && has make; then
    return 0
  fi
  if is_mac; then
    echo "⚠️  C 컴파일러가 없습니다: xcode-select --install" >&2
    return 1
  fi
  echo "📦 C 컴파일러 설치 중 (build-essential)..."
  if has apt-get; then
    apt_install build-essential
  elif has dnf; then
    sudo dnf groupinstall -y "Development Tools"
  elif has yum; then
    sudo yum groupinstall -y "Development Tools"
  else
    echo "⚠️  패키지 매니저를 찾지 못했습니다. gcc 와 make 를 직접 설치하세요." >&2
    return 1
  fi
}

# ---------- 백업 ----------
# backup_file 파일 : <파일>.backup.<시각> 으로 복사하고 그 경로를 출력한다.
#   같은 초에 여러 스크립트가 같은 파일을 백업해도 덮어쓰지 않게 번호를 붙인다.
#   (ASSUME_YES 로 zsh → git 설치를 연달아 돌리면 같은 초에 ~/.zshrc 를 백업해서,
#    원래 ~/.zshrc 의 백업이 다음 백업에 덮어써졌다. WSL 에서 실제로 겪음)
backup_file() {
  local src="$1" base dest n=1
  base="$src.backup.$(date +%Y%m%d_%H%M%S)"
  dest="$base"
  while [ -e "$dest" ]; do
    dest="$base.$n"
    n=$((n + 1))
  done
  cp -p "$src" "$dest" || return 1
  echo "$dest"
}

# ---------- 실패 격리 ----------
DOTFILE_FAILED=""

# try 이름 명령 [인자...]
#   명령을 서브셸(set -e)에서 실행하고, 실패해도 스크립트를 멈추지 않고 기록한다.
#   반드시 단독 문장으로 호출한다 (규칙 2, 3).
try() {
  local name="$1" rc
  shift
  set +e
  ( set -e; "$@" )
  rc=$?
  set -e
  if [ "$rc" -ne 0 ]; then
    DOTFILE_FAILED="${DOTFILE_FAILED:+$DOTFILE_FAILED, }$name"
    echo "⚠️  [$name] 실패 (exit $rc) - 나머지 항목은 계속 진행합니다." >&2
  fi
  return 0
}

# report_failures : try 로 기록된 실패를 출력한다. 실패가 있으면 1 을 반환한다.
report_failures() {
  if [ -z "$DOTFILE_FAILED" ]; then
    return 0
  fi
  echo ""
  echo "❌ 실패한 항목: $DOTFILE_FAILED"
  echo "   위 로그에서 원인을 확인한 뒤 다시 실행하세요 (이미 설치된 항목은 건너뜁니다)."
  return 1
}

true
