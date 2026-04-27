terraform {
  required_version = ">= 1.5.0"
  required_providers {
    google-beta = {
      source  = "hashicorp/google-beta"
      version = "~> 5.0"
    }
  }
}

# google_identity_platform_config は google-beta プロバイダーが必要。
# 呼び出し元環境で provider "google-beta" {} の設定が必要。
resource "google_identity_platform_config" "main" {
  provider = google-beta
  project  = var.project_id

  sign_in {
    allow_duplicate_emails = false

    email {
      enabled           = var.sign_in_email_enabled
      password_required = true
    }

    anonymous {
      enabled = var.sign_in_anonymous_enabled
    }
  }

  # GCP デフォルト (localhost, <project>.firebaseapp.com) は常に含まれる。
  # Cloud Run URL やカスタムドメインを追加する場合はここに指定する。
  authorized_domains = var.authorized_domains
}
