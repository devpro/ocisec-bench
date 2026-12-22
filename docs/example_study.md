# Example study

This page shows what a local study looks like, with the figures of one real run.
It illustrates the [methodology](methodology.md), and is neither a ranking nor a reference result.

## Conditions

Item                  | Value
----------------------|----------------------------------------------------------
Date                  | 2026-12-22
Commit                | `80cddf1`
Environment           | Local run with IstarCI, in an isolated Docker daemon
Trivy                 | 0.77.0, database updated on 2026-12-22
Grype                 | 0.124.0, database built on 2026-12-22
Skopeo                | 1.21.0-dev
Buildah               | 1.46.1, in a second run on commit `6f01e29`
Settings              | Default detection settings, vulnerabilities only

Image                     | Origin
--------------------------|-------------------------------------------------------------------------------------------------------------------------------------
`alpine-wait`             | Built from [samples/alpine-wait](../samples/alpine-wait/Dockerfile), based on Alpine 3.25.1
`alpine-removed-package`  | Built from [samples/alpine-removed-package](../samples/alpine-removed-package/Dockerfile), same base without `ssl_client`
`alpine-deleted-database` | Built from [samples/alpine-deleted-database](../samples/alpine-deleted-database/Dockerfile), same base without its package database
`alpine-3.14.0`           | `alpine:3.14.0@sha256:adab3844f497ab9171f070d4cae4114b5aec565ac772e2f2579405b78be67c96`
`ubi9-minimal`            | `registry.access.redhat.com/ubi9/ubi-minimal:9.9-1797914194@sha256:86638b0af48c43458a1f8ea850d0847137359b95d0db1615672affd49bf4e88b`
`node-16.13.0`            | `node:16.13.0-alpine3.14@sha256:60ef0bed1dc2ec835cfe3c4226d074fdfaba571fd619c280474cc04e93f0ec5b`
`debian-12.5`             | `debian:12.5-slim@sha256:67f3931ad8cb1967beec602d8c0506af1e37e8d73c2a0b38b181ec5d8560d395`
`distroless-base`         | `gcr.io/distroless/base-debian12:latest@sha256:fabbf1c0c357a3d42550111351daed089b20a2c954df13ee2fcff60602515e84`
`node-exporter-1.3.1`     | `prom/node-exporter:v1.3.1@sha256:f2269e73124dd0f60a7d19a2ce1264d33d08a985aed0ee6b0b89d0be470592cd`

## Results

The figures count distinct vulnerabilities, most of them CVEs.
On the last three images, some have no known severity, so the columns do not add up to the total.

Image                     | Scanner | Critical | High | Medium | Low | Total
--------------------------|---------|----------|------|--------|-----|------
`alpine-wait`             | Trivy   | 0        | 1    | 2      | 1   | 4
`alpine-wait`             | Grype   | 0        | 3    | 1      | 0   | 4
`alpine-removed-package`  | Trivy   | 0        | 1    | 2      | 1   | 4
`alpine-removed-package`  | Grype   | 0        | 3    | 1      | 0   | 4
`alpine-deleted-database` | Trivy   | 0        | 0    | 0      | 0   | 0
`alpine-deleted-database` | Grype   | 0        | 3    | 0      | 0   | 3
`alpine-3.14.0`           | Trivy   | 3        | 17   | 5      | 0   | 25
`alpine-3.14.0`           | Grype   | 7        | 39   | 24     | 4   | 74
`ubi9-minimal`            | Trivy   | 0        | 4    | 57     | 74  | 135
`ubi9-minimal`            | Grype   | 0        | 4    | 56     | 73  | 133
`node-16.13.0`            | Trivy   | 2        | 45   | 10     | 4   | 61
`node-16.13.0`            | Grype   | 9        | 106  | 69     | 19  | 203
`debian-12.5`             | Trivy   | 6        | 34   | 101    | 59  | 215
`debian-12.5`             | Grype   | 10       | 56   | 76     | 16  | 195
`distroless-base`         | Trivy   | 0        | 3    | 32     | 19  | 58
`distroless-base`         | Grype   | 2        | 14   | 21     | 9   | 54
`node-exporter-1.3.1`     | Trivy   | 5        | 90   | 82     | 6   | 185
`node-exporter-1.3.1`     | Grype   | 8        | 65   | 44     | 4   | 121

The reports of `alpine-3.14.0` are compared with its [ground truth](../ground_truth/alpine-3.14.0.json), written from the reports of an earlier scan:

Scanner | True positives | Misses | False positives | Undetermined | Unlabelled
--------|----------------|--------|-----------------|--------------|-----------
Trivy   | 24             | 44     | 1               | 0            | 0
Grype   | 68             | 0      | 5               | 1            | 0

Later Alpine packages fix the CVEs that both scanners report, for example:

CVE            | Package                      | Installed | Fixed
---------------|------------------------------|-----------|------------
CVE-2021-3711  | `libcrypto1.1`, `libssl1.1`  | 1.1.1k-r0 | 1.1.1l-r0
CVE-2021-36159 | `apk-tools`                  | 2.12.5-r1 | 2.12.6-r0
CVE-2022-28391 | `busybox`, `ssl_client`      | 1.33.1-r2 | 1.33.1-r7
CVE-2022-37434 | `zlib`                       | 1.2.11-r3 | 1.2.12-r2

## Reading

**The Alpine advisories do not separate the scanners, the overlap does.**
On `alpine-3.14.0`, both scanners report the same 25 CVEs from the Alpine advisories, and Grype reports 49 more.

**An agreement is not a proof.**
Of these 25 CVEs, 24 are true positives and 1 is a false positive for both scanners.
Alpine lists a fix for `CVE-2022-2097`, but OpenSSL limits it to 32-bit x86 platforms, and the image is built for amd64.

**The gap comes from the data source.**
The 49 additional CVEs all come from the NVD, matched on the name and version of the software rather than on an Alpine advisory.
Trivy warns that this Alpine version is no longer supported and that its detection may be insufficient.

**Most of the gap is real.**
The ground truth labels the 49 additional CVEs, from the advisories and the source code of each project:

Label          | CVEs | Reason
---------------|------|--------------------------------------------------------------------------------------------
True positive  | 44   | The installed version is affected
False positive | 4    | Two concern another platform, two concern features that Alpine does not build
Undetermined   | 1    | `CVE-2026-40200` depends on the virtual memory of the host

On this unsupported distribution, Trivy misses 44 vulnerabilities that Grype reports, and Grype adds 4 wrong findings.
An affected version is not always exploitable: many of these vulnerabilities need an uncommon use of the library.

**On a supported distribution, the scanners almost agree.**
On `ubi9-minimal`, both scanners rely on the data of Red Hat, and report the same 133 CVEs with the same severities.
Neither lists a fixed version for any of them, since the image is recent.
The [ground truth](../ground_truth/ubi9-minimal.json), written from the security data of Red Hat, confirms all 133.
Trivy reports 2 more, both undetermined: `CVE-2026-18839`, which Red Hat still investigates, and `CVE-2026-155100`, which had no page in the Red Hat security data on the day of the study.

**On Debian, the identifiers explain the gap.**
Both scanners rely on the security tracker of Debian, which is also the source of the labels:

Image             | Scanner | True positives | Misses | False positives | Undetermined
------------------|---------|----------------|--------|-----------------|-------------
`debian-12.5`     | Trivy   | 169            | 0      | 5               | 41
`debian-12.5`     | Grype   | 158            | 11     | 1               | 36
`distroless-base` | Trivy   | 46             | 0      | 3               | 9
`distroless-base` | Grype   | 46             | 0      | 0               | 8

The 11 misses of Grype have no CVE yet: Debian tracks them under a temporary identifier, with a GitHub advisory of xz or libseccomp.
Trivy reports 3 updates of the time zone data as vulnerabilities on each image, because Debian publishes them as security advisories.
On `debian-12.5`, both scanners report `CVE-2026-3184` in util-linux, and Trivy also reports `CVE-2023-45853` in zlib, whereas Debian does not build the vulnerable part of either.
Most of the undetermined findings have the state "unimportant" in the tracker.

**Reduced package metadata is enough.**
The distroless image has no shell and no package manager, but keeps one metadata file for each of its 7 packages, and both scanners read them.
Neither reports `CVE-2026-120664` in OpenSSL, which was published on the day of the study, after both databases were built.
It is therefore not counted as a miss.

**The runtime separates the scanners, the language packages do not.**
On `node-16.13.0`, the content and the data source explain the gap:

Content                                 | Trivy | Grype
----------------------------------------|-------|------
npm packages                            | 50    | 50
Alpine packages, from Alpine advisories | 11    | 11
Alpine packages, from the NVD           | 0     | 49
Node.js runtime, from the NVD           | 0     | 94

Both scanners report the same 50 CVEs in the npm packages.
Node.js is not installed as an Alpine package: Trivy reports nothing for it, and Grype recognizes the program.
One CVE that Grype takes from the NVD is also in another row, so its rows add up to 204 for 203 distinct CVEs.

**On a Go program, most of the gap is code that the program does not hold.**
On `node-exporter-1.3.1`, both scanners read the vulnerability database of Go, and Trivy reports 84 vulnerabilities more than Grype.
The [ground truth](../ground_truth/node-exporter-1.3.1.json) relies on the functions listed in the program:

Scanner | True positives | Misses | False positives | Undetermined
--------|----------------|--------|-----------------|-------------
Trivy   | 96             | 1      | 88              | 1
Grype   | 96             | 1      | 5               | 20

Trivy only compares the version of each module, whereas Grype also looks for the vulnerable functions in the program.
Of the 88 false positives of Trivy, 76 concern functions that the program does not hold, such as the SSH and OpenPGP ones of `golang.org/x/crypto`, and 12 concern another platform.
The 5 false positives of Grype are limited to Windows.

Each scanner misses one vulnerability that the other reports:

- `CVE-2023-44487`, missed by Trivy, is in the GitHub advisories for `golang.org/x/net`, not in the Go database.
- `CVE-2022-24921`, missed by Grype, concerns `regexp.Compile`, which the program holds: the Go database writes this function in an unusual form, a likely reason for the miss.

Of the 20 undetermined findings of Grype, 19 are in BusyBox, which it recognizes without a package database, and which Trivy does not report.

**On the runtime, one scanner misses everything and the other adds noise.**
The [ground truth](../ground_truth/node-16.13.0.json) labels the 94 CVEs of the Node.js runtime, and was also written from the reports of an earlier scan:

Label          | CVEs | Reason
---------------|------|---------------------------------------------------------------------------------------
True positive  | 44   | 23 are in a version range of a maintainer, 21 have the flaw in the source of 16.13.0
False positive | 20   | 18 concern something that 16.13.0 does not have, 2 concern Windows only
Undetermined   | 30   | 29 postdate the support of Node.js 16, and 1 has contradictory sources

Trivy misses the 44 true positives, and Grype reports all 94 CVEs, wrong ones included.

**A same finding can have two severities.**
On `alpine-wait`, both scanners report the same 4 CVEs, but only one has the same severity in both reports.
A pipeline that blocks on high severities would therefore react to 1 CVE with Trivy, and to 3 with Grype.

**A package removed in a later layer is no longer reported.**
On `alpine-removed-package`, the 4 findings of `ssl_client` disappear with both scanners, and the 8 others stay.
The removed files remain in the first layer, but neither scanner counts them.

**Without the package database, a vulnerable image can look clean.**
On `alpine-deleted-database`, BusyBox and its 4 CVEs are still there, according to the [ground truth](../ground_truth/alpine-deleted-database.json) written from the Alpine advisories:

Scanner | True positives | Misses | False positives
--------|----------------|--------|----------------
Trivy   | 0              | 4      | 0
Grype   | 2              | 2      | 1

Trivy reports nothing and ends without an error.
It warns in its log that no package is detected, but its JSON report only shows an Alpine system without vulnerability.
Grype recognizes the BusyBox program, but only its version `1.38.0`, not the Alpine revision `r9`, so it relies on the NVD:

CVE             | Fixed by Alpine in | Label          | Grype
----------------|--------------------|----------------|------------------------------------------------
CVE-2026-38753  | 1.38.0-r10         | True positive  | Reported
CVE-2026-38755  | 1.38.0-r13         | True positive  | Reported
CVE-2025-60876  | 1.38.0-r11         | True positive  | Missed, the NVD stops at version 1.37.0
CVE-2026-124747 | 1.38.0-r12         | True positive  | Missed, the NVD lists no affected version yet
CVE-2026-38754  | 1.38.0-r2          | False positive | Reported, the NVD does not know the Alpine fix

With the database, on `alpine-wait` and `alpine-removed-package`, both scanners report the 4 true positives and nothing else.

**The build tool does not change the findings.**
Each of the three samples was built with BuildKit and with Buildah, from the same Dockerfile.
The two images have different identifiers, and each scanner reports exactly the same findings on both.

**The format does not change the findings, but one scanner cannot read them all.**
A finding is here a CVE in a package, so the figures are higher than the totals in CVEs:

Image                     | Scanner | Docker archive | OCI directory | OCI archive | Registry
--------------------------|---------|----------------|---------------|-------------|----------
`alpine-wait`             | Trivy   | 12             | Identical     | Not read    | Not applicable
`alpine-wait`             | Grype   | 12             | Identical     | Identical   | Not applicable
`alpine-removed-package`  | Trivy   | 8              | Identical     | Not read    | Not applicable
`alpine-removed-package`  | Grype   | 8              | Identical     | Identical   | Not applicable
`alpine-deleted-database` | Trivy   | 0              | Identical     | Not read    | Not applicable
`alpine-deleted-database` | Grype   | 3              | Identical     | Identical   | Not applicable
`alpine-3.14.0`           | Trivy   | 48             | Identical     | Not read    | Identical
`alpine-3.14.0`           | Grype   | 145            | Identical     | Identical   | Identical
`ubi9-minimal`            | Trivy   | 200            | Identical     | Not read    | Identical
`ubi9-minimal`            | Grype   | 198            | Identical     | Identical   | Identical
`node-16.13.0`            | Trivy   | 72             | Identical     | Not read    | Identical
`node-16.13.0`            | Grype   | 263            | Identical     | Identical   | Identical
`debian-12.5`             | Trivy   | 366            | Identical     | Not read    | Identical
`debian-12.5`             | Grype   | 345            | Identical     | Identical   | Identical
`distroless-base`         | Trivy   | 58             | Identical     | Not read    | Identical
`distroless-base`         | Grype   | 54             | Identical     | Identical   | Identical
`node-exporter-1.3.1`     | Trivy   | 202            | Identical     | Not read    | Identical
`node-exporter-1.3.1`     | Grype   | 130            | Identical     | Identical   | Identical

Trivy stops with an error on an OCI archive, because it only opens a Docker archive or an OCI directory.
It does not report such an image as free of vulnerabilities.
The samples are not published, so they are not read from a registry.

## Limits

- Nine images of three distribution families, with npm and Go as the only language content.
- On Debian and Red Hat, the scanners read the same data as the labels, so a mistake of the distribution would not be visible.
- On `node-16.13.0`, only the runtime is labelled: the npm and Alpine packages are not.
- The build tools are compared on three small samples of one base image only.
- The labels cover every reported vulnerability of the images other than `node-16.13.0`, but start from the reports, so a vulnerability that both scanners miss is not visible.
- The labels of `node-exporter-1.3.1` were written after the scan, and a function that the program holds is not always called.
- The labels of 5 CVEs in BusyBox and zlib rely in part on a reading of the source code.
- The labels of 21 CVEs in Node.js rely on a reading of the source code, without a reproduction of the flaw.
