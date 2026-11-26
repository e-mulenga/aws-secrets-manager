import importlib
import json
import os
import sys
import types
import unittest
from unittest import mock

HANDLER_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lambda", "rotation")


class FakeSql:
    """Minimal stand-in for psycopg2.sql that records what was composed."""

    class Identifier:
        def __init__(self, value):
            self.value = value

    class Literal:
        def __init__(self, value):
            self.value = value

    class SQL:
        def __init__(self, template):
            self.template = template

        def format(self, *parts):
            return (self.template, [p.value for p in parts])


def load_handler(connect):
    fake_psycopg2 = types.ModuleType("psycopg2")
    fake_psycopg2.sql = FakeSql
    fake_psycopg2.connect = connect
    fake_boto3 = types.ModuleType("boto3")
    fake_boto3.client = mock.Mock()
    with mock.patch.dict(sys.modules, {"psycopg2": fake_psycopg2, "psycopg2.sql": FakeSql, "boto3": fake_boto3}):
        sys.path.insert(0, HANDLER_DIR)
        try:
            sys.modules.pop("lambda_function", None)
            return importlib.import_module("lambda_function")
        finally:
            sys.path.remove(HANDLER_DIR)


class RotationTests(unittest.TestCase):
    def setUp(self):
        self.connect = mock.Mock()
        self.handler = load_handler(self.connect)

    def test_generated_password_meets_complexity(self):
        for _ in range(50):
            pw = self.handler._generate_password()
            self.assertEqual(len(pw), 32)
            self.assertTrue(any(c.isupper() for c in pw))
            self.assertTrue(any(c.islower() for c in pw))
            self.assertTrue(any(c.isdigit() for c in pw))

    def test_set_secret_quotes_identifier_and_literal(self):
        current = {"username": 'db"admin', "password": "old", "host": "h", "port": 5432, "dbname": "d"}
        pending = {**current, "password": "p'w"}
        client = mock.Mock()
        client.get_secret_value.side_effect = [
            {"SecretString": json.dumps(current)},
            {"SecretString": json.dumps(pending)},
        ]
        cursor = mock.MagicMock()
        conn = mock.MagicMock()
        conn.cursor.return_value.__enter__.return_value = cursor
        self.connect.return_value = conn

        self.handler.set_secret(client, "arn", "token")

        statement, values = cursor.execute.call_args[0][0]
        self.assertEqual(statement, "ALTER USER {} WITH PASSWORD {}")
        self.assertEqual(values, ['db"admin', "p'w"])
        conn.commit.assert_called_once()
        conn.close.assert_called_once()

    def test_connection_requires_ssl_and_integer_port(self):
        self.handler._connect({"host": "h", "port": "5432", "dbname": "d", "username": "u", "password": "p"})
        kwargs = self.connect.call_args.kwargs
        self.assertEqual(kwargs["sslmode"], "require")
        self.assertEqual(kwargs["port"], 5432)

    def test_unknown_step_is_rejected(self):
        client = mock.Mock()
        client.describe_secret.return_value = {"RotationEnabled": True, "VersionIdsToStages": {"t": ["AWSPENDING"]}}
        self.handler.boto3.client.return_value = client
        with self.assertRaises(ValueError):
            self.handler.lambda_handler({"SecretId": "arn", "ClientRequestToken": "t", "Step": "bogus"}, None)

    def test_rotation_must_be_enabled(self):
        client = mock.Mock()
        client.describe_secret.return_value = {"RotationEnabled": False}
        self.handler.boto3.client.return_value = client
        with self.assertRaises(ValueError):
            self.handler.lambda_handler({"SecretId": "arn", "ClientRequestToken": "t", "Step": "createSecret"}, None)

    def test_finish_secret_moves_stage(self):
        client = mock.Mock()
        client.describe_secret.return_value = {"VersionIdsToStages": {"old": ["AWSCURRENT"], "new": ["AWSPENDING"]}}
        self.handler.finish_secret(client, "arn", "new")
        client.update_secret_version_stage.assert_called_once_with(
            SecretId="arn", VersionStage="AWSCURRENT", MoveToVersionId="new", RemoveFromVersionId="old"
        )


if __name__ == "__main__":
    unittest.main()
