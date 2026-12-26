# Changes from the course material

This folder is an adapted copy of the course files. The originals in
`../devops-real-world-project-implementation-on-aws/` are untouched.

Every edited line in the code carries a `# CHANGED`, `# ADDED` or `# REMOVED`
comment, so `grep -rn "CHANGED\|ADDED\|REMOVED" .` lists them all.

## Where each folder came from

| Folder here | Course source |
|---|---|
| `terraform/00_state_bucket` | `06_Terraform_Basics/06_05_remote_backend_s3bucket/terraform-manifests` |
| `terraform/01_vpc` | `20_.../20_01_.../01_EKS_Cluster_Environment/01_VPC_terraform-manifests` |
| `terraform/02_eks` | `.../02_EKS_terraform-manifests_with_addons` |
| `terraform/03_karpenter` | `.../03_KARPENTER_terraform-manifests` |
| `terraform/04_opentelemetry` | `.../05_OPENTELEMTRY_terraform-manifests` |
| `terraform/05_dataplane` | `20_01_.../02_RetailStore_App_Environment/01_RetailStore_AWS_Dataplane/01_AWS_Data_Plane_terraform-manifests` |
| `k8s/karpenter` | `.../04_KARPENTER_k8s-manifests` |
| `helm-values` | `.../02_RetailStore_App_Helm_AWS_Data_Plane/02_LOW_COST_retailstore_HELM` |
| `otel` | `20_02`, `20_03` and `20_04` manifests |

Section 20's copy was used because it contains everything the earlier copies
(sections 07, 13, 15, 17, 19) have. Building it once replaces six
create-and-destroy cycles.

## Changes, and why

### Needed because the files pointed at the instructor's account

| # | Change | Where | Why |
|---|---|---|---|
| 1 | State bucket `tfstate-dev-us-east-1-jpjtof` → `tfstate-retail-dev-us-east-1-avikal06` | 14 places across `terraform/01`–`05` | That bucket belongs to the instructor. |
| 2 | Bucket name is a fixed variable instead of a random suffix | `terraform/00_state_bucket/c2-variables.tf`, `c3-s3bucket.tf` | With a random suffix the name is unknown until the bucket exists, so the other projects could not be prepared in advance. |
| 3 | Karpenter node role given by name, not by ARN with account `180789647333` | `k8s/karpenter/01_ec2nodeclass.yaml` | The ARN was the instructor's. A role name works in any account. |
| 4 | RDS and Redis addresses replaced by placeholders, filled by a new script | `helm-values/values-catalog-v2.0.0.yaml`, `values-orders-v2.0.0.yaml`, `values-checkout.yaml`, `00-fill-endpoints.sh` | The addresses were the instructor's databases. The script reads yours from Terraform outputs. |
| 5 | Prometheus workspace ID replaced by a placeholder, filled by a new script | `otel/04_metrics_collector.yaml`, `otel/00-fill-amp-workspace.sh` | Same reason. |
| 6 | `Owner` tag changed to `avikal06` | `terraform/01_vpc/terraform.tfvars` | Cosmetic. |

### Needed because of the AWS free plan

| # | Change | Where | Why |
|---|---|---|---|
| 7 | Node type `t3.large` → `m7i-flex.large` | `terraform/02_eks/terraform.tfvars` | `t3.large` is not free-tier-eligible and will not launch. |
| 8 | Node group 3 nodes (min 1, max 6) → 2 nodes (min 2, max 3) | `terraform/02_eks/c9_eks_nodegroup_private.tf` | Two 8 GB nodes hold all the add-ons. The account quota is 16 on-demand vCPUs, and this leaves 12 for Karpenter. |
| 9 | Karpenter pools: families `t3`/`t3a` (and `t2`/`c5a`/`c6a` on Spot), sizes medium/large → exactly `c7i-flex.large` and `m7i-flex.large` | `k8s/karpenter/02_nodepool_ondemand.yaml`, `03_nodepool_spot.yaml` | None of the course's types can be launched on this account. |
| 10 | Karpenter CPU limit 50 → 8 per pool | same files | Keeps the pools inside the vCPU quota and the cost small. |
| 11 | App pods run on on-demand Karpenter nodes instead of Spot | `helm-values/values-*.yaml` (`nodeSelector`) | Whether this account can launch Spot is not yet known. One line per file to switch back once the Spot demo works. |
| 12 | Amazon Managed Grafana removed (3 files) | `terraform/04_opentelemetry/c8_01`, `c8_02`, `c8_03` deleted | The service is not available to this account and needs IAM Identity Center. Managed Prometheus is kept. |
| 13 | ExternalDNS removed (3 files) and its hostname annotation dropped | `terraform/02_eks/c17-01`, `c17-02`, `c17-03` deleted; `helm-values/values-ui.yaml` | There is no Route 53 hosted zone and domains cannot be registered on the free plan, so it would run with full Route 53 access and do nothing. |

### Needed because versions aged out

| # | Change | Where | Why |
|---|---|---|---|
| 14 | Kubernetes `1.33` → `1.35` | `terraform/02_eks/terraform.tfvars` | 1.33 and 1.34 are in extended support, which bills the control plane at about $0.60/hr instead of $0.10/hr. All add-ons used here support 1.35. |
| 15 | Karpenter `1.8.2` → `1.9.5` | `terraform/03_karpenter/c6_06_karpenter_helm_install.tf` | Kubernetes 1.35 needs Karpenter 1.9 or later. 1.9 is a long-term-support release with no IAM permission changes from 1.8. |
| 16 | RDS MySQL `8.0` → `8.4` | `terraform/05_dataplane/c6_04_catalog_rds_mysql_dbinstance.tf` | 8.0 left RDS standard support on 2026-07-31 and now carries an extended-support fee. |

### Fixes to problems in the course code

| # | Change | Where | Why |
|---|---|---|---|
| 17 | Terraform now generates the database password and creates the secret `retailstore-db-secret-1` | `terraform/05_dataplane/c6_03_catalog_rds_mysql_credentials.tf`, `c1_versions.tf` (adds the `random` provider) | The course reads this secret but nothing creates it, so `terraform plan` fails. Generating it also means nobody types a password. The secret is deleted immediately on destroy so the name can be reused. |
| 18 | Two debug outputs that exposed the database username and password removed | same file | They were marked "for testing only". |
| 19 | State backup file not copied | `backup-aws-data-plane-state-2025-12-02.json` | It contains the instructor's database password. |
| 20 | Only the Secrets Manager (chart v2.0.0) values kept | `values-catalog.yaml` and `values-orders.yaml` not copied | The v1 files hold a plaintext database password. The v2 files are the approach the course ends with. |
| 21 | `.gitignore` added | repo root | Keeps Terraform state and provider binaries out of Git. |

## Changes for the new AWS account (26 Dec 2026)

The first account never activated, so the project runs on a second account
(CLI profile `avikal-sinha`, Free plan). Its quota is 5 on-demand vCPUs and
5 Spot vCPUs, counted separately.

| # | Change | Where | Why |
|---|---|---|---|
| 22 | Node group max 3 -> 2 | `terraform/02_eks/c9_eks_nodegroup_private.tf` | Two `m7i-flex.large` nodes use 4 of the 5 on-demand vCPUs; a third cannot launch. |
| 23 | NodePool `limits.cpu` 8 -> 4 | `k8s/karpenter/02_nodepool_ondemand.yaml`, `03_nodepool_spot.yaml` | Keeps Karpenter inside the 5-vCPU quota (two 2-vCPU nodes). |
| 24 | Change 11 undone: app pods select `spot` again, as in the course | `helm-values/values-*.yaml` | On-demand quota is used up by the managed nodes; Spot has its own quota. |

## CI/CD changes (course section 21)

| # | Change | Where | Why |
|---|---|---|---|
| 25 | IAM role ARN read from the repository variable `AWS_ROLE_ARN` | `.github/workflows/build-push-ui.yaml` | The course hardcodes the instructor's account ID and role. |
| 26 | Image built once and tagged twice | same file | The course runs `docker build` once per tag. |
| 27 | Role trust limited to the `main` branch of this repo, using GitHub's immutable subject (owner ID and repo ID), with an audience check | `cicd/iam/github-oidc-trust-policy.json` | The course trusts every branch and tag of the repo (`repo:...:*`). New repositories also issue the ID-based subject, so the name-only form is rejected. |
| 28 | Role permissions limited to pushing to the one ECR repository | `cicd/iam/github-ecr-push-policy.json` | Least privilege. |
| 29 | Argo CD Application points at this repo; ExternalDNS hostname annotation removed from the UI chart values | `argocd/application-ui.yaml`, `src/ui/chart/values-ui.yaml` | No custom domain on this account. |
| 30 | Only the Spot NodePool is applied | `k8s/karpenter/03_nodepool_spot.yaml` | The on-demand quota is used by the managed node group. `02_nodepool_ondemand.yaml` is kept for accounts with more quota. |

### Not copied

- The course's create and destroy scripts. They run every step with
  `-auto-approve`. Running the steps one at a time is the point of the exercise.
- `env/dev.tfvars`, `staging.tfvars`, `prod.tfvars` in the EKS project. They
  name instance types this account cannot launch and are never loaded by default.
- Section 21's helper scripts (`git-push.sh`, `update-ui-home-html.sh`). The UI source, chart and workflow are in this repo.

## Known issues left as they are (for the "beyond the course" list)

- The cluster API endpoint is public to `0.0.0.0/0`.
- The cart's IAM policy allows creating and deleting any DynamoDB table.
- Add-on and Helm chart versions are mostly unpinned (`most_recent = true`).
- The cart's DynamoDB table is in `us-west-2`; everything else is in `us-east-1`.
- The EBS CSI add-on sets `service_account_role_arn` although the cluster has
  no OIDC provider. If its pods report `AssumeRoleWithWebIdentity` errors,
  remove that argument; Pod Identity already supplies the role.

## Verification done so far

`terraform validate` passes in all six projects and every YAML file parses.

On 26 to 27 December 2026 the whole stack was applied to AWS (113 Terraform
resources), the five services ran behind the load balancer, a UI change was
shipped through GitHub Actions and Argo CD, and everything was destroyed
afterwards. `docs/images` holds the evidence.
