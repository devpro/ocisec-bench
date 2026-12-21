# OCI-Sec Bench

[![CI](https://github.com/devpro/ocisec-bench/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/devpro/ocisec-bench/actions/workflows/ci.yml)
[![Scan](https://github.com/devpro/ocisec-bench/actions/workflows/scan.yml/badge.svg?branch=main)](https://github.com/devpro/ocisec-bench/actions/workflows/scan.yml)
[![GitLab Pipeline Status](https://gitlab.com/devpro-labs/benchmark/ocisec-bench/badges/main/pipeline.svg)](https://gitlab.com/devpro-labs/benchmark/ocisec-bench/-/pipelines)

**What does a container image scanner really find, and does it keep working outside the vendor's happy path?**

OCI-Sec Bench runs container image scanners against the same small, pinned images, in real CI pipelines.
It compares:

- **Detection**: what each scanner reports, and misses, on an image with known content
- **OCI layers**: how each scanner reads an image depending on the tool that built it and the format it was saved in
- **Self-hosted setups**: what each scanner needs to run, such as a Docker daemon, privileges or network access

## How it works

1. An image is built from [samples](samples), or fetched from a public registry, and always pinned by digest.
2. It is saved once as an archive, and never started.
3. Every scanner reads that same archive, and the summary counts the findings and lists the expected CVEs that a scanner missed.

The repository holds no vulnerable sample: a vulnerable image is a public one, fetched only in an isolated environment that is deleted after the scan.

Results are in the summary of each [Scan](https://github.com/devpro/ocisec-bench/actions/workflows/scan.yml) run, which is always started by hand.
The same workflow runs locally with [IstarCI](CONTRIBUTING.md#run-the-scans-locally).

## Status

The project is at an early stage.

Scanner                  | Where                        | Status
-------------------------|------------------------------|--------------------------------------------------
Trivy                    | GitHub                       | Runs in the pipeline
Grype                    | GitHub                       | Runs in the pipeline
Wiz CLI                  | [GitLab](docs/gitlab.md)     | Runs in the pipeline, needs the self-hosted runner
[Sysdig](docs/sysdig.md) | None                         | Installation documented

## Open-source project

[MIT](LICENSE) licensed.

Contributions are welcome!
See [CONTRIBUTING.md](CONTRIBUTING.md).
