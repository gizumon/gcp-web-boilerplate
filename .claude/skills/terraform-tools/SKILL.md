# terraform_required_tools（Claude Code optimized / low-token version）

Claude CodeでTerraformを**安全・標準化・最小コストで運用するための必須ツールセット**。

---

## 🧱 Core

### Terraform CLI
- plan / apply / validate / fmt の実行基盤

```bash
terraform version
```

### Terraform MCP (HashiCorp)

* Registry / Provider / Module の参照補助
* AI用の正規Terraform情報ソース

---

## 🧹 Format / Validate（標準）

```bash
terraform fmt -recursive
terraform validate
```

---

## 🔍 Lint

### TFLint

* Terraformベストプラクティス静的解析

```bash
tflint --init
tflint
```

---

## 🔐 Security

### Checkov（推奨）

```bash
checkov -d .
```

### tfsec（任意・軽量代替）

```bash
tfsec .
```

---

## 🚀 Execution Pipeline（最小ベストプラクティス）

```text
fmt → validate → tflint → plan → review（Claude）→ apply
```

---

## 📦 Minimal Set（これだけで成立）

* terraform CLI
* Terraform MCP
* tflint
* terraform-docs
