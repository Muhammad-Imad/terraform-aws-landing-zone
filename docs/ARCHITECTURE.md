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
| `network-hub`      | Network | Infrastructure | Transit Gateway, centralized egress VPC, RAM sharing |
| `logarchive-hub`   | Log Archive | Security | Org CloudTrail destination bucket, KMS, access logs |
| `audit-hub`        | Audit (delegated admin) | Security | GuardDuty, Security Hub, AWS Config aggregator |
| `sharedsvc-hub`    | Shared Services | Infrastructure | Route 53 private zones, ECR, shared platform services |
| `workloads-hub`    | Workload (example) | Workloads/Prod | Example workload account baseline + app VPC |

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

## Network traffic flow (hub-and-spoke egress)

All spoke VPCs attach to the Transit Gateway in the network account. Outbound
internet traffic is funneled through a centralized egress VPC (NAT gateways +
Internet Gateway), giving a single, inspectable, cost-consolidated egress path.

```mermaid
flowchart LR
    subgraph Workload["Workload Account VPC"]
        W_App["App subnets<br/>(private)"]
    end

    subgraph Shared["Shared Services VPC"]
        S_Svc["Platform services<br/>(private)"]
    end

    subgraph Network["Network Account"]
        TGW{{"Transit Gateway<br/>(shared via RAM)"}}
        subgraph Egress["Centralized Egress VPC"]
            NAT["NAT Gateways"]
            IGW["Internet Gateway"]
        end
    end

    Internet(("Internet"))

    W_App -->|"TGW attachment"| TGW
    S_Svc -->|"TGW attachment"| TGW
    TGW -->|"0.0.0.0/0 via egress RT"| NAT
    NAT --> IGW --> Internet

    TGW <-->|"east-west<br/>(segmented route tables)"| S_Svc
```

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

## Apply order

Because later layers depend on resources created earlier (account IDs, the org
ARN for RAM sharing, the central log bucket), apply the roots in this order:

1. `organization-hub` — creates the org, OUs, accounts, and SCPs.
2. `logarchive-hub` — creates the central CloudTrail destination bucket + KMS.
3. `audit-hub` — enables GuardDuty / Security Hub / Config across the org.
4. `network-hub` — Transit Gateway + egress VPC, shared via RAM.
5. `sharedsvc-hub` — Route 53 private zones, ECR.
6. `identity-hub` — IAM Identity Center permission sets & assignments.
7. `workloads-hub` — example workload baseline (attaches to the TGW).
