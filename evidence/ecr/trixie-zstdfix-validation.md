# Trixie zstd-Fixed Candidate — Validation Evidence

## Purpose and scope

This report documents a separate, test-only Debian Trixie runtime image
candidate for RT Helpdesk.

The candidate was built from the documented source snapshot with a
single Debian package update: `libzstd1`. It was functionally tested,
published under a new ECR tag, and scanned by Amazon ECR.

**This candidate was not deployed.** The existing deployed application,
its image, Kubernetes resources, Terraform state, and running services
were not changed as part of this validation.

## Source association

| Field | Value |
|---|---|
| Source commit | `9bd16a620b742f2cb52bb1fc3b33f85fea0d288a` |
| Commit subject | `fix: publish Kubernetes release script` |
| Commit timestamp | `2026-11-24T22:57:37+02:00` |
| Build source | Temporary `git archive` snapshot on CI host |
| Source snapshot | `/tmp/rt-helpdesk-trixie-9bd16a620b742f2cb52bb1fc3b33f85fea0d288a` |

The temporary snapshot's Dockerfile was modified only on the CI host.
No project source file or Git commit was changed for this candidate.

The only package change in the temporary Docker build was:

- Previous `libzstd1`: `1.5.7+dfsg-1`
- Installed `libzstd1`: `1.5.7+dfsg-1+deb13u1`
- APT transaction: 1 package upgraded, 0 newly installed, 0 removed.

Python application dependencies were not changed.

## ECR image publication

| Field | Value |
|---|---|
| AWS account | `391924456595` |
| Region | `il-central-1` |
| Repository | `rt-helpdesk` |
| Image tag | `trixie-zstdfix-test-9bd16a6` |
| ECR image digest | `sha256:3be4d8228c9ec4fe607706e28a68abdbb1de2ffe5f9f55e759beb264b85e65af` |
| Push timestamp | `2026-11-25T02:27:11.338000+02:00` |

The ECR push completed successfully. The reported ECR digest matched
the local runtime image ID.

The existing `trixie-test-9bd16a6` tag was not overwritten. The
previously deployed Bookworm image was not changed.

## Functional validation

The candidate was tested using an isolated PostgreSQL container and
a disposable Docker network.

| Check | Result |
|---|---|
| `libzstd1` version in test and runtime images | `1.5.7+dfsg-1+deb13u1` |
| Database schema initialization | Passed |
| Existing pytest suite | 36 passed, 0 failed |
| Runtime startup | Passed |
| `/healthz` endpoint | Returned `{"status":"ok"}` |
| `/version` endpoint | Returned version `trixie-zstdfix-9bd16a6` |
| Runtime user | `10001:10001` |

The application health endpoint was queried successfully. The Docker
health status was inspected immediately after startup and still showed
`starting`; this was not recorded as a completed Docker health check.

The disposable application and database containers and their test
network were removed by the test cleanup procedure.

## Amazon ECR vulnerability scan

ECR reported that the scan completed successfully at
`2026-11-25T02:27:20+02:00`.

| Severity | Finding count |
|---|---:|
| Critical | 0 |
| High | 9 |
| Medium | 5 |
| Low | 0 |
| Undefined | 1 |
| **Total** | **15** |

### Remaining findings

The nine High findings were reported against OpenSSL
`3.5.9-1~deb13u1`:

- CVE-2026-88823
- CVE-2026-95691
- CVE-2026-84786
- CVE-2026-107496
- CVE-2026-107494
- CVE-2026-107493
- CVE-2026-95692
- CVE-2026-121482
- CVE-2026-124709

The five Medium findings were:

- CVE-2026-95690 — OpenSSL
- CVE-2026-88822 — OpenSSL
- CVE-2026-121481 — OpenSSL
- CVE-2026-35190 — OpenSSL
- CVE-2026-91094 — dpkg `1.22.22`

The one Undefined finding was CVE-2026-84785, reported against
OpenSSL `3.5.9-1~deb13u1`.

### Comparison with the original Trixie test candidate

| Severity | Original Trixie candidate | zstd-fixed candidate |
|---|---:|---:|
| Critical | 0 | 0 |
| High | 9 | 9 |
| Medium | 5 | 5 |
| Low | 0 | 0 |
| Undefined | 2 | 1 |
| **Total** | **16** | **15** |

The previous `libzstd1` finding, CVE-2026-124851, no longer appeared
in the new scan. The remaining finding counts were otherwise
unchanged.

## OpenSSL and dpkg investigation

A read-only source inspection searched the application and test
directories for the specialized OpenSSL APIs and features identified
in the scanner descriptions. No matching references were found.

The declared Python requirements did not include `cryptography` or
`pyOpenSSL`. The runtime reported:

- Python `3.12.16`
- OpenSSL `3.5.9`

This source inspection does not prove that the OpenSSL findings are
unexploitable. Python's standard library and native dependencies can
use OpenSSL without explicit application-level API calls.

The candidate image's APT policy showed only its installed package
versions. It had no configured repository package indexes available
to `apt-cache` during the inspection. Therefore, that result alone
does not establish whether a newer package is available from current
Debian repositories.

A separate Debian security tracker review found no suitable newer
Trixie OpenSSL fix for the listed findings at the time of review.
The Trixie security-suite OpenSSL version shown in that review was
older than the candidate's installed version and was not a suitable
downgrade target.

For dpkg CVE-2026-91094, the tracker review identified the Trixie
issue as minor and marked it `<no-dsa>`; the fixed version was listed
in Debian unstable rather than Trixie.

These findings remain documented risks and should be monitored for
future Debian security updates.

## Evidence limitations

This report establishes the results of the recorded build, tests,
runtime checks, ECR publication, and ECR scan.

It does not establish that:

- The candidate is free of vulnerabilities.
- Every OpenSSL finding is exploitable through RT Helpdesk.
- The candidate has been deployed or is serving users.
- A live update to the deployed application has occurred.
- The candidate has been approved as the final production image.
- A fresh live APT repository update was performed during this review.

## Current disposition

**Preserve as a validated, test-only Trixie candidate.**

- Keep the zstd security update.
- Do not downgrade OpenSSL to an older package version merely to
  influence scanner results.
- Monitor Debian security advisories for OpenSSL and dpkg.
- Do not deploy this candidate on the basis of scan-count improvement
  alone.
- Preserve the existing deployed image and application state.

No deployment, Terraform operation, Git history change, or running
application change is part of this evidence record.
