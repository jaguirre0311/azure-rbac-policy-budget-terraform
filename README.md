cat << 'EOF' > README.md
# Azure RBAC, Policy & Budget Governance Baseline (Terraform)

A least-privilege Azure governance, security, and FinOps baseline provisioned with Terraform. Built as the multi-cloud Azure counterpart to [`aws-iam-cloudtrail-budgets`](https://github.com/jaguirre0311/aws-iam-cloudtrail-budgets).

## Architecture Overview

This deployment provisions 10 coordinated Azure resources inside a dedicated resource group (`rg-azure-governance-lab`), implementing five core cloud governance controls:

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
    ├── policy-deny-test.png
    ├── rbac-assignment.png
    └── budget-control.png
