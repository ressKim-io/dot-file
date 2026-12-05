# font - 터미널 폰트 통일

맥(Ghostty), Windows(Windows Terminal, WSL 용), Linux 데스크톱이 같은 폰트로 그리게 합니다.

| 용도 | 폰트 | 버전 (고정) |
|------|------|------|
| 영문·아이콘 | **JetBrainsMono Nerd Font Mono** | Nerd Fonts v3.5.1 |
| 한글 (폴백) | **D2Coding** | 1.4.0 |

- **Mono 변형**: 아이콘이 한 칸에 맞아 Ghostty 와 Windows Terminal 에서 모양이 같습니다.
  nvim 의 blink.cmp `nerd_font_variant = 'mono'` 와 짝입니다.
- **D2Coding**: JetBrains Mono 에는 한글이 없습니다. 지정하지 않으면 OS 마다 다른 폰트
  (맥은 우연히 설치돼 있던 D2Coding, Windows 는 시스템 폴백)로 그려집니다.

---

## 폰트는 화면을 그리는 쪽에 있어야 한다

폰트는 셸이나 nvim 이 도는 머신이 아니라 **화면을 그리는 터미널**이 씁니다.

| 상황 | 화면을 그리는 것 | 이 스크립트를 실행할 곳 |
|------|------|------|
| 맥에서 작업 | 맥의 Ghostty | 맥 |
| Windows 에서 WSL 사용 | Windows Terminal | WSL 안 (Windows 에 설치된다) |
| 맥에서 `ssh` 로 WSL/서버 접속 | **맥의 Ghostty** | 맥 (서버에는 필요 없다) |
| Linux 데스크톱 | 그 Linux 의 터미널 | 그 Linux |

```bash
cd font
./install.sh            # 설치 + 터미널 설정
./install.sh --test     # 확인용 글자 출력
./install.sh --clean    # 예전 설치기가 남긴 폰트를 묻지 않고 지운다
./install.sh --force    # Linux: 화면이 없거나 SSH 접속이어도 이 머신에 설치
```

`ASSUME_YES=1` 이거나 터미널이 없으면 질문에 기본값으로 답합니다. 폰트 삭제 질문의 기본값은 N 입니다.

---

## OS 별로 하는 일

### macOS
- `~/Library/Fonts` 에 설치합니다.
- **Ghostty**: 설정 파일(`~/.config/ghostty/config` 등) 끝에 관리 블록을 넣어
  레포의 [`ghostty.conf`](ghostty.conf) 를 `config-file` 로 불러옵니다.
  - Ghostty 는 `config-file` 로 부른 파일을 본 설정을 다 읽은 **뒤에** 적용하므로, 본 설정에
    `font-family` 가 있어도 `ghostty.conf` 가 이깁니다. 레포 파일을 고치면 설정 다시 읽기
    (Cmd+Shift+,)만으로 반영됩니다.
  - 끝나면 `ghostty +show-face` 로 영문·아이콘·한글을 실제로 어떤 폰트로 그리는지 확인합니다.
- **iTerm2**: 안내만 합니다 (Profiles → Text → Font, non-ASCII font).

### WSL → Windows
- WSL 안이 아니라 **Windows 에 현재 사용자용으로** 설치합니다 (관리자 권한 불필요).
  [`install-windows-fonts.ps1`](install-windows-fonts.ps1) 이 `%LOCALAPPDATA%\Microsoft\Windows\Fonts`
  에 복사하고 `HKCU\...\Fonts` 에 등록합니다. Windows 가 WSL 용 Ubuntu Sans Mono 를 등록한 것과
  같은 방식입니다.
- **Windows Terminal**: `settings.json` 을 백업한 뒤 `font.face` 를
  `"JetBrainsMono Nerd Font Mono, D2Coding"` 으로 바꿉니다 (쉼표 목록 = 폴백 순서, WT 1.21+).
  - `profiles.defaults` 만 바꿉니다. WSL 이 Fragments 로 만드는 Ubuntu 프로필에는
    `Ubuntu Sans Mono` 가 들어 있지만 `profiles.defaults` 가 그보다 우선합니다
    (WT 소스의 `SettingsLoader::FinalizeLayering` 이 defaults 를 가장 중요한 부모로 붙인다).
    프로필 항목에 직접 넣지 않는 이유는, 그러면 나중에 기본값 글꼴을 바꿔도 그 프로필만
    안 바뀌기 때문입니다. 사용자가 프로필에 따로 지정한 글꼴이 있으면 알려만 줍니다.
  - 주석이 든 settings.json 은 손대지 않고 수동 방법을 안내합니다.
  - 새 폰트는 Windows Terminal 을 **완전히 닫았다가 다시 열어야** 보입니다.
- WSL 의 `~/.local/share/fonts` 에 예전 설치기가 넣은 폰트(96개, 233MB)를 정리합니다.

### Linux 데스크톱
- `~/.local/share/fonts/dot-file/` 에 설치하고 `fc-cache` 를 돌립니다. Ghostty 가 있으면 맥과 같이 설정합니다.
- SSH 접속이거나 화면(`DISPLAY`/`WAYLAND_DISPLAY`)이 없으면 설치하지 않습니다 (`--force` 로 강제).

---

## 확인

```bash
./install.sh --test
```

아이콘이 네모·물음표 없이 보이고, `|한글정렬|` 과 `|abcdefgh|` 의 `|` 가 같은 열이면 맞습니다.
터미널은 자기가 쓰는 폰트를 알려 주지 않으므로, 특히 SSH 로 접속한 셸에서는 이렇게 눈으로 보는
것이 유일한 확인 방법입니다 (그때 확인되는 것은 **접속한 쪽** 터미널의 폰트입니다).

맥에서는 Ghostty 에 직접 물어볼 수도 있습니다:

```bash
ghostty +show-face --cp=0xf07b   # 아이콘 → JetBrainsMono Nerd Font Mono
ghostty +show-face --cp=0xd55c   # 한     → D2Coding
```

---

## 예전에 통일이 실패한 이유 (2026-12 확인)

1. **설치만 하고 쓰지 않았다.** prerequisites·nvim 설치기가 폰트 파일만 복사하고 터미널 설정은
   바꾸지 않았다. 맥에 Nerd Font 가 설치돼 있었지만 Ghostty 는 `font-family = "JetBrains Mono"`
   (Nerd Font 아님), iTerm2 는 JetBrains Mono NL 을 쓰고 있었다. Ghostty 가 내장
   "Symbols Nerd Font" 로 아이콘을 그려서 아무도 몰랐다.
2. **설치 위치가 틀렸다.** 스크립트가 도는 머신에 설치했다. WSL 에는 233MB 가 들어갔지만
   Windows Terminal 은 쓰지 못하고, Windows 에는 폰트가 없었다.
3. **버전이 달랐다.** `releases/latest` 를 받아서 설치한 날짜마다 달랐다
   (맥 3.4.0, WSL 3.5.1, winget 의 DEVCOM.JetBrainsMonoNerdFont 3.3.0).
4. **한글을 지정하지 않았다.** OS 마다 다른 폴백 폰트로 그려졌다.

그래서 이 모듈은 폰트 정의를 한 곳에 두고, 버전과 SHA256 을 고정하고, 화면을 그리는 쪽에 설치하고,
터미널 설정까지 바꾼 다음, 실제로 그 폰트로 그리는지 확인합니다.

---

## 버전 올리기

`install.sh` 맨 위의 `NERD_FONTS_VERSION` / `NERD_FONTS_URL` / `NERD_FONTS_SHA256`
(또는 D2Coding 세 줄)을 함께 바꿉니다. SHA256 은 Nerd Fonts 릴리스의 `SHA-256.txt`,
또는 GitHub 릴리스 asset 의 digest 와 대조합니다:

```bash
gh api repos/ryanoasis/nerd-fonts/releases/tags/<버전> \
  --jq '.assets[] | select(.name=="JetBrainsMono.tar.xz") | .digest'
```

설치된 버전은 `~/.local/state/dot-file/fonts-{mac,linux,windows}` 에 기록되므로, 값을 바꾸고
다시 실행하면 각 머신에서 새 버전으로 바뀝니다. 패밀리 이름을 바꿀 때는 `ghostty.conf` 도
같이 고칩니다 (다르면 `install.sh` 가 멈춥니다).

---

## 주의 (모두 실제로 겪거나 실험으로 확인한 것)

- **WSL 에서 Windows 프로그램을 부를 때는 `< /dev/null`.** Windows 프로그램은 WSL 쪽 stdin 을
  읽어서, 스크립트가 heredoc·파이프로 실행될 때 남은 입력을 먹거나 멈춘다 (`reg.exe` 로 확인).
- **PowerShell 코드는 `-EncodedCommand` 로**, 진행률은 끄고 출력은 UTF-8 로. 출력을
  리다이렉트하면 PowerShell 5.1 이 진행률·오류를 CLIXML 로 stderr 에 쓰고, 한국어 메시지는
  CP949 라 깨진다.
- **`.ps1` 은 ASCII 만.** PowerShell 5.1 은 BOM 없는 `.ps1` 을 ANSI 코드 페이지로 읽어서 UTF-8
  한글이 깨진다 (`throw "boom 한글"` → `boom ?쒓?`).
- **Ghostty CLI 출력은 파일로 받는다.** `ghostty +show-config` 등은 stdout 을 non-blocking 으로
  바꿔서, 같은 파이프에 이어서 쓰는 다른 명령의 출력이 사라진다.
- **Ghostty 의 `font-family` 는 누적 목록이다.** 덮어쓰려면 `font-family = ""` 로 먼저 비운다.
