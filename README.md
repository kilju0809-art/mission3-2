# mission3-2 — 해보소 요가 사이트 AWS 배포

기존 해보소 요가 정적 홈페이지를 AWS 서울 리전의 EC2 인스턴스에 올려 HTTP로 확인하는 과제입니다. HTML, CSS, JavaScript와 이미지 파일은 site/에 있습니다.

## 과제 산출물

- [네트워크 아키텍처](docs/architecture.pdf)
- [실행 기록](docs/run-log.md)
- [트러블슈팅](docs/troubleshooting.md)
- [자원 정리 및 과금 안내](docs/cleanup-checklist.md)
- [외부 /health 응답 기록](docs/screenshots/health-check-response.txt)

## 배포 구성

- 리전: ap-northeast-2 (서울)
- 네트워크: VPC, 퍼블릭 서브넷, Internet Gateway, 라우팅 테이블
- 웹 서버: Amazon Linux 2023, t3.micro EC2, Nginx
- 웹 파일: site/의 정적 파일
- 공인 접속: 실습 중 HTTP 80으로 /health 요청을 확인했습니다. SSH는 CloudShell 출구 주소만 허용했습니다.

## 실행 순서

CloudShell에서 다음 스크립트를 실행합니다.

```bash
git clone https://github.com/kilju0809-art/mission3-2.git
cd mission3-2
bash scripts/deploy-cloudshell.sh
bash scripts/publish-cloudshell.sh "$PWD/site"
bash scripts/enable-http-verify.sh
```

배포 과정에서 처음에는 nginx와 curl을 함께 설치하려다 Amazon Linux의 curl-minimal 패키지와 충돌했습니다. curl은 이미 설치된 curl-minimal을 사용하고 설치 명령에는 nginx만 남겨 문제를 해결했습니다.

## 확인 결과

임시 공개 주소에 GET /health를 요청해 HTTP 200 OK와 OK 본문을 받았습니다. [민감정보를 뺀 응답 기록](docs/screenshots/health-check-response.txt)에서 확인할 수 있습니다. 임시 공인 IP는 공개 저장소에 올리지 않았습니다. 실제 PNG 화면 캡처는 저장소에 없습니다.

## 자원 정리

2027-01-01 09:37 UTC에 정리 스크립트를 실행했습니다. EC2는 terminated 상태이고, 프로젝트 EBS 볼륨은 0개입니다. 키 페어, 보안 그룹, 라우팅 테이블, Internet Gateway, 서브넷, VPC도 삭제를 확인했습니다. Elastic IP는 없으며 NAT Gateway, 로드 밸런서, RDS는 만들지 않았습니다.

```bash
bash scripts/cleanup-cloudshell.sh
```

정리 후에는 웹사이트에 접속할 수 없습니다. 비용 콘솔 접근 권한이 없어 실제 청구액은 확인하지 못했으며, 정리 전 사용 시간의 요금이 청구 내역에 나중에 나타날 수 있습니다.

## 보안

AWS 비밀번호, 액세스 키, 개인 키, 계정 번호와 임시 공인 IP는 저장소에 포함하지 않았습니다. 배포 상태 파일은 CloudShell 홈에만 두었고, 정리 과정에서 개인 키 파일을 삭제했습니다.
