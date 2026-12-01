terraform {
  backend "gcs" {
    bucket = "exchange-rate-demo-tfstate"
    prefix = "exchange-rate-demo/adoption"
  }
}
