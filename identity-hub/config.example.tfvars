home_region = "us-east-1"

tags = {
  ManagedBy = "terraform"
  Project   = "landing-zone"
  Owner     = "platform-engineering"
}

# Override or extend the default permission sets here. The entries below mirror
# the module defaults and add a tightly scoped break-glass set as an example.
permission_sets = {
  AdministratorAccess = {
    description         = "Full administrative access. Reserve for platform admins."
    session_duration    = "PT1H"
    managed_policy_arns = ["arn:aws:iam::aws:policy/AdministratorAccess"]
  }
  PowerUserAccess = {
    description         = "Power user access without IAM/Organizations management."
    session_duration    = "PT4H"
    managed_policy_arns = ["arn:aws:iam::aws:policy/PowerUserAccess"]
  }
  ReadOnlyAccess = {
    description         = "Read-only access across services for auditors and on-call viewers."
    session_duration    = "PT8H"
    managed_policy_arns = ["arn:aws:iam::aws:policy/ReadOnlyAccess"]
  }
  Billing = {
    description         = "Billing and cost management access for the finance function."
    session_duration    = "PT2H"
    managed_policy_arns = ["arn:aws:iam::aws:policy/job-function/Billing"]
  }
}

# Map Identity Store groups to accounts via permission sets. Replace the
# principal_id GUIDs with your own Identity Store group IDs.
assignments = {
  workloads_prod_readonly = {
    account_id     = "666666666666"
    permission_set = "ReadOnlyAccess"
    principal_id   = "11111111-2222-3333-4444-555555555555" # group: engineering-readonly
    principal_type = "GROUP"
  }
  workloads_prod_admin = {
    account_id     = "666666666666"
    permission_set = "AdministratorAccess"
    principal_id   = "99999999-8888-7777-6666-555555555555" # group: platform-admins
    principal_type = "GROUP"
  }
}
