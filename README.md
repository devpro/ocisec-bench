# OCI-Sec Bench

[![CI](https://github.com/devpro/ocisec-bench/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/devpro/ocisec-bench/actions/workflows/ci.yml)
[![GitLab Pipeline Status](https://gitlab.com/devpro-labs/benchmark/ocisec-bench/badges/main/pipeline.svg)](https://gitlab.com/devpro-labs/benchmark/ocisec-bench/-/pipelines)

**What does a container image scanner really find, and does it keep working outside the vendor's happy path?**

OCI-Sec Bench is a method and a set of test images to compare container image scanners, on a workstation.
It provides:

- **A methodology**: what is tested, how a finding is judged, and what a study must record
- **The content to test**: small images pinned by digest, with known vulnerabilities
- **A local run**: one command that scans every image with every available scanner
- **An example study**: the results of one local run, and how to read them

It is not a ranking of scanners, and does not publish up to date results: these depend on the day, the versions and the databases, so each study produces its own.

## Documentation

Page                                   | Content
---------------------------------------|------------------------------------------------------
[Methodology](docs/methodology.md)     | Questions, scope, protocol, ground truth, test content
[Example study](docs/example_study.md) | Trivy and Grype on two Alpine images
[Contributing](CONTRIBUTING.md)        | Local run of the scans, addition of an image

## Safety

The repository holds no vulnerable sample: a vulnerable image is a public one, fetched into a Docker daemon that is deleted after the scan, and never started.

## Status

The project is at an early stage: detection is covered on Alpine only, and the comparison of OCI layers is planned.

Scanner                  | Where                        | Status
-------------------------|------------------------------|--------------------------------------------------
Trivy                    | Local                        | Runs in the scan
Grype                    | Local                        | Runs in the scan
Wiz CLI                  | [GitLab](docs/gitlab.md)     | Runs in the pipeline, needs the self-hosted runner
[Sysdig](docs/sysdig.md) | Local                        | Installation documented, scan planned

## Open-source project

[MIT](LICENSE) licensed.

Contributions are welcome!
See [CONTRIBUTING.md](CONTRIBUTING.md).
