# GitLab

## Role

GitHub hosts the code, lints it and runs the scanners that need no credentials.
GitLab covers self-hosted setups, starting with the Wiz CLI.
This scan needs a privileged container with its own Docker daemon and the credentials of the scanner, which the self-hosted runner and the protected variables of GitLab provide.

## Runner

The jobs with the `gke` tag run on a self-hosted GitLab Runner, installed in a Google Kubernetes Engine (GKE) cluster with the Kubernetes executor.
Without a runner online for this tag, the jobs stay pending.
Runner status can be checked in [Devpro Labs / Runners](https://gitlab.com/groups/devpro-labs/-/runners).

## Variables

Variables are defined in [Devpro Labs / CI/CD Settings](https://gitlab.com/groups/devpro-labs/-/settings/ci_cd#ci-variables).

Key                 | Content
--------------------|----------------------------------
`WIZ_CLIENT_ID`     | Wiz Service Account Client ID
`WIZ_CLIENT_SECRET` | Wiz Service Account Client Secret

> [!IMPORTANT]
> Protected variables are only available to pipelines that run on protected branches.

## Branch rules

Protected branches are defined in [Devpro Labs / Benchmark / OCI Security Bench / Repository settings](https://gitlab.com/devpro-labs/benchmark/ocisec-bench/-/settings/repository#branch-rules).
