# AWS 자원 정리 체크리스트

## 실행 상태

아직 AWS IAM 로그인과 배포를 완료하지 못해 자원을 생성하거나 삭제하지 않았습니다. 따라서 현재 상태는 **정리 미실행**입니다. 배포가 끝난 뒤 CloudShell의 `scripts/cleanup-cloudshell.sh`를 실행하고 조회 결과를 기록합니다.

## 확인 항목

| 자원 | 정리 방법 | 실제 확인 |
|---|---|---|
| EC2 | Terminate 후 상태 조회 | 미실행 |
| EBS | 연결/미사용 볼륨을 실습 태그로 조회 후 삭제 | 미실행 |
| Elastic IP | 실습에서 생성하지 않음; 리소스 조회로 재확인 | 미실행 |
| Security Group | EC2 종료 후 실습 SG 삭제 | 미실행 |
| 키 페어 | AWS 키 페어 및 CloudShell 개인 키 파일 삭제 | 미실행 |
| Route Table | 실습 연결 해제 후 삭제 | 미실행 |
| Internet Gateway | VPC에서 분리 후 삭제 | 미실행 |
| Subnet | 삭제 | 미실행 |
| VPC | 삭제 | 미실행 |
| NAT Gateway / ELB / RDS | 생성하지 않음 | 미실행 |
| Billing | 삭제 후 청구 대시보드 확인 권장 | 미실행 |

정리 스크립트는 `~/mission3-2-state.env`에 기록된 리소스 ID만 대상으로 합니다. 실제 실행 시각, CloudShell 출력의 조회 근거와 계정 식별 정보를 가린 청구 화면 여부를 아래에 추가합니다.

## 실제 정리 근거

- 실행 IAM 사용자: 미확인
- 정리 실행 시각: 미실행
- EC2 종료 ID / 상태: 미실행
- EBS 삭제 확인: 미실행
- Elastic IP 미생성 확인: 미실행
- IGW / Subnet / Route Table / VPC 삭제 확인: 미실행
- Billing 확인: 미실행
