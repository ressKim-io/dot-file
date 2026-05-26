# ========================================
# 로컬 LLM 비서 (ollama + aider) 환경
# install.sh 가 ~/.zshrc 에서 이 파일을 source 한다.
# ========================================

if command -v ollama &> /dev/null; then
  export OLLAMA_API_BASE="http://127.0.0.1:11434"

  alias assist='ollama run assist'   # 일반 지식/채팅 비서 (Go·인프라·DevOps·AX)
  alias ai='ollama run assist'       # 짧은 별칭
  alias coder='ollama run coder'     # 코딩 모델 직접 대화

  # 비서 모델 재빌드 (PROFILE/CONVENTIONS 수정 후)
  alias assist-rebuild='bash "$HOME/my-file/dot-file/ai/build-models.sh"'
fi
