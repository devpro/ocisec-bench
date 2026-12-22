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

A study runs locally, with IstarCI, on a committed version:

```bash
istarci run --workflow scan.yml            # every image
istarci run --workflow scan_builders.yml   # each sample, built with BuildKit and with Buildah
```

The reports are kept for 14 days in `~/.istarci/artifacts/<run>/<job>/`: a summary, and the raw JSON of each scanner.
The [methodology](docs/methodology.md) lists what to record with them, and the [example study](docs/example_study.md) shows the expected result.

The scan images stay in a rootless Docker daemon that belongs to the job and is deleted with it, and `istarci:images` lists them as "not scanned, isolated".
This needs `runner.isolatedDocker` in [.istarci.yml](.istarci.yml), and the repository listed under `checks.images.untrusted` in `~/.istarci/config.yml`.
Without that second entry, the image check pulls the scan images into the Docker daemon of the workstation.
The main barrier is the user namespace of the kernel, which is enough for old public images that are fetched and never started, not for hostile ones.

## Add an image

An image is an entry of the matrix in [scan.yml](.github/workflows/scan.yml), pinned by digest.
A vulnerable image is never added as a sample, nor fetched into the Docker daemon of a workstation: the entry names a public image.
A sample is also an entry of the matrix in [scan_builders.yml](.github/workflows/scan_builders.yml), and copies no file, because Buildah gets an empty context.
Its known vulnerabilities go in `ground_truth/<name>.json`, where `<name>` is the one of the matrix entry.
The [methodology](docs/methodology.md#content-to-test) lists the planned content.
