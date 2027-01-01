# 트러블슈팅 보고서

## 실제 장애 1 — Amazon Linux 2023 패키지 충돌

| 단계 | 명령과 관찰 결과 |
|---|---|
| 증상 | SSH 배포 중 `sudo dnf install -y nginx curl` 단계에서 설치가 중단됐습니다. |
| 가설 | 네트워크 문제 또는 기존 curl-minimal과 curl 패키지 충돌을 의심했습니다. |
| 검증 | DNF가 기존 curl-minimal과의 충돌을 보고했습니다. 오류 원문은 남아 있지 않아 요약으로 기록합니다. |
| 조치 | 기존 curl-minimal을 유지하고 [배포 스크립트](../scripts/publish-cloudshell.sh)에서 `sudo dnf install -y nginx`만 실행하도록 수정했습니다. |
| 결과 | 같은 서버에서 재배포 후 Nginx 기동과 아래 두 요청이 성공했습니다. 별도 curl 패키지 설치가 필요 없음을 확인했습니다. |

## 외부 접속 문제 — 가설별 검증과 실행 로그

2027-01-01 서울 리전에서 관찰한 출력 발췌입니다. 첫 두 줄은 EC2에서, 마지막 응답은 EC2 밖의 CloudShell에서 확인했습니다.

```text
example.com HTTP 200
localhost HTTP 200

Fri, 01 Jan 2027 09:32:32 GMT
HTTP/1.1 200 OK
Server: nginx/1.30.8
Content-Length: 3

OK
```

| 가설 | 검증 명령 | 관찰 및 판단 |
|---|---|---|
| 인터넷 경로가 끊겼다 | `curl -sS -o /dev/null -w "example.com HTTP %{http_code}" https://example.com` | 200이므로 해당 시점의 외부 HTTPS 통신은 성공했습니다. 외부에서 들어오는 80번 연결은 따로 확인해야 합니다. |
| Nginx가 응답하지 않는다 | `curl -sS -o /dev/null -w "localhost HTTP %{http_code}" http://localhost` | 200이므로 로컬 HTTP 서비스가 응답했습니다. |
| SG에 TCP 80 허용이 빠졌다 | [검증 스크립트](../scripts/enable-http-verify.sh)에서 규칙 추가 전 `curl --connect-timeout 3 --max-time 5 "$URL"`, 추가 후 `curl -i "$URL"` | SSH /32를 유지하고 HTTP 80을 공개한 뒤 [외부 응답](screenshots/health-check-response.txt)에서 200과 OK를 확인했습니다. 변경 전 오류 원문과 시각은 보존되지 않아 차단 원인을 단정할 수 없습니다. |

### 재현 시 확인 순서

배포 중 CloudShell에서 `source ~/mission3-2-state.env`로 해당 실습 ID를 불러옵니다. 아래는 추가 진단용 명령입니다.

1. `aws ec2 describe-route-tables --route-table-ids "$ROUTE_TABLE_ID"`에서 서브넷 연결과 기본 경로의 IGW 대상 및 active 상태를 확인합니다.
2. `aws ec2 describe-security-groups --group-ids "$SG_ID"`의 IpPermissions에서 TCP 80과 22의 소스 범위를 비교합니다.
3. EC2에서 `sudo systemctl status nginx`, `sudo ss -lntp`로 기동과 80번 수신을 확인합니다. `/var/log/nginx/access.log`에서 요청 시각과 경로를 찾고 403·404이면 파일 권한과 배포 위치를 `/var/log/nginx/error.log`와 대조합니다.
4. 변경 전후 같은 URL로 요청하고 시각, curl 종료 코드, 오류 메시지, 응답 본문을 함께 보관합니다. 연결 실패만으로 SG 차단과 라우팅 오류를 구별할 수 없습니다.

## 오류별 확인 가이드

| 증상 | 먼저 확인할 항목 | 안전한 조치 |
|---|---|---|
| SSH 연결 시간 초과 | Security Group의 22번 포트 소스가 CloudShell 출구 IP `/32`인지, 인스턴스가 실행 중인지 확인 | 현재 출구 IP만 `/32`로 허용하고 전체 공개 SSH는 만들지 않음 |
| 외부 HTTP 시간 초과 | EC2 퍼블릭 IP, Subnet 기본 경로, IGW 연결, Security Group TCP 80 확인 | 빠진 경로 또는 HTTP 규칙만 추가한 뒤 외부 요청 재검증 |
| localhost 응답이 200이 아님 | `systemctl status nginx`, Nginx 로그, 파일 권한 확인 | 원인을 고친 뒤 localhost와 외부 `/health`를 각각 다시 확인 |
| AWS `AccessDenied` | 실패한 API 작업과 현재 IAM 정책 확인 | 필요한 EC2/VPC 작업만 관리자에게 요청하고 관리자 권한을 추가하지 않음 |
