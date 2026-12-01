# ========================================
# dot-file zsh 설정
# ========================================
# 이 파일은 ~/.zshrc 의 관리 블록(zsh/install.sh 가 만듦)에서 source 된다.
#  - 레포의 이 파일을 고치면 새 셸부터 바로 반영된다 (설치 재실행 불필요)
#  - 이 머신에서만 쓰는 설정은 ~/.zshrc 의 관리 블록 아래에 적는다
#  - PATH 는 여기서 관리한다. 설치 스크립트들은 ~/.zshrc 에 PATH 를 쓰지 않는다

# ========================================
# 🧹 PATH 중복 제거
# ========================================
# 여러 설치 프로그램이 각자 PATH를 앞에 덧붙이면서 같은 경로가 여러 번 쌓인다.
# path 배열을 유니크로 선언해두면 이후 모든 대입에서 중복이 자동 제거되고,
# 각 경로는 최초 등장 위치를 유지한다.
typeset -U path PATH

# ========================================
# 🖥️  TERM 보정
# ========================================
# 접속한 터미널의 TERM(예: Ghostty 의 xterm-ghostty)에 맞는 terminfo 가 이 머신에 없을 때만
# xterm-256color 로 바꾼다. 예전처럼 무조건 덮어쓰면 tmux 안의 tmux-256color 까지 바뀌어
# nvim 의 이탤릭·undercurl 이 깨지고, Ghostty 고유 기능도 못 쓴다.
# 원격 호스트에 Ghostty terminfo 설치: infocmp -x xterm-ghostty | ssh <host> -- tic -x -
if [[ -n $TERM ]] && ! infocmp "$TERM" &>/dev/null; then
    export TERM=xterm-256color
fi

# ========================================
# 🎨 Oh My Zsh 설정
# ========================================

# Path to your Oh My Zsh installation
export ZSH="$HOME/.oh-my-zsh"

# ========================================
# 🖥️  호스트 체크 함수
# ========================================
is_mac() {
    [[ "$(uname -s)" == "Darwin" ]]
}

is_wsl() {
    [[ $(uname -r) == *"microsoft"* ]] || [[ $(uname -r) == *"WSL"* ]]
}

is_linux() {
    [[ "$(uname -s)" == "Linux" ]] && ! is_wsl
}

# ========================================
# 🎨 테마 설정
# ========================================
ZSH_THEME="bira"  # Mac/Linux 공통

# ========================================
# 📦 플러그인 설정
# ========================================
plugins=(git)

source $ZSH/oh-my-zsh.sh

# ========================================
# 🖥️  Mac 전용 설정
# ========================================
if is_mac; then
    # zsh-syntax-highlighting (Mac Homebrew)
    # Apple Silicon (M1/M2/M3)
    if [ -f /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]; then
        source /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
    # Intel Mac
    elif [ -f /usr/local/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]; then
        source /usr/local/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
    fi

    # Homebrew paths (Apple Silicon and Intel)
    if [ -d /opt/homebrew/bin ]; then
        export PATH=/opt/homebrew/bin:$PATH
        export HOMEBREW_PREFIX="/opt/homebrew"
    elif [ -d /usr/local/Homebrew ]; then
        export PATH=/usr/local/bin:$PATH
        export HOMEBREW_PREFIX="/usr/local"
    fi

    # python alias (경로 자동 감지)
    if [ -f "$HOMEBREW_PREFIX/bin/python3" ]; then
        alias python="$HOMEBREW_PREFIX/bin/python3"
        alias py="$HOMEBREW_PREFIX/bin/python3"
    fi

    # Ruby (Mac Homebrew)
    if [ -d "$HOMEBREW_PREFIX/opt/ruby/bin" ]; then
        export PATH="$HOMEBREW_PREFIX/opt/ruby/bin:$PATH"
    fi

    # Ruby gems
    if command -v gem > /dev/null 2>&1; then
      export PATH="$(gem env home)/bin:$PATH"
    fi
fi

# ========================================
# 🪟 WSL 전용 설정
# ========================================
if is_wsl; then
    # zsh-syntax-highlighting (Linux)
    ZSH_SYNTAX_LINUX="$ZSH_CUSTOM/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
    if [ -f "$ZSH_SYNTAX_LINUX" ]; then
        source "$ZSH_SYNTAX_LINUX"
    fi

    # NVM (Node Version Manager)
    export NVM_DIR="$HOME/.nvm"
    [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
    [ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"

    # Go 설정 (prerequisites는 /usr/local/go에 설치, apt는 /usr/lib/go에 설치)
    if [ -d "/usr/local/go" ]; then
        export GOROOT=/usr/local/go
    elif [ -d "/usr/lib/go" ]; then
        export GOROOT=/usr/lib/go
    fi
    export GOPATH=$HOME/go
    if [ -n "$GOROOT" ]; then
        export PATH=$GOPATH/bin:$GOROOT/bin:$PATH
    fi
    export PATH="$PATH:$HOME/.local/bin"

    # 브라우저 열기 (gh auth login, claude 로그인 등)
    # Ubuntu 26.04 저장소에는 wslu(wslview)가 없어서 Windows 의 explorer.exe 를 쓴다.
    # SSH 로 들어온 세션은 제외: /mnt/c 가 PATH 에 없고, 브라우저가 원격 PC 화면에 뜬다.
    # 그때 gh 는 URL 과 코드를 출력하므로 접속한 쪽 브라우저에서 열면 된다.
    if [[ -z $SSH_CONNECTION && -x /mnt/c/Windows/explorer.exe ]]; then
        export BROWSER=/mnt/c/Windows/explorer.exe
    fi
fi

# ========================================
# 🐧 Linux 전용 설정
# ========================================
if is_linux; then
    # zsh-syntax-highlighting (Linux)
    ZSH_SYNTAX_LINUX="$ZSH_CUSTOM/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
    if [ -f "$ZSH_SYNTAX_LINUX" ]; then
        source "$ZSH_SYNTAX_LINUX"
    fi

    # NVM (Node Version Manager)
    export NVM_DIR="$HOME/.nvm"
    [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
    [ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"

    # Go 설정 (prerequisites에서 설치한 경우)
    if [ -d "/usr/local/go" ]; then
        export PATH=$PATH:/usr/local/go/bin
        export PATH=$PATH:$HOME/go/bin
    fi

    export PATH="$PATH:$HOME/.local/bin"
fi

# ========================================
# 🔧 공통 설정 (Mac & Linux 모두)
# ========================================

# fzf
[ -f ~/.fzf.zsh ] && source ~/.fzf.zsh
# Ubuntu apt로 설치된 fzf는 /usr/share/doc/fzf/examples/ 에 키바인딩 있음
[ -f /usr/share/doc/fzf/examples/key-bindings.zsh ] && source /usr/share/doc/fzf/examples/key-bindings.zsh
[ -f /usr/share/doc/fzf/examples/completion.zsh ]   && source /usr/share/doc/fzf/examples/completion.zsh

# ========================================
# 🎨 모던 CLI 도구 (설치된 경우에만 활성화)
# ========================================

# zoxide: cd 대체 (z <dir>, zi 인터랙티브)
if command -v zoxide &> /dev/null; then
  eval "$(zoxide init zsh)"
fi

# eza: ls 대체 (아이콘/git 상태 지원)
if command -v eza &> /dev/null; then
  alias ls='eza --icons=auto --group-directories-first'
  alias ll='eza -l --icons=auto --group-directories-first --git'
  alias la='eza -la --icons=auto --group-directories-first --git'
  alias lt='eza --tree --level=2 --icons=auto --group-directories-first'
fi

# bat: cat 대체 (Ubuntu는 batcat 이름)
if command -v bat &> /dev/null; then
  alias cat='bat --paging=never'
elif command -v batcat &> /dev/null; then
  alias bat='batcat'
  alias cat='batcat --paging=never'
fi

# git-delta: git 설치 시 pager로 등록되어 있지 않으면 ~/.gitconfig에 추가 권장
# (자동 수정은 하지 않고, 명령어만 안내)
# git config --global core.pager "delta"
# git config --global delta.syntax-theme "Dracula"

# direnv: 프로젝트별 .envrc 자동 로드
if command -v direnv &> /dev/null; then
  eval "$(direnv hook zsh)"
fi

# pipx 로컬 bin 경로
[ -d "$HOME/.local/bin" ] && export PATH="$HOME/.local/bin:$PATH"

# krew (kubectl 플러그인 매니저) PATH
[ -d "${KREW_ROOT:-$HOME/.krew}/bin" ] && export PATH="${KREW_ROOT:-$HOME/.krew}/bin:$PATH"

# Rust (rustup): cargo, rustc, rust-analyzer
# prerequisites 가 rustup 을 --no-modify-path 로 설치하므로 여기서 읽는다.
# (없으면 nvim 의 rustaceanvim 이 rust-analyzer 를 못 찾는다)
[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"

# npm 전역 패키지: 시스템 node 처럼 npm prefix 에 쓰기 권한이 없을 때만 nvim/install.sh 가 만든다
[ -d "$HOME/.npm-global/bin" ] && export PATH="$HOME/.npm-global/bin:$PATH"

# atuin 바이너리 (~/.atuin/bin). 셸 연동은 아래 opt-in 블록에서 켠다
[ -d "$HOME/.atuin/bin" ] && export PATH="$HOME/.atuin/bin:$PATH"

# 호스트 이름 제거
unset HOST

# ========================================
# ☁️  AWS CLI 설정 (선택사항)
# ========================================
# AWS CLI를 사용하는 경우 aws 모듈을 설치하세요:
# cd ~/dotfiles/aws && ./install.sh
#
# 또는 수동 로드:
# AWS_ALIASES="$HOME/dotfiles/aws/aws-aliases.sh"
# [ -f "$AWS_ALIASES" ] && source "$AWS_ALIASES"

# ========================================
# ☸️  Kubernetes 설정 (kubectl/kubectx)
# ========================================
# 참고: kubectl/kubectx 모듈을 설치하면 자동으로 추가됩니다.
#
# 수동 설치 시:
# cd ~/dotfiles/kubectl && ./install.sh
# cd ~/dotfiles/kubectx && ./install.sh

# kubectl 자동완성 (kubectl 설치 시 주석 해제)
if command -v kubectl &> /dev/null; then
  source <(kubectl completion zsh)
  alias k=kubectl
  complete -F __start_kubectl k

  # kubectl alias
  alias kg='kubectl get'
  alias kd='kubectl describe'
  alias kl='kubectl logs'
  alias kex='kubectl exec -it'
  alias kgp='kubectl get pods'
  alias kgpa='kubectl get pods --all-namespaces'
  alias kgs='kubectl get svc'
  alias kgd='kubectl get deploy'
  alias kdel='kubectl delete'
fi

# stern (다중 Pod 로그 tail)
if command -v stern &> /dev/null; then
  alias ks='stern'  # ks <pod-prefix>
fi

# kubectx + kubens (설치 시 주석 해제)
if command -v kubectx &> /dev/null && command -v kubens &> /dev/null; then
  alias kx='kubectx'
  alias kn='kubens'

  # 빠른 환경 전환 함수
  function dev() {
    kubectx dev-cluster
    kubens development
    echo "✅ Dev 환경으로 전환"
  }

  function stg() {
    kubectx staging-cluster
    kubens staging
    echo "✅ Staging 환경으로 전환"
  }

  # 확인 프롬프트: zsh 의 read -p 는 "코프로세스에서 읽기"라 입력을 못 받는다
  # (-p: no coprocess → 항상 "취소됨"). printf + read -r 은 zsh·bash 모두 동작한다.
  function prod() {
    printf '%s' "⚠️  프로덕션으로 전환합니다. 계속하시겠습니까? (y/N): "; read -r confirm
    if [[ "$confirm" == "y" ]]; then
      kubectx prod-cluster
      kubens production
      echo "✅ Production 환경으로 전환"
    else
      echo "❌ 취소됨"
    fi
  }

  # 안전한 컨텍스트 전환
  function kubectx_safe() {
    if [[ "$1" == *"prod"* ]] || [[ "$1" == *"production"* ]]; then
      printf '%s' "⚠️  프로덕션으로 전환합니다. 계속하시겠습니까? (y/N): "; read -r confirm
      if [[ "$confirm" == "y" ]]; then
        kubectx "$1"
      else
        echo "❌ 취소됨"
      fi
    else
      kubectx "$1"
    fi
  }

  # kx를 안전 버전으로 대체
  alias kx=kubectx_safe

  # 현재 상태 확인
  function kube_status() {
    echo "Context:   $(kubectx -c)"
    echo "Namespace: $(kubens -c)"
  }

  alias kstatus=kube_status
fi

# ========================================
# 🎨 프롬프트 커스터마이징
# ========================================

if is_mac; then
    PROMPT='%{$fg_bold[cyan]%}[MAC]%{$reset_color%} %{$fg[cyan]%}[%*]%{$reset_color%}
╭─%{$fg[cyan]%}%n%{$reset_color%}@ %{$fg[green]%}%3~%{$reset_color%}$(git_prompt_info)
╰─%(!.#.$) '
elif is_wsl; then
    PROMPT='%{$fg_bold[yellow]%}[WSL]%{$reset_color%} %{$fg[cyan]%}[%*]%{$reset_color%}
╭─%{$fg[cyan]%}%n%{$reset_color%}@ %{$fg[green]%}%3~%{$reset_color%}$(git_prompt_info)
╰─%(!.#.$) '
elif is_linux; then
    PROMPT='%{$fg_bold[green]%}[LINUX]%{$reset_color%} %{$fg[cyan]%}[%*]%{$reset_color%}
╭─%{$fg[cyan]%}%n%{$reset_color%}@ %{$fg[green]%}%3~%{$reset_color%}$(git_prompt_info)
╰─%(!.#.$) '
else
    # Fallback (알 수 없는 환경)
    PROMPT='%{$fg[cyan]%}[%*]%{$reset_color%}
╭─%{$fg[cyan]%}%n%{$reset_color%}@ %{$fg[green]%}%3~%{$reset_color%}$(git_prompt_info)
╰─%(!.#.$) '
fi

ZSH_THEME_GIT_PROMPT_PREFIX=" ‹"
ZSH_THEME_GIT_PROMPT_SUFFIX="›"
ZSH_THEME_GIT_PROMPT_DIRTY="●"
ZSH_THEME_GIT_PROMPT_CLEAN=""

# ========================================
# 🚀 starship 프롬프트 (opt-in)
# ========================================
# starship은 modern cross-shell 프롬프트입니다.
# 활성화하려면:
#   1. 위 "프롬프트 커스터마이징" 블록의 PROMPT 분기를 주석 처리
#   2. 아래 한 줄을 ~/.zshrc 의 관리 블록 아래에 추가 (또는 여기서 주석 해제)
#   3. 새 셸 시작 또는 source ~/.zshrc
# 설정 파일: ~/.config/starship.toml (없으면 starship preset 추천)
#
# command -v starship &> /dev/null && eval "$(starship init zsh)"

# ========================================
# 🔍 atuin 셸 히스토리 검색 (opt-in)
# ========================================
# atuin은 SQLite 기반 셸 히스토리로 Ctrl+R을 강력한 검색 UI로 대체합니다.
# 활성화하면 기본 fzf 히스토리 검색과 동작이 달라집니다.
# 첫 실행 시 ~/.local/share/atuin/history.db에 기존 히스토리를 import할 수 있습니다:
#   atuin import auto
# 동기화(선택): atuin register / atuin login
#
# command -v atuin &> /dev/null && eval "$(atuin init zsh)"

# ========================================
# 🛠️  mise 다중 런타임 매니저 (opt-in)
# ========================================
# mise는 nvm/asdf 대체로 Node/Go/Python/Terraform 등을
# .tool-versions / .mise.toml로 통합 관리합니다.
# 활성화하면 PATH 우선순위가 mise 쪽으로 바뀌므로 기존 nvm 충돌 가능.
# 마이그레이션:
#   1. 아래 한 줄 주석 해제 + 새 셸
#   2. mise use --global node@lts go@latest python@latest
#   3. (선택) 이 파일의 WSL/Linux 블록에 있는 nvm 로드 주석 처리
#
# [ -x "$HOME/.local/bin/mise" ] && eval "$($HOME/.local/bin/mise activate zsh)" || \
#   command -v mise &> /dev/null && eval "$(mise activate zsh)"
