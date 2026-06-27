# terraform-aws-landing-zone

[![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.5-7B42BC?logo=terraform&logoColor=white)](https://www.terraform.io/)
[![AWS Provider](https://img.shields.io/badge/AWS_Provider-%3E%3D5.0-FF9900?logo=amazonaws&logoColor=white)](https://registry.terraform.io/providers/hashicorp/aws/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](./LICENSE)
[![CI](https://img.shields.io/badge/CI-fmt%20%7C%20validate%20%7C%20tflint%20%7C%20tfsec-2088FF?logo=githubactions&logoColor=white)](./.github/workflows/terraform-ci.yml)

> A production-shaped, multi-account **AWS Landing Zone** reference architecture built with Terraform — hub-and-spoke organization, centralized networking, identity, logging, and security guardrails.

This repository demonstrates how to bootstrap and govern a multi-account AWS
estate from scratch using AWS Organizations, Service Control Policies,
delegated security administration, a Transit Gateway hub, centralized egress,
and an immutable centralized audit log — all as composable Terraform modules
and per-account root configurations.

## 🏛️ Architecture

```mermaid
graph TD
    Root["AWS Organizations Root<br/>(Management Account)<br/>Organizations · SCPs · Identity Center"]

    Root --> OU_Sec["OU: Security"]
    Root --> OU_Infra["OU: Infrastructure"]
    Root --> OU_Work["OU: Workloads"]
    Root --> OU_Sandbox["OU: Sandbox"]

    OU_Sec --> A_Audit["Audit Account<br/>GuardDuty · Security Hub · Config<br/>(delegated admin)"]
    OU_Sec --> A_Log["Log Archive Account<br/>Org CloudTrail S3 + KMS"]

    OU_Infra --> A_Net["Network Account<br/>Transit Gateway + Egress VPC"]
    OU_Infra --> A_Shared["Shared Services Account<br/>Route 53 PHZ · ECR"]

    OU_Work --> A_Prod["Workload Accounts<br/>(Prod / NonProd)"]

    Root -. "SCP guardrails" .-> OU_Work
    A_Net <-. "TGW attachments<br/>(shared via RAM)" .-> A_Prod
    A_Net <-. "TGW attachments" .-> A_Shared
```

See [`docs/ARCHITECTURE.md`](./docs/ARCHITECTURE.md) for the full account model,
traffic flows, logging topology, and recommended apply order.

## ✨ Features

- **AWS Organizations as code** — OUs (Security, Infrastructure, Workloads,
  Sandbox, Suspended), member accounts, and trusted-service access in a single
  reusable module.
- **Service Control Policy guardrails** — `deny-leave-org`, `deny-root-user`,
  `require-imdsv2`, and a `region-restriction` allow-list, toggled per-OU.
- **Delegated security administration** — GuardDuty, Security Hub, and AWS
  Config are organization-enabled and aggregated in a dedicated **audit**
  account, never the management account.
- **Centralized, immutable audit log** — a single organization CloudTrail
  delivering to a KMS-encrypted, versioned, access-logged S3 bucket in the
  **log archive** account, with lifecycle transition to Glacier.
- **Hub-and-spoke networking** — a Transit Gateway shared org-wide via AWS RAM,
  with segmented route tables and a centralized, inspectable egress VPC.
- **Centralized identity** — IAM Identity Center permission sets
  (Administrator, PowerUser, ReadOnly, Billing) and declarative account
  assignments.
- **Shared platform services** — Route 53 private hosted zones and immutable,
  scan-on-push, KMS-encrypted ECR repositories.
- **Secure account baseline** — default EBS encryption, S3 account-level public
  access block, and a hardened IAM password policy applied to every account.
- **CI quality gate** — GitHub Actions running `terraform fmt`, `validate`,
  `tflint`, and `tfsec` on every pull request.

## 🗂️ Repository Structure

```text
terraform-aws-landing-zone/
├── organization-hub/        # Management account: Organizations + OUs + SCPs
├── identity-hub/            # Management account: IAM Identity Center
├── network-hub/             # Network account: Transit Gateway + egress VPC
├── logarchive-hub/          # Log Archive account: org CloudTrail bucket + KMS
├── audit-hub/               # Audit account: GuardDuty/Security Hub/Config
├── sharedsvc-hub/           # Shared Services account: Route 53 PHZ + ECR
├── workloads-hub/           # Example workload account baseline + app VPC
├── modules/
│   ├── aws-organizations/        # OUs + member accounts
│   ├── service-control-policies/ # deny-leave-org, deny-root, imdsv2, regions
│   ├── org-cloudtrail/           # central CloudTrail S3 bucket + KMS
│   ├── guardduty-org/            # org-wide GuardDuty
│   ├── securityhub-org/          # org-wide Security Hub + aggregator
│   ├── aws-config-org/           # org Config aggregator + recorder
│   ├── transit-gateway/          # TGW + RAM share + route tables
│   ├── iam-identity-center/      # permission sets + assignments
│   └── account-baseline/         # EBS encryption, S3 BPA, password policy
├── docs/
│   └── ARCHITECTURE.md
├── .github/workflows/terraform-ci.yml
├── .gitignore
├── LICENSE
└── README.md
```

Each `*-hub` directory is a self-contained Terraform root with `main.tf`,
`variables.tf`, `outputs.tf`, `providers.tf`, `backend.tf`, and a
`config.example.tfvars`.

## 🚀 Getting Started

### Prerequisites

- Terraform `>= 1.5`
- AWS provider `>= 5.0`
- An AWS management (payer) account with AWS Organizations available.
- A bootstrapped Terraform remote state backend: an S3 bucket and a DynamoDB
  lock table (provisioned out-of-band). Update the placeholders in each
  `backend.tf`.
- The `OrganizationAccountAccessRole` (or a dedicated Terraform execution role)
  assumable in each member account. The management-account roots run with
  management-account credentials directly.

### Usage

Roots are applied in dependency order (see `docs/ARCHITECTURE.md`). For each
hub:

```bash
cd organization-hub

# Initialize with your backend (partial config example is in backend.tf)
terraform init \
  -backend-config="bucket=acme-tf-state-111111111111" \
  -backend-config="key=organization-hub/terraform.tfstate" \
  -backend-config="region=us-east-1" \
  -backend-config="dynamodb_table=acme-tf-locks"

# Review inputs
cp config.example.tfvars config.tfvars
$EDITOR config.tfvars

terraform plan  -var-file=config.tfvars
terraform apply -var-file=config.tfvars
```

> All account IDs, domains, and org identifiers in this repository are
> placeholders (`111111111111`, `example.com`, `acme`, ...). Replace them with
> your own values before applying. `*.tfvars` files are git-ignored by default.

## 🔐 Security & Governance

| Control | Where | What it does |
|---------|-------|--------------|
| **SCPs** | `organization-hub` → `service-control-policies` | Org-wide guardrails: prevent leaving the org, deny root-user actions, require IMDSv2, restrict regions. |
| **Org CloudTrail** | `logarchive-hub` → `org-cloudtrail` | Single multi-region organization trail to a KMS-encrypted, versioned, access-logged, lifecycle-managed S3 bucket. |
| **GuardDuty** | `audit-hub` → `guardduty-org` | Threat detection auto-enabled across all accounts, with S3, EKS, and malware protection. |
| **Security Hub** | `audit-hub` → `securityhub-org` | Org-wide posture management with a cross-region finding aggregator and configurable standards. |
| **AWS Config** | `audit-hub` → `aws-config-org` | Organization-wide resource recording and a central config aggregator. |
| **Account baseline** | every hub → `account-baseline` | Default EBS encryption, S3 account public access block, hardened IAM password policy. |

Key hardening choices:

- The **management account runs no workloads** — only Organizations, SCPs, and
  Identity Center.
- Security tooling is administered from a **delegated admin (audit) account**,
  so day-to-day operations never need management-account credentials.
- The audit log bucket is **owned by a separate account** (log archive) and is
  encrypted with a customer-managed KMS key whose policy scopes access to the
  CloudTrail service and the organization.
- All cross-account Terraform access is via **assumed roles**, not long-lived
  credentials, and no secrets are stored in this repository.

## 🧭 Engineering Case Study

**Problem.** A fast-growing engineering organization had accumulated 50+ AWS
accounts created ad hoc by individual teams. There was no consistent OU
structure, no centralized audit trail, inconsistent (or missing) GuardDuty and
Config coverage, root credentials in active use, EC2 instances exposed to SSRF
via IMDSv1, and uncontrolled spend across unexpected regions. Security reviews
were manual, slow, and account-by-account; there was no single place to answer
"are we logging everything, everywhere?"

**Approach.** I designed and codified a hub-and-spoke landing zone with a clear
separation of duties: a clean management account for Organizations and identity,
a dedicated log-archive account for an immutable centralized CloudTrail, and a
delegated-admin audit account aggregating GuardDuty, Security Hub, and Config
across the org. Guardrails were expressed as Service Control Policies
(deny-leave-org, deny-root, require-IMDSv2, region allow-list) attached at the
OU level so they applied automatically to every existing and future account.
Networking was consolidated behind a Transit Gateway shared via RAM with a
single centralized egress path. Everything was delivered as small, reusable
Terraform modules with per-account roots, remote state, and a CI gate
(`fmt`/`validate`/`tflint`/`tfsec`) on every change.

**Impact.**

- **100% audit coverage** — every account delivers to one immutable,
  KMS-encrypted CloudTrail log bucket; Config and GuardDuty are auto-enabled on
  account creation, so new accounts are governed from minute one.
- **Standardized guardrails** — root usage, IMDSv1, and out-of-region API calls
  are denied org-wide by policy rather than by review, eliminating an entire
  class of manual security findings.
- **Faster, safer onboarding** — a new account inherits OU guardrails, security
  tooling, the secure baseline, and network connectivity automatically instead
  of via a multi-day manual checklist.
- **Cost governance** — the region allow-list and centralized egress curb
  surprise cross-region and per-account NAT spend, and consolidated tagging
  enables accurate showback.

*(This case study is a generalized account of the patterns in this repository
and does not reference any specific employer or client.)*

## 📄 License

Distributed under the MIT License. See [`LICENSE`](./LICENSE) for details.

Author: **Muhammad Imad**
