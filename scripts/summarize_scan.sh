#!/usr/bin/env bash
# summarizes the reports that scan_image.sh saved, without scanning again
set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "Usage: scripts/summarize_scan.sh <name> [<expected CVE>...]" >&2
  exit 1
fi

name="$1"
shift
report="report/${name}"
scanners=(trivy grype)

if [[ ! -d "$report" ]]; then
  echo "No report in ${report}" >&2
  exit 1
fi

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

# one line per finding: vulnerability, severity, package, installed version, data source
if [[ -s "${report}/trivy.json" ]]; then
  jq -r '.Results[]?.Vulnerabilities[]?
    | [.VulnerabilityID, .Severity, .PkgName, .InstalledVersion, (.DataSource.ID // "unknown")] | @tsv' \
    "${report}/trivy.json" | sort -u > "${report}/trivy.tsv"
fi
# Grype can name a vulnerability by its GHSA identifier, which is replaced by the related CVE when there is one
if [[ -s "${report}/grype.json" ]]; then
  jq -r '.matches[]
    | (if .vulnerability.id | startswith("CVE-") then .vulnerability.id
       else ([.relatedVulnerabilities[]?.id | select(startswith("CVE-"))][0] // .vulnerability.id) end) as $id
    | [$id, (.vulnerability.severity | ascii_upcase), .artifact.name, .artifact.version, .vulnerability.namespace] | @tsv' \
    "${report}/grype.json" | sort -u > "${report}/grype.tsv"
fi

scanned() { [[ -s "${report}/$1.json" ]]; }

version() {
  case "$1" in
    trivy) jq -r '.Trivy.Version // "unknown"' "${report}/trivy.json" ;;
    grype) jq -r '.descriptor.version // "unknown"' "${report}/grype.json" ;;
  esac
}

database() {
  case "$1" in
    trivy)
      if [[ -s "${report}/trivy_version.json" ]]; then
        jq -r '.VulnerabilityDB.UpdatedAt // "not recorded"' "${report}/trivy_version.json"
      else
        echo "not recorded"
      fi
      ;;
    grype) jq -r '.descriptor.db.status.built // "not recorded"' "${report}/grype.json" ;;
  esac
}

# keeps the highest severity of each vulnerability, so that the columns add up to the total
severities() {
  awk -F '\t' '
    BEGIN { rank["CRITICAL"] = 4; rank["HIGH"] = 3; rank["MEDIUM"] = 2; rank["LOW"] = 1 }
    { value = rank[$2] + 0; if (!($1 in top) || value > top[$1]) top[$1] = value }
    END { for (id in top) count[top[id]]++; printf "%d | %d | %d | %d | %d | %d\n", count[4], count[3], count[2], count[1], count[0], length(top) }
  ' "${report}/$1.tsv"
}

completed=()
for scanner in "${scanners[@]}"; do
  if scanned "$scanner"; then
    completed+=("$scanner")
    cut -f 1 "${report}/${scanner}.tsv" | sort -u > "${work}/${scanner}.ids"
  fi
done

# vulnerabilities that no other scanner reports
for scanner in "${completed[@]}"; do
  : > "${work}/others"
  for other in "${completed[@]}"; do
    [[ "$other" == "$scanner" ]] || cat "${work}/${other}.ids" >> "${work}/others"
  done
  sort -u "${work}/others" | comm -23 "${work}/${scanner}.ids" - > "${work}/${scanner}.only"
done

{
  echo "## ${name}"
  echo
  if [[ -s "${report}/study.json" ]]; then
    jq -r '"- Date: \(.date)", "- Commit: `\(.commit)`", "- Image: `\(.image)`", "- Image ID: `\(.id)`", (.digests[] | "- Digest: `\(.)`")' "${report}/study.json"
    echo
  fi
  echo "Scanner | Version | Database | Critical | High | Medium | Low | Other | Total | Expected found | Missed"
  echo "--------|---------|----------|----------|------|--------|-----|-------|-------|----------------|-------"
  for scanner in "${scanners[@]}"; do
    if ! scanned "$scanner"; then
      echo "${scanner} | error | - | - | - | - | - | - | - | - | -"
      continue
    fi
    found=0
    missed=""
    for expected in "$@"; do
      if grep -qxF "$expected" "${work}/${scanner}.ids"; then
        found=$((found + 1))
      else
        missed+="${expected} "
      fi
    done
    echo "${scanner} | $(version "$scanner") | $(database "$scanner") | $(severities "$scanner") | ${found}/$# | ${missed:-none}"
  done
  echo
  if [[ ${#completed[@]} -lt 2 ]]; then
    echo "The overlap needs the reports of two scanners."
  else
    shared="$(cat "${work}"/*.ids | sort | uniq -c | awk -v scanners="${#completed[@]}" '$1 == scanners' | wc -l)"
    echo "Vulnerabilities that every scanner reports: ${shared}"
    echo
    echo "Scanner | Data source | Vulnerabilities | Reported by this scanner only"
    echo "--------|-------------|-----------------|------------------------------"
    for scanner in "${completed[@]}"; do
      awk -F '\t' -v scanner="$scanner" '
        FILENAME == ARGV[1] { only[$1] = 1; next }
        !(($5, $1) in seen) { seen[$5, $1] = 1; total[$5]++; if ($1 in only) alone[$5]++ }
        END { for (source in total) printf "%s | %s | %d | %d\n", scanner, source, total[source], alone[source] }
      ' "${work}/${scanner}.only" "${report}/${scanner}.tsv" | sort
    done
  fi
} | tee "${report}/summary.md"
