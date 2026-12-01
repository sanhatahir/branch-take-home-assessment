variable "project_id" {
  description = "Existing project being adopted; changing it requires a separate reviewed migration."
  type        = string
  default     = "exchange-rate-demo"
  validation {
    condition     = var.project_id == "exchange-rate-demo"
    error_message = "This adoption configuration is scoped to the existing exchange-rate-demo project."
  }
}

variable "region" {
  description = "Existing regional resource location. Cloud Build's existing trigger is global."
  type        = string
  default     = "us-east4"
  validation {
    condition     = var.region == "us-east4"
    error_message = "Adoption must preserve the existing us-east4 resources."
  }
}

variable "api_image" {
  description = "Observed deployed API image; do not change during initial adoption."
  type        = string
  default     = "us-east4-docker.pkg.dev/exchange-rate-demo/exchange/exchange@sha256:9823c0c93c7b148356be1e30b848e4be400ddbfdfedf9d7f42a2c1bba10edc68"
}

variable "ingestion_image" {
  description = "Observed deployed ingestion image; intentionally separate from API rollout."
  type        = string
  default     = "us-east4-docker.pkg.dev/exchange-rate-demo/exchange/exchange@sha256:60d768dfad2333eb774e6e134058898c05fefd3fbeb9f4c3317dd0f32613fa36"
}

variable "scheduler_failure_email" {
  description = "Email address for failed Cloud Scheduler attempts. Set to null to disable the notification channel and alert."
  type        = string
  default     = "st.forlearning@gmail.com"

  validation {
    condition     = var.scheduler_failure_email == null ? true : can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", var.scheduler_failure_email))
    error_message = "Enter a single email address for scheduler failure notifications."
  }
}
