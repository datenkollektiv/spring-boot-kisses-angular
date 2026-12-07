# Spring Boot kisses Angular — task runner

set dotenv-load := false

app_url := "http://localhost:8080/app/index.html"

# SOPS-encrypted dotenv secrets (git-ignored, like the machine-local .sops.yaml; see maintenance-plan.md): NVD_API_KEY for `just owasp`.
secrets_env := justfile_directory() / "shared-secrets/secrets.env"

# List available recipes
default:
    @just --list

# ── Development ──────────────────────────────────────────────

# Start local development server
dev:
    ./gradlew bootRun

# Open local development server in browser
open:
    open {{ app_url }}

# ── Testing ─────────────────────────────────────────────────

# Run the full quality gate as CI does (clean + Angular build + Java build + JUnit smoke)
ci:
    ./gradlew clean build

# Run backend tests only (fast — JUnit 5, no Angular rebuild)
test:
    ./gradlew test

# Run frontend unit tests only (Vitest via @angular/build, Node + jsdom)
test-ui:
    ./gradlew ngTest

# Run both backend (JUnit) and frontend (Vitest) unit tests
test-all: test test-ui

# Full pre-merge check: build + tests + container integration smoke
verify:
    scripts/verify-container.sh

# ── Build ────────────────────────────────────────────────────

# Angular production build only
ng-build:
    ./gradlew ngBuild

# Update Angular packages (currently targets @22)
ng-update:
    ./gradlew ngUpdate

# ── Container ───────────────────────────────────────────────

# Build local OCI image (macOS arm64)
image:
    ./gradlew -Dplatform.architecture=arm64 jibDockerBuild

# Rebuild image and restart container
rebuild: down image up

# Clean, rebuild image, and restart container
clean-rebuild: down clean image up

# Start container
up:
    docker compose up -d
    @echo "UI available at {{ app_url }}"

# Stop container
down:
    docker compose down

# View service logs (follow mode)
logs:
    docker compose logs -f

# ── Maintenance ─────────────────────────────────────────────

# Verify required tools are installed and at the correct versions
doctor:
    @echo "Checking development environment..."
    @./gradlew --version | grep -E '^(Gradle |Launcher JVM)'
    @docker --version
    @docker compose version
    @just --version
    @echo "Environment OK"

# Run npm vulnerability audit
npm-audit:
    ./gradlew npmAudit

# Auto-fix npm audit findings
npm-audit-fix:
    ./gradlew npmAuditFix

# Run OWASP dependency-check (Java CVE scan); NVD_API_KEY from the environment, else from the SOPS secrets file
owasp:
    #!/usr/bin/env bash
    set -euo pipefail
    if [ -n "${NVD_API_KEY:-}" ]; then
        exec ./scripts/owasp-check.sh
    fi
    [ -f "{{ secrets_env }}" ] || { echo "FAIL: {{ secrets_env }} missing — create it: just secrets-edit"; exit 1; }
    exec sops exec-env "{{ secrets_env }}" ./scripts/owasp-check.sh

# Edit the SOPS-encrypted secrets (NVD_API_KEY for `just owasp`) in $EDITOR; creates the file on first use
secrets-edit:
    #!/usr/bin/env bash
    set -euo pipefail
    mkdir -p "$(dirname "{{ secrets_env }}")"
    rc=0
    sops "{{ secrets_env }}" || rc=$?
    # 200 is sops' "file has not been modified", not an error
    if [ "$rc" -eq 200 ]; then
        exit 0
    fi
    exit "$rc"

# Refresh gradle.lockfile after any Java dependency change (Spring Boot, dependencies block)
lock:
    ./gradlew dependencies --write-locks
    @git --no-pager diff --stat -- gradle.lockfile
    @echo "lock: refreshed"

# Fail if gradle.lockfile differs from what the build resolves (read-only: restores the file on drift)
lock-check:
    #!/usr/bin/env bash
    set -euo pipefail
    before="$(mktemp)"
    ok=0
    trap '[ "$ok" = 1 ] || cp "$before" gradle.lockfile; rm -f "$before"' EXIT
    cp gradle.lockfile "$before"
    ./gradlew -q dependencies --write-locks > /dev/null
    if ! cmp -s "$before" gradle.lockfile; then
        diff "$before" gradle.lockfile | head -20 || true
        echo "FAIL: gradle.lockfile drifted — run: just lock"
        exit 1
    fi
    ok=1
    echo "lock-check: ok"

# Bump the Gradle wrapper (run twice: properties, then scripts) and restore retries=3
gradle-wrapper version:
    ./gradlew wrapper --gradle-version {{ version }}
    ./gradlew wrapper --gradle-version {{ version }}
    perl -pi -e 's/^retries=.*/retries=3/' gradle/wrapper/gradle-wrapper.properties
    @grep -q '^retries=3$' gradle/wrapper/gradle-wrapper.properties || { echo "FAIL: retries not restored"; exit 1; }
    @echo "gradle-wrapper: $(./gradlew --version | awk '/^Gradle /{print $2}'), retries=3"

# Clear phantom ERESOLVE after coordinated Angular bumps and re-resolve (see docs/project-lore.md)
npm-relock:
    rm -rf node_modules package-lock.json
    ./gradlew npmInstall
    @echo "npm-relock: ok"

# Clean build outputs
clean:
    ./gradlew clean
