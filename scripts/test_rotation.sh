#!/bin/bash
# test_rotation.sh — Trigger and monitor secret rotation
set -euo pipefail

BLUE="\033[0;34m"; GREEN="\033[0;32m"; YELLOW="\033[1;33m"; NC="\033[0m"
info()    { echo -e "${BLUE}[INFO]${NC}  $*"; }
success() { echo -e "${GREEN}[OK]${NC}    $*"; }
warn()    { echo -e "${YELLOW}[WAIT]${NC}  $*"; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${SCRIPT_DIR}/.."

SECRET_ID=$(terraform output -raw secret_name 2>/dev/null || echo "rds/prod/db-credentials")
REGION="${PRIMARY_REGION:-af-south-1}"

echo ""
echo "══════════════════════════════════════════"
echo "  Secrets Manager — Rotation Test"
echo "══════════════════════════════════════════"
echo ""
info "Secret: ${SECRET_ID} | Region: ${REGION}"
echo ""

info "Current rotation status:"
aws secretsmanager describe-secret --secret-id "$SECRET_ID" --region "$REGION" \
  --query "{Enabled:RotationEnabled,LastRotated:LastRotatedDate,Next:NextRotationDate}" \
  --output table

CURRENT=$(aws secretsmanager describe-secret --secret-id "$SECRET_ID" --region "$REGION" \
  --query "VersionIdsToStages" --output json | python3 -c "
import json,sys
v=json.load(sys.stdin)
print(next(k for k,s in v.items() if 'AWSCURRENT' in s))
")
info "Current version: ${CURRENT}"
echo ""

info "Triggering rotation..."
aws secretsmanager rotate-secret --secret-id "$SECRET_ID" --region "$REGION" --output json \
  | python3 -c "import json,sys; r=json.load(sys.stdin); print(f'  Token: {r.get(\"VersionId\",\"N/A\")}')"
echo ""

info "Polling rotation progress..."
MAX=120; ELAPSED=0
while [ $ELAPSED -lt $MAX ]; do
  NEW=$(aws secretsmanager describe-secret --secret-id "$SECRET_ID" --region "$REGION" \
    --query "VersionIdsToStages" --output json 2>/dev/null | python3 -c "
import json,sys
v=json.load(sys.stdin)
print(next(k for k,s in v.items() if 'AWSCURRENT' in s))
" 2>/dev/null || echo "$CURRENT")
  if [ "$NEW" != "$CURRENT" ]; then
    echo ""
    success "Rotation complete!"
    echo "  Old: ${CURRENT}"
    echo "  New: ${NEW}"
    break
  fi
  warn "Waiting... (${ELAPSED}s)"
  sleep 5; ELAPSED=$((ELAPSED+5))
done
[ $ELAPSED -ge $MAX ] && echo "⚠️  Timed out — check Lambda logs"

echo ""
info "New secret value (password redacted):"
aws secretsmanager get-secret-value --secret-id "$SECRET_ID" --region "$REGION" \
  --query "SecretString" --output text | python3 -c "
import json,sys
s=json.load(sys.stdin); s['password']='[REDACTED]'
print(json.dumps(s,indent=2))"
echo ""
success "Test complete"
echo "  Logs: aws logs tail /aws/lambda/secrets-mgr-secret-rotation --follow"
