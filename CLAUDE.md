# GCP Cloud Run Boilerplate

Terraform boilerplate for deploying applications on GCP Cloud Run with monitoring.

## Architecture

```
infrastructure/
├── _global/            # 環境共通の計算値モジュール (artifact registry URL, SA emails, labels)
├── _github/            # GitHub environments / variables / secrets の Terraform 管理
├── environments/
│   ├── 00_bootstrap/   # 初回GCPセットアップ (APIs, バケット, SA, Artifact Registry)
│   ├── stg/            # Staging environment
│   └── prod/           # Production environment
└── modules/
    ├── cloud_run/      # Cloud Run service + IAM + domain mapping
    ├── monitoring/     # Dashboard + alerts + uptime checks
    ├── cloud_sql/      # Optional Cloud SQL (PostgreSQL/MySQL)
    ├── firestore/      # Optional Firestore database + IAM
    └── firebase_auth/  # Optional Firebase Authentication (Identity Platform)
```

## Key Files

- `infrastructure/environments/00_bootstrap/` — GCP APIs, state buckets, service accounts, Artifact Registry
- `infrastructure/_global/` — 共通値モジュール。各環境から `module "global" { source = "../../_global" }` で参照
- `infrastructure/_github/` — GitHub environments (stg/prod), Actions variables/secrets を管理
- `infrastructure/modules/cloud_run/` — Reusable Cloud Run module
- `infrastructure/modules/monitoring/` — Dashboard, alert policies, uptime checks, log metrics
- `infrastructure/modules/cloud_sql/` — Optional database module
- `infrastructure/modules/firestore/` — Optional Firestore database + IAM module
- `infrastructure/modules/firebase_auth/` — Optional Firebase Authentication (Identity Platform) module
- `.github/workflows/deploy.yml` — CI: stg (main push) / prod (v* tag push) の統合デプロイ
- `.github/workflows/release.yml` — GitHub Actions手動実行でバージョンタグ & Release作成
- `.github/workflows/terraform-plan.yml` — CI: Terraform plan on PR

## Common Tasks

### Initial Setup
```bash
./scripts/bootstrap.sh <project_id> [service_name] [region]
```

### Create Secrets
```bash
# Create .env.stg with KEY=value pairs, then:
./scripts/create-secrets.sh stg
./scripts/create-secrets.sh prod
```

### Manual Deploy
```bash
./scripts/deploy.sh stg
./scripts/deploy.sh prod
```

### Terraform Operations
```bash
# Bootstrap (初回のみ)
cd infrastructure/environments/00_bootstrap
terraform init
terraform apply

# GitHub 設定
cd infrastructure/_github
terraform init -backend-config="bucket=PROJECT_ID-tfstate-stg"
terraform apply

# 環境デプロイ
cd infrastructure/environments/stg
terraform init -backend-config="bucket=PROJECT_ID-tfstate-stg"
terraform plan -var-file=terraform.tfvars
terraform apply -var-file=terraform.tfvars
```

## _global モジュールの使い方

各環境で共通値を参照する:
```hcl
module "global" {
  source       = "../../_global"
  project_id   = var.project_id
  service_name = var.service_name
  region       = var.region
}

# 利用例
module.global.artifact_registry_url
module.global.cloud_run_sa_stg
module.global.resource_profiles["small"].cpu   # → "1"
module.global.resource_profiles["medium"].memory  # → "1Gi"
module.global.labels_stg   # → { service = "myapp", environment = "stg", managed_by = "terraform" }
```

## _github モジュールの管理対象

| リソース | 内容 |
|---|---|
| `github_repository_environment` | stg / prod 環境 |
| `github_repository_environment_deployment_policy` | prod は `v*` タグからのみデプロイ可能 |
| `github_actions_variable` (repo) | GCP_PROJECT_ID, GCP_REGION, ARTIFACT_REGISTRY_URL, SERVICE_NAME |
| `github_actions_environment_variable` | CLOUD_RUN_SA_EMAIL (stg/prod 別) |
| `github_actions_secret` (repo) | GCP_SA_KEY |

## Customization

### Adding a new environment variable
1. Add to `env_vars` in the environment's `terraform.tfvars`

### Adding a Secret Manager secret
1. Create via `./scripts/create-secrets.sh` or manually with `gcloud secrets create`
2. Add reference to `secret_env_vars` in `terraform.tfvars`

### Enabling Cloud SQL
Add to the environment's `main.tf`:
```hcl
module "cloud_sql" {
  source = "../../modules/cloud_sql"
  project_id   = module.global.project_id
  service_name = module.global.service_name
  environment  = "stg"
  region       = module.global.region
  database_password = var.db_password
  cloud_run_service_account_email = module.global.cloud_run_sa_stg
}
```

### Enabling Firestore
Add to the environment's `main.tf`:
```hcl
module "firestore" {
  source = "../../modules/firestore"

  project_id                      = module.global.project_id
  environment                     = "stg"
  cloud_run_service_account_email = module.global.cloud_run_sa_stg

  location          = "asia-northeast1"
  delete_protection = false   # true を推奨 (prod)
  deletion_policy   = "DELETE"  # prod は "ABANDON" を推奨
}
```

### Enabling Firebase Authentication
Add to the environment's `main.tf` (google-beta provider は stg/prod に設定済み):
```hcl
module "firebase_auth" {
  source = "../../modules/firebase_auth"

  project_id = module.global.project_id

  sign_in_email_enabled     = true
  sign_in_anonymous_enabled = false
  authorized_domains        = []  # Cloud Run URL やカスタムドメインを追加
}
```

**注意事項:**
- Identity Platform は有料 (MAU 課金)。開発中は Firebase Auth (無料枠) の範囲に注意
- `google_identity_platform_config` はプロジェクトに1つのみ存在できる (stg/prod で同じプロジェクトを共有する場合は片方だけ管理)

### GitHub Actions Setup

Required GitHub repository secrets:
- `GCP_SA_KEY` — managed by `_github` Terraform

Required GitHub repository variables:
- `GCP_PROJECT_ID`, `GCP_REGION`, `ARTIFACT_REGISTRY_URL`, `SERVICE_NAME` — managed by `_github` Terraform

## Module Variables Reference

### cloud_run module
| Variable | Default | Description |
|---|---|---|
| `cpu_limit` | `"1"` | CPU limit |
| `memory_limit` | `"512Mi"` | Memory limit |
| `min_instances` | `0` | Min instances (set to 1 in prod to avoid cold starts) |
| `max_instances` | `10` | Max instances |
| `concurrency` | `80` | Max requests per instance |
| `health_check_path` | `"/health"` | Health check endpoint |
| `allow_unauthenticated` | `true` | Public access |
| `enable_domain_mapping` | `false` | Custom domain |

### monitoring module
| Variable | Default | Description |
|---|---|---|
| `enable_dashboard` | `true` | Monitoring dashboard |
| `enable_alerts` | `false` | Alert policies (enable in prod) |
| `enable_uptime_check` | `false` | Uptime check |
| `alert_error_rate_threshold` | `5` | 5xx error % threshold |
| `alert_latency_threshold_ms` | `3000` | P95 latency threshold (ms) |

### firestore module
| Variable | Default | Description |
|---|---|---|
| `location` | `"asia-northeast1"` | Firestore ロケーション |
| `delete_protection` | `true` | GCP レベルの削除保護 |
| `deletion_policy` | `"ABANDON"` | Terraform 削除時の挙動 (DELETE/ABANDON) |

### firebase_auth module
| Variable | Default | Description |
|---|---|---|
| `sign_in_email_enabled` | `true` | メール/パスワード認証 |
| `sign_in_anonymous_enabled` | `false` | 匿名認証 |
| `authorized_domains` | `[]` | 追加で許可するドメイン |
