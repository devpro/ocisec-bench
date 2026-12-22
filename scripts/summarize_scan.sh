#!/usr/bin/env bash
# summarizes the reports that scan_image.sh saved, without scanning again, and compares them with the ground truth of the image
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "Usage: scripts/summarize_scan.sh <name>" >&2
  exit 1
fi

name="$1"
report="report/${name}"
truth="$(dirname "$0")/../ground_truth/${name}.json"
scanners=(trivy grype)

if [[ ! -d "$report" ]]; then
  echo "No report in ${report}" >&2
  exit 1
fi

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

# one line per finding: vulnerability, severity, package, installed version, data source
# Grype can name a vulnerability by its GHSA identifier, which is replaced by the related CVE when there is one
extract() {
  if [[ -s "$1/trivy.json" ]]; then
    jq -r '.Results[]?.Vulnerabilities[]?
      | [.VulnerabilityID, .Severity, .PkgName, .InstalledVersion, (.DataSource.ID // "unknown")] | @tsv' \
      "$1/trivy.json" | sort -u > "$1/trivy.tsv"
  fi
  if [[ -s "$1/grype.json" ]]; then
    jq -r '.matches[]
      | (if .vulnerability.id | startswith("CVE-") then .vulnerability.id
         else ([.relatedVulnerabilities[]?.id | select(startswith("CVE-"))][0] // .vulnerability.id) end) as $id
      | [$id, (.vulnerability.severity | ascii_upcase), .artifact.name, .artifact.version, .vulnerability.namespace] | @tsv' \
      "$1/grype.json" | sort -u > "$1/grype.tsv"
  fi
}
extract "$report"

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

# compares a report with the ground truth, by vulnerability or alias, package and installed version
# a vulnerability counts once, and is reported when at least one of its labelled packages is
# the reported ones that match no label are unlabelled, so that the labels and the unlabelled ones add up to the total
if [[ -f "$truth" ]]; then
  jq -r '.findings[] | . as $finding | ([.id] + .aliases)[] as $id | .packages[]
    | [$id, .name, .version, $finding.label, $finding.id] | @tsv' "$truth" > "${work}/truth.tsv"
  for scanner in "${completed[@]}"; do
    awk -F '\t' -v missed="${work}/${scanner}.missed" '
      FNR == NR { label[$1, $2, $3] = $4; id[$1, $2, $3] = $5; if ($4 == "true positive") expected[$5] = 1; next }
      { reported[$1] = 1 }
      ($1, $3, $4) in label { matched[$1] = 1; found[id[$1, $3, $4]] = label[$1, $3, $4] }
      END {
        for (key in found) count[found[key]]++
        for (key in reported) if (!(key in matched)) unlabelled++
        for (key in expected) if (!(key in found)) { misses++; print key > missed }
        printf "%d | %d | %d | %d | %d\n", count["true positive"], misses, count["false positive"], count["undetermined"], unlabelled
      }
    ' "${work}/truth.tsv" "${report}/${scanner}.tsv" > "${work}/${scanner}.labels"
  done
fi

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
    jq -r '"- Date: \(.date)", "- Commit: `\(.commit)`", "- Image: `\(.image)`", "- Image ID: `\(.id)`", (.digests[] | "- Digest: `\(.)`"), (.skopeo // "" | select(. != "") | "- Skopeo: \(.)")' "${report}/study.json"
    echo
  fi
  echo "Scanner | Version | Database | Critical | High | Medium | Low | Other | Total"
  echo "--------|---------|----------|----------|------|--------|-----|-------|-------"
  for scanner in "${scanners[@]}"; do
    if ! scanned "$scanner"; then
      echo "${scanner} | error | - | - | - | - | - | - | -"
      continue
    fi
    echo "${scanner} | $(version "$scanner") | $(database "$scanner") | $(severities "$scanner")"
  done
  echo
  if [[ ! -f "$truth" ]]; then
    echo "No ground truth for this image."
  elif [[ ${#completed[@]} -gt 0 ]]; then
    echo "Scanner | True positives | Misses | False positives | Undetermined | Unlabelled"
    echo "--------|----------------|--------|-----------------|--------------|-----------"
    for scanner in "${completed[@]}"; do
      echo "${scanner} | $(cat "${work}/${scanner}.labels")"
    done
    for scanner in "${completed[@]}"; do
      if [[ -s "${work}/${scanner}.missed" ]]; then
        echo
        echo "Missed by ${scanner}: $(sort -V "${work}/${scanner}.missed" | paste -s -d ' ')"
      fi
    done
  fi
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
  # a finding is compared with its severity, package, version and data source
  if [[ -d "${report}/formats" ]]; then
    echo
    echo "Scanner | Variant | Findings | Missing from the Docker archive ones | Added to them"
    echo "--------|---------|----------|-------------------------------------|--------------"
    for scanner in "${completed[@]}"; do
      echo "${scanner} | docker-archive | $(wc -l < "${report}/${scanner}.tsv") | reference | reference"
      for output in "${report}"/formats/*/; do
        # no format was converted
        [[ -d "$output" ]] || continue
        output="${output%/}"
        extract "$output"
        if [[ -s "${output}/${scanner}.json" ]]; then
          echo "${scanner} | ${output##*/} | $(wc -l < "${output}/${scanner}.tsv")" \
            "| $(comm -23 "${report}/${scanner}.tsv" "${output}/${scanner}.tsv" | wc -l)" \
            "| $(comm -13 "${report}/${scanner}.tsv" "${output}/${scanner}.tsv" | wc -l)"
        else
          echo "${scanner} | ${output##*/} | not read | - | -"
        fi
      done
    done
  fi
} | tee "${report}/summary.md"
