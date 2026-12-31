
# 🎫 RT Helpdesk — DevOps Final Project

> A Flask + PostgreSQL helpdesk application delivered through a DevOps lifecycle: AWS infrastructure as code, container packaging, a single-node kind Kubernetes cluster, Jenkins CI/CD to Amazon ECR, Prometheus/Grafana monitoring, persistent storage, and S3-backed backup and recovery.

---

## 📖 Overview

This repository contains the implementation of the RT Helpdesk DevOps final project for Real Time College. It uses a supplied Flask ticketing application backed by PostgreSQL. The project focuses on deploying, operating, testing and monitoring the application through DevOps tools and workflows; application business logic was not the focus of the work.

The course workload was planned as 74 hours, within the required 70–90-hour range, with up to 16 additional troubleshooting hours. Bash scripts and cloud-init were used for host setup; Ansible was not required for this project.

The application was deployed to a single-node [kind](https://kind.sigs.k8s.io/) Kubernetes cluster on an AWS EC2 application host. During the historical deployment, a separate AWS EC2 CI host ran Jenkins with a controller and a separate build agent. The pipeline checked out source code, ran tests, built and published container images to Amazon ECR, and deployed approved releases to the application cluster over SSH.

The implementation follows the six-milestone course architecture. Claims about completed work are supported by recorded validation evidence, with known limitations identified separately.

| Milestone | Status | Summary |
|---|---|---|
| 🟢 M1 — Application and source control | Implemented | Supplied Flask/PostgreSQL application, API and health endpoints, tests, and Git-based source control |
| 🟢 M2 — AWS infrastructure and Terraform | Implemented; later torn down | Terraform used an adoption-based workflow: 23 pre-existing resources were brought under management, while the remaining tracked resources included the two project EC2 hosts and their key pair. A historical plan returned no changes for the 26 resources then in state. The explicitly approved destroy later removed 20 Terraform-managed resources; the post-destroy state was empty. The AWS monthly budget and SNS/SMS notifications were configured separately and are not Terraform-managed. Evidence: [Terraform and AWS verification commands](https://github.com/Avigdor-bit/rt-helpdesk/blob/main/README.md?plain=1#L662) · [apply, destroy, and post-destroy verification](https://github.com/Avigdor-bit/rt-helpdesk/blob/main/README.md?plain=1#L685) · [Current EC2 inventory — December 10, 2026](evidence/aws/aws-ec2-instances-post-teardown.webp) |
| 🟢 M3 — Containerization and Kubernetes | Implemented during historical deployment | Containerized application, kind cluster, application and PostgreSQL workloads, PVC, initialization job and service |
| 🟢 M4 — Jenkins CI/CD and Amazon ECR | Implemented during historical deployment | Checkout, tests, image build and publication, release approval, SSH deployment, rollout and smoke checks |
| 🟢 M5 — Monitoring, backup and recovery | Implemented and validated during historical deployment; later torn down | Prometheus and Grafana monitoring, database availability alert with documented firing and recovery, PostgreSQL persistence verification, and successful S3 backup restoration into a separate database |
| 🟢 M6 — Documentation and submission | Documentation prepared | README, API and packaging documentation, validation records and supporting evidence |

---

## 🏗️ Architecture

AWS region: `il-central-1`

```text
┌──────────────────────────────────────────────────────────────────────┐
│ AWS VPC / Networking / Security Groups / IAM Instance Profiles       │
│                                                                      │
│  ┌──────────────────────────────┐      ┌───────────────────────────┐ │
│  │ CI host — t3.medium          │      │ App host — t3.large       │ │
│  │                              │      │                           │ │
│  │ Jenkins controller           │      │ Single-node kind cluster  │ │
│  │ Separate build agent         │      │                           │ │
│  │  - source checkout           │      │ helpdesk namespace        │ │
│  │  - automated tests           │      │  - Flask API              │ │
│  │  - container image build     │      │  - PostgreSQL             │ │
│  │  - ECR publication           │      │  - PersistentVolumeClaim  │ │
│  │  - release approval          │      │  - database init job      │ │
│  │  - SSH deployment            │      │  - internal API service   │ │
│  │  - historical deployment  │      │                           │ │
│  │                              │      │ monitoring namespace      │ │
│  │                              │      │  - Prometheus             │ │
│  │                              │      │  - Grafana                │ │
│  └──────────────┬───────────────┘      └─────────────┬─────────────┘ │
│                 │                                    │               │
│                 │ image push/pull                    │ backup/restore│
│                 ▼                                    ▼               │
│        ┌─────────────────┐                  ┌─────────────────────┐  │
│        │ Amazon ECR      │                  │ Amazon S3           │  │
│        │ Container image │                  │ Terraform state     │  │
│        │ registry        │                  │ PostgreSQL backups  │  │
│        └─────────────────┘                  └─────────────────────┘  │
└──────────────────────────────────────────────────────────────────────┘
```

### Components

| Component | Historical host / namespace | Details |
|---|---|---|
| Jenkins controller | CI host (`t3.medium`) | Coordinates CI/CD pipeline execution |
| Jenkins build agent | CI host (`t3.medium`) | Separate agent process used for build work |
| kind cluster | App host (`t3.large`) | Single-node Kubernetes environment |
| Flask application | `helpdesk` namespace | Non-root UID/GID `10001`, read-only root filesystem configuration and Gunicorn |
| PostgreSQL | `helpdesk` namespace | PersistentVolumeClaim-backed database |
| Database initialization | `helpdesk` namespace | Schema initialization job |
| Prometheus | `monitoring` namespace | Scraped application metrics at a 15-second interval |
| Grafana | `monitoring` namespace | RT Helpdesk dashboard; the historical AWS deployment used Grafana 13.3.0 |
| Amazon ECR | AWS | Container image registry |
| Amazon S3 | AWS | Encrypted Terraform remote state and PostgreSQL backup storage |

---

## ✅ Prerequisites

To reproduce the project, the following are required:

- An AWS account with permissions for EC2, VPC, IAM, ECR, S3 and AWS Budgets.
- AWS CLI configured for region `il-central-1`.
- Terraform compatible with the configuration's version constraints.
- Docker installed locally or on the appropriate build host.
- `kubectl` and `kind` installed where Kubernetes administration is performed.
- An SSH key pair and approved network access to the EC2 hosts.
- A GitHub account and access to the project repository.

The historical AWS deployment was torn down on 9 December 2026. The `main` branch documents that historical adoption-based deployment. The separate `terraform-clean-provisioning` branch contains a revised clean-provisioning Terraform configuration: it declares the project VPC, subnet, routing, security groups and rules, IAM role and policies, private backup bucket, monthly budget, and exactly two EC2 hosts as Terraform resources. It removes the former review-only import mappings and adoption provider. The existing S3 remote-state backend remains a separately bootstrapped prerequisite and must not be destroyed with the project resources. The revised branch has not been applied to AWS; review and validate its plan before any deployment.

---

## 📂 Repository Structure

```text
rt-helpdesk/
├── .dockerignore
├── .env.example
├── .github/workflows/ci.yml    GitHub Actions CI workflow
├── .gitignore
├── README.md
├── README.supplied.md          Original supplied README
├── Dockerfile                  Application image
├── Jenkinsfile                 Jenkins pipeline (repository root)
├── compose.yaml                Local development stack
├── gunicorn.conf.py
├── pytest.ini
├── requirements.txt
├── requirements-dev.txt
├── app/                        Flask application source
├── tests/                      Application and PostgreSQL integration tests
├── postgres/                   PostgreSQL initialization scripts
├── monitoring/
│   ├── prometheus/
│   └── grafana/
├── infrastructure/             Terraform configuration and host module
├── reference/
│   ├── k8s/                    Kubernetes and monitoring manifests
│   ├── linux/                  Host and Jenkins-agent setup scripts
│   └── scripts/                Bootstrap, backup and release scripts
├── scripts/                    Local database backup/restore helpers
├── docs/
│   ├── API.md
│   ├── CONTAINER_PACKAGING.md
│   ├── Final_Project_Brief.docx
│   ├── Final_Project_Brief.md
│   ├── MONITORING.md
│   ├── SOURCES.md
│   └── VALIDATION.md
├── evidence/
│   ├── aws/                    AWS console screenshots
│   ├── ci/README.md
│   ├── ecr/                    ECR image evidence
│   ├── image-uid.txt
│   └── local/
│       ├── kubernetes-troubleshooting.txt
│       ├── linux-resource-diagnosis.txt
│       └── s3-restore-verification.txt
├── reference/README.md
└── traffic.py                  Smoke-test traffic generator
```

---

🛠️ Step-by-Step Build Guide

The steps below mirror the six milestones. Commands are representative of the implementation and should be adapted to your environment.

## Step 1 — Validate the Supplied Application and Establish Source Control (Milestone 1)

The project starts with a supplied Flask ticket-management application backed by PostgreSQL. Application business-logic and frontend development were not required.

1. Review the supplied application structure, API endpoints, health and version endpoints, and environment-variable configuration.
2. Verify the supplied database initialization and seed workflow.
3. Run the application and API test suite, including the database integration tests.
4. Check the application packaging and runtime behavior without introducing unrelated application features.
5. Establish Git source control and publish the project repository to GitHub.

The recorded combined test result is 36 passed: 28 application, unit and API tests, and 8 PostgreSQL integration tests. The integration tests used the embedded PGlite PostgreSQL engine and the psycopg client, as documented in `docs/VALIDATION.md`.

Run the tests with:

```bash
pytest -v

```

---

## Step 2 — Provision AWS Infrastructure (Milestone 2)

During the live project deployment, AWS infrastructure was managed with Terraform in the `infrastructure/` directory, using remote state in S3. The explicitly approved teardown on 9 December 2026 later destroyed 20 Terraform-managed resources and left the Terraform state empty; no post-destroy plan was run.

Historical deployment: The live environment used an adoption-based workflow before teardown. The former configuration declared existing network, security-group, IAM and S3 resources and contained 23 review-only import mappings; those files have been removed from the clean-provisioning branch. The historical 30 November plan and state results below describe the old deployment only, not a validation of the revised configuration.

Clean-provisioning configuration ([branch `terraform-clean-provisioning`](https://github.com/Avigdor-bit/rt-helpdesk/tree/terraform-clean-provisioning)): Terraform now declares new network resources, security-group ingress/egress rules, an application IAM role with scoped S3 backup and ECR pull permissions, a private versioned/encrypted backup bucket, a new monthly USD budget (`rt-helpdesk-monthly-cost-managed`) with actual-spend email notifications at 50%, 80% and 100%, and exactly two EC2 hosts. The AMI is discovered from Canonical's Ubuntu 24.04 images; the account ID and partition used for the ECR policy are discovered dynamically. The administrator IP is a required `/32` input and the SSH public-key file is required. The budget uses a dedicated AWS provider in `us-east-1`, where AWS Budgets is managed. The backup bucket has a new account/region-specific name and does not adopt or overwrite the preserved historical archive bucket.

During the live deployment, the project architecture used two EC2 hosts. Both project hosts are now stopped, as shown in the 10 December 2026 post-teardown inventory:

| Host | Instance type | Purpose |
|---|---|---|
| CI host | `t3.medium` | Jenkins controller and separate build agent |
| Application host | `t3.large` | Single-node kind Kubernetes environment |

Before the approved teardown, the Terraform-managed infrastructure included:

- A VPC, public subnet, internet gateway, route table and route association.
- Separate security groups for the CI and application hosts.
- IAM roles, policies and EC2 instance profiles.
- The two EC2 instances.
- An encrypted, versioned S3 Terraform state bucket with native S3 lockfile support.
- S3 backup storage for PostgreSQL backups.



Clean-provisioning branch setup and plan review

1. Bootstrap the encrypted, versioned S3 state bucket and locking configuration separately, or configure `backend.tf` to point to an existing approved backend. The backend bucket is not created or destroyed by the project root module.
2. Copy `infrastructure/terraform.tfvars.example` to `infrastructure/terraform.tfvars` and set a real administrator public IPv4 address in `admin_cidr` and a notification address in `budget_notification_email`. Keep this local file out of Git.
3. Ensure the SSH public key at `ssh_public_key_path` exists. The private key is never uploaded.
4. Run `terraform init`, `terraform fmt -check -recursive`, `terraform validate`, and `terraform plan` from `infrastructure/`. Review every proposed resource and cost before considering Apply. The 15 December 2026 results below document an earlier revision and do not validate subsequent Terraform changes.
5. This branch is intended for a new project environment. It deliberately does not import or take ownership of the preserved historical backup bucket or any previously deployed network resources. Do not point it at existing project resources or apply it without a reviewed plan.

Example variables:

```hcl
aws_region                = "il-central-1"
admin_cidr                = "YOUR_PUBLIC_IPV4/32"
budget_notification_email = "you@example.com"
monthly_budget_usd        = 5
```

On 15 December 2026, an earlier revision of the clean-provisioning branch was initialized against the configured S3 remote-state backend, formatted, validated, and successfully planned against AWS. That plan proposed 27 resources to add, with 0 changes and 0 destructions. Terraform configuration changes were committed on 31 December 2026; the exact configuration in the currently published revision has not been freshly planned against AWS. No Apply or Destroy was performed on this branch, and no AWS infrastructure was created by the 15 December plan. The branch's GitHub Actions Terraform job remains subject to separate CI validation; no passing result is claimed here.

M2 validation performed on 30 November 2026

- Historical Terraform validation: `terraform validate` completed successfully.
- Historical Terraform plan (30 November 2026, before teardown): `terraform plan -no-color -detailed-exitcode` refreshed the 26 resource addresses then in state, reported `No changes. Your infrastructure matches the configuration.`, and returned exit code `0`. No plan was run after the 9 December destroy.
- Existing adoption declarations: All 23 destinations in the existing import declarations were already represented in state with matching resource IDs. The import declarations were not reapplied.
- Remote state bucket: AWS-side checks confirmed versioning, AES256 encryption, all four S3 Block Public Access settings, and BucketOwnerEnforced ownership.
- Security groups: CI inbound SSH and Jenkins access are restricted to the configured administrator IP. Application-host SSH is restricted to the administrator and CI security group. Both project security groups currently permit unrestricted IPv4 egress.
- Cost monitoring in the historical deployment: The `RT-Helpdesk-Monthly-Cost` budget was configured separately in AWS at USD 5 per month, with actual-cost notification thresholds at 50%, 80% and 100%, routed through SNS to one confirmed SMS subscription. The new clean-provisioning branch adds an `aws_budgets_budget` resource with email notifications at the same thresholds; this revised Terraform budget has not been applied or tested.

Operational caution: These checks validate the resources represented in the historical Terraform state; they do not establish that every AWS resource in the account is managed by this project. In the historical deployment, the budget and SNS configuration were inspected separately in AWS and were not Terraform-managed. The new budget declaration on `terraform-clean-provisioning` is separate and has not been applied or tested. A live threshold-crossing SMS delivery test was not performed during the historical validation.

The configured S3 backend uses bucket `rt-helpdesk-tfstate-391924456595-ilc1`, key `rt-helpdesk/infrastructure.tfstate`, region `il-central-1`, encryption, and native S3 lockfile support (`use_lockfile = true`).

The 30 November read-only validation described above did not run `terraform apply`, repeat imports, or modify Terraform state or AWS infrastructure. The initial Terraform apply was used in the adoption-based workflow to bring the declared resources under management and create the remaining project resources. The explicitly approved destroy operation is documented in the teardown section. Review any future proposed plan and obtain explicit authorization before applying infrastructure changes.

### AWS console evidence

#### AWS Billing Dashboard

![AWS Billing Dashboard](evidence/aws/aws-billing-dashboard.png)

*Billing and Cost Management overview showing month-to-date expenditure, budget health and cost anomaly status.*

#### AWS EC2 Infrastructure



**Current EC2 inventory — December 10, 2026**

[![AWS EC2 inventory showing the two project hosts, both stopped](evidence/aws/aws-ec2-instances-post-teardown.webp)](evidence/aws/aws-ec2-instances-post-teardown.webp)

*The inventory shows the two project hosts: rt-helpdesk-app-host (t3.large) and rt-helpdesk-ci-host (t3.medium). Both instances are stopped.*


---



### AWS Systems Manager (SSM) — Jenkins Host Connection and Troubleshooting

This section documents the administrative connection troubleshooting completed on 5 December 2026 for the Jenkins CI host. It records the verified working path from a Windows 11 Pro workstation using Git Bash.

Target instance: `i-0ef99f2fa26d89c61`
EC2 name: `rt-helpdesk-ci-host`
AWS region: `il-central-1`
Operating system: Ubuntu 24.04
SSM Agent version verified: `3.3.4793.0`
AWS CLI profile: `rt-helpdesk-powershell`

1. Start and identify the Jenkins EC2 instance

The Jenkins EC2 instance was initially stopped. It was started, and its state and private address were checked. The host's private IP was confirmed as `10.0.1.27`.

The initial Systems Manager check did not return the instance as a managed node. The EC2 instance-profile association and Systems Manager registration were therefore investigated separately from Jenkins service availability.

2. Correct the EC2 instance-profile association

The EC2 host did not have the required instance profile associated with it. The existing instance profile was attached to the Jenkins instance. The attached role policies were inspected, including `AmazonSSMManagedInstanceCore`.

After the association was corrected, the instance registered with Systems Manager and its managed-node status was verified as Online. The host reported Ubuntu 24.04 and SSM Agent version `3.3.4793.0`.

This correction associated the existing instance profile; it did not require creating a new IAM role or policy. No inbound security-group rule was opened for Session Manager.

3. Verify the Windows client environment

The client workstation was Windows 11 Pro, using Git Bash (MINGW64/MSYS). The AWS CLI v2 executable was available at:

```text
/c/Users/User/AppData/Local/Programs/Amazon/AWSCLIV2/aws
```

The AWS CLI profile used for the connection was `rt-helpdesk-powershell`. The region was explicitly supplied as `il-central-1` in the session command.

The managed node was Online in AWS, but the local connection attempt could not launch the Session Manager plugin. This was a Windows client dependency/PATH issue, separate from the EC2 instance-profile and SSM registration issue.

4. Install and expose the Session Manager plugin

The official 64-bit Windows Session Manager plugin installer, `SessionManagerPluginSetup.exe`, was installed.

The executable was verified at:

```text
C:\Program Files\Amazon\SessionManagerPlugin\bin\session-manager-plugin.exe
```

In Git Bash, the executable was checked with:

```bash
ls -l "/c/Program Files/Amazon/SessionManagerPlugin/bin/session-manager-plugin.exe"
```

The plugin directory was added to the current Git Bash session's `PATH`:

```bash
export PATH="$PATH:/c/Program Files/Amazon/SessionManagerPlugin/bin"
```

The Windows executable lookup then confirmed that the plugin could be found:

```bash
where.exe session-manager-plugin
```

Verified result:

```text
C:\Program Files\Amazon\SessionManagerPlugin\bin\session-manager-plugin.exe
```

The `export PATH` command applies to the current Git Bash session. If a new shell cannot find the plugin, add the same directory to that session's PATH or configure it in the shell startup environment.

5. Establish and verify the SSM session

With the EC2 instance reporting Online in Systems Manager and the local plugin discoverable, this command succeeded from Git Bash:

```bash
aws ssm start-session \
  --target i-0ef99f2fa26d89c61 \
  --region il-central-1 \
  --profile rt-helpdesk-powershell
```

Successful response:

```text
Starting session with SessionId: Admin-c23ytb6kirjixqdy9bp82r5yvu
$
```

The returned shell prompt confirmed that the interactive Session Manager session was established.

Troubleshooting summary

| Symptom | Cause identified | Resolution / verification |
|---|---|---|
| Jenkins EC2 host unavailable | Instance was stopped | Started the instance; confirmed private IP `10.0.1.27` |
| Instance absent from initial SSM managed-node result | Required EC2 instance profile was not associated | Attached the existing profile; verified managed-node status Online |
| SSM node Online, but local `start-session` could not launch the plugin | Windows Session Manager plugin was missing or not discoverable in Git Bash PATH | Installed the official plugin and added its `bin` directory to PATH |
| Plugin executable not found by the shell | Plugin directory was not in the current shell PATH | `where.exe session-manager-plugin` returned the installed executable |
| End-to-end connection | Instance registration and local plugin were both ready | `aws ssm start-session` returned a SessionId and interactive shell prompt |

Outcome: Session Manager access to the Jenkins EC2 host was successfully established on 5 December 2026. This provides an administrative access path without opening an inbound SSH port for the SSM session. The historical Jenkins CI/CD pipeline used a separately documented SSH deployment path. The SSM procedure provided administrative access and did not replace or modify that deployment mechanism.

## Step 3 — Containerize and Deploy to Kubernetes (Milestone 3)

The Dockerfile uses three stages: `base` installs runtime dependencies, `test` adds development dependencies and runs pytest, and `runtime` is the final/default application image.

The runtime image runs as UID/GID `10001`, serves the application with Gunicorn on port `8000`, and defines a `/healthz` health check.

Build the local runtime image:

    docker build -t rt-helpdesk:local .

The kind configuration and Kubernetes manifests are maintained under `reference/k8s/`:

| File | Purpose |
|---|---|
| `kind.yaml` | Single-control-plane kind cluster |
| `app.yaml` | App configuration, PostgreSQL StatefulSet, API Deployment and services |
| `init-db.yaml` | Database initialization Job |
| `release-rbac.yaml` | Restricted Jenkins release permissions |
| `backup-rbac.yaml` | Restricted backup permissions |
| `monitoring.yaml` | Prometheus and Grafana workloads, storage and discovery permissions |

During the historical deployment, the API ran as one replica in the `helpdesk` namespace. PostgreSQL ran as a one-replica StatefulSet with a 2 GiB PVC. Monitoring ran in the `monitoring` namespace.

Application hardening includes non-root execution, a read-only root filesystem, writable `/tmp`, dropped Linux capabilities, disabled privilege escalation, and startup, liveness and readiness probes.

PostgreSQL pod replacement was tested. The PVC remained Bound and the live ticket records retained their count and fingerprint.

---

## Step 4 — Build the Jenkins CI/CD Pipeline (Milestone 4)

During the historical deployment, Jenkins ran on the CI host with a separate build agent labelled `helpdesk-build`. The pipeline definition remains in the repository's root `Jenkinsfile`.

The pipeline has five stages:

1. Checkout — checks out the trusted `main` branch and verifies the checked-out revision against `origin/main`.
2. Integration Tests — runs the Docker Compose test profile, which builds the test image and executes the test suite.
3. Build and Push — builds the runtime image with the release SHA, authenticates to Amazon ECR, pushes the image and records its immutable digest.
4. Release Approval — pauses for manual approval before deployment.
5. Deploy — connects over SSH to the application host and runs `reference/scripts/release.sh` with the digest-pinned image reference.

The release script uses the dedicated deployment kubeconfig and the restricted Jenkins Kubernetes permissions. It updates the `api` Deployment, waits for rollout, verifies the running version and readiness endpoint, and performs an application smoke check. If release validation fails, the script attempts to restore the previous image.

The pipeline uses SSH host-key checking and cleans up its Compose test resources and workspace after execution.

`traffic.py` is a separate shell-based traffic-generation helper; it is not a Jenkins pipeline stage. Run it with `bash traffic.py` when generating test traffic manually.

---

## Step 5 — Add Monitoring, Backup and Recovery (Milestone 5)

During the historical deployment, Prometheus and Grafana were deployed in the `monitoring` namespace using the workloads and permissions defined in `reference/k8s/monitoring.yaml`.

During the historical deployment, Prometheus scraped the Helpdesk API at 15-second intervals. The Grafana dashboard (`rt-helpdesk`) contained seven panels covering target reachability, database availability, API request rate, HTTP 5xx percentage, P95 latency, response status rate and process memory.

The deployed `HelpdeskDatabaseUnavailable` alert monitored `helpdesk_database_up` and used a 60-second pending period. A controlled database outage and recovery test was completed on 25 November 2026: the database availability metric reached zero, the alert fired after its 60-second pending period, PostgreSQL was restored, and the alert cleared after recovery.

No external email, Slack or PagerDuty notification delivery is claimed.

### Backup and recovery

The repository includes `scripts/db_backup.py` and `scripts/db_restore.py`. These helpers perform local Docker Compose PostgreSQL backup and restore operations; they do not independently upload to or download from S3.

S3 backup and recovery were verified separately. The archive `backups/helpdesk/20261124T200325Z.dump` was downloaded from the project backup bucket and restored into a disposable database. The restored five-ticket dataset matched the pre-backup verification, while the live database remained untouched with six tickets. The verification is recorded in `evidence/local/s3-restore-verification.txt`.

The PostgreSQL persistence test also confirmed that replacing the database pod did not remove its PVC or the retained application data.

### Amazon S3 Backup Bucket Configuration

The following AWS Console screenshots document the Properties settings displayed for the `rt-helpdesk-backup-391924456595` bucket in `il-central-1`. This is the bucket name visible in the captured console evidence; the Terraform configuration separately declares `rt-helpdesk-backups-391924456595-ilc1` as its backup bucket. The names are not interchangeable.

**Bucket overview and versioning**

![S3 backup bucket overview and enabled versioning](AWS/Evidence/aws/s3-backup-bucket-overview.webp)

**User-defined tags and default encryption**

![S3 backup bucket tags and SSE-S3 default encryption](AWS/Evidence/aws/s3-backup-bucket-tags-and-encryption.webp)

**Storage class and logging configuration**

![S3 backup bucket storage class and logging settings](AWS/Evidence/aws/s3-backup-bucket-storage-and-logging.webp)

**Access logging and event notifications**

![S3 backup bucket access logging and event notification settings](AWS/Evidence/aws/s3-backup-bucket-access-and-notifications.webp)

**Additional bucket settings**

![S3 backup bucket transfer acceleration, Object Lock, requester pays, and static website hosting settings](AWS/Evidence/aws/s3-backup-bucket-additional-settings.webp)

*Evidence scope: These screenshots show the settings displayed in the AWS Console when captured. They do not independently verify object-level backup contents, lifecycle execution, bucket-policy permissions, or a successful restore.*

---

## Step 6 — Document, Validate and Submit (Milestone 6)

The documentation package includes:

| File | Purpose |
|---|---|
| `README.md` | Project overview, architecture and build guide |
| `docs/API.md` | API reference |
| `docs/CONTAINER_PACKAGING.md` | Container packaging reference |
| `docs/Final_Project_Brief.docx` | Project brief |
| `docs/Final_Project_Brief.md` | Markdown version of the project brief |
| `docs/MONITORING.md` | Monitoring documentation |
| `docs/SOURCES.md` | Sources |
| `docs/VALIDATION.md` | Validation record |
| `reference/README.md` | Reference implementation notes |

The Kubernetes database initialization manifest is `reference/k8s/init-db.yaml`.

Validation evidence is maintained under `evidence/`, including the recorded test results, image information, Kubernetes troubleshooting, database persistence and S3 restore verification.

The original full GitHub `main` submission was published at commit `99523d9` (`99523d9615e45b1b52c5ab5c65c4cc413c1533eb`). The earlier `b87cc55` commit is part of the project's history, not the submission baseline.

The live verification record in `docs/VALIDATION.md` also reports an approved Jenkins deployment rollout and smoke checks passing during the 25 November verification. That record does not identify a Jenkins build number, source commit or image digest, so it is kept distinct from recovered build #7 evidence below. Build #7 published an image but timed out at the approval prompt and did not deploy.

The original full submission commit contains the application and project evidence baseline. Jenkins build #7 evidence was subsequently recovered from the local Jenkins home. The build checked out commit `d8fcbb5f0ca7af42a22a148c47cbd2f25d4dce3c` (`docs: document infrastructure and AWS cost verification`), built and pushed an image to ECR, and archived its digest. The pipeline then reached the manual deployment-approval prompt but timed out before approval; the build result was `ABORTED`. Therefore, build #7 does not prove that commit `9bd16a6` or the image digest previously recorded as `sha256:6c00377...` was deployed. The recovered console log and archived `release-image.txt` are local Jenkins evidence and are not committed in this repository.

---

🔐 Security and Operational Practices

| Area | Practice |
|---|---|
| 🆔 Application identity | Non-root UID/GID `10001` |
| 📖 Container filesystem | Read-only root filesystem configuration |
| ✍️ Temporary storage | Writable `/tmp` |
| ✋ CI/CD approval | Manual release approval |
| 🔒 SSH deployment | Strict host-key checking |
| 🪪 AWS access | IAM roles and instance profiles |
| 🗄️ Infrastructure state | Encrypted S3-backed Terraform state |
| 💾 Database storage | Persistent volume claim |
| 📦 Backup | PostgreSQL custom-format dump |
| ♻️ Recovery | Separate-database restore verification |

> ⚠️ These are meaningful DevOps controls but are not a complete commercial production security architecture.

---

📈 Evidence and Verification

| Evidence | Recorded result | Evidence location |
|---|---|---|
| 🧪 Application and database tests | 36 passed: 28 application, unit and API tests; 8 PostgreSQL integration tests | `evidence/local/pytest.txt`; test details in `docs/VALIDATION.md` |
| 🔄 Application CI | App CI run `48692068051` passed for documentation commit `4e8f898`; this was a documentation check, not an AWS deployment test. | [GitHub Actions run #61](https://github.com/Avigdor-bit/rt-helpdesk/actions/runs/48692068051) |
| 🏗️ Terraform validation (historical) | Formatting and validation passed; the 30 November 2026 pre-teardown plan reported no changes. No Terraform plan was run after the 9 December destroy. | Configuration: `infrastructure/` |
| 🚀 Jenkins build #7 | Checked out commit `d8fcbb5f0ca7af42a22a148c47cbd2f25d4dce3c`; successfully pushed an image to ECR; reached the manual deployment prompt, then timed out and finished `ABORTED`. No deployment or Kubernetes rollout was performed by this build. | Recovered local Jenkins console log and `archive/release-image.txt`; not committed to this repository |
| 📦 Image published by Jenkins build #7 | `sha256:6a70582f6b585bc7741b16438f0dbb0acb79823533942751162579902c92db78`; the archived release record matches the digest in the console log. This proves ECR publication, not deployment. The previously noted `sha256:6c00377...` digest is not the image published by build #7. | Recovered local Jenkins `archive/release-image.txt` and build #7 console log; not committed |
| 📤 Historical ECR image publication | Tag `94f3548` and digest verified in ECR; this is a separate historical publication. The digest of the image used for the 25 November approved deployment is not identified in the retained validation record. | `evidence/ecr/README.md`; `evidence/ecr-digest.txt` |
| 🐧 Container runtime identity | Runtime UID/GID `10001` | `evidence/image-uid.txt` |
| 💾 PostgreSQL PVC persistence | Data retained after pod replacement | `docs/VALIDATION.md` |
| 🚨 Database availability alert | Alert fired during the controlled database outage and cleared after recovery | `docs/VALIDATION.md` |
| ♻️ S3 backup restoration | Archive restored into a separate disposable database; five restored tickets matched the backup-time record, while the live database remained untouched | `evidence/local/s3-restore-verification.txt`; `docs/VALIDATION.md` |
| ↩️ Release rollback behavior | Rollback script verified on a disposable local kind cluster; this was not a Jenkins or AWS rollback | `docs/VALIDATION.md` |
| 🛠️ Kubernetes troubleshooting | Troubleshooting evidence and command results | `evidence/local/kubernetes-troubleshooting.txt` |
| 🐧 Linux resource diagnosis | Resource diagnosis evidence and command results | `evidence/local/linux-resource-diagnosis.txt` |

The App CI run and Terraform validation run are separate GitHub Actions workflows. Neither workflow, by itself, proves an AWS infrastructure deployment. The Jenkinsfile defines the intended release workflow; the recovered build #7 log proves that this run checked out the recorded commit and published an ECR image, but it ended before deployment approval and does not prove a Kubernetes rollout. The recovered Jenkins log and archive are not committed repository artifacts.

---

## ✅ Verified Capabilities and Remaining Limitations

The project demonstrates the core DevOps workflows required by its course architecture. The distinctions below separate capabilities supported by recorded evidence from capabilities that remain outside the demonstrated implementation.

### Verified capabilities and qualifications

1. ↩️ Release and rollback
   - Jenkins build #7 successfully built and published an application image to ECR, but its manual deployment approval timed out; that build did not deploy the image or verify a Kubernetes rollout.
   - The rollback script was exercised successfully on a disposable local kind cluster.
   - A Jenkins-triggered rollback or rollback of a failed release in the AWS environment has not been demonstrated. The local rollback test should not be presented as AWS rollback evidence.

2. 📣 Monitoring and notifications
   - Prometheus metrics and Grafana dashboards were verified, and the database-availability alert was observed firing during a test outage and clearing after recovery.
   - AWS billing-budget notifications were configured through SNS, and the SMS subscription was confirmed. This is separate from Prometheus/Grafana alert delivery.
   - External delivery of Prometheus/Grafana alerts to email, Slack, PagerDuty or another external receiver has not been demonstrated.

3. 🧩 Terraform validation and adoption
   - Terraform formatting and validation checks passed.
   - The 30 November 2026 pre-teardown read-only plan refreshed the 26 resource addresses then represented in Terraform state and returned: `No changes. Your infrastructure matches the configuration.` No plan was run after the 9 December destroy.
   - This verifies consistency for the resources tracked by that state and the attributes managed by the configuration. It does not establish that every AWS account resource is adopted into Terraform or prove a complete destroy-and-recreate lifecycle.

4. 📦 Containerization and testing
   - The application container and Docker Compose workflow were exercised locally, and the recorded test suite completed with 36 passing tests.
   - The container-hardening and application validation evidence is documented in the repository.
   - The evidence does not establish that every Docker and Compose packaging acceptance criterion was separately tested and recorded; see `docs/CONTAINER_PACKAGING.md` for the documented scope and gaps.

### Remaining architectural and operational limitations

1. 🧱 High availability: The deployed Kubernetes environment is a single-node kind cluster, with a single API replica and a single PostgreSQL workload. Multi-replica or multi-node high availability has not been implemented or demonstrated.

2. 🌍 Multi-region disaster recovery: PostgreSQL backup to S3 and restoration into a separate database were verified. A second-region recovery environment, cross-region failover, and a complete multi-region disaster-recovery exercise have not been demonstrated.

3. 🔐 External production access: The application and monitoring services are exposed internally within the cluster. A complete external DNS, HTTPS/TLS and public production-access arrangement is not part of the demonstrated architecture.

4. 📜 Production service commitments: Formal production SLOs, an operational support model and commercial support arrangements are outside the scope of this course project.

> ℹ️ These qualifications distinguish what was demonstrated from what was not. They do not negate the verified delivery, deployment, monitoring, persistence, backup and recovery workflows within the approved project scope.

---

## ✅ Final Submission

The original full project submission was published on GitHub `main` at commit `99523d9615e45b1b52c5ab5c65c4cc413c1533eb`. This README includes subsequent infrastructure and cost-verification documentation.

| Check | Recorded result |
|---|---|
| GitHub repository | `Avigdor-bit/rt-helpdesk` |
| Original full submission commit | `99523d9` |
| Earlier baseline | `a9649c5` remains an ancestor of the project history |
| Jenkins build #7 source commit | `d8fcbb5f0ca7af42a22a148c47cbd2f25d4dce3c` |
| Jenkins build #7 result | ECR image publication succeeded; deployment approval timed out; build `ABORTED` |
| Jenkins build #7 published image digest | `sha256:6a70582f6b585bc7741b16438f0dbb0acb79823533942751162579902c92db78` |
| App CI for the 11 December documentation update | Run `48692068051` — passed for commit `4e8f898` |
| Historical Terraform plan (30 November 2026, before teardown) | No changes; no plan was run after the 9 December destroy |

The original submission commit contains the application and project baseline; subsequent documentation updates do not represent a new application release. The Jenkins build #7 image identity shown above is the image published to ECR by that run, not a verified running or deployed image.

Repository: https://github.com/Avigdor-bit/rt-helpdesk

### Submission and change-control note

The GitHub repository is the authoritative submitted project. Local untracked files are not part of the submission unless explicitly added and committed. The final commit and remote synchronization were verified separately.

---

🏆 Overall Assessment

> The RT Helpdesk DevOps project demonstrates the principal DevOps lifecycle: application delivery, AWS infrastructure, containerization, automated testing, CI/CD, Kubernetes, monitoring, persistence, backup, and recovery. Implementation claims should be read together with the validation evidence and limitations documented in this repository.

It is not represented as a fully production-hardened commercial platform.

---

📌 Recommended Next Step

Preserve the verified Git history and review all outstanding local changes before deciding whether further documentation or evidence should be committed. Avoid last-minute infrastructure changes, Terraform imports, or AWS modifications unless a specific assessment requirement calls for them.

---

## Terraform State Synchronization Verification

Verification date: 30 November 2026
AWS region: `il-central-1`

A fresh read-only Terraform plan completed against the existing remote state and live AWS environment:

`terraform plan -no-color -detailed-exitcode`

Result:

`No changes. Your infrastructure matches the configuration.`

Terraform refreshed the 26 resource addresses represented in state and returned exit code `0`.

What this verifies

- The Terraform configuration used for the check matched the refreshed state and the AWS attributes Terraform manages.
- The 26 tracked resource addresses were refreshed successfully.
- Terraform proposed no infrastructure changes.

Scope and qualifications

- This result applies to the 26 resources represented in the current Terraform state, not every resource in the AWS account.
- The 23 existing import destinations were already present in state; no imports were repeated.
- Both project security groups currently permit unrestricted IPv4 egress.
- Budget/SNS notification configuration and the confirmed SMS subscription were verified, but no live threshold-crossing delivery test was performed.
- A successful plan does not prove a complete destroy-and-recreate lifecycle or independently establish the operational health of Jenkins, Kubernetes, the application, PostgreSQL, or monitoring.

Change record: No Terraform apply, import, state modification, or AWS infrastructure change was performed as part of this 30 November validation.

## ☁️ Infrastructure and AWS Cost Verification

### Historical Terraform validation

The Terraform configuration was checked from the `infrastructure/` directory.

| Check | Result |
|---|---|
| `terraform fmt -check -recursive` | Passed |
| `terraform validate` | Passed — configuration is valid |
| `terraform plan -no-color` | Passed — no changes required |

The plan refreshed the existing AWS resources and reported:

> No changes. Your infrastructure matches the configuration.

No Terraform apply was performed as part of the 30 November read-only verification.

### AWS EC2 infrastructure

Before the approved teardown, the following two project instances were confirmed running in AWS region `il-central-1` during the documented live-environment verification. This is historical status only; the December 9 teardown and December 10 post-teardown inventory are documented above.

| Instance | Instance type | State at verification | Private IP |
|---|---|---|---|
| `rt-helpdesk-ci-host` | `t3.medium` | Running | `10.0.1.27` |
| `rt-helpdesk-app-host` | `t3.large` | Running | `10.0.1.138` |

Before teardown, the CI host ran Jenkins and the separate build agent. The application host ran the kind Kubernetes cluster and its application and monitoring workloads.

### Terraform remote state

Terraform state is stored remotely in the S3 bucket:

`rt-helpdesk-tfstate-391924456595-ilc1`

Configured state key:

`rt-helpdesk/infrastructure.tfstate`

The backend uses S3 state locking through `use_lockfile`.

### AWS monthly cost budget

An AWS cost budget named `RT-Helpdesk-Monthly-Cost` is configured with a monthly limit of USD 5.00. It was configured and verified in AWS, but it is not declared as a Terraform-managed resource in this repository.

The budget configuration was checked on 30 November 2026.

| Metric | Verified value |
|---|---|
| Budget type | Cost |
| Budget period | Monthly |
| Budget limit | USD 5.00 |
| Actual spend reported | USD 0.00 |
| Budget health | HEALTHY |
| Last reported update | 30 November 2026, 22:23 (+02:00) |

The reported spend is the value returned by AWS Budgets at the time of verification; it is not a guarantee of the final monthly bill.

### Budget notifications

Three actual-spend notifications are configured. Each has an SNS subscriber:

| Threshold | Amount at the USD 5 budget limit | Notification state | Subscriber |
|---:|---:|---|---|
| 50% | USD 2.50 | OK | `rt-helpdesk-billing-alerts` |
| 80% | USD 4.00 | OK | `rt-helpdesk-billing-alerts` |
| 100% | USD 5.00 | OK | `rt-helpdesk-billing-alerts` |

All three subscriptions were verified using AWS Budgets.

SNS topic:

`arn:aws:sns:il-central-1:391924456595:rt-helpdesk-billing-alerts`

Verification scope: The budget thresholds and SNS subscriptions were confirmed to be configured. This check does not claim that a threshold-crossing notification was triggered or delivered.


### Verification commands

The following commands were used:

```bash
terraform -chdir=infrastructure fmt -check -recursive
terraform -chdir=infrastructure validate
terraform -chdir=infrastructure plan -no-color

aws ec2 describe-instances \
  --region il-central-1 \
  --filters "Name=tag:Project,Values=rt-helpdesk" \
  --query 'Reservations[].Instances[].{Name:Tags[?Key==`Name`]|[0].Value,Type:InstanceType,State:State.Name,PrivateIP:PrivateIpAddress}' \
  --output table

aws budgets describe-budgets \
  --account-id 391924456595 \
  --region us-east-1 \
  --query 'Budgets[?BudgetName==`RT-Helpdesk-Monthly-Cost`]' \
  --output json

aws budgets describe-notifications-for-budget \
  --account-id 391924456595 \
  --budget-name RT-Helpdesk-Monthly-Cost \
  --region us-east-1 \
  --output json


## 🧹 Infrastructure Teardown and Backup Preservation — 9 December 2026

### Terraform validation, adoption, and post-destroy verification

Terraform formatting and validation checks passed during the historical implementation.

On 30 November 2026, a fresh read-only Terraform plan refreshed the 26 resource addresses represented in state and returned:

```text
No changes. Your infrastructure matches the configuration.
```

This verified consistency for the resources tracked by that historical state and the attributes managed by the configuration. It did not establish that every AWS account resource was adopted into Terraform or prove a complete destroy-and-recreate lifecycle.

On 9 December 2026, the explicitly approved Terraform destroy operation completed successfully. The Terraform output confirmed:

```text
Apply complete! Resources: 0 added, 0 changed, 20 destroyed.
```

Immediately afterwards, the post-destroy state was checked:

```bash
terraform -chdir=infrastructure state list
```

The command returned no resource addresses, confirming that the Terraform state was empty after the destroy operation.

The current local Terraform configuration was subsequently checked using:

```bash
terraform -chdir=infrastructure validate
```

Validation passed:

```text
Success! The configuration is valid.
```

Scope clarification: No new Terraform plan was run after the destroy operation. The successful local validation confirms configuration validity, not the existence, deployment, or readiness of AWS infrastructure. The destroy operation targeted Terraform-managed resources; this record does not claim that unrelated AWS account resources were removed.

