terraform {
  backend "gcs" {
    # bootstrap の stg バケットを共用 (別 prefix で分離)
    # terraform init -backend-config="bucket=YOUR_PROJECT_ID-tfstate-stg"
    prefix = "terraform/github"
  }
}
