# Shared posture for dev, test and prod. Only identity differs per environment.
# Cost guards: db.t3.micro, single-AZ outside prod, 365-day log retention, interface endpoint only when the Landing Zone has none.

primary_region = "af-south-1"
replica_region = "eu-west-1"

secret_name                     = "rds/dev/db-credentials"
rotation_days                   = 30
recovery_window_days            = 7
enable_cross_region_replication = true

db_name              = "appdb"
db_username          = "dbadmin"
db_instance_class    = "db.t3.micro"
db_engine_version    = "15"
db_allocated_storage = 20

create_secretsmanager_endpoint = true
enable_rotation_alarms         = true
cloudwatch_retention_days      = 365
