# Methodology

This page defines what is tested, how a finding is judged, and what a study must record.
Items marked as planned are not implemented yet.

## Questions

1. **Detection**: which known vulnerabilities does a scanner report, which ones does it miss, and which findings are wrong?
2. **OCI layers**: do the findings change when a later layer removes content, or when the same content is built by another tool or saved in another format?
3. **Self-hosted setups**: what does a scanner need to run, such as a Docker daemon, privileges, credentials or network access?

## Scope

The benchmark covers known vulnerabilities in operating system packages and language packages.
Secrets, misconfigurations, malware and runtime detection are out of scope.

## Protocol

1. An image is pinned by digest, so that its content never changes between two studies.
2. It is saved once as an archive, and never started.
3. Each scanner reads that same archive with its default detection settings.
4. Skopeo converts the archive to an OCI archive and to an OCI directory, and each scanner reads both copies.
5. A public image is also read again from its registry, without the Docker daemon.
6. A sample is also built with Buildah, by a separate workflow, and each scanner reads both images.
7. The raw JSON report of each scanner is kept, so that every figure can be traced back to a finding.

A finding is a result and never fails a scan, whereas an error of a scanner on the first archive does.
A format that a scanner cannot read is a result too.
The layer cache of Trivy is disabled, because it would give the findings of the first format to the next ones.

## Ground truth

A finding is identified by its vulnerability, its package and the installed version.
The aliases of a vulnerability, such as a CVE and a GHSA identifier, count as one.

Label          | Meaning
---------------|--------------------------------------------------------------------------------------------
True positive  | The installed version is affected, according to a cited source
False positive | The installed version is not affected, for example because the distribution backported the fix
Undetermined   | No source settles the question yet
Miss           | A true positive that a scanner does not report

The source is the advisory of the distribution or of the package maintainer.
A version range that covers every unsupported version by default is not a proof, because it can include versions without the affected feature.
Without an advisory that settles the question, the source code of the installed version can, and the reason of the label says so.
The agreement of several scanners is not a proof, because they often read the same data.
The state "unimportant" of Debian is undetermined, because it covers both a package that is not affected and an issue without impact in practice.
A Go module is affected when the program holds one of the vulnerable functions, because the compiler leaves out the code that is not used.
The scan lists the functions of the program for this purpose, which does not prove that a function is called.
An undetermined finding is counted apart, never for or against a scanner.
A package takes the label of its source package, because advisories are written at that level: `ssl_client` takes the label of `busybox`.
Without a package database, the version that the program itself gives is accepted in addition to the one of the package: `1.38.0` for `1.38.0-r9`.

The labels of an image are in [ground_truth](../ground_truth), in one JSON file per image, with a source and a reason for each finding.
The scan summary matches each report with this file, by vulnerability or alias, package and version.
A vulnerability counts once, and is reported when at least one of its labelled packages is.
A reported vulnerability without a label is counted as unlabelled.

## Comparison

A total alone ranks nothing: a higher count can mean better detection or more noise.
A study compares:

- **Labels**: the true positives, the misses and the false positives of each scanner, according to the ground truth
- **Overlap**: the findings that scanners share, and those that only one reports
- **Data source**: the database behind each finding, such as a distribution advisory or the National Vulnerability Database (NVD)
- **Severity**: the differences on a same vulnerability, since each scanner chooses its own source
- **Variant**: the findings that change with the format of the image, its registry or its build tool, by vulnerability, severity, package, version and data source

## Content to test

Content                                                               | Purpose                                          | Status
----------------------------------------------------------------------|--------------------------------------------------|----------
Up to date Alpine image                                               | Reference with few findings                      | Available
Old Alpine image, no longer supported                                 | Known vulnerabilities, end of life distribution  | Available
Debian or Ubuntu image                                                | Another package database                         | Available
Image of the Red Hat family                                           | Backported fixes                                 | Available
Distroless image                                                      | Reduced package metadata                         | Available
npm content                                                           | Language packages                                | Available
Go content                                                            | Language packages, listed in the program itself  | Available
Python and Java content                                               | Language packages                                | Planned
Software installed without a package manager                          | Detection without package metadata               | Available
Deleted package database, or package removed in a later layer         | Reading of the layers                            | Available
Same content from several builders (BuildKit, Buildah)                | Influence of the build tool                      | Available
Same image as a Docker archive, an OCI archive and an OCI directory   | Influence of the format                          | Available
Same image read from a registry                                       | Influence of the format                          | Available

## Study record

Vulnerability databases change every day, so a result is only valid with its conditions.
A study states:

- The date, and the commit of this repository
- The digest of each image
- The version of each scanner and of Skopeo, and the date of each vulnerability database
- The settings that differ from the default ones
- The limits of its conclusions

The [example study](example_study.md) applies this method.
