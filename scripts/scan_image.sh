#!/usr/bin/env bash
# saves a local image once, and runs every scanner on that same archive, without starting a container from the image
set -euo pipefail

if [[ $# -lt 2 ]]; then
  echo "Usage: scripts/scan_image.sh <name> <image> [<expected CVE>...]" >&2
  exit 1
fi

name="$1"
image="$2"
shift 2
report="report/${name}"
archive="${report}/image.tar"

mkdir -p "$report"
# removes the output of a previous scan, so that a scanner that fails never shows old findings
rm -f "$report"/{study,trivy,trivy_version,grype}.json "$report"/{trivy,grype}.tsv "${report}/summary.md"
trap 'rm -f "$archive"' EXIT
docker save --output "$archive" "$image"

docker image inspect "$image" | jq \
  --arg date "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  --arg commit "${GITHUB_SHA:-$(git rev-parse HEAD 2>/dev/null || echo unknown)}" \
  --arg image "$image" \
  '{date: $date, commit: $commit, image: $image, id: .[0].Id, digests: (.[0].RepoDigests // [])}' > "${report}/study.json"

# a finding never fails the script, because a finding is a result, but an error of a scanner does, once every scanner has run
failed=0
if ! trivy image --disable-telemetry --no-progress --scanners vuln --format json --output "${report}/trivy.json" --input "$archive"; then
  echo "Trivy failed" >&2
  rm -f "${report}/trivy.json"
  failed=1
fi
# the report of Trivy does not hold the date of its database, unlike the one of Grype
trivy version --format json > "${report}/trivy_version.json" || failed=1
if ! grype "docker-archive:${archive}" --quiet --output json --file "${report}/grype.json"; then
  echo "Grype failed" >&2
  rm -f "${report}/grype.json"
  failed=1
fi

"$(dirname "$0")/summarize_scan.sh" "$name" "$@"
exit "$failed"
