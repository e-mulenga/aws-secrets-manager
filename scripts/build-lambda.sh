#!/usr/bin/env bash
# Builds .build/rotation: the rotation handler plus psycopg2 for the Lambda runtime (python3.12, x86_64).
# Terraform zips this directory; run this script before `plan` (scripts/tf.sh does it for you).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="${ROOT}/.build/rotation"

command -v python3 >/dev/null 2>&1 || { echo "python3 not found" >&2; exit 1; }

rm -rf "${OUT}"
mkdir -p "${OUT}"
python3 -m pip install \
  --requirement "${ROOT}/lambda/rotation/requirements.txt" \
  --target "${OUT}" \
  --platform manylinux2014_x86_64 \
  --implementation cp \
  --python-version 3.12 \
  --only-binary=:all: \
  --no-cache-dir --quiet
cp "${ROOT}/lambda/rotation/lambda_function.py" "${OUT}/"
echo "Built ${OUT} ($(du -sh "${OUT}" | cut -f1))"
