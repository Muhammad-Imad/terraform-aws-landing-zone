# Architecture

This document describes the architecture of the `terraform-aws-landing-zone`
reference implementation: a hub-and-spoke, multi-account AWS environment built
on AWS Organizations with centralized governance, networking, identity,
logging, and security tooling.

## Design principles

1. **Separation of duties by account.** Each foundational capability
   (networking, identity, logging, audit, shared services) lives in its own
   dedicated account so that blast radius, billing, and access are isolated.
2. **Management account stays clean.** The organization management (root)
   account only runs AWS Organizations, SCPs, and IAM Identity Center
   administration. No workloads ever run there.
3. **Delegated administration.** Security services (GuardDuty, Security Hub,
   AWS Config) are delegated to the **audit** account so day-to-day security
   operations never require management-account credentials.
4. **Centralized, immutable logging.** A single, KMS-encrypted,
   versioned, access-logged S3 bucket in the **log archive** account is the
   sole destination for the organization CloudTrail.
5. **Guardrails over gates.** Service Control Policies (SCPs) set
   organization-wide boundaries (no leaving the org, no root usage, IMDSv2
   required, region allow-list) without blocking self-service delivery.
6. **Everything as code.** Each account is a Terraform root module with its own
   remote state, assuming a role into the target member account.

## Account model

| Hub (root module) | Account role | Organizational Unit | Primary responsibilities |
|-------------------|--------------|---------------------|--------------------------|
| `organization-hub` | Management / root | (root) | AWS Organizations, OUs, SCPs |
| `identity-hub`     | Management / root | (root) | IAM Identity Center permission sets & assignments |
| `network-hub`      | Network | Infrastructure | Per-region Transit Gateway, Network Firewall inspection/egress VPC, TGW peering, RAM sharing |
| `logarchive-hub`   | Log Archive | Security | Org CloudTrail destination bucket, KMS, access logs |
| `audit-hub`        | Audit (delegated admin) | Security | GuardDuty, Security Hub, AWS Config aggregator |
| `sharedsvc-hub`    | Shared Services | Infrastructure | Route 53 private zones, ECR, GitHub OIDC CI roles |
| `workloads-hub`    | Workload (example) | Workloads/Prod | Example workload account baseline + private-only app VPC |

## Organization & account structure

```mermaid
graph TD
    Root["AWS Organizations Root<br/>(Management Account)"]

    Root --> OU_Sec["OU: Security"]
    Root --> OU_Infra["OU: Infrastructure"]
    Root --> OU_Work["OU: Workloads"]
    Root --> OU_Sandbox["OU: Sandbox"]
    Root --> OU_Susp["OU: Suspended"]

    OU_Sec --> A_Audit["Audit Account<br/>(GuardDuty / Security Hub / Config<br/>delegated admin)"]
    OU_Sec --> A_Log["Log Archive Account<br/>(Org CloudTrail S3 + KMS)"]

    OU_Infra --> A_Net["Network Account<br/>(Transit Gateway + Egress VPC)"]
    OU_Infra --> A_Shared["Shared Services Account<br/>(Route53 PHZ + ECR)"]

    OU_Work --> OU_Prod["OU: Prod"]
    OU_Work --> OU_NonProd["OU: NonProd"]
    OU_Prod --> A_Prod["Workload Account(s)"]
    OU_NonProd --> A_NonProd["Workload Account(s)"]

    Root -. "SCPs attached<br/>(deny-leave-org, deny-root,<br/>require-imdsv2, region-restriction)" .-> OU_Work
    Root -. SCPs .-> OU_Sandbox
```

## Network design

### Per-region hub

Each enabled region slot (`primary`, `secondary`, `tertiary`) gets its own
Transit Gateway and a combined **inspection + egress VPC** with three subnet
tiers per AZ: `tgw` → `firewall` → `public` (NAT). Spokes have **no internet
gateway and no NAT gateway**; their only route out is `0.0.0.0/0 → TGW`.

The TGW has two route tables:

| TGW route table | Associated with | Routes |
|---|---|---|
| `spokes` | every spoke attachment and every peering attachment | `0.0.0.0/0 → inspection VPC` (static) |
| `inspection` | the inspection VPC attachment | spoke CIDRs (propagated), remote-region CIDRs → peering (static) |

The inspection attachment runs in **appliance mode** so both directions of a
flow use the same AZ's firewall endpoint, which stateful inspection needs.

```mermaid
flowchart LR
    subgraph Spoke["Spoke VPC (no IGW / NAT)"]
        App["private subnets<br/>0.0.0.0/0 → TGW"]
    end

    subgraph Net["Network account (per region)"]
        TGW{{"Transit Gateway<br/>RT: spokes | inspection"}}
        subgraph Insp["Inspection + egress VPC"]
            TGWsub["tgw subnets"] --> FW["Network Firewall<br/>endpoints"]
            FW --> NAT["NAT gateways"]
            NAT --> IGW["Internet gateway"]
        end
    end

    Internet(("Internet"))
    Remote{{"TGW in another region<br/>(peering)"}}

    App --> TGW
    TGW -->|"spokes RT: 0.0.0.0/0"| TGWsub
    FW -->|"internal CIDRs"| TGW
    IGW --> Internet
    TGW <-->|"inspection RT: remote region CIDR"| Remote
```

### Traffic flows

| Flow | Path |
|---|---|
| Spoke → internet | spoke → TGW (spokes RT) → tgw subnet → **firewall** → NAT → IGW |
| Internet → spoke (return) | IGW → NAT → **firewall** → TGW (inspection RT) → spoke |
| Spoke ↔ spoke, same region | spoke → TGW (spokes RT) → **firewall** → TGW (inspection RT) → spoke |
| Spoke → spoke, other region | spoke → TGW → **local firewall** → TGW (inspection RT) → peering → remote TGW (spokes RT) → **remote firewall** → remote spoke |

Cross-region flows pass through a firewall in each region. Each firewall
therefore sees both directions of the flow, so stateful rules keep working.

### Firewall policy

Strict rule order with a default of `drop_established` + `alert_established`:

1. `allow-east-west` — pass traffic between `internal_cidrs`.
2. `egress-allowlist` — allow HTTP/HTTPS only to `egress_allowed_domains`
   (matched on TLS SNI / HTTP Host).
3. Anything else is dropped and logged. Alert and flow logs go to CloudWatch.

### Address plan

Each region slot owns one aggregate (`region_cidr`), and every VPC in that
region is carved out of it, so a single static route per peering covers
the whole region:

| Slot | Aggregate | Inspection VPC | Example spokes |
|---|---|---|---|
| primary | `10.0.0.0/9` | `10.100.0.0/16` | workloads `10.20.0.0/16`, shared services `10.110.0.0/16` |
| secondary | `10.128.0.0/10` | `10.128.0.0/16` | — |
| tertiary | `10.192.0.0/10` | `10.192.0.0/16` | — |

## Logging & security telemetry flow

```mermaid
flowchart TD
    subgraph Members["All Member Accounts"]
        CT["CloudTrail events"]
        Cfg["AWS Config recorders"]
        GD["GuardDuty detectors"]
    end

    subgraph LogArchive["Log Archive Account"]
        Bucket[("Org CloudTrail S3 bucket<br/>KMS-encrypted, versioned,<br/>access-logged, lifecycle to Glacier")]
    end

    subgraph Audit["Audit Account (Delegated Admin)"]
        SH["Security Hub<br/>(org aggregator)"]
        GDAdmin["GuardDuty<br/>(org admin)"]
        CfgAgg["Config<br/>org aggregator"]
    end

    CT -->|"organization trail"| Bucket
    Cfg --> CfgAgg
    GD --> GDAdmin
    GDAdmin --> SH
    CfgAgg --> SH
```

## State management

Each root module uses an independent S3 backend with DynamoDB state locking.
State buckets and lock tables are provisioned out-of-band (bootstrap) and
referenced via partial backend configuration. Cross-account access is performed
by assuming the `OrganizationAccountAccessRole` (or a purpose-built Terraform
execution role) in each member account from the providers configuration.

## CI/CD identity chain

```mermaid
sequenceDiagram
    participant GH as GitHub Actions
    participant CI as CI/CD account<br/>(lz-ci-plan / lz-ci-apply)
    participant S3 as State bucket + lock table
    participant M as Member account<br/>(lz-tf-plan / lz-tf-apply)

    GH->>CI: AssumeRoleWithWebIdentity (OIDC token)<br/>sub = pull_request | environment:production
    CI->>S3: read state / take lock
    CI->>M: sts:AssumeRole (provider assume_role)<br/>limited to roles inside the org
    M-->>GH: plan (ReadOnly) or apply (Admin)
```

- The plan role trusts only `pull_request` tokens and can only reach the
  read-only `lz-tf-plan` role.
- The apply role trusts only tokens from the `production` environment, which
  requires reviewer approval.
- `lz-tf-plan` / `lz-tf-apply` are created in every member account by a
  SERVICE_MANAGED CloudFormation StackSet with auto-deployment, so newly
  vended accounts are CI-ready without manual steps.
- Management-account roots are not reachable from CI.

## Apply order

Because later layers depend on resources created earlier (account IDs, the org
ARN for RAM sharing, the central log bucket), apply the roots in this order:

1. `organization-hub` — creates the org, OUs, accounts, and SCPs.
2. `logarchive-hub` — creates the central CloudTrail destination bucket + KMS.
3. `audit-hub` — enables GuardDuty / Security Hub / Config across the org.
4. `network-hub` — per-region TGWs, firewalls and peering, shared via RAM.
5. `sharedsvc-hub` — Route 53 private zones, ECR, GitHub OIDC CI roles;
   attaches to the TGW.
6. `identity-hub` — IAM Identity Center permission sets & assignments.
7. `workloads-hub` — example workload baseline (attaches to the TGW).
8. `network-hub` again — add the spoke attachment IDs to
   `regions.<slot>.spoke_attachments` so they are associated and propagated.
