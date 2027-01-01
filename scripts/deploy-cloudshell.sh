#!/usr/bin/env bash
set -euo pipefail

REGION="ap-northeast-2"
PROJECT="mission3-2"
STATE="$HOME/mission3-2-state.env"
KEY_NAME="mission3-2-key"
KEY_FILE="$HOME/.ssh/${KEY_NAME}.pem"

if [[ -e "$STATE" ]]; then
  echo "State file already exists: $STATE"
  echo "Review it and clean up the previous run before deploying again."
  exit 1
fi
mkdir -p "$HOME/.ssh"
chmod 700 "$HOME/.ssh"
umask 077
: > "$STATE"
record() { printf '%s=%q\n' "$1" "$2" >> "$STATE"; }
record REGION "$REGION"
record PROJECT "$PROJECT"
record KEY_NAME "$KEY_NAME"
record KEY_FILE "$KEY_FILE"

MY_IP="$(curl -fsS https://checkip.amazonaws.com | tr -d '\r\n')"
if [[ ! "$MY_IP" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]]; then
  echo "Could not determine CloudShell public egress IP."
  exit 1
fi
record SSH_CIDR "${MY_IP}/32"

TAG_VPC='ResourceType=vpc,Tags=[{Key=Name,Value=mission3-2-vpc},{Key=Project,Value=mission3-2}]'
TAG_SUBNET='ResourceType=subnet,Tags=[{Key=Name,Value=mission3-2-public},{Key=Project,Value=mission3-2}]'
TAG_IGW='ResourceType=internet-gateway,Tags=[{Key=Name,Value=mission3-2-igw},{Key=Project,Value=mission3-2}]'
TAG_RTB='ResourceType=route-table,Tags=[{Key=Name,Value=mission3-2-public-rt},{Key=Project,Value=mission3-2}]'
TAG_SG='ResourceType=security-group,Tags=[{Key=Name,Value=mission3-2-web},{Key=Project,Value=mission3-2}]'

VPC_ID="$(aws --region "$REGION" ec2 create-vpc --cidr-block 10.32.0.0/16 --tag-specifications "$TAG_VPC" --query 'Vpc.VpcId' --output text)"
record VPC_ID "$VPC_ID"
aws --region "$REGION" ec2 modify-vpc-attribute --vpc-id "$VPC_ID" --enable-dns-support '{"Value":true}'
aws --region "$REGION" ec2 modify-vpc-attribute --vpc-id "$VPC_ID" --enable-dns-hostnames '{"Value":true}'

SUBNET_ID="$(aws --region "$REGION" ec2 create-subnet --vpc-id "$VPC_ID" --cidr-block 10.32.1.0/24 --availability-zone ap-northeast-2a --tag-specifications "$TAG_SUBNET" --query 'Subnet.SubnetId' --output text)"
record SUBNET_ID "$SUBNET_ID"
aws --region "$REGION" ec2 modify-subnet-attribute --subnet-id "$SUBNET_ID" --map-public-ip-on-launch '{"Value":true}'

IGW_ID="$(aws --region "$REGION" ec2 create-internet-gateway --tag-specifications "$TAG_IGW" --query 'InternetGateway.InternetGatewayId' --output text)"
record IGW_ID "$IGW_ID"
aws --region "$REGION" ec2 attach-internet-gateway --vpc-id "$VPC_ID" --internet-gateway-id "$IGW_ID"

ROUTE_TABLE_ID="$(aws --region "$REGION" ec2 create-route-table --vpc-id "$VPC_ID" --tag-specifications "$TAG_RTB" --query 'RouteTable.RouteTableId' --output text)"
record ROUTE_TABLE_ID "$ROUTE_TABLE_ID"
aws --region "$REGION" ec2 create-route --route-table-id "$ROUTE_TABLE_ID" --destination-cidr-block 0.0.0.0/0 --gateway-id "$IGW_ID"
ROUTE_ASSOC_ID="$(aws --region "$REGION" ec2 associate-route-table --route-table-id "$ROUTE_TABLE_ID" --subnet-id "$SUBNET_ID" --query 'AssociationId' --output text)"
record ROUTE_ASSOC_ID "$ROUTE_ASSOC_ID"

SG_ID="$(aws --region "$REGION" ec2 create-security-group --group-name mission3-2-web --description 'mission3-2 web lab; SSH restricted to CloudShell egress' --vpc-id "$VPC_ID" --tag-specifications "$TAG_SG" --query 'GroupId' --output text)"
record SG_ID "$SG_ID"
aws --region "$REGION" ec2 authorize-security-group-ingress --group-id "$SG_ID" --ip-permissions "IpProtocol=tcp,FromPort=22,ToPort=22,IpRanges=[{CidrIp=${MY_IP}/32,Description=CloudShell-SSH}]"

aws --region "$REGION" ec2 create-key-pair --key-name "$KEY_NAME" --query 'KeyMaterial' --output text > "$KEY_FILE"
chmod 400 "$KEY_FILE"

AMI_ID="$(aws --region "$REGION" ec2 describe-images --owners amazon --filters 'Name=name,Values=al2023-ami-2023*-x86_64' 'Name=state,Values=available' --query 'Images | sort_by(@, &CreationDate)[-1].ImageId' --output text)"
if [[ -z "$AMI_ID" || "$AMI_ID" == "None" ]]; then
  echo "Could not find the latest Amazon Linux 2023 x86_64 AMI."
  exit 1
fi
record AMI_ID "$AMI_ID"

INSTANCE_ID="$(aws --region "$REGION" ec2 run-instances --image-id "$AMI_ID" --instance-type t3.micro --key-name "$KEY_NAME" --subnet-id "$SUBNET_ID" --security-group-ids "$SG_ID" --associate-public-ip-address --block-device-mappings '[{"DeviceName":"/dev/xvda","Ebs":{"VolumeSize":8,"VolumeType":"gp3","DeleteOnTermination":true}}]' --tag-specifications '[{"ResourceType":"instance","Tags":[{"Key":"Name","Value":"mission3-2-web"},{"Key":"Project","Value":"mission3-2"}]},{"ResourceType":"volume","Tags":[{"Key":"Name","Value":"mission3-2-root"},{"Key":"Project","Value":"mission3-2"}]}]' --query 'Instances[0].InstanceId' --output text)"
record INSTANCE_ID "$INSTANCE_ID"
aws --region "$REGION" ec2 wait instance-status-ok --instance-ids "$INSTANCE_ID"
PUBLIC_IP="$(aws --region "$REGION" ec2 describe-instances --instance-ids "$INSTANCE_ID" --query 'Reservations[0].Instances[0].PublicIpAddress' --output text)"
record PUBLIC_IP "$PUBLIC_IP"

echo "Region: $REGION"
echo "VPC: $VPC_ID"
echo "Subnet: $SUBNET_ID"
echo "Internet Gateway: $IGW_ID"
echo "Route Table: $ROUTE_TABLE_ID"
echo "Security Group: $SG_ID"
echo "EC2: $INSTANCE_ID"
echo "Public IP: $PUBLIC_IP"
echo "SSH source: ${MY_IP}/32"
echo "HTTP 80 is deliberately absent until troubleshooting evidence is captured."
echo "State file: $STATE (CloudShell only; do not copy it to GitHub)"
