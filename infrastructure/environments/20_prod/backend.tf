terraform {
  backend "gcs" {
    # bucket is provided via -backend-config at init time:
    # terraform init -backend-config="bucket=YOUR_PROJECT_ID-tfstate-prod"
    prefix = "terraform/state"
  }
}
