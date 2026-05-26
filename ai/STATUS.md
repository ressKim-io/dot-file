# 진행 상태 (세션 끊김 대비 체크리스트)

> 세션이 끊기면 이 파일을 보고 이어서 진행한다. `install.sh` 는 멱등하므로 그냥 다시 돌려도 된다.
> 관련 설계 전문: `~/.claude/plans/mellow-snuggling-kahn.md`

## 환경 (복원된 사실)
- ollama 0.24.0 `~/.local/bin` / 부팅 자동실행(systemd --user + linger) ✅
- aider 0.86.2 (uv tool, Python 3.12.13) — 시스템 Python 3.14라 pipx 불가, **uv 로만 관리** ✅
- GPU RTX 4060 Ti VRAM 8GB → 7~8B 모델만, 컨텍스트 8192

## 체크리스트
- [x] `qwen2.5-coder:7b` (코딩 베이스)
- [x] `qwen2.5:7b` (일반지식 베이스) — pull 완료
- [x] 커스텀 모델 `assist`, `coder` 빌드  (build-models.sh)
- [x] aider 설정 $HOME 설치  (install.sh) — ~/.aider.conf.yml, ~/.aider.model.settings.yml, ~/.aider/CONVENTIONS.md
- [x] `~/.zshrc` 블록 추가  (install.sh)
- [x] end-to-end 검증 — assist 한국어 응답 / aider `ollama_chat/coder` 연결 + CONVENTIONS 로드 / 튜닝 재빌드(`[TUNING-OK]` 반영) 모두 확인 (2026-05-26)
- [x] PROFILE.md 초기 선호 채우기 — 간결·결론 중심 / Kubernetes·IaC·GitOps 중심 (2026-05-26)

## ✅ 셋업 전부 완료. 이후로는 대화하며 PROFILE/CONVENTIONS 누적 → `assist-rebuild` 로 점진 튜닝.

## 튜닝 워크플로
PROFILE.md(선호) / CONVENTIONS.md(코딩규칙) 에 누적 → `assist-rebuild`(=build-models.sh) → 모델 업그레이드.
