# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

### Added

- Add Gradle dependency locking (`lockAllConfigurations()`) and a committed `gradle.lockfile`, so OSV-Scanner can scan the Java compile, runtime and test classpaths, including everything the Spring Boot BOM manages and all transitives. Refresh it with the new `just lock` recipe after any Java dependency change; a stale lockfile fails the build.
- Add a Spring Boot smoke test for `/server/version`.
- Add a dedicated `printVersion` Gradle task so CI can read the project version without grepping `gradlew properties` output.
- Add a frontend unit test suite using Vitest via the `@angular/build:unit-test` builder (Node + jsdom), covering `AppVersionService` (happy path, no-retry-on-`4xx`, retry-on-`5xx`) and `AppVersionComponent` (loading, loaded, and error states). Run with `just test-ui` / `just test-all` (or `./gradlew ngTest`); wired into Gradle `check` so `./gradlew build` runs it alongside the JUnit smoke test.
- Add `just gradle-wrapper <version>`, which runs the wrapper task twice and restores `retries=3`.
- Add `just npm-relock`, which re-resolves `package-lock.json` from scratch, and `just lock-check`, which fails if `gradle.lockfile` drifts; `just lock` now prints the lockfile diff stat.
- Add `just secrets-edit` for the SOPS-encrypted `shared-secrets/secrets.env`.

### Changed

- Modernize the platform baseline to Spring Boot 4.1.0, Angular 22.0.x, Node.js 24.17.0, TypeScript 6.0.x, and Gradle 9.6.0.
- Migrate the Angular build from `@angular-devkit/build-angular:browser-esbuild` to the standalone `@angular/build:application` builder (esbuild/Vite), removing the `@angular-devkit/build-angular` dev dependency and the bundled legacy webpack toolchain (`webpack-dev-server`, `@angular-devkit/build-webpack`, `@ngtools/webpack`, `sockjs`, …) it dragged in even though the project already built with esbuild.
- Adapt `angular.json` to the `:application` builder schema: rename the entry option `main` → `browser`, and set `outputPath` to `{ "base": "src/generated/resources/static/app", "browser": "" }`. The empty `browser` is deliberate — it keeps the built assets flat under `static/app/` (instead of nesting them in a `browser/` subdirectory) so Spring Boot keeps serving them at the same paths. The webpack-only flags `namedChunks`, `vendorChunk`, and `buildOptimizer` were dropped as they are not part of the modern builder.
- Remove unused legacy TSLint, Protractor, and Zone.js wiring (earlier modernization).
- Serve application version data from Spring Boot build metadata instead of the placeholder `42`.
- Align Jib resource placement with Spring Boot's container classpath layout.
- Reduce the frontend version-load retry budget to two attempts and skip retries on `4xx` responses.
- Parameterize the `docker-compose.yml` image tag via `IMAGE_TAG` (defaults to `latest`) so the file is not arm64-specific.
- Upgrade Angular from 21 to 22 (`@angular/core` `22.0.2`; `@angular/build` and `@angular/cli` `22.0.3`) and TypeScript from 5.9 to 6.0 (`6.0.3`), which Angular 22 requires. Node.js 24.17.0 and RxJS 7.8.2 already satisfy Angular 22's supported ranges, and the app was already on the v22-friendly idioms (zoneless, standalone, signals, `OnPush` — now the default). Removed the deprecated `baseUrl` from `tsconfig.json` (unused under `moduleResolution: "bundler"`; TypeScript 6.0 raises an error on it). The upgrade further trims the dev-only build-toolchain advisory surface (7 → 5).
- Bump the JUnit BOM to `6.1.0`.
- Bump the OWASP `dependency-check` Gradle plugin to `12.2.2`.
- Bump GitHub Actions versions: `actions/checkout@v6`, `actions/setup-java@v5`, `gradle/actions/setup-gradle@v6`.
- Bump `actions/upload-artifact` from `v4` to `v7`, clearing the Node 20 deprecation warning on the runners. `v4` and `v5` both run on `node20`; `v6` is the earliest Node 24 major. No input changes — `v7`'s new `archive` input defaults to `true`, preserving the existing upload of `build/libs`.
- Pin every GitHub Action to a full-length commit SHA with the release as a trailing comment, replacing the previous mix of floating major tags and one SHA pin. No behaviour change: each floating tag already resolved to the commit now pinned. Rationale and the SHA-resolution procedure are in `AGENTS.md` under "Key Conventions".
- Add `.github/dependabot.yml` enabling Dependabot version updates for `github-actions` (weekly, grouped into one PR), which is what keeps the SHA pins from going stale. `npm` and `gradle` are intentionally excluded.
- Bump the toolchain baseline in the 2026-08-04 monthly maintenance cycle: Gradle `9.6.0` → `9.6.1`, Node.js `24.17.0` → `24.19.0` (LTS "Krypton"), Jib `3.5.3` → `3.5.4`, and Vitest `4.1.9` → `4.1.10`.
- Upgrade Angular from `22.0.x` to the `22.1` train: runtime packages to `22.1.0`, `@angular/build` and `@angular/cli` to `22.1.2`. The two groups are pinned independently because Angular publishes them on separate patch cadences; pinning both to the same patch produces an unsatisfiable peer set.
- Keep TypeScript at `6.0.3`. Angular 22.1 still pins `typescript: ">=6.0 <6.1"`, so the published TypeScript 7.0.x is out of range rather than a missed update.
- Bump the toolchain baseline in the 2026-11-09 monthly maintenance cycle: Spring Boot `4.1.0` → `4.1.2`, Node.js `24.19.0` → `24.22.2`, and Gradle `9.6.1` → `9.9.0`.
- Bump `actions/checkout` from `v6.1.0` to `v7.0.1` and `softprops/action-gh-release` from `v3.0.0` to `v3.0.2` (first grouped Dependabot bump). The `checkout` major is a no-op here: `v7`'s breaking change blocks fork-PR checkout for `pull_request_target` and `workflow_run`, neither of which this project uses (`push`, `pull_request`, and `schedule` only), and its `action.yml` is byte-identical to `v6.1.0` — same inputs, same defaults, still `node24` — because `v6.1.0` had already backported `allow-unsafe-pr-checkout`. `v3.0.2` of `action-gh-release` is release-reliability fixes (draft-release reuse, hardened streamed asset uploads, clearer creation diagnostics) with no input changes.
- De-hardcode the nightly workflow artifact name; it now resolves the project version at runtime via `./gradlew -q printVersion`.
- Migrate the nightly release step from the unmaintained `djnicholson/release-action@v2.11` (no release since 2020) to `softprops/action-gh-release`, pinned to the `v3.0.0` commit SHA for supply-chain reproducibility and marked `prerelease`.
- Upload the nightly JAR under a static, version-independent `spring-boot-kisses-angular-nightly.jar` (discovered dynamically, excluding the `-plain.jar`) so repeated runs against the fixed `nightly` tag cleanly replace the single artifact instead of accumulating stale version-named JARs; the build version is surfaced in the release body instead.
- Decouple the `package.json` version from the project release version by pinning it to `0.0.0-private`; the source of truth is `build.gradle` `version` (consumed by Jib tags, the JAR name, and CI release naming).
- Drop the `src/environments/*.ts` files, the `angular.json` `fileReplacements` block, and the `enableProdMode()` call in `src/main.ts`; Angular 21 production mode is implied by `ng build --configuration=production` via the optimization toolchain, so the single-boolean scaffold added no behaviour.
- Bump the toolchain baseline in the 2026-12-07 quarterly maintenance cycle: Spring Boot `4.1.2` → `4.2.0` (Spring Framework `7.1.0`, JUnit `6.1.3`), Gradle `9.9.0` → `9.9.3`, Node.js `24.22.2` → `24.23.0`, Jib `3.5.4` → `3.5.5`, and the OWASP `dependency-check` plugin `12.2.2` → `13.0.0`.
- Upgrade Angular to the `22.3` train (runtime packages and `@angular/compiler-cli` `22.3.2`, `@angular/build` / `@angular/cli` `22.3.0`) and `tslib` to `2.9.1`; TypeScript stays at `6.0.3` (Angular 22.3 still requires `>=6.0 <6.1`).
- Upgrade Vitest from `4.1.12` to `5.1.2` and jsdom from `29.1.1` to `31.0.1`; `@angular/build` 22.3 supports Vitest 5, and no spec changes were needed.
- Migrate the backend smoke test from `TestRestTemplate`, which Spring Boot 4.2 deprecates for removal, to `RestTestClient`, and drop the no-longer-needed `spring-boot-restclient` test dependency.
- `just owasp` reads `NVD_API_KEY` from the environment or from the SOPS-encrypted, git-ignored `shared-secrets/secrets.env`; `scripts/owasp-check.sh` now refuses to run without a key.
- Disable the OWASP Sonatype OSS Index analyzer explicitly: it now requires a Sonatype Guide token, which the project does not hold yet; NVD remains the vulnerability source.

### Removed

- Remove the OWASP suppression for `CVE-2025-68161` on `log4j-api`; it no longer matches anything, and `log4j-api` 2.26.1 scans clean without it.
- Remove the `org.junit:junit-bom:6.1.0` platform pin. It never took effect: the Spring dependency-management plugin enforced Boot's managed JUnit (`6.0.3` under Boot 4.1), and under Boot 4.2 the managed `6.1.3` is newer anyway.

### Fixed

- Fix the OWASP scan silently covering zero dependencies: `runtimeClasspath` extends Spring Boot's `testAndDevelopmentOnly`, so dependency-check classified it as a test configuration and skipped it, reporting `Found 0 vulnerabilities` over an empty set. The scan now targets `productionRuntimeClasspath` (39 dependencies, the boot JAR's contents).
- Harden `scripts/owasp-check.sh`: read the report from `build/reports/dependency-check/` (the OWASP 13 default, now pinned via `outputDirectory`), always rerun the task, count only unsuppressed CVEs from the JSON report, fail when 0 dependencies were scanned, and stop aborting under `pipefail` when the report contains no CVE IDs.
- Scope OWASP Dependency-Check to the deployed Java runtime classpath and disable analyzers that are noisy for this project.
- Guard `BuildProperties#getTime()` against `null` in `AppVersionController` to avoid a `NullPointerException` when build metadata is incomplete.
- Disable the OWASP `NodePackageAnalyzer` (`nodeEnabled = false`) so OWASP no longer duplicates `npm audit` coverage by scanning `node_modules`.

### Security

- Bump Spring Boot to `4.0.6` to pick up the June 2026 security patch line ([CVE-2026-40970](https://www.cve.org/CVERecord?id=CVE-2026-40970) through [CVE-2026-40977](https://www.cve.org/CVERecord?id=CVE-2026-40977)); none of the directly affected components are used by this project, but the bump keeps us on the supported patch line.
- Bump Angular core to `21.2.17` to fix three advisories in the production bundle: [GHSA-48r7-hpm6-gfxm](https://github.com/advisories/GHSA-48r7-hpm6-gfxm) (high, DoS via OOM in `formatDate`), [GHSA-39pv-4j6c-2g6v](https://github.com/advisories/GHSA-39pv-4j6c-2g6v) (high, weak 32-bit `HttpTransferCache` cache-key hashing), and [GHSA-58w9-8g37-x9v5](https://github.com/advisories/GHSA-58w9-8g37-x9v5) (moderate, two-way binding sanitization bypass / XSS).
- Reduce the dev-only (build toolchain) advisory surface from 22 to 7 Dependabot alerts by migrating off the webpack-bundling `@angular-devkit/build-angular` to `@angular/build` and running a non-breaking `npm audit fix`.
- None of these advisories ever shipped in the production bundle or container image (`npm audit --omit=dev` remained `0` throughout); the remaining 7 are transitive through `@angular/build`'s esbuild/Vite core (`vite`, `esbuild`, `piscina`, `undici`) and are gated on upstream Angular releases.
- Clear the dev-only build-toolchain advisory backlog: 16 advisories (1 critical, 8 high, 4 moderate, 3 low) down to 3 moderate. Upgrading to the Angular 22.1 train cleared `piscina` (high, prototype-pollution gadget → RCE), `@babel/core`, `@angular/build`, and `@angular/compiler-cli`; a non-breaking `npm audit fix` cleared the critical `tar` chain (PAX path type confusion, decompression DoS, negative-entry-size infinite loop) plus high-severity `brace-expansion`, `fast-uri`, `immutable`, `ip-address`, `postcss`, and `undici`. The production gate stayed at `0` throughout — none of this ever reached the JAR or container image.
- The 3 residual moderate advisories (`@angular/cli`, `@modelcontextprotocol/sdk`, `@hono/node-server`) enter through `@angular/cli`'s bundled MCP server integration and have no forward fix. npm's only proposed remedy is a semver-major **downgrade** to `@angular/cli@21.0.4`, which was deliberately refused; they are gated on upstream Angular bumping its MCP SDK.
- Bump Angular to `22.2.5` (`@angular/build` / `@angular/cli` `22.2.6`) to fix [GHSA-p297-fm68-3q8c](https://github.com/advisories/GHSA-p297-fm68-3q8c) (moderate, `HttpTransferCache` information leak) in the production bundle.
- Clear all 20 open dev-toolchain advisories (3 critical, 9 high, 8 moderate) — `npm audit` is now `0` on both the production and full tree.
  The Angular 22.2 train fixes `piscina` (critical, RCE gadget), `vite`, and the residual `@angular/cli` MCP SDK / `zod` / `@hono/node-server` chain.
  Vitest `4.1.12` fixes [GHSA-82fw-gwwq-j7x9](https://github.com/advisories/GHSA-82fw-gwwq-j7x9) and [GHSA-qxg6-89mg-rqv8](https://github.com/advisories/GHSA-qxg6-89mg-rqv8).
  A regenerated lockfile picks up fixed `proxy-addr` (critical), `body-parser`, `fast-uri`, `nanoid`, `source-map-js`, `undici`, `hono`, `ip-address`, and `qs`.
