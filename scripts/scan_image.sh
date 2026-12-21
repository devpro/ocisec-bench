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
trap 'rm -f "$archive"' EXIT
docker save --output "$archive" "$image"

# a finding never fails the script, because a finding is a result, but an error of a scanner does
trivy image --disable-telemetry --no-progress --scanners vuln --format json --output "${report}/trivy.json" --input "$archive"
grype "docker-archive:${archive}" --quiet --output json --file "${report}/grype.json"

jq -r '.Results[]?.Vulnerabilities[]? | [.VulnerabilityID, .Severity] | @tsv' "${report}/trivy.json" | sort -u > "${report}/trivy.tsv"
jq -r '.matches[] | [.vulnerability.id, (.vulnerability.severity | ascii_upcase)] | @tsv' "${report}/grype.json" | sort -u > "${report}/grype.tsv"

version() {
  case "$1" in
    trivy) trivy --version | awk '/^Version:/ { print $2 }' ;;
    grype) grype version | awk '/^Version:/ { print $2 }' ;;
  esac
}

count() { awk -F '\t' -v severity="$2" '$2 == severity' "${report}/$1.tsv" | wc -l; }

{
  echo "## ${name}"
  echo
  echo "Scanner | Version | Critical | High | Medium | Low | Total | Expected found | Missed"
  echo "--------|---------|----------|------|--------|-----|-------|----------------|-------"
  for scanner in trivy grype; do
    ids="$(cut -f 1 "${report}/${scanner}.tsv" | sort -u)"
    found=0
    missed=""
    for expected in "$@"; do
      if grep -qxF "$expected" <<< "$ids"; then
        found=$((found + 1))
      else
        missed+="${expected} "
      fi
    done
    echo "${scanner} | $(version "$scanner") | $(count "$scanner" CRITICAL) | $(count "$scanner" HIGH) | $(count "$scanner" MEDIUM) | $(count "$scanner" LOW)" \
      "| $(grep -c . <<< "$ids" || true) | ${found}/$# | ${missed:-none}"
  done
} | tee "${report}/summary.md"
