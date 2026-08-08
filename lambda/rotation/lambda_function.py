"""
AWS Secrets Manager — Automatic Secret Rotation Lambda
Author: Emmanuel Mulenga | github.com/e-mulenga/aws-secrets-manager

Four-step rotation pattern:
  1. createSecret  — Create new version (AWSPENDING)
  2. setSecret     — Apply new password to RDS
  3. testSecret    — Verify new credentials work
  4. finishSecret  — Promote AWSPENDING to AWSCURRENT
"""

import json
import logging
import os
import secrets
import string
from typing import TYPE_CHECKING

try:
    import boto3  # type: ignore[reportMissingImports]
except ImportError:
    boto3 = None  # type: ignore[assignment]

if TYPE_CHECKING:
    import boto3  # type: ignore[reportMissingImports]

# Import for runtime, but allow static type checkers to see the name
if TYPE_CHECKING:
    import psycopg2  # type: ignore[reportMissingImports]
else:
    try:
        import psycopg2  # type: ignore[reportMissingImports]
    except ImportError:
        psycopg2 = None  # type: ignore[import]

logger = logging.getLogger(__name__)
logger.setLevel(logging.INFO)


def lambda_handler(event: dict, context) -> None:
    arn   = event["SecretId"]
    token = event["ClientRequestToken"]
    step  = event["Step"]

    logger.info(f"Rotation step: {step} | Secret: {arn}")

    client = boto3.client(
        "secretsmanager",
        endpoint_url=os.environ.get("SECRETS_MANAGER_ENDPOINT")
    )

    metadata = client.describe_secret(SecretId=arn)
    if not metadata.get("RotationEnabled"):
        raise ValueError(f"Rotation not enabled for: {arn}")

    versions = metadata.get("VersionIdsToStages", {})
    if token not in versions:
        raise ValueError(f"Token {token} not in versions")
    if "AWSCURRENT" in versions[token]:
        logger.info("Already AWSCURRENT — complete")
        return
    if "AWSPENDING" not in versions[token]:
        raise ValueError(f"Token {token} not in AWSPENDING")

    if   step == "createSecret":  create_secret(client, arn, token)
    elif step == "setSecret":     set_secret(client, arn, token)
    elif step == "testSecret":    test_secret(client, arn, token)
    elif step == "finishSecret":  finish_secret(client, arn, token)
    else:
        raise ValueError(f"Invalid step: {step}")


def create_secret(client, arn: str, token: str) -> None:
    logger.info("[createSecret] Creating AWSPENDING version")
    try:
        client.get_secret_value(SecretId=arn, VersionStage="AWSPENDING", VersionId=token)
        logger.info("[createSecret] AWSPENDING already exists — skipping")
        return
    except client.exceptions.ResourceNotFoundException:
        pass

    current = json.loads(
        client.get_secret_value(SecretId=arn, VersionStage="AWSCURRENT")["SecretString"]
    )
    new_secret = {**current, "password": _generate_password()}

    client.put_secret_value(
        SecretId=arn,
        ClientRequestToken=token,
        SecretString=json.dumps(new_secret),
        VersionStages=["AWSPENDING"]
    )
    logger.info("[createSecret] ✅ AWSPENDING created")


def set_secret(client, arn: str, token: str) -> None:
    logger.info("[setSecret] Applying new credentials to RDS")
    current = json.loads(client.get_secret_value(SecretId=arn, VersionStage="AWSCURRENT")["SecretString"])
    pending = json.loads(client.get_secret_value(SecretId=arn, VersionStage="AWSPENDING", VersionId=token)["SecretString"])

    conn = _connect(current)
    try:
        with conn.cursor() as cur:
            safe_pw = pending["password"].replace("'", "''")
            cur.execute(f"ALTER USER {current['username']} WITH PASSWORD '{safe_pw}'")
        conn.commit()
        logger.info("[setSecret] ✅ RDS password updated")
    finally:
        conn.close()


def test_secret(client, arn: str, token: str) -> None:
    logger.info("[testSecret] Verifying new credentials")
    pending = json.loads(client.get_secret_value(SecretId=arn, VersionStage="AWSPENDING", VersionId=token)["SecretString"])
    conn = _connect(pending)
    try:
        with conn.cursor() as cur:
            cur.execute("SELECT 1")
            assert cur.fetchone()[0] == 1
        logger.info("[testSecret] ✅ Credentials verified")
    finally:
        conn.close()


def finish_secret(client, arn: str, token: str) -> None:
    logger.info("[finishSecret] Promoting AWSPENDING to AWSCURRENT")
    metadata = client.describe_secret(SecretId=arn)
    current_version = next(
        v for v, stages in metadata["VersionIdsToStages"].items()
        if "AWSCURRENT" in stages
    )
    if current_version == token:
        logger.info("[finishSecret] Already AWSCURRENT")
        return

    client.update_secret_version_stage(
        SecretId=arn,
        VersionStage="AWSCURRENT",
        MoveToVersionId=token,
        RemoveFromVersionId=current_version
    )
    logger.info("[finishSecret] ✅ Rotation complete")


def _connect(creds: dict):
    return psycopg2.connect(
        host=creds["host"], port=creds["port"],
        dbname=creds["dbname"], user=creds["username"],
        password=creds["password"],
        connect_timeout=5, sslmode="require"
    )


def _generate_password(length: int = 32) -> str:
    alphabet = string.ascii_letters + string.digits + "!#$%&*()-_=+[]{}:?"
    while True:
        pw = "".join(secrets.choice(alphabet) for _ in range(length))
        if (any(c.isupper() for c in pw) and any(c.islower() for c in pw)
                and any(c.isdigit() for c in pw)
                and any(c in "!#$%&*()-_=+[]{}:?" for c in pw)):
            return pw
