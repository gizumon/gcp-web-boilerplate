このリポジトリ (GCP Cloud Run ボイラープレート) を新しいプロジェクト用に初期化するセットアップを、ユーザーと対話しながら順番に進める。
各ステップでユーザーへの確認・入力を求め、問題なければ次へ進む。

---

## Step 0 — 前提ツールの確認

以下のコマンドを実行してバージョンを確認する。不足があればインストール方法を案内して止まる。

```bash
terraform version && gcloud version && tflint --version && pre-commit --version
```

macOS での一括インストール:
```bash
brew install hashicorp/tap/terraform tflint
brew install --cask google-cloud-sdk
pip install pre-commit
```

---

## Step 1 — プロジェクト設定の入力

**ユーザーに以下を質問する:**
1. GCP プロジェクト ID (`project_id`)
2. サービス名 (`service_name`) — 英小文字・数字・ハイフン、3〜30文字
3. GCP リージョン (`region`) — デフォルト: `asia-northeast1`

回答を受けたら `infrastructure/_global-settings/settings.tf` を編集する:
```hcl
locals {
  project_id   = "<入力値>"
  service_name = "<入力値>"
  region       = "<入力値>"
}
```

---

## Step 2 — GCP 認証

```bash
gcloud auth login
gcloud auth application-default login
gcloud config set project <project_id>
```

実行後、認証が通っているか確認する:
```bash
gcloud auth list
```

---

## Step 3 — Bootstrap (GCP リソース初期化)

```bash
cd infrastructure/environments/00_bootstrap
terraform init
terraform plan
```

plan の内容をユーザーに確認してから apply:
```bash
terraform apply
```

apply 後、output を表示して控えてもらう:
```bash
terraform output tfstate_bucket_stg
terraform output tfstate_bucket_prod
terraform output artifact_registry_url
terraform output github_actions_sa_email
terraform output -raw github_actions_sa_key   # 機密: GitHub secret に設定
```

---

## Step 4 — GitHub 設定 (Environments / Variables / Secrets)

**ユーザーに以下を質問する:**
1. GitHub の owner (org名 または ユーザー名)
2. リポジトリ名 (owner/ なし)
3. GitHub PAT — スコープ: `repo`, `workflow`, `admin:org`
   取得先: GitHub → Settings → Developer settings → Personal access tokens

`infrastructure/environments/90_github/terraform.tfvars` を作成:
```bash
cd infrastructure/environments/90_github
cp terraform.tfvars.example terraform.tfvars
```

tfvars に以下を設定 (`project_id`/`service_name`/`region` は `_global-settings` から自動取得):
- `github_owner`
- `github_repository`
- `github_token` (または env: `export GITHUB_TOKEN=ghp_xxx`)
- `gcp_sa_key` (Step 3 の `terraform output -raw github_actions_sa_key` の値)

```bash
terraform init -backend-config="bucket=$(cd ../00_bootstrap && terraform output -raw tfstate_bucket_stg)"
terraform plan
terraform apply
```

---

## Step 5 — pre-commit フックのインストール

リポジトリルートで実行:
```bash
make install-hooks
```

これ以降 `git commit` のたびに `terraform fmt` / `validate` / `tflint` が自動実行される。

---

## Step 6 — Secret Manager へのシークレット登録 (任意)

DB パスワード・API キーなどの機密値がある場合:
```bash
# .env.stg を KEY=VALUE 形式で作成してから:
./scripts/create-secrets.sh stg
./scripts/create-secrets.sh prod
```

登録後、`terraform.tfvars` に参照を追加する (例):
```hcl
secret_env_vars = {
  DATABASE_URL = { secret_name = "stg-database-url", version = "latest" }
}
```

---

## Step 7 — 環境のデプロイ

**Staging:**
```bash
cd infrastructure/environments/10_stg
cp terraform.tfvars.example terraform.tfvars
# container_image / custom_domain / env_vars を編集
terraform init -backend-config="bucket=<tfstate_bucket_stg>"
terraform plan && terraform apply
```

**Production:**
```bash
cd infrastructure/environments/20_prod
cp terraform.tfvars.example terraform.tfvars
terraform init -backend-config="bucket=<tfstate_bucket_prod>"
terraform plan && terraform apply
```

deploy 後、サービス URL を確認:
```bash
terraform output service_url
```

---

## Step 8 — 完了確認

以下を確認してセットアップ完了とする:

- [ ] `_global-settings/settings.tf` の値が正しい
- [ ] `00_bootstrap` の apply が成功している
- [ ] GitHub の Settings → Environments に `stg` / `prod` が作成されている
- [ ] GitHub の Settings → Secrets に `GCP_SA_KEY` が設定されている
- [ ] GitHub の Settings → Variables に `GCP_PROJECT_ID` 等が設定されている
- [ ] `make check` (fmt-check + validate + lint) がパスする
- [ ] Cloud Run サービスが起動している

問題があればトラブルシューティングを案内する。
