#!/usr/bin/env bash
# saves a local image once, and runs every scanner on that same archive, then on its variants: other formats, a registry, another builder, without starting a container from the image
set -euo pipefail

if [[ $# -lt 2 || $# -gt 3 ]]; then
  echo "Usage: scripts/scan_image.sh <name> <image> [archive built by Buildah]" >&2
  exit 1
fi

name="$1"
image="$2"
buildah="${3:-}"
report="report/${name}"
archive="${report}/image.tar"

mkdir -p "$report"
# removes the output of a previous scan, so that a scanner that fails never shows old findings
rm -f "$report"/{study,trivy,trivy_version,grype}.json "$report"/{trivy,grype}.{tsv,log} "${report}/summary.md"
rm -rf "${report}/formats"
trap 'rm -rf "$archive" "${report}/copy"' EXIT
docker save --output "$archive" "$image"

docker image inspect "$image" | jq \
  --arg date "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  --arg commit "${GITHUB_SHA:-$(git rev-parse HEAD 2>/dev/null || echo unknown)}" \
  --arg image "$image" \
  --arg skopeo "$(skopeo --version 2>/dev/null | awk '{ print $3 }')" \
  '{date: $date, commit: $commit, image: $image, id: .[0].Id, digests: (.[0].RepoDigests // []), skopeo: $skopeo}' > "${report}/study.json"

# scans one copy of the image, or the image that the options of the third argument locate, and keeps the message of a scanner that fails
# the layer cache of Trivy is not used, because it would give the findings of the first format to the next ones
scan_trivy() {
  local source=(--input "$1")
  [[ $# -eq 2 ]] || source=("${@:3}" "$1")
  trivy image --disable-telemetry --no-progress --cache-backend memory --scanners vuln --format json --output "$2/trivy.json" "${source[@]}" 2> "$2/trivy.log" \
    || { cat "$2/trivy.log" >&2; rm -f "$2/trivy.json"; return 1; }
}
scan_grype() {
  grype "$1" --quiet --output json --file "$2/grype.json" 2> "$2/grype.log" \
    || { cat "$2/grype.log" >&2; rm -f "$2/grype.json"; return 1; }
}

# a finding never fails the script, because a finding is a result, but an error of a scanner does, once every scanner has run
failed=0
scan_trivy "$archive" "$report" || { echo "Trivy failed" >&2; failed=1; }
# the report of Trivy does not hold the date of its database, unlike the one of Grype
trivy version --format json > "${report}/trivy_version.json" || failed=1
scan_grype "docker-archive:${archive}" "$report" || { echo "Grype failed" >&2; failed=1; }

# scans the same content in other formats, where a scanner that cannot read one is a result, not a failure
for format in oci-archive oci-dir; do
  output="${report}/formats/${format}"
  mkdir -p "$output"
  copy="${report}/copy"
  rm -rf "$copy"
  # skopeo names the format of a directory "oci", the archive is local, so there is no signature to check
  if ! skopeo --insecure-policy copy --quiet "docker-archive:${archive}" "${format/oci-dir/oci}:${copy}:scan"; then
    echo "Conversion to ${format} failed" >&2
    # leaves the format out of the summary, because no scanner is at fault
    rm -rf "$output"
    failed=1
    continue
  fi
  scan_trivy "$copy" "$output" || echo "Trivy cannot read the ${format} format" >&2
  scan_grype "${format}:${copy}" "$output" || echo "Grype cannot read the ${format} format" >&2
done

# scans the same Dockerfile built by another tool, whose image is read from the archive that this tool wrote
if [[ -n "$buildah" ]]; then
  output="${report}/formats/buildah"
  mkdir -p "$output"
  scan_trivy "$buildah" "$output" || { echo "Trivy failed on the image of Buildah" >&2; failed=1; }
  scan_grype "docker-archive:${buildah}" "$output" || { echo "Grype failed on the image of Buildah" >&2; failed=1; }
fi

# reads a public image again from its registry, without the Docker daemon
# an error is a failure, because the network is a more likely cause than the scanner
if [[ "$image" == *@sha256:* ]]; then
  output="${report}/formats/registry"
  mkdir -p "$output"
  scan_trivy "$image" "$output" --image-src remote || { echo "Trivy failed on the registry" >&2; failed=1; }
  scan_grype "registry:${image}" "$output" || { echo "Grype failed on the registry" >&2; failed=1; }
fi

"$(dirname "$0")/summarize_scan.sh" "$name"
exit "$failed"
