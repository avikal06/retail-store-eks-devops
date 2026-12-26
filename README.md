# Retail Store on AWS EKS: Terraform, Karpenter, Helm, GitHub Actions and Argo CD

A five-service retail application (UI, catalog, cart, checkout, orders) deployed
on Amazon EKS. Infrastructure is built with Terraform, the services are installed
with Helm, each service keeps its data in an AWS managed service, and the UI
service is shipped by a GitHub Actions and Argo CD pipeline.

Based on the course *Ultimate DevOps Real-World Project Implementation on AWS*
by Kalyan Reddy Daida (StackSimplify). The application is the AWS
`retail-store-sample-app`. `CHANGES.md` lists every change made to the course
code and why.

## Architecture

```
GitHub (this repo)
  src/ui  --push-->  GitHub Actions --OIDC--> Amazon ECR (image sha-xxxxxxx)
                          |
                          +--> commits the new tag to src/ui/chart/values-ui.yaml
                                                |
                                   Argo CD (in the cluster) syncs the chart
                                                v
Internet --> Application Load Balancer --> ui --> catalog  --> RDS MySQL
             (AWS Load Balancer Controller)   --> carts    --> DynamoDB
                                              --> checkout --> ElastiCache Redis
                                              --> orders   --> RDS PostgreSQL + SQS

EKS: 2 managed on-demand nodes (system) + Spot nodes added by Karpenter (apps)
Identity: EKS Pod Identity (no stored AWS keys in any pod)
Secrets: AWS Secrets Manager, mounted through the Secrets Store CSI driver
Observability: OpenTelemetry (ADOT) collectors -> X-Ray, CloudWatch Logs,
               Amazon Managed Service for Prometheus
```

![Architecture](docs/images/00-architecture.png)

## What was run

The stack was applied to AWS, tested and destroyed in one sitting. The images
below are from that run. Terminal-style images are renderings of real command
output with the AWS account ID masked.

| | |
|---|---|
| Store served through the load balancer | ![home](docs/images/01-shop-home.jpg) |
| Nodes, pods, Ingress, autoscalers | ![cluster](docs/images/04-eks-cluster-nodes-pods.png) |
| Karpenter adding a Spot node for Pending pods | ![karpenter](docs/images/05-karpenter-spot-scale-out.png) |
| Pod Identity and Secrets Manager | ![security](docs/images/06-pod-identity-secrets.png) |
| Traces, logs and metrics | ![observability](docs/images/07-observability-otel.png) |
| GitHub Actions, ECR, Argo CD | ![cicd](docs/images/09-cicd-actions-ecr-argocd.png) |
| A UI change shipped by the pipeline | ![before and after](docs/images/10-pipeline-before-after.png) |

## Layout

| Path | What it holds |
|---|---|
| `terraform/00_state_bucket` | S3 bucket for Terraform state (S3 native locking) |
| `terraform/01_vpc` | VPC, public and private subnets, NAT gateway (own module) |
| `terraform/02_eks` | EKS cluster, node group, Pod Identity agent, Load Balancer Controller, EBS CSI, Secrets Store CSI, metrics-server |
| `terraform/03_karpenter` | Karpenter controller, IAM, interruption queue |
| `terraform/04_opentelemetry` | ADOT add-on, cert-manager, Prometheus workspace |
| `terraform/05_dataplane` | RDS MySQL, RDS PostgreSQL, ElastiCache, DynamoDB, SQS, Secrets Manager, per-service IAM roles |
| `k8s/karpenter` | EC2NodeClass and NodePools |
| `helm-values` | Values for the five service charts, install scripts |
| `otel` | Collectors for traces, logs and metrics, auto-instrumentation |
| `src/ui` | UI service source and its Helm chart (the service built by CI) |
| `.github/workflows` | Build, push to ECR, update image tag |
| `argocd` | Argo CD Application for the UI |
| `cicd/iam` | Trust and permission policies of the GitHub OIDC role |

## Order of deployment

1. `terraform apply` in `terraform/00_state_bucket` through `05_dataplane`, in order
2. `kubectl apply -f k8s/karpenter/01_ec2nodeclass.yaml -f k8s/karpenter/03_nodepool_spot.yaml`
3. `helm-values/00-fill-endpoints.sh`, then `helm-values/02-install-retail-apps.sh` (skip the UI step when Argo CD deploys it)
4. `otel/00-fill-amp-workspace.sh`, then `kubectl apply -f otel/`
5. Install Argo CD, then `kubectl apply -f argocd/application-ui.yaml`

Teardown is the reverse: Argo CD application and Helm releases first (so the
load balancer is removed), Karpenter nodes, then `terraform destroy` from
`05_dataplane` back to `00_state_bucket`.
