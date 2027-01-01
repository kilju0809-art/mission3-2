# mission3-2 — 해보소 요가 사이트 AWS 배포

기존 해보소 요가 정적 홈페이지를 AWS 서울 리전의 EC2 인스턴스에 올려 HTTP로 확인하는 과제입니다. HTML, CSS, JavaScript와 이미지 파일은 site/에 있습니다.

## 과제 산출물

- [네트워크 아키텍처](docs/architecture.pdf)
- [실행 기록](docs/run-log.md)
- [트러블슈팅](docs/troubleshooting.md)
- [자원 정리 및 과금 안내](docs/cleanup-checklist.md)
- [외부 /health 응답 기록](docs/screenshots/health-check-response.txt)

## 배포 구성

### 네트워크 다이어그램과 요청 경로

[architecture.pdf](docs/architecture.pdf)의 구성을 텍스트로 풀면 다음과 같습니다.

```text
인터넷 방문자 TCP 80           CloudShell 출구 IP/32 TCP 22
           ↓                            ↓
           Internet Gateway (IGW, VPC에 연결)
                        ↕
VPC 10.32.0.0/16 ──────────────────────────────────────
  퍼블릭 서브넷 10.32.1.0/24 (ap-northeast-2a)
  ├─ 연결된 라우팅 테이블
  │  ├─ 10.32.0.0/16 → local
  │  └─ 0.0.0.0/0 → IGW
  └─ EC2 공인 IPv4 ↔ 사설 IPv4 (IGW 주소 변환)
       └─ 네트워크 인터페이스의 보안 그룹(SG)
            ├─ 80 → Nginx → /usr/share/nginx/html/health
            └─ 22 → SSH → ec2-user
       EC2 루트 디스크 → EBS gp3 8 GiB
```

서브넷에 연결한 라우팅 테이블에서 VPC 내부 주소는 더 구체적인 local 경로를 따릅니다. 나머지 IPv4 목적지에는 기본 라우트 `0.0.0.0/0 → IGW`가 필요합니다. 이 경로가 빠지면 EC2가 인터넷 패키지 저장소에 접근하거나 외부 방문자에게 응답을 돌려줄 수 없습니다. 공인 IPv4와 IGW 연결, SG 허용 규칙, 서버의 포트 수신도 각각 필요합니다.

### 포트별 허용 근거와 위험 평가

라우팅 테이블의 `0.0.0.0/0`은 **목적지**이고, SG 인바운드의 같은 표기는 **모든 IPv4 출발지**입니다. SG는 연결 상태를 추적하므로 허용된 요청의 응답을 위해 별도 인바운드 포트를 열 필요가 없습니다.

| TCP 포트 | 허용 범위와 이유 | 위험도와 대응 |
|---|---|---|
| 80 HTTP | 공개 정적 사이트와 외부 검증을 위해 0.0.0.0/0 허용 | 중간. 누구나 요청할 수 있어 스캔과 과도한 요청에 노출되고 평문은 도청·변조될 수 있습니다. 민감한 입력을 받지 않고 실습 후 종료했습니다. |
| 22 SSH | 배포 관리용 CloudShell 출구 IP 한 개만 /32 허용 | 전체 공개 시 높음. 자동 로그인 시도와 키 유출 시 원격 제어 위험 때문에 전체 공개를 금지하고 키 인증을 사용합니다. |
| 443 HTTPS | 인증서와 TLS 리스너가 없어 미허용 | 포트만 열어도 암호화되지 않습니다. 운영 시 인증서를 적용하고 80은 HTTPS 리디렉션으로 제한합니다. |
| 3306 등 나머지 | 정적 사이트에 DB 접속이 필요 없어 허용 규칙 없음 | 관리 서비스나 DB 노출 시 위험이 높아 기본 차단합니다. |

개인 검증은 특정 IP /32, 조직 내부 서비스는 VPN 대역으로 제한할 수 있습니다. 공개 운영 시에는 ALB에서 HTTPS를 받고 EC2는 ALB 보안 그룹에서 오는 서비스 포트만 허용합니다. 이때 직접적인 인터넷 접근은 로드 밸런서에 한정됩니다.

### SG와 IAM의 차이 및 최소 권한 부여 절차

SG는 EC2에 도달하는 패킷의 출발지·프로토콜·포트를 제어합니다. IAM은 사용자나 역할이 AWS API에서 어떤 자원을 조회하거나 변경할 수 있는지 제어합니다. 방문자는 IAM 로그인 없이 공개 페이지를 읽을 수 있지만 SG를 바꾸려면 별도로 `ec2:AuthorizeSecurityGroupIngress` 권한이 필요합니다. 이 권한만으로 SSH 로그인은 되지 않습니다.

실습은 루트 계정 사용을 줄이고 작업 주체를 추적하기 위해 IAM 사용자로 진행했습니다. 아래는 재배포 시 적용할 최소 권한 검토 절차입니다. 실제 연결 정책 전체와 CloudTrail 감사 결과는 보관하지 않았습니다.

1. **권한 요구 분석** — 스크립트별로 조회(DescribeInstances, DescribeRouteTables), 생성(CreateVpc, RunInstances, CreateTags), 변경(AuthorizeSecurityGroupIngress), 정리(TerminateInstances, DeleteVpc)를 나눕니다. 배포 전 정리 권한도 확보합니다.
2. **점진적 부여** — 조회부터 시작해 필요한 작업·리전·기간·대상 ID를 관리자에게 요청합니다. 지원되는 작업은 생성 시 aws:RequestTag/Project, 변경·삭제 시 ec2:ResourceTag/Project를 mission3-2로 제한합니다. 리소스 제한을 지원하지 않는 조회는 별도 문장에 분리합니다.
3. **감사와 회수** — AccessDenied 발생 시 서울 리전 CloudTrail 이벤트 기록에서 작업 시각과 이벤트 이름으로 검색합니다. userIdentity, eventName, requestParameters, errorCode를 대조하고 명시적 거부와 권한 경계도 확인합니다. 필요한 작업만 승인받아 재시도하고 종료 후 임시 권한을 회수합니다.

### 병목 분석과 확장 계획

단일 t3.micro와 단일 가용 영역에서는 CPU 크레딧 소진, 이미지 전송량 증가, 서버 장애가 전체 사이트에 영향을 줍니다. 아래는 확장 설계이며 이번 실습에서 생성한 자원은 아닙니다.

1. CloudWatch CPUUtilization, CPUCreditBalance, NetworkOut과 Nginx 접근 로그의 요청 시간·5xx 비율을 같은 시간대로 비교합니다. 이미지 전송이 병목이면 압축과 캐시, S3·CloudFront를 먼저 적용합니다.
2. 서버 처리량이나 가용성이 문제라면 두 가용 영역에 서브넷을 두고 ALB 대상 그룹에서 GET /health의 200 응답을 확인해 정상 인스턴스에만 분산합니다.
3. 동일한 사이트 버전을 담은 시작 템플릿으로 Auto Scaling Group을 구성합니다. 최소 2대로 시작해 ALBRequestCountPerTarget 기준으로 증설하고 부하가 내려가면 준비 시간과 연결 종료 시간을 고려해 축소합니다. 최대 대수를 제한하고 지연 시간과 오류율로 효과를 판단합니다.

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

검증 방식 B인 `GET http://<실습 공인 IPv4>/health`를 선택했습니다. 고정 본문을 비교하면 기본 환영 페이지가 우연히 200을 반환한 경우와 구분할 수 있습니다. 이미지·JavaScript 렌더링까지 검증하는 범위는 아닙니다.

CloudShell에서 SSH 접속 → SCP로 파일 전송 → `sudo dnf install -y nginx` → 정적 파일 복사 → `sudo systemctl enable --now nginx` → localhost HTTP 200 확인 → SG TCP 80 허용 → 외부 HTTP 200 및 본문 OK 확인 순서입니다. [가설별 명령과 관찰 결과](docs/troubleshooting.md)를 함께 기록했습니다.

임시 공개 주소에 GET /health를 요청해 HTTP 200 OK와 OK 본문을 받았습니다. [민감정보를 뺀 응답 기록](docs/screenshots/health-check-response.txt)에서 확인할 수 있습니다. 임시 공인 IP는 공개 저장소에 올리지 않았습니다. 실제 PNG 화면 캡처는 저장소에 없습니다.

## 자원 정리

2027-01-01 09:37 UTC에 정리 스크립트를 실행했습니다. EC2는 terminated 상태이고, 프로젝트 EBS 볼륨은 0개입니다. 키 페어, 보안 그룹, 라우팅 테이블, Internet Gateway, 서브넷, VPC도 삭제를 확인했습니다. Elastic IP는 없으며 NAT Gateway, 로드 밸런서, RDS는 만들지 않았습니다.

```bash
bash scripts/cleanup-cloudshell.sh
```

정리 후에는 웹사이트에 접속할 수 없습니다. 비용 콘솔 접근 권한이 없어 실제 청구액은 확인하지 못했으며, 정리 전 사용 시간의 요금이 청구 내역에 나중에 나타날 수 있습니다.

## 보안

AWS 비밀번호, 액세스 키, 개인 키, 계정 번호와 임시 공인 IP는 저장소에 포함하지 않았습니다. 배포 상태 파일은 CloudShell 홈에만 두었고, 정리 과정에서 개인 키 파일을 삭제했습니다.
