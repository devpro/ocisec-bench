# Contributing

## Workflow

A change goes through a feature branch and a pull request to `main`.
Writing style and repository conventions are in [AGENTS.md](AGENTS.md).

## Run the pipeline locally

[IstarCI](https://github.com/devpro/istarci) runs the GitHub Actions pipeline in Docker on each commit, and blocks the push of a commit that failed.

```bash
istarci add .
istarci install-hook .
```

## Run the scans

The [Scan](https://github.com/devpro/ocisec-bench/actions/workflows/scan.yml) workflow is started by hand on GitHub, on a virtual machine that is deleted after the job.

IstarCI skips it: its image check pulls every image that a job names into the Docker daemon of the workstation, even when the job has a daemon of its own.

## Add an image

An image is an entry of the matrix in [scan.yml](.github/workflows/scan.yml), pinned by digest.
A vulnerable image is never added as a sample, nor fetched on a workstation: the entry names a public image and its expected CVEs.
