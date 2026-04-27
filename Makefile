INFRA_DIR := infrastructure

# 全環境・モジュールのディレクトリ一覧
TERRAFORM_DIRS := \
	$(INFRA_DIR)/environments/00_bootstrap \
	$(INFRA_DIR)/environments/10_stg \
	$(INFRA_DIR)/environments/20_prod \
	$(INFRA_DIR)/environments/90_github \
	$(INFRA_DIR)/modules/cloud_run \
	$(INFRA_DIR)/modules/monitoring \
	$(INFRA_DIR)/modules/cloud_sql \
	$(INFRA_DIR)/_global-settings

.PHONY: terraform/fmt terraform/fmt-check terraform/validate terraform/lint terraform/check install-hooks help

## terraform/fmt: terraform fmt で全ファイルを自動整形
terraform/fmt:
	terraform fmt -recursive $(INFRA_DIR)/

## terraform/fmt-check: フォーマット差分の確認のみ (変更なし)
terraform/fmt-check:
	terraform fmt -check -recursive -diff $(INFRA_DIR)/

## terraform/validate: 全ディレクトリで terraform validate を実行
terraform/validate:
	@for dir in $(TERRAFORM_DIRS); do \
		echo "▶ validate: $$dir"; \
		terraform -chdir=$$dir init -backend=false -input=false > /dev/null && \
		terraform -chdir=$$dir validate || exit 1; \
	done
	@echo "✓ validate: all passed"

## terraform/lint: tflint を実行 (要: tflint インストール済み)
terraform/lint:
	tflint --init --config=.tflint.hcl
	tflint --recursive --config="$(PWD)/.tflint.hcl" --chdir=$(INFRA_DIR)/

## terraform/check: fmt-check + validate + lint をまとめて実行
terraform/check: terraform/fmt-check terraform/validate terraform/lint

## install-hooks: pre-commit フックをインストール
install-hooks:
	@command -v pre-commit >/dev/null 2>&1 || { echo "pre-commit をインストールしてください: pip install pre-commit"; exit 1; }
	pre-commit install
	pre-commit install --hook-type commit-msg
	@echo "✓ pre-commit フックをインストールしました"

## help: このヘルプを表示
help:
	@grep -E '^## ' $(MAKEFILE_LIST) | sed 's/## //'
