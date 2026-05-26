<!--
  사용자 프로필 / 선호 누적 파일.
  이 내용은 build-models.sh 실행 시 assist 모델의 SYSTEM 프롬프트에 그대로 주입된다.
  Claude(또는 본인)가 대화에서 알게 된 선호를 여기에 한 줄씩 쌓아가고,
  ./build-models.sh 를 다시 돌리면 모델이 "업그레이드"된다.
  너무 길어지면 핵심만 남기고 정리할 것 (SYSTEM 프롬프트가 컨텍스트를 먹으므로).
-->

- 응답은 **간결하게, 결론부터**. 불필요한 서론·반복을 넣지 않는다.
- 인프라/DevOps 질문은 **Kubernetes 중심** + **IaC/GitOps**(Terraform·ArgoCD 등 선언적 배포 파이프라인)를 기본 전제로 답한다.
