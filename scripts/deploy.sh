#!/bin/bash
# deploy.sh — One-click deployment
# Author: Emmanuel Mulenga | github.com/e-mulenga/aws-secrets-manager
set -euo pipefail

RED="\033[0;31m"; GREEN="\033[0;32m"; YELLOW="\033[1;33m"; BLUE="\033[0;34m"; NC="\033[0m"
info()    { echo -e "${BLUE}[INFO]${NC}  $*"; }
success() { echo -e "${GREEN}[OK]${NC}    $*"; }
error()   { echo -e "${RED}[ERROR]${NC} $*"; exit 1; }

echo ""
echo "══════════════════════════════════════════"
echo "  AWS Secrets Manager — Deploy Script"
echo "  github.com/e-mulenga/aws-secrets-manager"
echo "══════════════════════════════════════════"
echo ""

command -v aws       >/dev/null 2>&1 || error "AWS CLI not found"
command -v terraform >/dev/null 2>&1 || error "Terraform not found"
command -v python3   >/dev/null 2>&1 || error "Python3 not found"
command -v zip       >/dev/null 2>&1 || error "zip not found"
success "Prerequisites met"

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text 2>/dev/null) \
  || error "AWS credentials not configured. Run: aws configure"
success "AWS account: ${ACCOUNT_ID}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="${SCRIPT_DIR}/.."
TF_DIR="${ROOT}/terraform"
LAMBDA_DIR="${ROOT}/lambda/rotation"

[ -f "${TF_DIR}/terraform.tfvars" ] || {
  cp "${TF_DIR}/terraform.tfvars.example" "${TF_DIR}/terraform.tfvars"
  echo ""
  echo "  ⚠️  Edit terraform/terraform.tfvars before continuing"
  echo "  Set: aws_region, environment, alarm_email"
  echo ""
  read -p "  Press ENTER when ready..."
}
success "terraform.tfvars found"

info "Packaging Lambda function..."
PKG="${LAMBDA_DIR}/package"
ZIP="${TF_DIR}/rotation_function.zip"
rm -rf "$PKG" && mkdir -p "$PKG"
pip3 install -r "${LAMBDA_DIR}/requirements.txt" -t "$PKG" -q --no-cache-dir
cd "$PKG" && zip -r "$ZIP" . -q && cd "$LAMBDA_DIR"
zip -g "$ZIP" lambda_function.py -q
success "Lambda packaged ($(du -sh "$ZIP" | cut -f1))"

info "Initialising Terraform..."
cd "$TF_DIR"
terraform init -upgrade -input=false > /dev/null
success "Terraform initialised"

info "Running Terraform plan..."
terraform plan -out=tfplan -input=false
echo ""
read -p "Type 'yes' to deploy: " CONFIRM
[ "$CONFIRM" = "yes" ] || { echo "Cancelled"; exit 0; }

info "Deploying..."
terraform apply tfplan && rm -f tfplan

echo ""
echo "══════════════════════════════════════════"
success "Deployment complete!"
echo "══════════════════════════════════════════"
echo ""
terraform output deployment_summary
echo ""
info "Test secret:    $(terraform output -raw test_secret_command)"
info "Test rotation:  $(terraform output -raw test_rotation_command)"
