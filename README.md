# GCP Cloud Run Boilerplate

GCPのCloud RunでアプリケーションをデプロイするためのTerraformボイラープレートです。
モニタリング、CI/CD、Secret Manager連携、オプションのCloud SQLを含む、本番対応のテンプレートセットです。

## 構成概要

```
.
├── .github/workflows/
│   ├── deploy-stg.yml         # developブランチへのpushでstgにデプロイ
│   ├── deploy-prod.yml        # gitタグ(v*)のpushでprodにデプロイ
│   └── terraform-plan.yml     # PRでTerraform planを自動実行
├── infrastructure/
│   ├── bootstrap/             # 初回セットアップ (GCP APIs, バケット, SA)
│   ├── environments/
│   │   ├── stg/               # ステージング環境
│   │   ├── prod/              # 本番環境
│   │   └── shared/            # 共通ローカル変数
│   └── modules/
│       ├── cloud_run/         # Cloud Run モジュール
│       ├── monitoring/        # モニタリングモジュール
│       └── cloud_sql/         # Cloud SQL モジュール (オプション)
└── scripts/
    ├── bootstrap.sh           # 初回セットアップスクリプト
    ├── create-secrets.sh      # Secret Manager シークレット作成
    └── deploy.sh              # 手動デプロイスクリプト
```

## クイックスタート

### 1. 前提条件

```bash
# 必要なツール
gcloud auth login
gcloud auth application-default login
terraform --version  # >= 1.5.0
docker --version
```

### 2. Bootstrap（初回のみ）

```bash
./scripts/bootstrap.sh YOUR_PROJECT_ID myapp asia-northeast1
```

以下のリソースが作成されます:
- GCP APIs の有効化
- Terraform state バケット (stg/prod)
- Artifact Registry リポジトリ
- GitHub Actions 用サービスアカウント
- Cloud Run 用サービスアカウント (stg/prod)

### 3. シークレットの作成

```bash
# .env.stg ファイルを作成 (例: DATABASE_URL=postgres://...)
./scripts/create-secrets.sh stg

# .env.prod ファイルを作成
./scripts/create-secrets.sh prod
```

### 4. 環境変数の設定

```bash
cp infrastructure/environments/stg/terraform.tfvars.example \
   infrastructure/environments/stg/terraform.tfvars
# terraform.tfvars を編集

cp infrastructure/environments/prod/terraform.tfvars.example \
   infrastructure/environments/prod/terraform.tfvars
# terraform.tfvars を編集
```

### 5. インフラのデプロイ

```bash
# Staging
cd infrastructure/environments/stg
terraform init -backend-config="bucket=YOUR_PROJECT_ID-tfstate-stg"
terraform plan
terraform apply

# Production
cd infrastructure/environments/prod
terraform init -backend-config="bucket=YOUR_PROJECT_ID-tfstate-prod"
terraform plan
terraform apply
```

### 6. GitHub Actions の設定

GitHubリポジトリの Settings > Secrets and variables に以下を追加:

**Secrets:**
| Name | Value |
|------|-------|
| `GCP_SA_KEY` | `terraform output -raw github_actions_sa_key` (bootstrap) |

**Variables:**
| Name | Value |
|------|-------|
| `GCP_PROJECT_ID` | GCPプロジェクトID |
| `GCP_REGION` | `asia-northeast1` |
| `ARTIFACT_REGISTRY_URL` | Artifact RegistryのURL |
| `SERVICE_NAME` | サービス名 (例: `myapp`) |

---

## インフラ詳細

### Cloud Run モジュール

| 設定 | Staging | Production |
|------|---------|------------|
| CPU | 1 vCPU | 1 vCPU |
| メモリ | 512Mi | 1Gi |
| 最小インスタンス | 0 (コールドスタートあり) | 1 (コールドスタートなし) |
| 最大インスタンス | 3 | 10 |
| CPU throttling | 有効 | 有効 |

### モニタリング

**ダッシュボード (両環境):**
- リクエスト数
- レイテンシ (P50/P95/P99)
- エラーレート (5xx)
- CPU/メモリ使用率
- インスタンス数
- ネットワーク転送量
- HTTP応答コード分布

**アラート (Production のみ、デフォルト):**
| アラート | 閾値 |
|---------|------|
| エラーレート | > 5% |
| レイテンシ P95 | > 3000ms |
| CPU使用率 | > 90% |
| メモリ使用率 | > 90% |
| インスタンス数 | > 8 |
| ログエラー数 | > 10/分 |
| アップタイム | カスタムドメイン設定時 |

### CI/CD フロー

```
main ブランチ push (merge)
  → Docker ビルド & Artifact Registry push (stg-{sha} タグ)
  → Cloud Run (stg) デプロイ

Actions手動実行: release.yml
  → Conventional Commits でバージョン自動決定
  → v1.x.x タグ & GitHub Release 作成
    → v* タグ push を検知
      → Docker ビルド & Artifact Registry push ({tag} タグ)
      → Cloud Run (prod) デプロイ

PR (infrastructure/** 変更)
  → terraform plan (stg/prod) 結果をコメント
```

### カスタムドメイン (Cloudflare)

```hcl
# terraform.tfvars
custom_domain = "app.example.com"  # stg: "stg.example.com"
```

デプロイ後:
```bash
terraform output dns_cname_target
# → CNAME ターゲットを Cloudflare DNS に設定
```

### Cloud SQL の利用 (オプション)

`environments/stg/main.tf` に以下を追加:

```hcl
module "cloud_sql" {
  source = "../../modules/cloud_sql"

  project_id   = var.project_id
  service_name = var.service_name
  environment  = "stg"
  region       = var.region

  database_version  = "POSTGRES_15"
  tier              = "db-f1-micro"
  database_password = var.db_password

  cloud_run_service_account_email = var.cloud_run_service_account_email
}
```

Cloud Run からは `DATABASE_URL` に接続文字列を Secret Manager 経由で渡します。

---

## アーキテクチャの決定事項

- **Terraform state は GCS バケット** に保存 (ローカルは使わない)
- **シークレットは Secret Manager** で管理 (terraform.tfvars に直接書かない)
- **サービスアカウントは環境ごとに分離** (stg/prod で別SA)
- **ドメインマッピングは prevent_destroy** で誤削除を防止
- **コンテナイメージは Terraform が管理しない** (CI/CDが管理、ignore_changes)
- **アラートは prod のみデフォルト有効** (stg は監視ダッシュボードのみ)

## ファイルを変更する際の注意

- `terraform.tfvars` は `.gitignore` に含まれます — シークレットを含む可能性があるため
- `terraform.tfvars.example` はコミット対象です — 必要な変数をドキュメント化します
- `modules/` 配下の変更はすべての環境に影響します — plan で差分を確認してから apply
