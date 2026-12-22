# Example study

This page shows what a local study looks like, with the figures of one real run.
It illustrates the [methodology](methodology.md), and is neither a ranking nor a reference result.

## Conditions

Item                  | Value
----------------------|----------------------------------------------------------
Date                  | 2026-12-22
Commit                | `14f62f8`
Environment           | Local run with IstarCI, in an isolated Docker daemon
Trivy                 | 0.77.0, database updated on 2026-12-22
Grype                 | 0.124.0, database built on 2026-12-22
Skopeo                | 1.21.0-dev
Settings              | Default detection settings, vulnerabilities only

Image                     | Origin
--------------------------|-------------------------------------------------------------------------------------------------------------------------------------
`alpine-wait`             | Built from [samples/alpine-wait](../samples/alpine-wait/Dockerfile), based on Alpine 3.25.1
`alpine-removed-package`  | Built from [samples/alpine-removed-package](../samples/alpine-removed-package/Dockerfile), same base without `ssl_client`
`alpine-deleted-database` | Built from [samples/alpine-deleted-database](../samples/alpine-deleted-database/Dockerfile), same base without its package database
`alpine-3.14.0`           | `alpine:3.14.0@sha256:adab3844f497ab9171f070d4cae4114b5aec565ac772e2f2579405b78be67c96`
`ubi9-minimal`            | `registry.access.redhat.com/ubi9/ubi-minimal:9.9-1797914194@sha256:86638b0af48c43458a1f8ea850d0847137359b95d0db1615672affd49bf4e88b`
`node-16.13.0`            | `node:16.13.0-alpine3.14@sha256:60ef0bed1dc2ec835cfe3c4226d074fdfaba571fd619c280474cc04e93f0ec5b`

## Results

The figures count distinct CVEs.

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
Trivy reports 2 more: `CVE-2026-18839`, which Red Hat still investigates, and `CVE-2026-155100`, which had no page in the Red Hat security data on the day of the study.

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

**The format does not change the findings, but one scanner cannot read them all.**
A finding is here a CVE in a package, so the figures are higher than the totals in CVEs:

Image                     | Scanner | Docker archive | OCI directory | OCI archive
--------------------------|---------|----------------|---------------|------------
`alpine-wait`             | Trivy   | 12             | Identical     | Not read
`alpine-wait`             | Grype   | 12             | Identical     | Identical
`alpine-removed-package`  | Trivy   | 8              | Identical     | Not read
`alpine-removed-package`  | Grype   | 8              | Identical     | Identical
`alpine-deleted-database` | Trivy   | 0              | Identical     | Not read
`alpine-deleted-database` | Grype   | 3              | Identical     | Identical
`alpine-3.14.0`           | Trivy   | 48             | Identical     | Not read
`alpine-3.14.0`           | Grype   | 145            | Identical     | Identical
`ubi9-minimal`            | Trivy   | 200            | Identical     | Not read
`ubi9-minimal`            | Grype   | 198            | Identical     | Identical
`node-16.13.0`            | Trivy   | 72             | Identical     | Not read
`node-16.13.0`            | Grype   | 263            | Identical     | Identical

Trivy stops with an error on an OCI archive, because it only opens a Docker archive or an OCI directory.
It does not report such an image as free of vulnerabilities.

## Limits

- Six images of two distributions, with npm as the only language content.
- The findings of `ubi9-minimal` are not labelled, so nothing is concluded on its false positives, nor on backported fixes.
- On `node-16.13.0`, only the runtime is labelled: the npm and Alpine packages are not.
- The three formats come from the same Docker archive, so nothing is concluded on the build tool, nor on an image read from a registry.
- The labels cover every reported CVE of the four `alpine-*` images, but start from the reports, so a vulnerability that both scanners miss is not visible.
- The labels of 5 CVEs in BusyBox and zlib rely in part on a reading of the source code.
- The labels of 21 CVEs in Node.js rely on a reading of the source code, without a reproduction of the flaw.
