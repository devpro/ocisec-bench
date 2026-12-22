#!/usr/bin/env bash
# installs Grype, and Skopeo to convert the images, at the same versions for every workflow
# Trivy comes from a shared action, which each workflow calls before this script
set -euo pipefail

if [[ -z "${RUNNER_TEMP:-}" || -z "${GITHUB_PATH:-}" ]]; then
  echo "scripts/install_scanners.sh only runs in a job of a pipeline" >&2
  exit 1
fi

GRYPE_VERSION="0.124.0"

install_grype() {
  local url archive
  url="https://github.com/anchore/grype/releases/download/v${GRYPE_VERSION}"
  archive="grype_${GRYPE_VERSION}_linux_amd64.tar.gz"
  mkdir -p "${RUNNER_TEMP}/grype"
  cd "${RUNNER_TEMP}/grype"
  curl -fsSLO "${url}/${archive}"
  curl -fsSL "${url}/grype_${GRYPE_VERSION}_checksums.txt" | grep " ${archive}\$" | sha256sum --check --strict
  tar -xzf "$archive" grype
  echo "${RUNNER_TEMP}/grype" >> "$GITHUB_PATH"
}

# already present on a runner of GitHub, not in the image of a local run, where a job has no root access
# the signed packages of Ubuntu are then unpacked in a directory of the job, without being installed
install_skopeo() {
  local root options package
  root="${RUNNER_TEMP}/skopeo"
  mkdir -p "${root}/bin" "${root}/lists/partial" "${root}/cache/archives/partial"
  options=(-o "Dir::State::Lists=${root}/lists" -o "Dir::Cache=${root}/cache" -o "Debug::NoLocking=1" -o "APT::Sandbox::User=$(id -un)")
  apt-get "${options[@]}" -qq update
  apt-get "${options[@]}" -qq install --yes --no-install-recommends --download-only skopeo
  for package in "${root}"/cache/archives/*.deb; do
    dpkg -x "$package" "${root}/files"
  done
  printf '#!/usr/bin/env bash\nLD_LIBRARY_PATH="%s" exec "%s" "$@"\n' "${root}/files/usr/lib/x86_64-linux-gnu" "${root}/files/usr/bin/skopeo" > "${root}/bin/skopeo"
  chmod +x "${root}/bin/skopeo"
  "${root}/bin/skopeo" --version
  echo "${root}/bin" >> "$GITHUB_PATH"
}

(install_grype)
if ! command -v skopeo; then
  install_skopeo
fi
