# Verification record

Prepared 8 November 2026. Revised to the individual 70-90 hour beginner baseline on the same date. Checks below describe what was actually executed, not what the supplied deployment files are intended to do.

| Check | Result |
|---|---|
| Application unit/API tests | 28 passed |
| PostgreSQL integration tests | 8 passed using an embedded PGlite PostgreSQL engine exposed through its PostgreSQL wire-protocol adapter and the real psycopg client |
| Combined application suite | 36 passed |
| Live Gunicorn HTTP checks | HTML response, readiness, baked version and metrics passed |
| Schema initialization and seed commands | Executed successfully against the embedded database |
| Python dependency consistency | pip check passed |
| Prometheus alert rules | promtool check rules passed for all 3 rules |
| Alert behavior tests | promtool test rules passed, including firing and recovery cases; the revised single-rule Kubernetes test also passed |
| Prometheus configuration syntax | Compose and Kubernetes scrape configurations passed promtool with local rule paths; Kubernetes discovery used an external API placeholder for this syntax-only check |
| Compose configuration | Docker Compose v2.40.3 config --quiet passed with test and monitoring profiles |
| Kubernetes API schema checks | Revised baseline: kubeconform strict validation passed for 19 resources across app, Job, release RBAC and monitoring manifests |
| Terraform formatting/HCL parsing | terraform fmt -check -recursive passed with Terraform 1.13.4 |
| Terraform provider schema validation | Historical package-preparation check: provider initialization succeeded, but provider process startup/handshake failed in that runtime. This was subsequently resolved: `terraform validate` passed on 30 November 2026, as recorded in the live AWS verification below. |
| Shell, JavaScript, YAML and JSON | Shell/JavaScript syntax and YAML/JSON parsing passed |
| Student Word brief | Rendered and all 6 pages visually reviewed |

## Live AWS and application verification: 25 November 2026

The following checks were completed against the deployed AWS environment after the historical package-preparation checks below.

| Area | Live result |
|---|---|
| AWS environment | Account `391924456595`, region `il-central-1`; separate CI and application EC2 hosts verified |
| Terraform (25–30 November 2026) | The 25 November refreshed plan completed with no proposed changes; no apply was performed. On 30 November, the active Terraform configuration passed `terraform validate`, and a refreshed plan returned exit code 0 with no proposed changes across 26 state resources. The configuration contains 23 resource declarations with corresponding import mappings; all 23 destinations were already represented in Terraform state with matching resource IDs. The remaining three resources are the two EC2 instances and the EC2 key pair. No imports were repeated, and no Terraform apply or state modification was performed. |
| Application platform | Helpdesk application and PostgreSQL running in the `helpdesk` namespace on the application host single-node kind cluster |
| Jenkins release | Trusted `main` revision checked out; 36 tests passed; runtime image published to ECR and immutable digest recorded; approved deployment rollout and smoke checks passed |
| Jenkins rollback evidence | No specific Jenkins rollback build or console evidence was independently identified in the reviewed builds #1–#8; a separate local rollback-script demonstration is documented below |
| Database persistence | PostgreSQL pod replacement retained the same Bound PVC; all six live ticket records and their fingerprint remained unchanged |
| Prometheus | Helpdesk target healthy; database metric healthy; 15-second scrape interval verified |
| Grafana | Prometheus datasource and RT Helpdesk dashboard verified; seven dashboard panels present |
| Database alert | Controlled outage caused `HelpdeskDatabaseUnavailable` to fire after 60 seconds; recovery cleared the alert and restored the database |
| S3 backup and restore | Actual S3 archive downloaded and restored into a disposable PostgreSQL database; all five restored ticket records matched the pre-backup records; live database remained untouched |
| Test-only image | Separate Debian Trixie test image passed 36 tests and runtime smoke checks, was pushed and scanned in ECR, and was not deployed |

## Local rollback-script verification: 26 November 2026

The release script at `reference/scripts/release.sh` was exercised against the disposable local kind cluster `rt-helpdesk-rollback-test`, not the AWS application cluster or Minikube.

A known-good API deployment using an existing digest-pinned image was established first. The PostgreSQL pod was Ready, its PVC was Bound, and the database initialization Job completed.

The test then supplied a syntactically valid but deliberately nonexistent image digest to the release script. The candidate rollout timed out, the script's `ERR` trap ran, and the previous digest-pinned image was restored. The script exited with status 1 as expected for the failed release. A subsequent rollout check succeeded; the API Deployment was 1/1 Available, the restored API pod was 1/1 Running with zero restarts, and PostgreSQL remained 1/1 Running.

This demonstrates the release script's rollback behavior in a disposable local cluster. It is not evidence of a Jenkins-triggered rollback or an AWS rollback execution. No project files, AWS resources, or live application data were changed during this test.

The S3 archive `backups/helpdesk/20261124T200325Z.dump` contained five records at backup time. The later live comparison contained six because a subsequent Jenkins smoke test created another ticket. The difference is consistent with the backup and comparison times. The successful restore verification, including the restored ticket rows and cleanup results, is recorded in `evidence/local/s3-restore-verification.txt`.

The controlled database alert test restored PostgreSQL to one replica, and the original PVC remained Bound. The local rollback-script demonstration used a separate disposable cluster and did not affect the live AWS application or database.

These results demonstrate the course project deployment and tested recovery paths. They do not establish high availability, multi-region disaster recovery, external alert notifications or commercial production support.

## Historical limitations at package preparation (8 November 2026)

PGlite runs PostgreSQL in an embedded environment. It is useful for SQL and application behavior checks, but it is not the supplied native PostgreSQL 16 Docker image. Container initialization, volume ownership, pg_dump/pg_restore, and actual container networking must still be exercised with Docker.

No Docker daemon or AWS account was used. Docker image builds, the complete Compose stack, Kubernetes rollout/RBAC behavior, live Grafana provisioning, Jenkins execution, GitHub-hosted workflow execution, cloud IAM/networking, backups and disaster recovery were not tested end to end here. Browser automation could not launch because the browser binary was unavailable. The server-rendered HTML and JavaScript syntax were checked, but browser interactions need a lab check.

Terraform provider lock files came from provider initialization. At this historical package-preparation stage, no AWS plan or apply was executed. Subsequent live AWS Terraform validation and planning are documented in the 25–30 November verification section above.

## Historical instructor smoke checklist before distribution

1. Follow the root README on a clean Docker machine. Create, close and reopen a ticket in the browser.
2. Restart the app and database without deleting volumes, then verify the same ticket remains.
3. Run `docker compose --profile test run --build --rm tests` against native PostgreSQL 16.
4. Start the monitoring profile. Confirm the target is up and the supplied Grafana dashboard displays traffic.
5. Stop and restart the demo database. Confirm readiness fails while liveness remains up, and the database alert fires then resolves.
6. Back up and restore into a fresh disposable database. Compare actual ticket values.
7. If using the instructor reference, run Terraform init/validate/plan in the lab account and review costs before Apply. Complete the reference setup guide, then verify the single helpdesk environment, Jenkins deployment/rollback, three dashboard panels, the database alert and S3 recovery.
8. Record the tested image digests and tool versions, then freeze the cohort baseline.

## Historical scope revision

The revised reference uses one application namespace (`helpdesk`), one initial API replica, a Jenkins deployment without promotion or mandatory Trivy scanning, three Kubernetes dashboard panels and one database alert. Namespace references, shell syntax, Kubernetes schemas and Prometheus configurations were checked after the change. Application code and the local Compose examples were not changed. Live cloud, Jenkins and Grafana checks are documented in the dated 25 November 2026 verification section above; the earlier checks in this section remain historical.

## Docker packaging exercise revision: 9 November 2026

The student ZIP now intentionally omits Dockerfile and .dockerignore. It includes docs/CONTAINER_PACKAGING.md with application facts, required runtime/test targets, hints and acceptance commands. Completed answers are in RT_DevOps_Docker_Instructor_Solution.zip. Instructors must install those files in a private copy before following the smoke checklist above.

The original application, dependency pins, Compose configuration, CI workflow and deployment code are unchanged. The instructor Dockerfile retains the original implementation; its ignore file adds exclusions for local tooling and sensitive/generated files in subdirectories. Documentation and archive separation were checked, and the updated Word brief was rendered and visually reviewed. No Docker executable/daemon is available in this editing environment, so the new exercise's image builds and acceptance commands have not been executed here. Earlier application test results above are historical, not new test runs.

Milestone 1 allocates 3-4 of its existing 10 hours to packaging. The six-week 70-90 hour total and all required technologies remain unchanged.

## Packaging evidence reviewed for submission: 26 November 2026

The local packaging evidence records a successful test-target build and 36 passing tests. The successful App CI run (44917156684) also records a runtime-target build. The reviewed evidence does not establish a successful default image build, a runtime read-only-root-filesystem test, confirmation that pytest is absent from the runtime image, or the complete Compose persistence acceptance check. These checks remain unverified and are not claimed as completed.

## AWS account and Jenkins ownership revision: 9 November 2026

The current brief and setup guide assign AWS account access, credits/budget checks, Jenkins agent setup and deployment credentials to each student. Instructor responsibilities are package validation, review, guidance and assessment. Planned work is now 74 hours with up to 16 troubleshooting hours. This supersedes earlier workload figures in this record. Only documentation changed in this revision; no application or infrastructure execution was performed.


## Clean-provisioning Terraform revision: 15 December 2026

A separate branch, `terraform-clean-provisioning`, was prepared to address the instructor's Terraform provisioning concern. It replaces the prior adoption/import-only configuration with Terraform resource declarations for a new VPC, public subnet, Internet Gateway, route table and association, security groups and explicit ingress/egress rules, IAM role/instance profile and scoped policies, a new private/versioned/encrypted backup bucket, a monthly AWS budget with actual-spend email notifications at 50%, 80% and 100%, and exactly two EC2 hosts. The configuration uses an Ubuntu 24.04 AMI data lookup, discovers the AWS account/partition, requires an administrator IPv4 /32 and SSH public key, and keeps the existing remote-state bucket as a separately bootstrapped backend prerequisite.

The revised configuration intentionally creates a new backup bucket with an account/region-specific name; it does not import, replace, or delete the preserved historical backup bucket. The former `adopted-resources.tf` and review-only `imports.tf` files were removed from this branch. The historical validation results above refer to the former live deployment and must not be interpreted as validation of this new branch.

No Terraform init, fmt, validate, plan, apply or destroy has been run for this branch in the current working environment. No AWS resources were created, changed or deleted while preparing it. A configured AWS plan and independent review of the exact plan are required before any apply. The branch has not been merged into `main`.


## Clean-provisioning Terraform branch: `terraform-clean-provisioning`

The separate `terraform-clean-provisioning` branch revises Milestone 2 to provision a new environment rather than adopt the historical resources. It declares the VPC, public subnet, Internet Gateway, route table and association, two security groups with explicit ingress/egress rules, two EC2 hosts, the application IAM role/profile and scoped policies, a new private versioned/encrypted S3 backup bucket, and an AWS monthly cost budget with actual-spend email notifications at 50%, 80% and 100%.

The branch removes the former 23 review-only import blocks, the adopted-resource declarations and the adoption-only provider. The S3 state backend remains a separate bootstrap prerequisite. The preserved historical backup bucket is not imported, renamed, or targeted by the new configuration; the new managed backup bucket uses an account- and region-specific name.

Inputs include the administrator IPv4 address in /32 form, SSH public-key path, region, instance sizes, monthly budget and notification email. The AMI is selected from Canonical Ubuntu 24.04 images, and account/partition values for the ECR pull policy are discovered dynamically.

**Validation status:** this branch has been prepared in GitHub but has not been run through Terraform initialization, formatting, validation, or planning in a configured AWS environment. No `terraform apply`, `terraform destroy`, AWS resource creation, or AWS state operation was performed while preparing it. The successful Terraform validation and no-change plan recorded above apply only to the historical configuration before the 9 December 2026 teardown; they must not be presented as validation of this revised branch.
