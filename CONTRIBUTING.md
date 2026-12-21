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

## Run the scans locally

A run fetches the third-party images of the matrix, so it is always a deliberate choice.

```bash
istarci run --workflow scan.yml
istarci wait
istarci logs --summary
```

IstarCI runs the last commit, and gives the scan a rootless Docker daemon of its own, which is deleted with the job.
The images never reach the Docker daemon of the workstation.

## Add an image

An image is an entry of the matrix in [scan.yml](.github/workflows/scan.yml), pinned by digest.
A vulnerable image is never added as a sample, nor fetched with the Docker daemon of a workstation: the entry names a public image and its expected CVEs.
