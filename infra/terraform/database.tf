# Adopted configuration: preserve deployed settings during initial import.

resource "google_sql_database" "exchange" {
  charset         = "UTF8"
  collation       = "en_US.UTF8"
  deletion_policy = "DELETE"
  instance        = google_sql_database_instance.exchange.name
  name            = "exchange"
  project         = var.project_id
  lifecycle {
    prevent_destroy = true
  }
}

resource "google_sql_database_instance" "exchange" {
  database_version                     = "POSTGRES_16"
  deletion_policy                      = "DELETE"
  deletion_protection                  = true
  enforce_new_sql_network_architecture = true
  instance_type                        = "CLOUD_SQL_INSTANCE"
  name                                 = "exchange-db"
  node_count                           = 0
  project                              = var.project_id
  region                               = var.region
  replica_names                        = []
  replication_cluster {
  }
  settings {
    activation_policy                = "ALWAYS"
    auto_upgrade_enabled             = false
    availability_type                = "ZONAL"
    connector_enforcement            = "NOT_REQUIRED"
    data_disk_provisioned_iops       = 0
    data_disk_provisioned_throughput = 0
    deletion_protection_enabled      = true
    disk_autoresize                  = true
    disk_autoresize_limit            = 0
    disk_size                        = 10
    disk_type                        = "PD_SSD"
    edition                          = "ENTERPRISE"
    enable_dataplex_integration      = true
    enable_google_ml_integration     = false
    pricing_plan                     = "PER_USE"
    replication_lag_max_seconds      = 31536000
    retain_backups_on_delete         = true
    tier                             = "db-g1-small"
    user_labels                      = {}
    backup_configuration {
      binary_log_enabled             = false
      enabled                        = true
      location                       = "us"
      point_in_time_recovery_enabled = true
      start_time                     = "06:00"
      transaction_log_retention_days = 7
      backup_retention_settings {
        retained_backups = 7
        retention_unit   = "COUNT"
      }
    }
    data_cache_config {
      data_cache_enabled = false
    }
    database_flags {
      name  = "cloudsql.iam_authentication"
      value = "on"
    }
    final_backup_config {
      enabled        = true
      retention_days = 30
    }
    ip_configuration {
      custom_subject_alternative_names              = []
      enable_private_path_for_google_cloud_services = false
      ipv4_enabled                                  = true
      server_ca_mode                                = "GOOGLE_MANAGED_CAS_CA"
      ssl_mode                                      = "ENCRYPTED_ONLY"
    }
    location_preference {
      zone = "us-east4-c"
    }
    password_validation_policy {
      complexity                  = "COMPLEXITY_DEFAULT"
      disallow_username_substring = true
      enable_password_policy      = true
      min_length                  = 8
      reuse_interval              = 0
    }
  }
  lifecycle {
    prevent_destroy = true
    # API reports its unset/default maintenance schedule as day=0. The provider
    # rejects configuring day=0 but would clear it when omitted. Preserve that
    # single unsupported default during adoption; schedule changes are separate.
    ignore_changes = [settings[0].maintenance_window]
  }
}
