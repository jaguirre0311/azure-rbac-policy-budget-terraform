# Azure RBAC, Policy & Budget Governance Baseline (Terraform)

A least-privilege Azure governance, security, and FinOps baseline provisioned with Terraform. Built as the multi-cloud Azure counterpart to [`aws-iam-cloudtrail-budgets`](https://github.com/jaguirre0311/aws-iam-cloudtrail-budgets).

## Architecture Overview

This deployment provisions 9 coordinated Azure resources (plus a random name suffix, which Terraform counts as a tenth) inside a dedicated resource group (`rg-azure-governance-lab`), implementing five core cloud governance controls:

| Governance Pillar | AWS Equivalent | Azure Terraform Resource | Security / FinOps Control |
| :--- | :--- | :--- | :--- |
| **Identity & Access** | IAM Role + Policy | User-Assigned Managed Identity + RBAC Role Assignment | Passwordless identity (`id-blob-reader-lab`) scoped strictly to `Storage Blob Data Reader` on a single Storage Account |
| **Protected Storage** | Private S3 Bucket | Storage Account + Private Container (`audit-records`) | TLS 1.2 minimum, HTTPS-only, public blob access blocked, OAuth authentication default, blob versioning, and 7-day soft delete |
| **Audit Logging** | CloudTrail | Log Analytics Workspace + Diagnostic Setting | Captures Storage Blob `audit` plane events with 30-day centralized retention |
| **Preventive Guardrail** | SCP / AWS Config | Azure Policy Assignment (`Require a tag on resources`) | Actively blocks deployment of any resource missing the `CostCenter` tag (`RequestDisallowedByPolicy`) |
| **Cost Control** | AWS Budgets | Cost Management Resource Group Budget | `$10/mo` cap triggering automated email alerts at `80%` Actual and `100%` Forecasted spend |

## Repository Structure

```text
.
├── .gitignore
├── main.tf
├── outputs.tf
├── providers.tf
├── variables.tf
├── README.md
└── screenshots/
    ├── policy-deny-test.jpg
    ├── rbac-assignment.jpg
    └── budget-control.png
```

## Usage

### Prerequisites
- [Azure CLI](https://learn.microsoft.com/en-us/cli/azure/install-azure-cli) authenticated via `az login`
- [Terraform](https://developer.hashicorp.com/terraform/install) `>= 1.5`

### Deploy
```bash
export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)

terraform init
terraform validate
terraform plan -var="alert_email=<YOUR_EMAIL>"
terraform apply -var="alert_email=<YOUR_EMAIL>"
```

*(Alert email is intentionally left without a default in `variables.tf` and supplied at runtime so personal contact details are never committed to version control.)*

### Verify Preventive Policy Guardrail
Attempt to deploy an untagged Network Security Group into the governed resource group:

```bash
az network nsg create \
  --resource-group rg-azure-governance-lab \
  --name nsg-untagged-test \
  --location eastus
```

Azure rejects the request with `RequestDisallowedByPolicy` referencing `Require CostCenter Tag on Lab Resources`.

### Tear Down
```bash
terraform destroy -var="alert_email=<YOUR_EMAIL>"
```

## Proof of Deployment

### 1. Terraform Apply & Live Azure Policy Deny Test (`RequestDisallowedByPolicy`)
![Terraform Apply and Azure Policy Deny Test](screenshots/policy-deny-test.jpg)

### 2. Least-Privilege RBAC Assignment (Resource-Scoped Managed Identity)
![Storage Blob Data Reader RBAC Assignment](screenshots/rbac-assignment.jpg)

### 3. FinOps Cost Control ($10/mo Resource Group Budget)
![Azure Resource Group Monthly Budget](screenshots/budget-control.png)
