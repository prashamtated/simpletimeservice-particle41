# SimpleTimeService — Particle41 DevOps Challenge

A tiny Python/Flask web service, containerised and deployed end-to-end on
**AWS** with **Terraform**. The service exposes one endpoint:

```http
GET /
→ 200 OK
{
  "timestamp": "2026-04-17T14:22:00.123456+00:00",
  "ip": "203.0.113.42"
}
```

A second endpoint, `GET /health`, is used by the ALB and container
healthchecks.

---

## Repository layout

```
.
├── app/                 # SimpleTimeService — Python source + Dockerfile
│   ├── main.py
│   ├── requirements.txt
│   ├── Dockerfile
│   └── .dockerignore
├── terraform/           # root module — run `terraform apply` from here
│   ├── main.tf
│   ├── variables.tf
│   ├── terraform.tfvars # override defaults here
│   ├── outputs.tf
│   ├── providers.tf
│   ├── versions.tf
│   └── modules/
│       ├── vpc/         # VPC + public/private subnets + NAT + IGW
│       └── ecs-service/ # ECS Fargate + ALB + IAM + logs + autoscaling
└── .github/workflows/   # CI: build+push image, terraform validate
```

---

## Architecture

```
                    ┌──────────────────────────────┐
 Internet  ───►     │   ALB (public subnets, :80)  │
                    └──────────────┬───────────────┘
                                   │  forward
                    ┌──────────────▼───────────────┐
                    │ ECS Fargate tasks (private)  │
                    │  - non-root, read-only FS    │
                    │  - gunicorn on :8080         │
                    └──────────────┬───────────────┘
                                   │  egress only
                    ┌──────────────▼───────────────┐
                    │  NAT Gateway (public subnet) │
                    └──────────────────────────────┘
```

### Why ECS Fargate + ALB?

| Requirement from the challenge                | How Fargate + ALB satisfies it                                                                  |
| ---------------------------------------------- | ----------------------------------------------------------------------------------------------- |
| Run the container in a **private subnet**      | Fargate tasks use `awsvpc` networking. We pin them to the private subnets with `assign_public_ip=false`. |
| Reachable from the internet via a load balancer| An internet-facing ALB sits in the public subnets and forwards to the tasks.                    |
| `terraform apply` is the only command          | Everything (VPC, IAM, cluster, task def, service, ALB, logs, autoscaling) is in Terraform.      |
| Small operational surface                      | No EC2 hosts to patch, no K8s control plane to manage, no container registry to run.            |
| Cheap for an interview demo                    | ~$0.01/hr for 2 x 0.25 vCPU tasks + ~$0.05/hr for one ALB + ~$0.05/hr for one NAT Gateway.      |

EKS would be overkill for one container and App Runner does not let you put
the compute in a private subnet with a custom VPC in every region — Fargate
hits the sweet spot for the challenge.

---

## Part 1 — The container

The published image is available at:

- **Docker Hub:** `docker.io/prashamt/simpletimeservice:latest`
- **GHCR (mirror):** `ghcr.io/<your-gh-user>/simpletimeservice:latest`

Both tags are built by [`.github/workflows/docker-publish.yml`](./.github/workflows/docker-publish.yml)
for `linux/amd64` and `linux/arm64`.

### Acceptance-criteria checklist

| Requirement                                     | Where it is satisfied                                       |
| ----------------------------------------------- | ----------------------------------------------------------- |
| Pure JSON response on `/`                       | `app/main.py` (`/` handler)                                  |
| `timestamp` + `ip` fields                       | `app/main.py` (honours `X-Forwarded-For` from the ALB)       |
| Non-root user inside the container              | `app/Dockerfile` (`USER app`, UID `10001`)                   |
| Small image                                     | Multi-stage build on `python:3.12-alpine` (~60 MB compressed)|
| Publicly pullable                               | CI pushes to Docker Hub + GHCR on every `main` commit        |

### Run it locally

```bash
cd app
docker build -t simpletimeservice:local .
docker run --rm -p 8080:8080 simpletimeservice:local
curl -s http://localhost:8080/ | jq .
```

---

## Part 2 — Deploying the infrastructure

### Prerequisites

Install these tools first:

1. [Terraform ≥ 1.5](https://developer.hashicorp.com/terraform/install) (OpenTofu ≥ 1.6 also works — substitute `tofu` for `terraform` below)
2. [AWS CLI v2](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html)
3. An AWS account with permissions to create VPCs, IAM roles, ECS clusters, ELBs, CloudWatch log groups, and NAT gateways.

### 1. Authenticate to AWS

Pick **one** of the following — do **not** commit credentials:

```bash
# Option A — shared profile
aws configure --profile particle41
export AWS_PROFILE=particle41

# Option B — env vars (e.g. from aws-vault or short-lived SSO credentials)
export AWS_ACCESS_KEY_ID=...
export AWS_SECRET_ACCESS_KEY=...
export AWS_SESSION_TOKEN=...          # if using STS
export AWS_REGION=us-east-1
```

Verify with:

```bash
aws sts get-caller-identity
```

### 2. (Optional) Customise variables

Everything is controlled by [`terraform/terraform.tfvars`](./terraform/terraform.tfvars).
The most common things to change:

| Variable           | Default                                           | Notes                                        |
| ------------------ | ------------------------------------------------- | -------------------------------------------- |
| `aws_region`       | `us-east-1`                                       | Any region with ≥ 2 AZs.                     |
| `azs`              | `["us-east-1a", "us-east-1b"]`                    | Must match the region.                       |
| `container_image`  | `docker.io/prashamt/simpletimeservice:latest`     | Point at your own image if you rebuilt it.   |
| `one_nat_per_az`   | `false`                                           | Set `true` for AZ-resilient egress (2x cost).|
| `desired_count`    | `2`                                               | Starting Fargate task count.                 |

### 3. Deploy

```bash
cd terraform
terraform init
terraform plan
terraform apply -auto-approve
```

Terraform will print `app_url` at the end — e.g.
`http://simpletimeservice-alb-123456.us-east-1.elb.amazonaws.com`.

Hit it:

```bash
curl -s $(terraform output -raw app_url)/ | jq .
# {
#   "timestamp": "2026-04-17T14:30:12.345678+00:00",
#   "ip": "203.0.113.42"
# }
```

> **Heads-up:** the ALB usually takes 60–90 seconds after `apply` completes
> before tasks register as healthy. If you get a 503, wait a minute and retry.

### 4. Clean up

**Important** — the challenge warns you explicitly: you are responsible for
any AWS charges. When you are done, destroy everything with:

```bash
cd terraform
terraform destroy -auto-approve
```

---

## Extra credit features included

- [x] **Production hardening:** non-root user, read-only root FS, resource
      limits, container + ALB healthchecks, `deployment_minimum_healthy_percent = 100`,
      CPU-based auto scaling (2 → 6 tasks).
- [x] **Container Insights** enabled on the ECS cluster.
- [x] **Structured logs** shipped to a dedicated CloudWatch Log Group with a
      14-day retention policy.
- [x] **Multi-arch container image** (`linux/amd64` + `linux/arm64`).
- [x] **CI/CD pipeline** — `.github/workflows/docker-publish.yml` builds and
      publishes the image to Docker Hub + GHCR on every push to `main`, and a
      second workflow runs `terraform fmt -check` + `terraform validate` on PRs.
- [x] **Remote backend stub** — `terraform/versions.tf` has a ready-to-go S3
      backend block, commented out so the default workflow is local-state.

### Opting in to the S3 remote backend

1. Pre-create an S3 bucket and a DynamoDB table for state locking:

   ```bash
   aws s3api create-bucket --bucket <your-tfstate-bucket> --region us-east-1
   aws dynamodb create-table \
     --table-name terraform-locks \
     --attribute-definitions AttributeName=LockID,AttributeType=S \
     --key-schema AttributeName=LockID,KeyType=HASH \
     --billing-mode PAY_PER_REQUEST
   ```

2. Uncomment the `backend "s3"` block in `terraform/versions.tf` and update
   the bucket name.

3. Run `terraform init -migrate-state`.

---

## Troubleshooting

| Symptom                                         | Likely cause / fix                                                                                     |
| ----------------------------------------------- | ------------------------------------------------------------------------------------------------------ |
| `terraform apply` fails on `aws_lb` name length | Your `project` variable is longer than 26 characters. Shorten it.                                      |
| ALB returns `503 Service Unavailable`           | Tasks are still starting / failing healthcheck. `aws logs tail $(terraform output -raw log_group) --follow`. |
| ALB returns `504` or connection times out       | Security group drift — re-run `terraform apply` to reconcile.                                          |
| `InvalidParameter: CannotPullContainerError`    | Your `container_image` is not public, or the NAT Gateway route is missing (re-apply).                  |

---

## License

MIT — see [LICENSE](./LICENSE) if present, otherwise treat this as a take-home
assignment artifact.
