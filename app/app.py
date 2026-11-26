"""
app.py — Sample Application Using AWS Secrets Manager
Author: Emmanuel Mulenga | github.com/e-mulenga/aws-secrets-manager

Two retrieval methods:
  1. Secrets Manager Agent (localhost:2773) — cached, fast
  2. boto3 SDK direct call — fallback
"""

import boto3  # type: ignore
import json
import logging
import os
import urllib.request
import urllib.error

import psycopg2  # type: ignore

logging.basicConfig(level=logging.INFO, format="%(asctime)s [%(levelname)s] %(message)s")
logger = logging.getLogger(__name__)

SECRET_NAME    = os.environ.get("SECRET_NAME", "rds/prod/db-credentials")
AWS_REGION     = os.environ.get("AWS_REGION", os.environ.get("AWS_DEFAULT_REGION", "af-south-1"))
AGENT_PORT     = os.environ.get("AGENT_PORT",  "2773")
AGENT_BASE_URL = f"http://localhost:{AGENT_PORT}"


def get_secret_via_agent(secret_name: str) -> dict:
    """Retrieve secret via Secrets Manager Agent (uses in-memory cache)."""
    url     = f"{AGENT_BASE_URL}/secretsmanager/get?secretId={secret_name}"
    headers = {"X-Aws-Parameters-Format": "json"}
    try:
        req = urllib.request.Request(url, headers=headers)
        with urllib.request.urlopen(req, timeout=5) as resp:  # nosec B310 - fixed http://localhost agent URL
            data = json.loads(resp.read())
            logger.info(f"✅ Secret retrieved via Agent (cache): {secret_name}")
            return json.loads(data["SecretString"])
    except urllib.error.URLError as e:
        logger.warning(f"⚠️ Agent unavailable ({e}) — falling back to SDK")
        return get_secret_via_sdk(secret_name)


def get_secret_via_sdk(secret_name: str) -> dict:
    """Retrieve secret directly via boto3 SDK (no caching)."""
    client = boto3.client("secretsmanager", region_name=AWS_REGION)
    resp   = client.get_secret_value(SecretId=secret_name)
    logger.info(f"✅ Secret retrieved via SDK: {secret_name}")
    return json.loads(resp["SecretString"])


def get_db_connection(creds: dict):
    """Connect to RDS using retrieved credentials. SSL enforced."""
    return psycopg2.connect(
        host=creds["host"], port=creds["port"],
        dbname=creds["dbname"], user=creds["username"],
        password=creds["password"],
        sslmode="require", connect_timeout=10
    )


def health_check() -> dict:
    """Verify secrets retrieval and database connectivity."""
    status = {"secrets_manager": "unknown", "database": "unknown", "overall": "unhealthy"}
    try:
        creds = get_secret_via_agent(SECRET_NAME)
        status["secrets_manager"] = "healthy"
        conn = get_db_connection(creds)
        with conn.cursor() as cur:
            cur.execute("SELECT version()")
            logger.info(f"DB: {cur.fetchone()[0]}")
        conn.close()
        status["database"] = "healthy"
        status["overall"]  = "healthy"
    except Exception as e:
        logger.error(f"Health check failed: {e}")
    return status


def main():
    logger.info("=== AWS Secrets Manager Demo ===")
    creds = get_secret_via_agent(SECRET_NAME)
    logger.info(f"DB host: {creds['host']} | DB: {creds['dbname']} | User: {creds['username']}")
    logger.info("Password: [REDACTED — never logged]")
    result = health_check()
    logger.info(f"Health: {json.dumps(result, indent=2)}")
    if result["overall"] != "healthy":
        raise RuntimeError("Health check failed")
    logger.info("✅ Application started successfully")


if __name__ == "__main__":
    main()
