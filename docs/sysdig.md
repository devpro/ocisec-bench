# Sysdig

The installation follows [Sysdig Secure Onboarding Pipeline Scanning](https://docs.sysdig.com/en/sysdig-secure/install-vulnerability-cli-scanner/).
The latest version is published in [latest_version.txt](https://download.sysdig.com/scanning/sysdig-cli-scanner/latest_version.txt).

```bash
SYSDIG_CLI_SCANNER_VERSION=1.35.0
SYSDIG_CLI_SCANNER_URL="https://download.sysdig.com/scanning/bin/sysdig-cli-scanner/${SYSDIG_CLI_SCANNER_VERSION}/linux/amd64/sysdig-cli-scanner"
curl -fsSLO "$SYSDIG_CLI_SCANNER_URL"
curl -fsSL "${SYSDIG_CLI_SCANNER_URL}.sha256" | sha256sum --check --strict
chmod +x ./sysdig-cli-scanner
```
