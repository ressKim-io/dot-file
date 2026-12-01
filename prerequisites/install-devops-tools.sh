#!/bin/bash

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
. "$SCRIPT_DIR/../lib/common.sh" || { echo "❌ lib/common.sh 를 찾을 수 없습니다. 레포 전체를 clone 해서 실행하세요." >&2; exit 1; }

echo "=========================================="
echo "🔧 DevOps 도구 설치"
echo "   (terraform, opentofu, jq, yq, yamllint, hadolint, tflint, trivy, gh, AWS CLI)"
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
  x86_64) ARCH_SUFFIX="amd64"; ARCH_SUFFIX_HADOLINT="x86_64" ;;
  aarch64|arm64) ARCH_SUFFIX="arm64"; ARCH_SUFFIX_HADOLINT="arm64" ;;
  *) ARCH_SUFFIX="amd64"; ARCH_SUFFIX_HADOLINT="x86_64" ;;
esac

echo "✅ 감지된 OS: $MACHINE ($ARCH)"
echo ""

# Fallback 버전 (API 실패 시 사용)
FALLBACK_YQ_VERSION="4.52.2"
FALLBACK_HADOLINT_VERSION="2.14.0"

# Linux에서 필수 도구 체크 및 설치
# unzip: OpenTofu·tflint·AWS CLI 가 zip 으로 배포된다 (클린 Ubuntu 에는 없음)
if [ "$MACHINE" = "Linux" ]; then
  MISSING_TOOLS=""
  command -v curl &> /dev/null || MISSING_TOOLS="$MISSING_TOOLS curl"
  command -v wget &> /dev/null || MISSING_TOOLS="$MISSING_TOOLS wget"
  command -v gpg &> /dev/null || MISSING_TOOLS="$MISSING_TOOLS gnupg"
  command -v unzip &> /dev/null || MISSING_TOOLS="$MISSING_TOOLS unzip"

  if [ -n "$MISSING_TOOLS" ]; then
    echo "📦 필수 도구 설치 중:$MISSING_TOOLS"
    if command -v apt-get &> /dev/null; then
      sudo apt-get update -qq
      sudo apt-get install -y curl wget gnupg lsb-release ca-certificates unzip 2>/dev/null || true
    elif command -v yum &> /dev/null; then
      sudo yum install -y curl wget gnupg2 unzip 2>/dev/null || true
    elif command -v dnf &> /dev/null; then
      sudo dnf install -y curl wget gnupg2 unzip 2>/dev/null || true
    fi
  fi
fi

section() {
  echo "=========================================="
  echo "📦 $1"
  echo "=========================================="
  echo ""
}

# 배포판 코드명 가져오기 (lsb_release 또는 /etc/os-release)
get_distro_codename() {
  if command -v lsb_release &> /dev/null; then
    lsb_release -cs
  elif [ -f /etc/os-release ]; then
    . /etc/os-release && echo "$VERSION_CODENAME"
  else
    echo "unknown"
  fi
}

# HashiCorp apt 저장소가 지원하는 코드명으로 매핑 (미지원 신규 배포판은 가장 가까운 LTS로 fallback)
# HashiCorp 공식 지원: focal, jammy, noble, bullseye, bookworm
map_to_hashicorp_codename() {
  local codename="$1"
  case "$codename" in
    focal|jammy|noble|bullseye|bookworm)
      echo "$codename"
      ;;
    # Ubuntu 신버전 (oracular, plucky, questing 등) → noble (24.04 LTS)로 매핑
    oracular|plucky|questing|resolute)
      echo "noble"
      ;;
    # Debian trixie (13) 등 신버전 → bookworm으로 매핑
    trixie|forky)
      echo "bookworm"
      ;;
    *)
      # 알 수 없는 경우 가장 보수적인 jammy로 fallback
      echo "jammy"
      ;;
  esac
}

# 공개키를 받아 dearmor 해서 apt keyring 으로 저장한다.
# --yes: 재실행 시 "File exists. Overwrite?" 대화형 질문 없이 덮어쓴다.
install_apt_key() {
  local url="$1" dest="$2" key
  key="$(mktemp)"
  fetch "$url" "$key"
  sudo gpg --dearmor --yes -o "$dest" "$key"
  rm -f "$key"
}

# ========================================
# 각 도구 설치 함수 (try 로 격리해서 호출한다)
# ========================================

install_terraform() {
  if has terraform; then
    echo "✅ Terraform 이미 설치됨: $(terraform --version | head -n 1)"
    return 0
  fi

  if [ "$MACHINE" = "Mac" ]; then
    brew tap hashicorp/tap
    brew install hashicorp/tap/terraform
  elif has apt-get; then
    echo "🔑 HashiCorp GPG 키 추가 중..."
    install_apt_key https://apt.releases.hashicorp.com/gpg /usr/share/keyrings/hashicorp-archive-keyring.gpg

    echo "📦 HashiCorp 리포지토리 추가 중..."
    local raw_codename hc_codename
    raw_codename=$(get_distro_codename)
    hc_codename=$(map_to_hashicorp_codename "$raw_codename")
    if [ "$hc_codename" != "$raw_codename" ]; then
      echo "ℹ️  ${raw_codename}은 HashiCorp 공식 지원 목록에 없어 $hc_codename 패키지를 사용합니다."
    fi
    echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $hc_codename main" | sudo tee /etc/apt/sources.list.d/hashicorp.list > /dev/null

    sudo apt-get update
    sudo apt-get install -y terraform
  elif has yum; then
    sudo yum install -y yum-utils
    sudo yum-config-manager --add-repo https://rpm.releases.hashicorp.com/RHEL/hashicorp.repo
    sudo yum install -y terraform
  elif has dnf; then
    sudo dnf install -y dnf-plugins-core
    sudo dnf config-manager --add-repo https://rpm.releases.hashicorp.com/fedora/hashicorp.repo
    sudo dnf install -y terraform
  else
    echo "⚠️  Terraform 자동 설치를 지원하지 않는 배포판입니다."
    echo "   수동 설치: https://developer.hashicorp.com/terraform/downloads"
    return 1
  fi

  check_installed terraform Terraform
}

install_opentofu() {
  if has tofu; then
    echo "✅ OpenTofu 이미 설치됨: $(tofu --version | head -n 1)"
    return 0
  fi

  if [ "$MACHINE" = "Mac" ]; then
    brew install opentofu
  else
    # 공식 설치기의 standalone 방식: /opt/opentofu 에 풀고 /usr/local/bin/tofu 로 링크한다.
    # 내려받은 바이너리의 서명은 설치기가 cosign 또는 gpg 로 검증한다 (gpg 는 기본 도구).
    # 예전 방식의 문제:
    #  - --skip-verify 로 서명 검증을 껐다
    #  - 2>/dev/null 이 실패 원인(unzip 없음)을 숨겼다
    #  - 실패하면 체크섬 확인 없이 zip 을 직접 받아 설치하는 폴백으로 넘어갔다
    #  - --install-path /usr/local/bin 이 zip 안의 LICENSE·README.md·CHANGELOG.md 까지
    #    /usr/local/bin 에 풀어 놓았다
    run_remote https://get.opentofu.org/install-opentofu.sh sh {} --install-method standalone
  fi

  check_installed tofu OpenTofu
}

install_jq() {
  if has jq; then
    echo "✅ jq 이미 설치됨: $(jq --version)"
    return 0
  fi

  if [ "$MACHINE" = "Mac" ]; then
    brew install jq
  elif has apt-get; then
    sudo apt-get update
    sudo apt-get install -y jq
  elif has yum; then
    sudo yum install -y jq
  elif has pacman; then
    sudo pacman -S --noconfirm jq
  fi

  check_installed jq
}

install_yq() {
  if has yq; then
    echo "✅ yq 이미 설치됨: $(yq --version 2>&1 | head -n 1)"
    return 0
  fi

  if [ "$MACHINE" = "Mac" ]; then
    brew install yq
  else
    # 최신 버전 자동 감지 (실패 시 fallback 사용)
    local version tmp
    version=$(curl -s --connect-timeout 10 https://api.github.com/repos/mikefarah/yq/releases/latest | grep '"tag_name"' | sed -E 's/.*"v([^"]+)".*/\1/')
    if [ -z "$version" ]; then
      echo "⚠️  yq 버전 확인 실패, fallback 버전 사용: $FALLBACK_YQ_VERSION"
      version="$FALLBACK_YQ_VERSION"
    fi
    echo "📥 yq v${version} 다운로드 중..."
    tmp="$(mktemp)"
    fetch "https://github.com/mikefarah/yq/releases/download/v${version}/yq_linux_${ARCH_SUFFIX}" "$tmp"
    sudo install -m 0755 "$tmp" /usr/local/bin/yq
    rm -f "$tmp"
  fi

  check_installed yq
}

install_yamllint() {
  if has yamllint; then
    echo "✅ yamllint 이미 설치됨: $(yamllint --version)"
    return 0
  fi

  if [ "$MACHINE" = "Mac" ]; then
    brew install yamllint
  elif has apt-get; then
    sudo apt-get update
    sudo apt-get install -y yamllint
  elif has pipx; then
    pipx install yamllint
  elif has pip3; then
    # Ubuntu 24.04+는 PEP 668로 pip3 install --user이 차단됨 → 최후 수단
    echo "⚠️  pipx가 없어 pip3 --break-system-packages로 설치합니다."
    pip3 install --user --break-system-packages yamllint 2>/dev/null || pip3 install --user yamllint
  else
    echo "⚠️  yamllint 설치 실패: apt-get 또는 pipx가 필요합니다."
    return 1
  fi

  check_installed yamllint
}

install_hadolint() {
  if has hadolint; then
    echo "✅ hadolint 이미 설치됨: $(hadolint --version | head -n 1)"
    return 0
  fi

  if [ "$MACHINE" = "Mac" ]; then
    brew install hadolint
  else
    # 최신 버전 자동 감지 (실패 시 fallback 사용)
    local version tmp
    version=$(curl -s --connect-timeout 10 https://api.github.com/repos/hadolint/hadolint/releases/latest | grep '"tag_name"' | sed -E 's/.*"v([^"]+)".*/\1/')
    if [ -z "$version" ]; then
      echo "⚠️  hadolint 버전 확인 실패, fallback 버전 사용: $FALLBACK_HADOLINT_VERSION"
      version="$FALLBACK_HADOLINT_VERSION"
    fi
    echo "📥 hadolint v${version} 다운로드 중..."
    tmp="$(mktemp)"
    fetch "https://github.com/hadolint/hadolint/releases/download/v${version}/hadolint-Linux-${ARCH_SUFFIX_HADOLINT}" "$tmp"
    sudo install -m 0755 "$tmp" /usr/local/bin/hadolint
    rm -f "$tmp"
  fi

  check_installed hadolint
}

install_tflint() {
  if has tflint; then
    echo "✅ tflint 이미 설치됨: $(tflint --version | head -n 1)"
    return 0
  fi

  if [ "$MACHINE" = "Mac" ]; then
    # homebrew-core 에서 tflint 포뮬러가 빠졌다 (brew install tflint → No available formula).
    # 공식 README 의 macOS 설치 방법: 자체 tap 의 cask
    brew install --cask terraform-linters/tap/tflint
  else
    # 공식 README 의 Linux 설치 방법: 릴리스 zip + checksums.txt 검증.
    # 예전에 쓰던 install_linux.sh 는 tflint 저장소에서 삭제되어 404 였고,
    # `curl -s ... | bash` 가 그 404 페이지를 실행했다 ("404:: command not found").
    local base="https://github.com/terraform-linters/tflint/releases/latest/download"
    local zip="tflint_linux_${ARCH_SUFFIX}.zip"
    local tmp_dir rc=0
    tmp_dir="$(mktemp -d)"
    # && 체인: 서브셸이 || 의 왼쪽(조건 문맥)이라 안에서 set -e 가 무시되므로 실패를 명시한다
    (cd "$tmp_dir" &&
      fetch "$base/$zip" "$zip" &&
      fetch "$base/checksums.txt" checksums.txt &&
      sha256sum --ignore-missing -c checksums.txt &&
      unzip -o -q "$zip" &&
      sudo install -m 0755 tflint /usr/local/bin/tflint) || rc=$?
    rm -rf "$tmp_dir"
    [ "$rc" -eq 0 ] || return "$rc"
  fi

  check_installed tflint
}

install_trivy() {
  if has trivy; then
    echo "✅ trivy 이미 설치됨"
    return 0
  fi

  if [ "$MACHINE" = "Mac" ]; then
    brew install aquasecurity/trivy/trivy
  elif has apt-get; then
    install_apt_key https://aquasecurity.github.io/trivy-repo/deb/public.key /usr/share/keyrings/trivy.gpg
    # Trivy repo는 distro 코드명이 아닌 "generic"을 사용함 (공식 문서 기준)
    # tee -a로 append하면 재실행 시 중복되므로 tee로 overwrite
    echo "deb [signed-by=/usr/share/keyrings/trivy.gpg] https://aquasecurity.github.io/trivy-repo/deb generic main" | sudo tee /etc/apt/sources.list.d/trivy.list > /dev/null
    sudo apt-get update
    sudo apt-get install -y trivy
  else
    echo "⚠️  trivy 자동 설치는 Ubuntu/Debian에서만 지원됩니다."
    echo "   수동 설치: https://trivy.dev/docs/latest/getting-started/installation/"
    return 1
  fi

  check_installed trivy
}

install_gh() {
  if has gh; then
    echo "✅ gh 이미 설치됨: $(gh --version | head -n 1 | awk '{print $3}')"
    return 0
  fi

  if [ "$MACHINE" = "Mac" ]; then
    brew install gh
  elif has apt-get; then
    # 공식 apt 저장소 (https://github.com/cli/cli/blob/trunk/docs/install_linux.md)
    local key
    key="$(mktemp)"
    fetch https://cli.github.com/packages/githubcli-archive-keyring.gpg "$key"
    sudo mkdir -p -m 755 /etc/apt/keyrings
    sudo install -m 0644 "$key" /etc/apt/keyrings/githubcli-archive-keyring.gpg
    rm -f "$key"
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
      | sudo tee /etc/apt/sources.list.d/github-cli.list > /dev/null
    sudo apt-get update
    sudo apt-get install -y gh
  else
    echo "⚠️  gh 자동 설치는 Ubuntu/Debian에서만 지원됩니다: https://github.com/cli/cli#installation"
    return 1
  fi

  check_installed gh
  echo "💡 인증: gh auth login"
}

install_awscli() {
  if has aws; then
    echo "✅ AWS CLI 이미 설치됨: $(aws --version 2>&1 | awk '{print $1}')"
    return 0
  fi

  if [ "$MACHINE" = "Mac" ]; then
    brew install awscli
  else
    # 공식 v2 번들 설치. uname -m 값(x86_64 / aarch64)이 AWS 파일명 규칙과 같다.
    # https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html
    local tmp_dir rc=0
    tmp_dir="$(mktemp -d)"
    fetch "https://awscli.amazonaws.com/awscli-exe-linux-$(uname -m).zip" "$tmp_dir/awscliv2.zip" &&
      unzip -q "$tmp_dir/awscliv2.zip" -d "$tmp_dir" &&
      sudo "$tmp_dir/aws/install" --update || rc=$?
    rm -rf "$tmp_dir"
    [ "$rc" -eq 0 ] || return "$rc"
  fi

  check_installed aws "AWS CLI"
}

# ========================================
# 설치 실행
# ========================================
# 하나가 실패해도 나머지는 계속 설치한다. 실패 목록은 마지막에 요약한다.

section "Terraform 설치"
try "terraform" install_terraform
echo ""

section "OpenTofu 설치 (Terraform 오픈소스 포크)"
try "opentofu" install_opentofu
echo ""

section "jq 설치 (JSON 파싱)"
try "jq" install_jq
echo ""

section "yq 설치 (YAML 파싱)"
try "yq" install_yq
echo ""

section "yamllint 설치 (YAML 린터)"
try "yamllint" install_yamllint
echo ""

section "hadolint 설치 (Dockerfile 린터)"
try "hadolint" install_hadolint
echo ""

section "추가 도구 (tflint, trivy)"
if ask "추가 DevOps 도구를 설치하시겠습니까? (tflint, trivy)" Y; then
  try "tflint" install_tflint
  try "trivy" install_trivy
else
  echo "⏭️  tflint, trivy 설치를 건너뜁니다."
fi
echo ""

section "gh 설치 (GitHub CLI)"
try "gh" install_gh
echo ""

section "AWS CLI 설치 (v2)"
try "aws" install_awscli
echo ""

echo "=========================================="
echo "📚 설치된 DevOps 도구"
echo "=========================================="
command -v terraform &> /dev/null && echo "   - terraform: $(terraform --version | head -n 1 | awk '{print $2}')"
command -v tofu &> /dev/null && echo "   - opentofu: $(tofu --version | head -n 1 | awk '{print $2}')"
command -v jq &> /dev/null && echo "   - jq: $(jq --version)"
command -v yq &> /dev/null && echo "   - yq: $(yq --version | head -n 1)"
command -v yamllint &> /dev/null && echo "   - yamllint: $(yamllint --version)"
command -v hadolint &> /dev/null && echo "   - hadolint: $(hadolint --version | head -n 1)"
command -v tflint &> /dev/null && echo "   - tflint: $(tflint --version | head -n 1)"
command -v trivy &> /dev/null && echo "   - trivy: $(trivy --version | head -n 1)"
command -v gh &> /dev/null && echo "   - gh: $(gh --version | head -n 1 | awk '{print $3}')"
command -v aws &> /dev/null && echo "   - aws: $(aws --version 2>&1 | awk '{print $1}')"
echo ""
echo "🧪 테스트:"
echo "   terraform --version"
echo "   echo '{\"name\":\"test\"}' | jq '.name'"
echo "   echo 'name: test' | yq '.name'"
echo "   aws --version"
echo ""

if ! report_failures; then
  exit 1
fi
echo "✅ DevOps 도구 설치 완료!"
