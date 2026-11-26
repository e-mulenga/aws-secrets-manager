#!/usr/bin/env bash
# Usage: scripts/tf.sh <dev|test|prod> <terraform subcommand> [args...]
# Loads environments/common.tfvars, then environments/<env>/terraform.tfvars, and a partial S3 backend with
# the state key aws-secrets-manager/<env>.tfstate.
set -euo pipefail

ENVIRONMENT="${1:?environment (dev|test|prod) required}"
COMMAND="${2:?terraform subcommand required}"
shift 2

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_DIR="${ROOT}/environments/${ENVIRONMENT}"
[[ -d "${ENV_DIR}" ]] || { echo "Unknown environment: ${ENVIRONMENT}" >&2; exit 1; }

cd "${ROOT}"

case "${COMMAND}" in
  init)
    exec terraform init -backend-config="${ENV_DIR}/backend.hcl" \
      -backend-config="key=aws-secrets-manager/${ENVIRONMENT}.tfstate" "$@"
    ;;
  plan | apply | destroy | import | console)
    [[ "${COMMAND}" == "destroy" || "${COMMAND}" == "console" || -d .build/rotation ]] || bash scripts/build-lambda.sh
    exec terraform "${COMMAND}" \
      -var-file="${ROOT}/environments/common.tfvars" \
      -var-file="${ENV_DIR}/terraform.tfvars" "$@"
    ;;
  *)
    exec terraform "${COMMAND}" "$@"
    ;;
esac
