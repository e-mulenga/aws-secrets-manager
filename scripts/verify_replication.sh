#!/bin/bash
# verify_replication.sh — Verify cross-region secret replication
set -euo pipefail

BLUE="\033[0;34m"; GREEN="\033[0;32m"; RED="\033[0;31m"; NC="\033[0m"
info()    { echo -e "${BLUE}[INFO]${NC}  $*"; }
success() { echo -e "${GREEN}[OK]${NC}    $*"; }
fail()    { echo -e "${RED}[FAIL]${NC}  $*"; }

SECRET_ID="${SECRET_ID:-rds/prod/db-credentials}"
PRIMARY="${PRIMARY_REGION:-af-south-1}"
REPLICA="${REPLICA_REGION:-eu-west-1}"

echo ""
echo "══════════════════════════════════════════"
echo "  Cross-Region Replication Verification"
echo "══════════════════════════════════════════"
echo ""
info "Secret: ${SECRET_ID}"
info "Primary: ${PRIMARY} | Replica: ${REPLICA}"
echo ""

info "Replication status:"
aws secretsmanager describe-secret --secret-id "$SECRET_ID" --region "$PRIMARY" \
  --query "ReplicationStatus" --output json | python3 -c "
import json,sys
s=json.load(sys.stdin)
if not s: print('  No replication configured')
else:
  for r in s:
    icon = '✅' if r.get('Status')=='InSync' else '⚠️'
    print(f'  {icon} {r.get(\"Region\")} | {r.get(\"Status\")}')"
echo ""

info "Retrieving from PRIMARY (${PRIMARY})..."
P=$(aws secretsmanager get-secret-value --secret-id "$SECRET_ID" --region "$PRIMARY" \
  --query "SecretString" --output text 2>/dev/null || echo "ERROR")
[ "$P" != "ERROR" ] && success "Primary OK" || fail "Primary FAILED"

info "Retrieving from REPLICA (${REPLICA})..."
R=$(aws secretsmanager get-secret-value --secret-id "$SECRET_ID" --region "$REPLICA" \
  --query "SecretString" --output text 2>/dev/null || echo "ERROR")
[ "$R" != "ERROR" ] && success "Replica OK" || fail "Replica FAILED — may still be syncing"

[ "$P" = "$R" ] && [ "$P" != "ERROR" ] \
  && success "Primary and replica are IN SYNC ✅" \
  || echo "⚠️  Secrets differ — replication may be in progress"

echo ""
success "Verification complete"
