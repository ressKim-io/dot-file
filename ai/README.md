# ai — 로컬 LLM 개인 비서 (ollama + aider)

로컬에서 도는 LLM 비서 설정 모듈. 두 가지 용도:

1. **일반 채팅 + 지식 질의** (`assist` 모델) — Go·인프라·DevOps·AX
2. **코드 구현** (`aider` + `coder` 모델) — Claude 가 짠 plan 을 받아 구현

## 설치

```bash
cd ~/my-file/dot-file/ai
./install.sh        # 멱등 — 여러 번 돌려도 안전
source ~/.zshrc
```

전제: `ollama`(부팅 자동실행 설정됨)와 `aider`(uv tool)가 설치돼 있어야 함.
> ⚠️ aider 는 시스템 Python(3.14)과 호환 안 됨 → **반드시 uv 로 관리**: `uv tool install aider-chat`, `uv tool upgrade aider-chat`.

## 사용

```bash
assist "쿠버네티스 HPA 와 VPA 차이 설명해줘"   # 일반 지식 비서 (= ai)
cd <코드 디렉터리> && aider                      # 코드 구현 (coder 모델 자동 연결)
```

## 구성

| 파일 | 역할 |
|------|------|
| `install.sh` | 멱등 설치: 모델 빌드 + 설정 복사 + zshrc 블록 |
| `build-models.sh` | `assist`/`coder` 커스텀 모델 (재)빌드 |
| `modelfiles/` | Modelfile (assist 는 템플릿+PROFILE 주입, coder 는 컨텍스트 확장) |
| `PROFILE.md` | **사용자 선호 누적** → assist SYSTEM 프롬프트에 주입 |
| `CONVENTIONS.md` | **코딩 규칙 누적** → aider 가 매 세션 자동 로드 |
| `aider/` | `~/.aider.conf.yml`, `~/.aider.model.settings.yml` 원본 |
| `ai-aliases.sh` | zshrc 에서 source — env(`OLLAMA_API_BASE`) + alias |
| `STATUS.md` | 진행 체크리스트 (세션 끊김 대비) |

## 튜닝 (나한테 맞게 업그레이드)

비서를 점점 내 취향에 맞추는 흐름:

1. `PROFILE.md` 에 선호를 추가한다 (예: "답변은 결론부터", "Go 외부 의존 최소화").
2. `CONVENTIONS.md` 에 코딩 규칙을 추가한다 (aider 는 재빌드 없이 즉시 반영).
3. `assist-rebuild` (= `./build-models.sh`) 실행 → `assist` 모델이 최신 PROFILE 로 재생성.

> 더 강한 튜닝(실제 가중치 학습, QLoRA)은 데이터가 충분히 쌓인 뒤의 다음 단계. 지금은 프롬프트/컨벤션 누적 방식.
