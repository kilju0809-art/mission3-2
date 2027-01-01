# AWS 자원 정리 체크리스트

정리 시각: 2027-01-01 09:37 UTC (CloudShell)
리전: ap-northeast-2
실행 명령: bash scripts/cleanup-cloudshell.sh

| 자원 | 확인 결과 |
| --- | --- |
| EC2 인스턴스 | terminated |
| 프로젝트 EBS 볼륨 | 0개 |
| EC2 키 페어 | 삭제 확인 |
| 보안 그룹, 라우팅 테이블 | 삭제 확인 |
| 인터넷 게이트웨이, 서브넷, VPC | 삭제 확인 |
| Elastic IP | 없음 |
| NAT Gateway, 로드 밸런서, RDS | 배포 스크립트에서 생성하지 않음 |

정리 스크립트가 각 자원을 AWS CLI로 다시 조회했습니다. 볼륨 수도 프로젝트 태그로 다시 조회해 0개임을 확인했습니다. 이 실습에서 만든 서버와 네트워크는 남아 있지 않습니다.

## 과금 확인

### 1. 의심 리소스 추적 — 실습 담당자

서울 리전에서 CloudShell 상태 파일의 생성 ID를 기준으로 Name 접두사 `mission3-2-`와 `Project=mission3-2` 태그를 교차 확인합니다. EC2 → 연결 및 분리된 EBS → 공인 IPv4와 Elastic IP → 네트워크 인터페이스 → SG·라우팅 테이블·IGW·서브넷·VPC 순서로 대조합니다. 태그가 누락된 자원은 CloudTrail 생성 이벤트의 사용자·시각·응답 ID로 소유 범위를 확인합니다. 다른 프로젝트 자원은 삭제 대상에서 제외합니다.

```bash
aws ec2 describe-instances --region ap-northeast-2 --filters Name=tag:Project,Values=mission3-2 --query 'Reservations[].Instances[].[InstanceId,State.Name]'
aws ec2 describe-volumes --region ap-northeast-2 --filters Name=tag:Project,Values=mission3-2 --query 'Volumes[].[VolumeId,State]'
aws ec2 describe-addresses --region ap-northeast-2 --filters Name=tag:Project,Values=mission3-2 --query 'Addresses[].AllocationId'
```

### 2. 청구 확인 — 비용 조회 권한이 있는 계정 담당자

Billing의 Bills에서 실습 월과 서비스·리전을 펼치고 Cost Explorer에서 일별로 서비스, 리전, 사용 유형을 비교합니다. 인스턴스 실행 시간, EBS 저장량, 공인 IPv4 사용 시간을 실습 시간과 대조합니다. 비용 할당 태그가 활성화된 기간에만 Project 필터를 보조로 씁니다. 이번 IAM 세션은 비용 조회가 거부되어 이 절차는 후속 확인용입니다.

### 3. 삭제 확인과 잔여 비용 대응

실습 담당자가 EC2 종료 후 루트 EBS 자동 삭제 설정(DeleteOnTermination=true)과 실제 잔여 볼륨을 대조합니다. 인스턴스 정지만으로는 EBS 비용이 끝나지 않습니다. 키 페어와 SG를 삭제하고 라우팅 테이블 연결 해제·삭제, IGW 분리·삭제, 서브넷과 VPC 삭제 후 ID별로 재조회합니다. 이번에는 EC2가 terminated, 네트워크 자원과 키 페어가 NotFound, 프로젝트 볼륨과 Elastic IP가 0개였습니다. 권한 거부는 삭제 증거로 인정하지 않습니다.

비용 담당자는 청구 데이터 갱신 후 사용 발생일이 종료 전인지 확인합니다. 종료 이후에도 사용량이 늘면 청구된 리전에서 미연결 볼륨, 스냅샷, 미반납 주소, NAT Gateway와 로드 밸런서를 다시 찾습니다. 소유자가 확인된 잔여 자원만 정리한 뒤 삭제 시각과 다음 집계 결과를 대조합니다.

EC2는 실행 중인 동안, EBS는 볼륨이 존재하는 동안, 공인 IPv4는 할당되어 있는 동안 과금될 수 있습니다. 이번 실습 자원은 정리했지만 사용 시간에 대한 금액은 청구 내역에 반영될 수 있고 표시가 늦을 수 있습니다. 비용 콘솔은 액세스 거부 상태여서 실제 청구액은 확인하지 못했습니다. 따라서 청구액이 0원이라고 단정하지 않습니다.
