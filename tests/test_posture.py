import glob
import os
import re
import unittest

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")


def repo_files(suffixes=None):
    for path in glob.glob(os.path.join(ROOT, "**", "*"), recursive=True):
        if not os.path.isfile(path) or "__pycache__" in path or os.sep + "tests" + os.sep in path:
            continue
        if os.sep + ".build" + os.sep in path or path.endswith(".png"):
            continue
        if suffixes is None or path.endswith(suffixes):
            yield path


def read(path):
    with open(path, errors="ignore") as handle:
        return handle.read()


def tf_text():
    return "\n".join(read(p) for p in repo_files((".tf",)))


class PostureTests(unittest.TestCase):
    def test_no_landing_zone_resources_are_recreated(self):
        text = tf_text()
        for forbidden in (
            "aws_vpc", "aws_subnet", "aws_internet_gateway", "aws_nat_gateway", "aws_route_table",
            "aws_db_subnet_group", "aws_kms_key", "aws_kms_alias", "aws_iam_openid_connect_provider",
        ):
            self.assertNotIn(f'resource "{forbidden}"', text)

    def test_provider_file_not_versions_file(self):
        self.assertTrue(os.path.exists(os.path.join(ROOT, "provider.tf")))
        self.assertFalse(os.path.exists(os.path.join(ROOT, "versions.tf")))
        self.assertFalse(os.path.isdir(os.path.join(ROOT, "terraform")))

    def test_landing_zone_contract_is_enforced(self):
        text = read(os.path.join(ROOT, "landing_zone.tf"))
        self.assertIn("contract_schema_version", text)
        self.assertIn('default     = "2"', text)

    def test_one_password_feeds_database_and_secret(self):
        main = read(os.path.join(ROOT, "main.tf"))
        self.assertEqual(main.count('resource "random_password"'), 1)
        self.assertIn("db_password", main)
        self.assertNotIn('resource "random_password"', read(os.path.join(ROOT, "modules", "rds", "main.tf")))
        self.assertNotIn('resource "random_password"', read(os.path.join(ROOT, "modules", "secrets_manager", "main.tf")))

    def test_secret_version_has_no_placeholder_host(self):
        self.assertNotIn("placeholder", read(os.path.join(ROOT, "modules", "secrets_manager", "main.tf")))

    def test_no_invented_metric_alarm(self):
        self.assertNotIn('"RotationFailed"\n  namespace', tf_text())
        self.assertNotIn('namespace           = "AWS/SecretsManager"', tf_text())

    def test_no_personal_defaults_or_account_ids(self):
        for path in repo_files((".tf", ".md", ".yml", ".sh", ".json", ".tfvars", ".example", ".py")):
            text = read(path)
            self.assertIsNone(re.search(r"(?<![0-9])[0-9]{12}(?![0-9])", text), path)
            self.assertNotIn("@yahoo.com", text, path)

    def test_no_hardcoded_us_east_1_in_runtime_files(self):
        for path in repo_files((".tf", ".sh", ".py", ".tfvars", ".example")):
            self.assertNotIn("us-east-1", read(path), path)

    def test_lambda_package_is_built_not_committed(self):
        self.assertTrue(os.path.exists(os.path.join(ROOT, "scripts", "build-lambda.sh")))
        self.assertFalse(glob.glob(os.path.join(ROOT, "**", "*.zip"), recursive=True))
        self.assertIn("source_dir", read(os.path.join(ROOT, "modules", "lambda", "main.tf")))

    def test_only_terraform_is_referenced(self):
        banned = "to" + "fu"
        for path in repo_files():
            self.assertNotIn(banned, read(path).lower(), path)


if __name__ == "__main__":
    unittest.main()
