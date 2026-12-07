#!/usr/bin/env bash
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

# Without an NVD API key the NVD update is throttled to the point of being unusable.
if [[ -z "${NVD_API_KEY:-}" || "${NVD_API_KEY}" == "replace-me" ]]; then
  echo "FAIL: NVD_API_KEY is not set — add it with: just secrets-edit" >&2
  exit 1
fi

REPORT_DIR="build/reports/dependency-check"
REPORT="${REPORT_DIR}/dependency-check-report.html"
JSON="${REPORT_DIR}/dependency-check-report.json"

# --rerun: the NVD data changes daily while the task inputs do not, so never accept UP-TO-DATE.
./gradlew dependencyCheckAnalyze --rerun

echo ""
echo "=== OWASP Dependency Check Summary ==="
echo ""
echo "Report: ${REPORT}"
echo ""

if [[ ! -f "${JSON}" ]]; then
  echo "FAIL: no report generated (${JSON})"
  exit 1
fi

# Counts from the JSON report: suppressed findings live in a separate array and do not count.
summary=$(python3 -I - "${JSON}" <<'PY'
import json, sys
deps = json.load(open(sys.argv[1]))["dependencies"]
cves = sorted({v["name"] for d in deps for v in d.get("vulnerabilities", [])})
suppressed = sorted({v["name"] for d in deps for v in d.get("suppressedVulnerabilities", [])})
for c in cves:
    print(f"  - {c}")
print(f"DEPS={len(deps)} CVES={len(cves)} SUPPRESSED={len(suppressed)}")
PY
)

printf '%s\n' "${summary}" | grep -v '^DEPS=' || true
counts=$(printf '%s\n' "${summary}" | grep '^DEPS=')
deps_count=$(sed -E 's/^DEPS=([0-9]+).*/\1/' <<<"${counts}")
vuln_count=$(sed -E 's/.*CVES=([0-9]+).*/\1/' <<<"${counts}")
suppressed_count=$(sed -E 's/.*SUPPRESSED=([0-9]+).*/\1/' <<<"${counts}")

echo ""
echo "Dependencies scanned: ${deps_count}"
echo "Suppressed CVEs: ${suppressed_count}"
echo "Unique CVEs: ${vuln_count}"

# A scan over zero dependencies "passes" vacuously, e.g. when the plugin classifies the
# scanned configuration as a test configuration and skips it.
if [[ "${deps_count}" -eq 0 ]]; then
  echo "FAIL: OWASP scanned 0 dependencies — check scanConfigurations in build.gradle"
  exit 1
fi

if [[ "${vuln_count}" -gt 0 ]]; then
  exit 1
fi
