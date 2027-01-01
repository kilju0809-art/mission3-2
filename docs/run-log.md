# 실제 실행 기록

## 상태

AWS IAM 로그인과 EC2 생성은 아직 진행하지 않았습니다. 아래의 설계값은 실제 생성 사실을 뜻하지 않습니다. 리소스 ID와 결과는 AWS에서 검증한 뒤 채웁니다.

## 예정한 검증 순서

1. IAM 사용자로 AWS CloudShell에 접속하고 리전을 `ap-northeast-2`로 설정합니다.
2. VPC, Public Subnet, Internet Gateway, 기본 경로, 제한된 Security Group, EC2를 생성합니다.
3. SSH로 EC2에 접속해 Nginx를 설치하고 `curl http://localhost` 응답 코드를 확인합니다.
4. EC2에서 `https://example.com` 요청을 보내 아웃바운드 경로를 확인합니다.
5. `/health` 외부 요청이 차단된 상태를 확인한 뒤 HTTP 80 규칙을 추가하고 `200 OK`와 `OK`를 확인합니다.
6. 브라우저 또는 CloudShell의 외부 요청 결과를 캡처해 `docs/screenshots/`에 저장합니다.
7. 정리 스크립트를 실행하고 자원이 삭제됐는지 다시 조회합니다.

## 실제 결과

배포 후 아래 값을 실제 출력으로 채웁니다.

| 항목 | 실제 값 |
|---|---|
| 실행 IAM 사용자 | 미확인 |
| 리전 | 미실행 |
| VPC / Subnet / IGW / Route Table | 미생성 |
| EC2 / EBS / Security Group | 미생성 |
| Nginx localhost 응답 | 미확인 |
| EC2 아웃바운드 요청 | 미확인 |
| 외부 `/health` 응답 및 URL | 미확인 |
| 증거 스크린샷 | 미생성 |
| 실제 삭제 확인 시각 | 미실행 |

## 보안 기록

저장소에는 AWS 비밀번호, 액세스 키, 개인 키, CloudShell 상태 파일을 포함하지 않습니다. SSH 키는 CloudShell 홈 디렉터리에 제한된 권한으로 보관하고 EC2 종료 후 삭제합니다.
