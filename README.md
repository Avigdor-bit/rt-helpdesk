
# 🎫 RT Helpdesk — DevOps Final Project

> A Flask + PostgreSQL helpdesk application delivered through a DevOps lifecycle: AWS infrastructure as code, container packaging, a single-node kind Kubernetes cluster, Jenkins CI/CD to Amazon ECR, Prometheus/Grafana monitoring, persistent storage, and S3-backed backup and recovery.

---

## 📖 Overview

This repository contains the implementation of the RT Helpdesk DevOps final project for Real Time College. It uses a supplied Flask ticketing application backed by PostgreSQL. The project focuses on deploying, operating, testing and monitoring the application through DevOps tools and workflows; application business logic was not the focus of the work.

The application was deployed to a single-node [kind](https://kind.sigs.k8s.io/) Kubernetes cluster on an AWS EC2 application host. A separate AWS EC2 CI host runs Jenkins with a controller and a separate build agent. The pipeline checks out source code, runs tests, builds and publishes container images to Amazon ECR, and deploys approved releases to the application cluster over SSH.

The implementation follows the six-milestone course architecture. Claims about completed work are supported by recorded validation evidence, with known limitations identified separately.

| Milestone | Status | Summary |
|---|---|---|
| 🟢 M1 — Application and source control | Implemented | Supplied Flask/PostgreSQL application, API and health endpoints, tests, and Git-based source control |
| 🟢 M2 — AWS infrastructure and Terraform | Implemented and validated | Two EC2 hosts, VPC networking, security groups, IAM, encrypted and versioned S3 remote state with native lockfile support, backup storage, and a configured monthly cost budget with SNS/SMS notifications; fresh Terraform plan returned no changes |
| 🟢 M3 — Containerization and Kubernetes | Implemented | Containerized application, kind cluster, application and PostgreSQL workloads, PVC, initialization job and service |
| 🟢 M4 — Jenkins CI/CD and Amazon ECR | Implemented | Checkout, tests, image build and publication, release approval, SSH deployment, rollout and smoke checks |
| 🟢 M5 — Monitoring, backup and recovery | Implemented and validated | Prometheus and Grafana monitoring, database availability alert with documented firing and recovery, PostgreSQL persistence verification, and successful S3 backup restoration into a separate database |
| 🟢 M6 — Documentation and submission | Documentation prepared | README, API and packaging documentation, validation records and supporting evidence |

---

## 🏗️ Architecture

**AWS region:** `il-central-1`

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
│  │  - rollout and smoke checks  │      │                           │ │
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

| Component | Host / Namespace | Details |
|---|---|---|
| Jenkins controller | CI host (`t3.medium`) | Coordinates CI/CD pipeline execution |
| Jenkins build agent | CI host (`t3.medium`) | Separate agent process used for build work |
| kind cluster | App host (`t3.large`) | Single-node Kubernetes environment |
| Flask application | `helpdesk` namespace | Non-root UID/GID `10001`, read-only root filesystem configuration and Gunicorn |
| PostgreSQL | `helpdesk` namespace | PersistentVolumeClaim-backed database |
| Database initialization | `helpdesk` namespace | Schema initialization job |
| Prometheus | `monitoring` namespace | Scrapes application metrics at a 15-second interval |
| Grafana | `monitoring` namespace | RT Helpdesk dashboard; latest inspected AWS deployment used Grafana 13.3.0 |
| Amazon ECR | AWS | Container image registry |
| Amazon S3 | AWS | Encrypted Terraform remote state and PostgreSQL backup storage |

---

## ✅ Prerequisites

To reproduce the project, the following are required:

- An AWS account with permissions for EC2, VPC, IAM, ECR and S3.
- AWS CLI configured for region `il-central-1`.
- Terraform compatible with the configuration's version constraints.
- Docker installed locally or on the appropriate build host.
- `kubectl` and `kind` installed where Kubernetes administration is performed.
- An SSH key pair and approved network access to the EC2 hosts.
- A GitHub account and access to the project repository.

The deployed AWS environment uses existing infrastructure and remote Terraform state. The commands below are an implementation guide, not authorization to apply infrastructure changes to an existing account.

---

---

## 📂 Repository Structure

```text
rt-helpdesk/
├── README.md
├── app/                        Flask application source
├── tests/                      28 unit/API tests + 8 PostgreSQL integration tests
├── Dockerfile                  Hardened application image
├── compose.yaml                Local development stack
├── k8s/
│   ├── namespace.yaml
│   ├── deployment.yaml         Flask application
│   ├── postgres-deployment.yaml
│   ├── pvc.yaml
│   ├── init-db.yaml            DB initialization job
│   └── service.yaml
├── monitoring/
│   ├── prometheus/
│   └── grafana/
├── infrastructure/             VPC, EC2, IAM, S3 backend (26 tracked resources)
├── jenkins/
│   ├── Jenkinsfile
│   └── release.sh
├── docs/
│   ├── API.md
│   ├── CONTAINER_PACKAGING.md
│   ├── Final_Project_Brief.docx
│   ├── SOURCES.md
│   └── VALIDATION.md
├── evidence/
│   ├── ci/README.md
│   ├── image-uid.txt
│   └── local/
│       ├── kubernetes-troubleshooting.txt
│       ├── linux-resource-diagnosis.txt
│       └── s3-restore-verification.txt
├── reference/README.md
└── traffic.py                  Smoke-test traffic generator
```

---

## 🛠️ Step-by-Step Build Guide

The steps below mirror the six milestones. Commands are representative of the implementation and should be adapted to your environment.

### Step 1 — Validate the Supplied Application and Establish Source Control (Milestone 1)

The project starts with a supplied Flask ticket-management application backed by PostgreSQL. Application business-logic and frontend development were not required.

1. Review the supplied application structure, API endpoints, health and version endpoints, and environment-variable configuration.
2. Verify the supplied database initialization and seed workflow.
3. Run the application and API test suite, including the database integration tests.
4. Check the application packaging and runtime behavior without introducing unrelated application features.
5. Establish Git source control and publish the project repository to GitHub.

The recorded combined test result is **36 passed**: 28 application, unit and API tests, and 8 PostgreSQL integration tests. The integration tests used the embedded PGlite PostgreSQL engine and the psycopg client, as documented in `docs/VALIDATION.md`.

Run the tests with:

```bash
pytest -v

```

---

### AWS Systems Manager (SSM) — Jenkins Host Connection and Troubleshooting

This section records the troubleshooting performed on **5 December 2026** to establish an AWS Systems Manager Session Manager connection to the Jenkins CI host.

**Target instance:** `i-0ef99f2fa26d89c61`  
**EC2 name:** `rt-helpdesk-ci-host`  
**AWS region:** `il-central-1`  
**Operating system:** Ubuntu 24.04  
**SSM Agent version verified:** `3.3.4793.0`  
**AWS CLI profile used from Windows:** `rt-helpdesk-powershell`

#### 1. Start and identify the Jenkins EC2 instance

The Jenkins host was initially found in the **stopped** state. The instance was started and its EC2 status and private address were checked. The running host was confirmed as `10.0.1.27`.

The instance was then checked in Systems Manager. The first SSM inventory/status check did not return a managed-instance result, so the EC2-to-SSM registration and IAM permissions were investigated rather than treating SSH or Jenkins availability as proof that SSM was ready.

#### 2. Correct the EC2 instance IAM association

The investigation identified that the Jenkins EC2 instance did not have the required IAM instance profile association for Systems Manager. The existing EC2 instance profile was attached to the instance. The role's attached policies were inspected, including:

- `AmazonSSMManagedInstanceCore`

After the IAM association was corrected, the instance registered with Systems Manager. The managed-node status was verified as **Online**. The host reported Ubuntu 24.04 and SSM Agent version `3.3.4793.0`.

> The IAM correction was an instance-profile association change. This record does not claim that a new IAM role or policy was created, or that security-group inbound rules were opened for Session Manager.

#### 3. Verify the Windows client environment

The client was Windows 11 Pro using **Git Bash (MINGW64/MSYS)**. The AWS CLI v2 executable was present at:

```text
/c/Users/User/AppData/Local/Programs/Amazon/AWSCLIV2/aws
```

The AWS CLI profile used for the connection was `rt-helpdesk-powershell`, with the target region explicitly supplied as `il-central-1`.

The AWS-side managed-node status was Online, but the first local connection attempt could not launch the Session Manager plugin because the plugin was not installed or discoverable by the shell. This was a client-side dependency issue, separate from the EC2 IAM/SSM registration issue.

#### 4. Install and expose the Session Manager plugin

The official 64-bit Windows Session Manager plugin installer, `SessionManagerPluginSetup.exe`, was installed.

The executable was verified at:

```text
C:\Program Files\Amazon\SessionManagerPlugin\bin\session-manager-plugin.exe
```

In Git Bash, the executable was confirmed with:

```bash
ls -l "/c/Program Files/Amazon/SessionManagerPlugin/bin/session-manager-plugin.exe"
```

The plugin directory was then added to the current Git Bash session's `PATH`:

```bash
export PATH="$PATH:/c/Program Files/Amazon/SessionManagerPlugin/bin"
```

The Windows executable lookup was used to verify that the plugin could now be found:

```bash
where.exe session-manager-plugin
```

Verified result:

```text
C:\Program Files\Amazon\SessionManagerPlugin\bin\session-manager-plugin.exe
```

The `export PATH` command applies to the current Git Bash session. If a new shell does not find the plugin, add the same directory to that session's PATH again or configure it in the shell startup environment.

#### 5. Establish and verify the SSM session

With the EC2 instance reporting **Online** in Systems Manager and the local plugin discoverable, the following command succeeded from Git Bash:

```bash
aws ssm start-session \
  --target i-0ef99f2fa26d89c61 \
  --region il-central-1 \
  --profile rt-helpdesk-powershell
```

The successful response was:

```text
Starting session with SessionId: Admin-c23ytb6kirjixqdy9bp82r5yvu
$
```

The returned shell prompt confirmed that the interactive Session Manager connection was established successfully.

#### Troubleshooting summary

| Symptom | Finding | Resolution / verification |
|---|---|---|
| Jenkins EC2 host unavailable to connect | Instance was stopped | Started the EC2 instance; confirmed running host and private IP `10.0.1.27` |
| Instance missing from initial SSM status result | Required IAM instance profile was not associated | Attached the existing instance profile; verified SSM managed-node status **Online** |
| AWS-side SSM status Online, but local `start-session` could not launch plugin | Windows Session Manager plugin missing or not discoverable in Git Bash PATH | Installed official Windows plugin and added its `bin` directory to PATH |
| Need to confirm local plugin resolution | Shell could not initially locate `session-manager-plugin` | `where.exe session-manager-plugin` returned the installed executable |
| End-to-end connection | SSM agent and client plugin both available | `aws ssm start-session` returned a SessionId and interactive `
# 🎫 RT Helpdesk — DevOps Final Project

> A Flask + PostgreSQL helpdesk application delivered through a DevOps lifecycle: AWS infrastructure as code, container packaging, a single-node kind Kubernetes cluster, Jenkins CI/CD to Amazon ECR, Prometheus/Grafana monitoring, persistent storage, and S3-backed backup and recovery.

---

## 📖 Overview

This repository contains the implementation of the RT Helpdesk DevOps final project for Real Time College. It uses a supplied Flask ticketing application backed by PostgreSQL. The project focuses on deploying, operating, testing and monitoring the application through DevOps tools and workflows; application business logic was not the focus of the work.

The application was deployed to a single-node [kind](https://kind.sigs.k8s.io/) Kubernetes cluster on an AWS EC2 application host. A separate AWS EC2 CI host runs Jenkins with a controller and a separate build agent. The pipeline checks out source code, runs tests, builds and publishes container images to Amazon ECR, and deploys approved releases to the application cluster over SSH.

The implementation follows the six-milestone course architecture. Claims about completed work are supported by recorded validation evidence, with known limitations identified separately.

| Milestone | Status | Summary |
|---|---|---|
| 🟢 M1 — Application and source control | Implemented | Supplied Flask/PostgreSQL application, API and health endpoints, tests, and Git-based source control |
| 🟢 M2 — AWS infrastructure and Terraform | Implemented and validated | Two EC2 hosts, VPC networking, security groups, IAM, encrypted and versioned S3 remote state with native lockfile support, backup storage, and a configured monthly cost budget with SNS/SMS notifications; fresh Terraform plan returned no changes |
| 🟢 M3 — Containerization and Kubernetes | Implemented | Containerized application, kind cluster, application and PostgreSQL workloads, PVC, initialization job and service |
| 🟢 M4 — Jenkins CI/CD and Amazon ECR | Implemented | Checkout, tests, image build and publication, release approval, SSH deployment, rollout and smoke checks |
| 🟢 M5 — Monitoring, backup and recovery | Implemented and validated | Prometheus and Grafana monitoring, database availability alert with documented firing and recovery, PostgreSQL persistence verification, and successful S3 backup restoration into a separate database |
| 🟢 M6 — Documentation and submission | Documentation prepared | README, API and packaging documentation, validation records and supporting evidence |

---

## 🏗️ Architecture

**AWS region:** `il-central-1`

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
│  │  - rollout and smoke checks  │      │                           │ │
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

| Component | Host / Namespace | Details |
|---|---|---|
| Jenkins controller | CI host (`t3.medium`) | Coordinates CI/CD pipeline execution |
| Jenkins build agent | CI host (`t3.medium`) | Separate agent process used for build work |
| kind cluster | App host (`t3.large`) | Single-node Kubernetes environment |
| Flask application | `helpdesk` namespace | Non-root UID/GID `10001`, read-only root filesystem configuration and Gunicorn |
| PostgreSQL | `helpdesk` namespace | PersistentVolumeClaim-backed database |
| Database initialization | `helpdesk` namespace | Schema initialization job |
| Prometheus | `monitoring` namespace | Scrapes application metrics at a 15-second interval |
| Grafana | `monitoring` namespace | RT Helpdesk dashboard; latest inspected AWS deployment used Grafana 13.3.0 |
| Amazon ECR | AWS | Container image registry |
| Amazon S3 | AWS | Encrypted Terraform remote state and PostgreSQL backup storage |

---

## ✅ Prerequisites

To reproduce the project, the following are required:

- An AWS account with permissions for EC2, VPC, IAM, ECR and S3.
- AWS CLI configured for region `il-central-1`.
- Terraform compatible with the configuration's version constraints.
- Docker installed locally or on the appropriate build host.
- `kubectl` and `kind` installed where Kubernetes administration is performed.
- An SSH key pair and approved network access to the EC2 hosts.
- A GitHub account and access to the project repository.

The deployed AWS environment uses existing infrastructure and remote Terraform state. The commands below are an implementation guide, not authorization to apply infrastructure changes to an existing account.

---

---

## 📂 Repository Structure

```text
rt-helpdesk/
├── README.md
├── app/                        Flask application source
├── tests/                      28 unit/API tests + 8 PostgreSQL integration tests
├── Dockerfile                  Hardened application image
├── compose.yaml                Local development stack
├── k8s/
│   ├── namespace.yaml
│   ├── deployment.yaml         Flask application
│   ├── postgres-deployment.yaml
│   ├── pvc.yaml
│   ├── init-db.yaml            DB initialization job
│   └── service.yaml
├── monitoring/
│   ├── prometheus/
│   └── grafana/
├── infrastructure/             VPC, EC2, IAM, S3 backend (26 tracked resources)
├── jenkins/
│   ├── Jenkinsfile
│   └── release.sh
├── docs/
│   ├── API.md
│   ├── CONTAINER_PACKAGING.md
│   ├── Final_Project_Brief.docx
│   ├── SOURCES.md
│   └── VALIDATION.md
├── evidence/
│   ├── ci/README.md
│   ├── image-uid.txt
│   └── local/
│       ├── kubernetes-troubleshooting.txt
│       ├── linux-resource-diagnosis.txt
│       └── s3-restore-verification.txt
├── reference/README.md
└── traffic.py                  Smoke-test traffic generator
```

---

## 🛠️ Step-by-Step Build Guide

The steps below mirror the six milestones. Commands are representative of the implementation and should be adapted to your environment.

### Step 1 — Validate the Supplied Application and Establish Source Control (Milestone 1)

The project starts with a supplied Flask ticket-management application backed by PostgreSQL. Application business-logic and frontend development were not required.

1. Review the supplied application structure, API endpoints, health and version endpoints, and environment-variable configuration.
2. Verify the supplied database initialization and seed workflow.
3. Run the application and API test suite, including the database integration tests.
4. Check the application packaging and runtime behavior without introducing unrelated application features.
5. Establish Git source control and publish the project repository to GitHub.

The recorded combined test result is **36 passed**: 28 application, unit and API tests, and 8 PostgreSQL integration tests. The integration tests used the embedded PGlite PostgreSQL engine and the psycopg client, as documented in `docs/VALIDATION.md`.

Run the tests with:

```bash
pytest -v

```

---

 prompt |

**Outcome:** Session Manager access to the Jenkins EC2 host was successfully established on 5 December 2026. This provides an administrative connection path through AWS Systems Manager and does not depend on opening an inbound SSH port for the SSM session. No claim is made here that SSH access was removed or that the PATH change was made permanent.

---

### Step 2 — Provision AWS Infrastructure (Milestone 2)

The AWS infrastructure is managed with Terraform in the `infrastructure/` directory, using the existing remote state in S3.

The project architecture uses two EC2 hosts:

| Host | Instance type | Purpose |
|---|---|---|
| CI host | `t3.medium` | Jenkins controller and separate build agent |
| Application host | `t3.large` | Single-node kind Kubernetes environment |

The Terraform-managed infrastructure includes:

- A VPC, public subnet, internet gateway, route table and route association.
- Separate security groups for the CI and application hosts.
- IAM roles and policies, with an instance profile for the application host.
- The two EC2 instances.
- An encrypted, versioned S3 Terraform state bucket with native S3 lockfile support.
- S3 backup storage for PostgreSQL backups.

#### M2 validation performed on 30 November 2026

- **Terraform configuration:** `terraform validate` completed successfully.
- **Terraform plan:** `terraform plan -no-color -detailed-exitcode` refreshed the 26 resource addresses in state, reported `No changes. Your infrastructure matches the configuration.`, and returned exit code `0`.
- **Existing adoption declarations:** All 23 destinations in the existing import declarations were already represented in state with matching resource IDs. The import declarations were not reapplied.
- **EC2 inventory:** Both project hosts were verified in the project VPC. An additional `rt-helpdesk` `t3.micro` instance was found in a separate VPC and is outside this project's Terraform state and two-host architecture.
- **Remote state bucket:** AWS-side checks confirmed versioning, AES256 encryption, all four S3 Block Public Access settings, and BucketOwnerEnforced ownership.
- **Security groups:** CI inbound SSH and Jenkins access are restricted to the configured administrator IP. Application-host SSH is restricted to the administrator and CI security group. Both project security groups currently permit unrestricted IPv4 egress.
- **Cost monitoring:** The `RT-Helpdesk-Monthly-Cost` budget is configured at USD 5 per month, with actual-cost notification thresholds at 50%, 80% and 100%. All three thresholds route to the project SNS topic, which has one confirmed SMS subscription.

**Operational caution:** These checks validate the resources represented in the current Terraform state; they do not establish that every AWS resource in the account is managed by this project. The budget and SNS configuration were inspected, but a live threshold-crossing SMS delivery test was not performed during this validation.

The configured S3 backend uses bucket `rt-helpdesk-tfstate-391924456595-ilc1`, key `rt-helpdesk/infrastructure.tfstate`, region `il-central-1`, encryption, and native S3 lockfile support (`use_lockfile = true`).

The validation above did not run `terraform apply`, repeat imports, or modify Terraform state or AWS infrastructure. Review any proposed plan and obtain explicit authorization before applying infrastructure changes.

### AWS console evidence (3 screenshots)

#### AWS Billing Dashboard

![AWS Billing Dashboard](evidence/aws/aws-billing-dashboard.png)

*Billing and Cost Management overview showing month-to-date expenditure, budget health and cost anomaly status.*

#### AWS Cost Trends

![AWS Cost Trends](evidence/aws/aws-cost-trends.png)

*AWS service-level cost breakdown, monthly expenditure and identified savings opportunities.*

#### AWS EC2 Infrastructure

![AWS EC2 Instances](evidence/aws/aws-ec2-instances.png)

*Historical EC2 inventory captured on November 30, 2026, showing three running instances at that time. The project architecture uses the CI and application hosts; the additional t3.micro instance is outside the project's two-host Terraform scope. All three instances were stopped on December 2, 2026, after the evidence was captured.*


---

### Step 3 — Containerize and Deploy to Kubernetes (Milestone 3)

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

The API runs as one replica in the `helpdesk` namespace. PostgreSQL runs as a one-replica StatefulSet with a 2 GiB PVC. Monitoring runs in the `monitoring` namespace.

Application hardening includes non-root execution, a read-only root filesystem, writable `/tmp`, dropped Linux capabilities, disabled privilege escalation, and startup, liveness and readiness probes.

PostgreSQL pod replacement was tested. The PVC remained Bound and the live ticket records retained their count and fingerprint.

---

### Step 4 — Build the Jenkins CI/CD Pipeline (Milestone 4)

Jenkins runs on the CI host with a separate build agent labelled `helpdesk-build`. The pipeline is defined in the repository's root `Jenkinsfile`.

The pipeline has five stages:

1. **Checkout** — checks out the trusted `main` branch and verifies the checked-out revision against `origin/main`.
2. **Integration Tests** — runs the Docker Compose test profile, which builds the test image and executes the test suite.
3. **Build and Push** — builds the runtime image with the release SHA, authenticates to Amazon ECR, pushes the image and records its immutable digest.
4. **Release Approval** — pauses for manual approval before deployment.
5. **Deploy** — connects over SSH to the application host and runs `reference/scripts/release.sh` with the digest-pinned image reference.

The release script uses the dedicated deployment kubeconfig and the restricted Jenkins Kubernetes permissions. It updates the `api` Deployment, waits for rollout, verifies the running version and readiness endpoint, and performs an application smoke check. If release validation fails, the script attempts to restore the previous image.

The pipeline uses SSH host-key checking and cleans up its Compose test resources and workspace after execution.

`traffic.py` is a separate shell-based traffic-generation helper; it is not a Jenkins pipeline stage. Run it with `bash traffic.py` when generating test traffic manually.

---

### Step 5 — Add Monitoring, Backup and Recovery (Milestone 5)

Prometheus and Grafana are deployed in the `monitoring` namespace using the workloads and permissions defined in `reference/k8s/monitoring.yaml`.

Prometheus scrapes the Helpdesk API at 15-second intervals. The Grafana dashboard (`rt-helpdesk`) contains seven panels covering target reachability, database availability, API request rate, HTTP 5xx percentage, P95 latency, response status rate and process memory.

The `HelpdeskDatabaseUnavailable` alert monitors `helpdesk_database_up` and uses a 60-second pending period. A controlled database outage and recovery test was performed: the database availability metric reached zero, the alert fired, PostgreSQL was restored, and the alert cleared after recovery.

No external email, Slack or PagerDuty notification delivery is claimed.

#### Backup and recovery

The repository includes `scripts/db_backup.py` and `scripts/db_restore.py`. These helpers perform local Docker Compose PostgreSQL backup and restore operations; they do not independently upload to or download from S3.

S3 backup and recovery were verified separately. The archive `backups/helpdesk/20261124T200325Z.dump` was downloaded from the project backup bucket and restored into a disposable database. The restored five-ticket dataset matched the pre-backup verification, while the live database remained untouched with six tickets. The verification is recorded in `evidence/local/s3-restore-verification.txt`.

The PostgreSQL persistence test also confirmed that replacing the database pod did not remove its PVC or the retained application data.

---

### Step 6 — Document, Validate and Submit (Milestone 6)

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

The original full submission commit contains the application and project evidence baseline. The application release deployed to Kubernetes remains commit `9bd16a6`, as verified by the successful Jenkins deployment and the running image digest recorded below.

---

## 🔐 Security and Operational Practices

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

## 📈 Evidence and Verification

| Evidence | Recorded result | Evidence location |
|---|---|---|
| 🧪 Application and database tests | 36 passed: 28 application, unit and API tests; 8 PostgreSQL integration tests | `evidence/local/pytest.txt`; test details in `docs/VALIDATION.md` |
| 🔄 Application CI | Successful App CI run `46477802161` for the final submission commit | GitHub Actions; App CI workflow |
| 🏗️ Terraform validation | `terraform fmt -check -recursive`, `terraform validate` and `terraform plan` passed; plan reported no changes | Active Terraform root: `infrastructure/` |
| 🚀 Jenkins release and deployment | Jenkins build #7 successfully deployed application commit `9bd16a6`; Kubernetes rollout and application version were verified | Jenkins build #7 logs and archived release image record |
| 📦 Deployed image identity | Running Kubernetes image matched ECR digest `sha256:6c00377ad683fb956eb8f45a353c15cb1fa42adb128f70a3307558e43213cce0` | Jenkins build #7 archive, Kubernetes image/imageID and ECR image lookup |
| 📤 Historical ECR image publication | Tag `94f3548` and digest verified in ECR; this is separate from the deployed image above | `evidence/ecr/README.md`; `evidence/ecr-digest.txt` |
| 🐧 Container runtime identity | Runtime UID/GID `10001` | `evidence/image-uid.txt` |
| 💾 PostgreSQL PVC persistence | Data retained after pod replacement | `docs/VALIDATION.md` |
| 🚨 Database availability alert | Alert fired during the controlled database outage and cleared after recovery | `docs/VALIDATION.md` |
| ♻️ S3 backup restoration | Archive restored into a separate disposable database; five restored tickets matched the backup-time record, while the live database remained untouched | `evidence/local/s3-restore-verification.txt`; `docs/VALIDATION.md` |
| ↩️ Release rollback behavior | Rollback script verified on a disposable local kind cluster; this was not a Jenkins or AWS rollback | `docs/VALIDATION.md` |
| 🛠️ Kubernetes troubleshooting | Troubleshooting evidence and command results | `evidence/local/kubernetes-troubleshooting.txt` |
| 🐧 Linux resource diagnosis | Resource diagnosis evidence and command results | `evidence/local/linux-resource-diagnosis.txt` |

The App CI run and Terraform validation run are separate GitHub Actions workflows. Neither workflow, by itself, proves an AWS infrastructure deployment. The Jenkins and runtime evidence is documented separately above.

---

## 🚧 Known Limitations

The following are not established as completed capabilities by the submitted evidence:

1. ↩️ Jenkins-triggered or AWS-environment rollback
2. 📣 External alert notification delivery
3. 🧱 High availability across multiple replicas or nodes
4. 🌍 Multi-region disaster recovery
5. 🧩 A fully reconciled and revalidated Terraform adoption configuration
6. 📦 Complete acceptance evidence for every Docker and Compose packaging test
7. 🔐 A complete external HTTPS and DNS production-access arrangement
8. 📜 A formal production SLO or commercial support arrangement

> ℹ️ These limitations do not invalidate the demonstrated course workflows — they define the boundary of what has actually been proven.

---

## ✅ Final Submission

The original full project submission was published on GitHub `main` at commit `99523d9615e45b1b52c5ab5c65c4cc413c1533eb`. This README includes subsequent infrastructure and cost-verification documentation.

| Check | Recorded result |
|---|---|
| GitHub repository | `Avigdor-bit/rt-helpdesk` |
| Original full submission commit | `99523d9` |
| Earlier baseline | `a9649c5` remains an ancestor of the project history |
| Deployed application commit | `9bd16a6` |
| Jenkins deployment | Build #7 — successful |
| Running image digest | `sha256:6c00377ad683fb956eb8f45a353c15cb1fa42adb128f70a3307558e43213cce0` |
| Final App CI | Run `46477802161` — passed |
| Terraform plan | No changes |

The original submission commit contains the application and deployment baseline; subsequent documentation updates do not represent a new application release. The deployed application version is identified separately above.

Repository: https://github.com/Avigdor-bit/rt-helpdesk

### Submission and change-control note

The GitHub repository is the authoritative submitted project. Local untracked files are not part of the submission unless explicitly added and committed. The final commit and remote synchronization were verified separately.

---

## 🏆 Overall Assessment

> The RT Helpdesk DevOps project demonstrates the principal DevOps lifecycle: application delivery, AWS infrastructure, containerization, automated testing, CI/CD, Kubernetes, monitoring, persistence, backup, and recovery. Implementation claims should be read together with the validation evidence and limitations documented in this repository.

It is not represented as a fully production-hardened commercial platform.

---

## 📌 Recommended Next Step

Preserve the verified Git history and review all outstanding local changes before deciding whether further documentation or evidence should be committed. Avoid last-minute infrastructure changes, Terraform imports, or AWS modifications unless a specific assessment requirement calls for them.

---

## Terraform State Synchronization Verification

**Verification date:** 30 November 2026
**AWS region:** `il-central-1`

A fresh read-only Terraform plan completed against the existing remote state and live AWS environment:

`terraform plan -no-color -detailed-exitcode`

Result:

`No changes. Your infrastructure matches the configuration.`

Terraform refreshed the 26 resource addresses represented in state and returned exit code `0`.

### What this verifies

- The Terraform configuration used for the check matched the refreshed state and the AWS attributes Terraform manages.
- The 26 tracked resource addresses were refreshed successfully.
- Terraform proposed no infrastructure changes.

### Scope and qualifications

- This result applies to the 26 resources represented in the current Terraform state, not every resource in the AWS account.
- An additional `rt-helpdesk` `t3.micro` instance exists in a separate VPC and is outside this project's Terraform state.
- The 23 existing import destinations were already present in state; no imports were repeated.
- Both project security groups currently permit unrestricted IPv4 egress.
- Budget/SNS notification configuration and the confirmed SMS subscription were verified, but no live threshold-crossing delivery test was performed.
- A successful plan does not prove a complete destroy-and-recreate lifecycle or independently establish the operational health of Jenkins, Kubernetes, the application, PostgreSQL, or monitoring.

**Change record:** No Terraform apply, import, state modification, or AWS infrastructure change was performed as part of this 30 November validation.

## ☁️ Infrastructure and AWS Cost Verification

### Terraform validation

The Terraform configuration was checked from the `infrastructure/` directory.

| Check | Result |
|---|---|
| `terraform fmt -check -recursive` | Passed |
| `terraform validate` | Passed — configuration is valid |
| `terraform plan -no-color` | Passed — no changes required |

The plan refreshed the existing AWS resources and reported:

> No changes. Your infrastructure matches the configuration.

No Terraform apply was performed as part of this verification.

### AWS EC2 infrastructure

The following project instances were confirmed running in AWS region `il-central-1`:

| Instance | Instance type | State | Private IP |
|---|---|---|---|
| `rt-helpdesk-ci-host` | `t3.medium` | Running | `10.0.1.27` |
| `rt-helpdesk-app-host` | `t3.large` | Running | `10.0.1.138` |

The CI host runs Jenkins and the separate build agent. The application host runs the kind Kubernetes cluster and its application and monitoring workloads.

### Terraform remote state

Terraform state is stored remotely in the S3 bucket:

`rt-helpdesk-tfstate-391924456595-ilc1`

Configured state key:

`rt-helpdesk/infrastructure.tfstate`

The backend uses S3 state locking through `use_lockfile`.

### AWS monthly cost budget

An AWS cost budget named `RT-Helpdesk-Monthly-Cost` is configured with a monthly limit of **USD 5.00**.

The budget configuration was checked on **30 November 2026**.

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

**Verification scope:** The budget thresholds and SNS subscriptions were confirmed to be configured. This check does not claim that a threshold-crossing notification was triggered or delivered.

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
