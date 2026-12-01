# Adopted configuration: preserve deployed settings during initial import.

resource "google_cloud_run_v2_job" "ingestion" {
  annotations         = {}
  client              = "cloud-console"
  deletion_policy     = "DELETE"
  deletion_protection = true
  labels              = {}
  launch_stage        = "GA"
  location            = var.region
  name                = "exchange-ingestion"
  project             = var.project_id
  template {
    annotations = {}
    labels      = {}
    parallelism = 0
    task_count  = 1
    template {
      execution_environment         = "EXECUTION_ENVIRONMENT_GEN2"
      gpu_zonal_redundancy_disabled = false
      max_retries                   = 1
      service_account               = google_service_account.ingestion.email
      timeout                       = "900s"
      containers {
        args       = ["-m", "exchange_rates.ingestion.cli", "daily"]
        command    = ["python"]
        depends_on = []
        image      = var.ingestion_image
        name       = "exchange-1"
        env {
          name  = "PGDATABASE"
          value = "exchange"
        }
        env {
          name  = "PGHOST"
          value = "/cloudsql/${google_sql_database_instance.exchange.connection_name}"
        }
        env {
          name = "PGPASSWORD"
          value_source {
            secret_key_ref {
              secret  = "exchange-ingestion-db-password"
              version = "1"
            }
          }
        }
        env {
          name  = "PGUSER"
          value = "exchange_ingestion"
        }
        env {
          name  = "RAW_BUCKET"
          value = "exchange-rate-demo-raw"
        }
        resources {
          limits = {
            cpu    = "1000m"
            memory = "512Mi"
          }
        }
        volume_mounts {
          mount_path = "/cloudsql"
          name       = "cloudsql"
        }
      }
      volumes {
        name = "cloudsql"
        cloud_sql_instance {
          instances = [google_sql_database_instance.exchange.connection_name]
        }
      }
    }
  }
  lifecycle {
    prevent_destroy = true
  }
}

resource "google_cloud_run_v2_service" "api" {
  annotations          = {}
  client               = "cloud-console"
  custom_audiences     = []
  default_uri_disabled = false
  deletion_policy      = "DELETE"
  deletion_protection  = true
  iap_enabled          = false
  ingress              = "INGRESS_TRAFFIC_ALL"
  invoker_iam_disabled = true
  labels               = {}
  launch_stage         = "GA"
  location             = var.region
  name                 = "exchange-api"
  project              = var.project_id
  scaling {
    manual_instance_count = 0
    max_instance_count    = 1
    min_instance_count    = 1
  }
  template {
    annotations                      = {}
    gpu_zonal_redundancy_disabled    = false
    health_check_disabled            = false
    labels                           = {}
    max_instance_request_concurrency = 5
    service_account                  = google_service_account.api.email
    session_affinity                 = false
    timeout                          = "30s"
    containers {
      args             = []
      command          = []
      depends_on       = []
      image            = var.api_image
      name             = "exchange-1"
      sandbox_launcher = false
      env {
        name  = "PGDATABASE"
        value = "exchange"
      }
      env {
        name  = "PGHOST"
        value = "/cloudsql/${google_sql_database_instance.exchange.connection_name}"
      }
      env {
        name = "PGPASSWORD"
        value_source {
          secret_key_ref {
            secret  = "exchange-api-db-password"
            version = "latest"
          }
        }
      }
      env {
        name  = "PGUSER"
        value = "exchange_api"
      }
      ports {
        container_port = 8080
        name           = "http1"
      }
      resources {
        cpu_idle = true
        limits = {
          cpu    = "1000m"
          memory = "512Mi"
        }
        startup_cpu_boost = true
      }
      startup_probe {
        failure_threshold     = 1
        initial_delay_seconds = 0
        period_seconds        = 240
        timeout_seconds       = 240
        tcp_socket {
          port = 8080
        }
      }
      volume_mounts {
        mount_path = "/cloudsql"
        name       = "cloudsql"
      }
    }
    volumes {
      name = "cloudsql"
      cloud_sql_instance {
        instances = [google_sql_database_instance.exchange.connection_name]
      }
    }
  }
  traffic {
    percent = 100
    type    = "TRAFFIC_TARGET_ALLOCATION_TYPE_LATEST"
  }
  lifecycle {
    prevent_destroy = true
    ignore_changes = [
      client,
      client_version,
      template[0].revision,
      template[0].containers[0].image,
    ]
  }
}

resource "google_cloud_run_v2_service_iam_member" "api_invoker" {
  location = var.region
  member   = "user:st.forlearning@gmail.com"
  name     = "projects/exchange-rate-demo/locations/us-east4/services/exchange-api"
  project  = var.project_id
  role     = "roles/run.invoker"
  lifecycle {
    prevent_destroy = true
  }
}
