# mission3-2 — 해보소 요가 웹사이트 클라우드 배포

기존 해보소 요가 정적 홈페이지를 AWS 서울 리전의 EC2에 배포하는 과제입니다. HTML, CSS, JavaScript와 이미지 파일은 `site/`에 있습니다.

> AWS 로그인 복구와 실제 배포가 아직 끝나지 않았습니다. 아래 주소, 실행 결과, 정리 완료 표시는 AWS에서 확인한 뒤 기록합니다.

## 과제 산출물

- [네트워크 아키텍처](docs/architecture.pdf)
- [실행 기록 및 외부 접속 증거](docs/run-log.md)
- [트러블슈팅](docs/troubleshooting.md)
- [자원 정리 체크리스트](docs/cleanup-checklist.md)

## 외부 접속 검증

- 방식: **B — `GET http://<퍼블릭 IP>/health`**
- URL: 배포 및 외부 검증 후 실제 주소를 기록합니다.
- 응답: 배포 후 `200 OK`와 `OK` 본문을 확인하고 스크린샷을 `docs/screenshots/`에 저장합니다.

## 설계

- 리전: `ap-northeast-2` (서울)
- VPC: `10.32.0.0/16`
- Public Subnet: `10.32.1.0/24`
- Route Table: `0.0.0.0/0` → Internet Gateway
- EC2: Amazon Linux 2023, `t3.micro`, 8 GiB `gp3`
- Security Group: HTTP 80은 `0.0.0.0/0`; SSH 22는 CloudShell 공인 출구 IP `/32`만 허용
- HTTP 규칙은 네트워크 문제 재현을 위해 인스턴스 배포 후 추가합니다. SSH 외의 포트는 공개하지 않습니다.
- Elastic IP, NAT Gateway, Load Balancer, RDS는 만들지 않습니다.

## 권한

실습 명령은 별도 IAM 사용자로 실행합니다. 루트 계정은 실습 리소스 생성에 사용하지 않습니다. 현재 IAM 로그인 암호를 확인할 수 없어 로그인이 복구되는 대로 실제 연결 정책을 확인해 기록합니다. 과제에서 요구하는 최소 권한 정책이 확인되지 않으면 그 사실을 문서에 남기며 최소 권한이라고 과장하지 않습니다.

## 배포 순서

AWS CloudShell에서 이 공개 저장소를 복제한 뒤 아래 스크립트를 순서대로 실행합니다.

```bash
git clone https://github.com/kilju0809-art/mission3-2.git
cd mission3-2
bash scripts/deploy-cloudshell.sh
bash scripts/publish-cloudshell.sh "$PWD/site"
bash scripts/enable-http-verify.sh
```

`deploy-cloudshell.sh`는 AWS 리소스 ID와 개인 키 경로를 CloudShell의 `~/mission3-2-state.env`에만 저장합니다. 개인 키와 AWS 인증 정보는 저장소에 넣지 않습니다.

정리할 때 CloudShell에서 같은 저장소 폴더에서 실행합니다.

```bash
bash scripts/cleanup-cloudshell.sh
```

정리 스크립트는 이 실습에서 기록한 ID만 대상으로 합니다. EC2, EBS, Security Group, 키 페어, Route Table, Internet Gateway, Subnet, VPC를 삭제하고 Elastic IP는 애초에 만들지 않았음을 확인합니다.

## 실제 실행 근거

실제 명령 출력, 리소스 ID, 접속 URL, 스크린샷 경로와 삭제 확인은 [실행 기록](docs/run-log.md) 및 [정리 체크리스트](docs/cleanup-checklist.md)에 추가합니다. 이 README의 설계값은 계획값이며 실제 실행 전의 결과로 취급하지 않습니다.
