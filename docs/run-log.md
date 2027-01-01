# mission3-2 실행 기록

## 환경

- 실습 시각: 2027-01-01 (UTC)
- AWS 리전: 서울(ap-northeast-2)
- 콘솔 작업: AWS IAM 사용자
- 웹 서버: Amazon Linux 2023, EC2 t3.micro, Nginx
- 저장소: https://github.com/kilju0809-art/mission3-2

## 배포 및 확인

### SSH 접속과 Nginx 기동 근거

CloudShell에서 ec2-user로 SSH 접속해 임시 폴더를 만들고 SCP로 site/를 전송했습니다. [배포 스크립트](../scripts/publish-cloudshell.sh)는 원격에서 `sudo systemctl enable --now nginx`가 성공해야 다음 curl 명령을 실행합니다. 그 뒤 출력된 두 줄은 다음과 같습니다.

```text
example.com HTTP 200
localhost HTTP 200
```

SSH 로그인 배너와 systemctl 상태 원문은 보관하지 않았습니다. 원격 명령의 실행 순서와 [외부 응답](screenshots/health-check-response.txt)의 Server 헤더(nginx/1.30.8)가 기동 근거입니다. [장애 원인과 수정 과정](troubleshooting.md), [자원별 재조회와 청구 추적](cleanup-checklist.md)을 함께 참고하세요.

CloudShell에서 저장소를 내려받고 bash scripts/publish-cloudshell.sh 명령으로 웹 서버를 구성했습니다. 처음에는 설치 스크립트가 이미 설치된 curl-minimal과 curl 패키지를 함께 설치하려 해 충돌했습니다. curl은 기존 패키지를 사용하도록 설치 목록에서 curl을 제외한 뒤 배포를 완료했습니다.

스크립트에서 외부 연결과 로컬 웹 서버 응답을 확인했고, 임시 공개 주소로 /health를 요청해 HTTP 200과 본문 OK를 받았습니다. 응답 기록은 [health-check-response.txt](screenshots/health-check-response.txt)에 있습니다. 공용 저장소에 계정 번호, 공개 IP, 비밀 키를 남기지 않도록 주소는 기록하지 않았습니다.

## 자원 정리

2027-01-01 09:37 UTC에 bash scripts/cleanup-cloudshell.sh를 실행했습니다. EC2 종료, 키 페어·보안 그룹·라우팅 테이블·인터넷 게이트웨이·서브넷·VPC 삭제를 재조회로 확인했습니다. 프로젝트 태그가 붙은 EBS 볼륨은 0개였고 Elastic IP도 없었습니다. 배포 스크립트는 NAT Gateway, 로드 밸런서, RDS를 만들지 않았습니다.

정리 후에는 웹사이트에 접속할 수 없습니다. 공개 IP는 임시 주소였으며 이 저장소에는 넣지 않았습니다. CloudShell 홈의 실습 상태 파일은 자원 ID 확인용으로 남아 있지만 Git 저장소에는 포함하지 않았고, 개인 키 파일은 정리 과정에서 삭제했습니다. 실제 청구 금액은 비용 콘솔 접근 권한이 없어 확인하지 못했습니다.
