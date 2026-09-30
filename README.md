# terraform-aws-landing-zone

[![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.5-7B42BC?logo=terraform&logoColor=white)](https://www.terraform.io/)
[![AWS Provider](https://img.shields.io/badge/AWS_Provider-%3E%3D5.0-FF9900?logo=amazonaws&logoColor=white)](https://registry.terraform.io/providers/hashicorp/aws/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](./LICENSE)
[![CI](https://img.shields.io/badge/CI-fmt%20%7C%20validate%20%7C%20tflint%20%7C%20tfsec-2088FF?logo=githubactions&logoColor=white)](./.github/workflows/terraform-ci.yml)
[![CD](https://img.shields.io/badge/CD-OIDC%20plan%20%2F%20apply-2088FF?logo=githubactions&logoColor=white)](./.github/workflows/terraform-deploy.yml)

> A production-shaped, multi-account **AWS Landing Zone** reference architecture built with Terraform — hub-and-spoke organization, centralized networking, identity, logging, and security guardrails.

> **Reference implementation.** This repository is a portfolio prototype: it
> is validated in CI (`fmt`, `validate`, `tflint`, `tfsec`) but is not deployed
> to a live AWS organization. The plan/apply pipeline stays skipped until the
> `AWS_PLAN_ROLE_ARN` repository variable is set.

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

    OU_Infra --> A_Net["Network Account<br/>Per-region TGW · Network Firewall<br/>inspection + egress VPC · TGW peering"]
    OU_Infra --> A_Shared["Shared Services Account<br/>Route 53 PHZ · ECR · GitHub OIDC CI roles"]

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
- **Multi-region hub-and-spoke networking** — one Transit Gateway per region
  (up to three region slots, each toggled by a flag), shared org-wide via AWS
  RAM and joined by a full mesh of inter-region TGW peerings.
- **Centralized inspection with AWS Network Firewall** — spokes own no IGW or
  NAT. Every packet leaving a spoke (to the internet, another spoke or another
  region) goes through the regional firewall: east-west traffic is allowed
  between internal ranges, and outbound HTTP/HTTPS is limited to a domain
  allowlist (TLS SNI / HTTP Host), with everything else dropped and logged.
- **Centralized identity** — IAM Identity Center permission sets
  (Administrator, PowerUser, ReadOnly, Billing) and declarative account
  assignments.
- **Shared platform services** — Route 53 private hosted zones and immutable,
  scan-on-push, KMS-encrypted ECR repositories.
- **Secure account baseline** — default EBS encryption, S3 account-level public
  access block, and a hardened IAM password policy applied to every account.
- **CI quality gate** — GitHub Actions running `terraform fmt`, `validate`,
  `tflint`, and `tfsec` on every pull request.
- **Keyless CD with GitHub OIDC** — no AWS access keys anywhere. PRs get a
  plan from a *read-only* role, posted as a PR comment; merges to `main` apply
  through a separate role that can only be assumed from the approval-gated
  `production` environment. Executor roles reach every member account (and
  every future account) through a CloudFormation StackSet.
- **Change detection** — only the roots affected by a change are planned or
  applied; module dependencies are discovered from the code, not maintained
  by hand.

## 🗂️ Repository Structure

```text
terraform-aws-landing-zone/
├── organization-hub/        # Management account: Organizations + OUs + SCPs
├── identity-hub/            # Management account: IAM Identity Center
├── network-hub/             # Network account: per-region TGW + firewall + peering
├── logarchive-hub/          # Log Archive account: org CloudTrail bucket + KMS
├── audit-hub/               # Audit account: GuardDuty/Security Hub/Config
├── sharedsvc-hub/           # Shared Services account: Route 53 PHZ + ECR + GitHub OIDC
├── workloads-hub/           # Example workload account baseline + private app VPC
├── modules/
│   ├── aws-organizations/        # OUs + member accounts
│   ├── service-control-policies/ # deny-leave-org, deny-root, imdsv2, regions
│   ├── org-cloudtrail/           # central CloudTrail S3 bucket + KMS
│   ├── guardduty-org/            # org-wide GuardDuty
│   ├── securityhub-org/          # org-wide Security Hub + aggregator
│   ├── aws-config-org/           # org Config aggregator + recorder
│   ├── transit-gateway/          # TGW + RAM share + route tables
│   ├── network-region/           # per-region TGW, Network Firewall, inspection/egress VPC
│   ├── tgw-peering/              # inter-region TGW peering + static routes
│   ├── github-oidc/              # GitHub OIDC provider + plan/apply CI roles
│   ├── terraform-executor-roles/ # StackSet: lz-tf-plan / lz-tf-apply in every account
│   ├── iam-identity-center/      # permission sets + assignments
│   └── account-baseline/         # EBS encryption, S3 BPA, password policy
├── docs/
│   └── ARCHITECTURE.md
├── .github/workflows/
│   ├── terraform-ci.yml          # fmt / validate / tflint / tfsec
│   └── terraform-deploy.yml      # OIDC plan (PR) and gated apply (main)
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

### Networking apply order (two passes)

Spoke attachments are created in the spoke accounts, but their TGW route-table
association lives in the network account:

1. Apply `network-hub` and note the `transit_gateway_ids` output.
2. Apply `sharedsvc-hub` / `workloads-hub` with `transit_gateway_id` set and
   note their `tgw_attachment_id` outputs.
3. Add those IDs to `regions.<slot>.spoke_attachments` in `network-hub` and
   apply it again. The spokes are now associated with the `spokes` route
   table (→ firewall) and propagated into the `inspection` route table.

## 🔁 CI/CD (keyless)

```mermaid
flowchart LR
    PR["Pull request"] --> D["detect affected roots<br/>(git diff + module sources)"]
    Main["Merge to main"] --> D
    D --> P["plan job<br/>OIDC → lz-ci-plan → lz-tf-plan (ReadOnly)"]
    P --> C["plan posted as PR comment"]
    D --> G{"production environment<br/>required reviewers"}
    G --> A["apply job<br/>OIDC → lz-ci-apply → lz-tf-apply<br/>plan -out → apply the same plan"]
```

One-time setup:

1. Apply `organization-hub` with `cicd_account_id` set (creates the executor
   role StackSet) and `sharedsvc-hub` with `github_repo` set (creates the OIDC
   provider and CI roles).
2. Allow the two CI roles in the state bucket policy if the bucket lives in
   another account.
3. In GitHub: repository variables `AWS_PLAN_ROLE_ARN`, `TF_STATE_BUCKET`,
   `TF_LOCK_TABLE`, `TF_STATE_REGION`; a `production` environment with required
   reviewers and the variable `AWS_APPLY_ROLE_ARN`; and one secret per root
   (`TFVARS_NETWORK_HUB`, `TFVARS_SHAREDSVC_HUB`, ...) holding its tfvars.

### Runbook: a region is down

If one region has an outage, Terraform hangs or fails while refreshing that
region's resources, which blocks every other region in the same root.
Setting `regions.<slot>.enabled = false` is **not** the fix: it would plan to
destroy that region's entire hub.

Instead, run **Terraform Plan & Apply** manually with `exclude` set to the
slot name (e.g. `secondary`). The workflow targets every top-level module and
resource except those whose names contain that word, so the healthy regions
keep deploying and the broken one is left untouched. When the region
recovers, run a normal apply without `exclude` to reconcile. `-target` is a
break-glass tool, never the everyday path.

## 🔐 Security & Governance

| Control | Where | What it does |
|---------|-------|--------------|
| **SCPs** | `organization-hub` → `service-control-policies` | Org-wide guardrails: prevent leaving the org, deny root-user actions, require IMDSv2, restrict regions. |
| **Org CloudTrail** | `logarchive-hub` → `org-cloudtrail` | Single multi-region organization trail to a KMS-encrypted, versioned, access-logged, lifecycle-managed S3 bucket. |
| **GuardDuty** | `audit-hub` → `guardduty-org` | Threat detection auto-enabled across all accounts, with S3, EKS, and malware protection. |
| **Security Hub** | `audit-hub` → `securityhub-org` | Org-wide posture management with a cross-region finding aggregator and configurable standards. |
| **AWS Config** | `audit-hub` → `aws-config-org` | Organization-wide resource recording and a central config aggregator. |
| **Account baseline** | every hub → `account-baseline` | Default EBS encryption, S3 account public access block, hardened IAM password policy. |
| **Network Firewall** | `network-hub` → `network-region` | Strict-order stateful policy: allow internal east-west, allowlist egress domains, drop + alert on the rest. Alert and flow logs to CloudWatch. |
| **CI/CD identity** | `sharedsvc-hub` → `github-oidc`, `organization-hub` → `terraform-executor-roles` | OIDC-only, exact `sub` matching, read-only plan role, approval-gated apply role, org-scoped role hops. |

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
- **Spokes cannot bypass inspection**: they have no internet gateway or NAT,
  and their only route out is the Transit Gateway, whose spoke route table
  sends `0.0.0.0/0` to the firewall.
- **A pull request can never get write credentials.** The apply role trusts
  only `repo:<org>/<repo>:environment:production`, so even a PR that edits the
  workflow file cannot assume it.
- **The management account has no CI trust.** `organization-hub` and
  `identity-hub` are applied manually by a break-glass operator.

## 🧭 Design Scenario

> This is an **illustrative scenario** used to explain the design decisions.
> It does not describe a specific employer or client, and no figures are
> claimed.

**Problem.** Picture an organization whose AWS accounts were created ad hoc by
individual teams: no consistent OU structure, no central audit trail, uneven
GuardDuty and Config coverage, root credentials still in use, IMDSv1 enabled,
each VPC with its own NAT and internet gateway, and pipelines authenticating
with long-lived access keys.

**Approach.**
- A clean management account that only runs Organizations, SCPs and identity.
- A dedicated log-archive account for an immutable organization CloudTrail,
  and a delegated-admin audit account for GuardDuty, Security Hub and Config.
- OU-level SCP guardrails (deny-leave-org, deny-root, require-IMDSv2, region
  allow-list) that apply to every existing and future account.
- Regional Transit Gateways with a single inspected path out of every spoke
  (AWS Network Firewall), peered across regions.
- Small reusable Terraform modules and per-account roots, deployed by a keyless
  OIDC pipeline with read-only plans and approval-gated applies.

**What this design gives you.**
- **Audit coverage by construction**: new accounts inherit the org trail,
  GuardDuty, Security Hub and Config the moment they join an OU.
- **Guardrails by policy, not by review**: root usage, IMDSv1 and unapproved
  regions are denied by SCPs rather than caught in manual reviews.
- **One inspected egress path per region**: easier to audit, allowlist and
  monitor than per-VPC NAT, and fewer NAT gateways to pay for.
- **No long-lived CI credentials**, and no way for a pull request to obtain
  write access.

## 📄 License

Distributed under the MIT License. See [`LICENSE`](./LICENSE) for details.

Author: **Muhammad Imad**
