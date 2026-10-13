# Wizardry Apps AI Docs Map

## Read Order
- Read `/Users/andersaamodt/git/wizardry-apps/README.md` for repo stance and boundaries.
- Read `/Users/andersaamodt/.wizardry/.github/PUSH_READY_CHECKLIST.md` for canonical repo-hygiene, artifact, and publish-surface rules.
- Read `/Users/andersaamodt/git/wizardry-apps/.github/WIZARDRY_APPS_ETHOS.md` for policy and tone.
- Read `/Users/andersaamodt/git/wizardry-apps/.github/WIZARDRY_APPS_LICENSING.md` before changing licensing, scaffolding, starter templates, emitted project files, or Forge project-generation behavior.
- Read `/Users/andersaamodt/git/wizardry-apps/.github/WIZARDRY_APPS_GUI_STANDARDS.md` for mandatory GUI patterns and behavior contracts.
- Never store app-instance state, user settings, runtime logs, browser profiles, temp homes, caches, or other operator-local cruft inside any repo checkout.
- Treat repo folders as canonical source/development contexts only, not app-instance directories; fix repo-local cruft at the source instead of hiding it with ignores.
- Put transient output in an appropriate temp path such as `/tmp` or `${TMPDIR:-/tmp}`, and put durable operator-local state in XDG/user-local state directories outside the checkout.
- Keep `wizardry-apps` script-pure: no Rust runtime, Cargo, Swift, SwiftUI, signing, notarization, app verification, app-store policing, special app-publish keys, `.app` lifecycle, or Apple-specific platform machinery belongs here as a direct implementation layer.
- Use theurgy for professional native desktop runtime machinery and enterprise web runtime machinery when shell fan-out is the problem; cross that boundary through `spells/.arcana/theurgy/invoke-theurgy` instead of adding ad hoc dependency checks.
- Use Wizardry's `firewall` spell and Theurgy-backed host firewall backends for adb or other mobile-debug network cages; do not let Forge call adb directly outside the caged path.
- App Forge and generated app scripts must not paper over macOS launch-assessment pressure with local preflights, repeated bundle churn, or wrapper fanout; fix the native packaging/runtime boundary in Theurgy.
- macOS tests and run/build paths that create or execute binaries must reuse stable external XDG/workbench scratch roots instead of randomized executable directories; random executable paths multiply `syspolicyd` launch-assessment work.
- When adding cross-platform Forge starters, treat “theurgy-backed cross-platform app” as a valid first-class category: web UI and host flow stay in `wizardry-apps`, while runtime escalation happens through a generated workspace script that calls `spells/.arcana/theurgy/invoke-theurgy`.
- Read `/Users/andersaamodt/git/wizardry-apps/.github/RELEASE_POLISH.md` when doing 1.0 polish, onboarding/readiness work, update surfaces, packaging, or Nostr-specific release hardening.
- Read `/Users/andersaamodt/git/wizardry-apps/.github/GUI_AUDIT.md` when doing cross-app GUI sweeps so audits stay source-linked and non-redundant.
- Read `/Users/andersaamodt/git/phronesis/audits/rolling-audit.md` when doing whole-app or cross-app audits that need language, storage, execution, testing, and GUI criteria together.
- Read `/Users/andersaamodt/git/phronesis/audits/compliance-framework.md` when normalizing findings across many apps or planning cross-app remediation by category.
- Read `/Users/andersaamodt/git/wizardry-apps/.github/ROLLING_AUDIT.md` for local wizardry-apps audit scope and evidence surfaces.
- Read `/Users/andersaamodt/git/wizardry-apps/.github/ROLLING_AUDIT_COMPLIANCE_FRAMEWORK.md` only as the local pointer to phronesis and local ledger files.
- Read `/Users/andersaamodt/git/wizardry-apps/.github/ROLLING_AUDIT_PASS2.md` when continuing the second rolling-audit pass focused on `phronesis`, unreasoned variance, and back-applying late criteria.
- Read `/Users/andersaamodt/git/wizardry-apps/.github/ROLLING_AUDIT_PASS2_DECISION_QUEUE.md` before switching from audit work to standards approval or fix-it planning.
- Read `/Users/andersaamodt/git/wizardry-apps/.github/PHRONESIS_EXTRACTION_PLAN.md` for the completed migration map from wizardry-apps to phronesis.
- Read `/Users/andersaamodt/git/wizardry-apps/.github/PHRONESIS_INTEGRATION_STATUS.md` before starting cross-app fix-it work.
- Read `/Users/andersaamodt/git/phronesis/README.md` and `/Users/andersaamodt/git/phronesis/standards/README.md` for canonical cross-repo standards.
- Read `/Users/andersaamodt/git/phronesis/policies/policy-matrix-schema.yaml` when designing `phronesis` policy IDs, app compliance records, or generator/audit enforcement hooks.
- Use `/Users/andersaamodt/git/wizardry-apps/.github/PHRONESIS_POLICY_MATRIX_SCHEMA.yaml` only as a compatibility pointer for older local audit references.
- Read `/Users/andersaamodt/git/wizardry-apps/.github/ROLLING_AUDIT_VARIANCE_LEDGER.yaml` when a difference between apps might need to become a standard, an approved exception class, or a pending decision.
- Use `/Users/andersaamodt/git/wizardry-apps/.github/ROLLING_AUDIT_LEDGER.yaml` as the shared accumulation surface for recurring violation classes.
- Read `/Users/andersaamodt/git/wizardry-apps/.github/ROLLING_AUDIT_CATEGORY_REPORT.md` when planning remediation order or wanting the current severity-and-recurrence-sorted category snapshot.
- Read `/Users/andersaamodt/git/wizardry-apps/.github/ROLLING_AUDIT_RESULTS.md` before continuing a prior audit round so newly learned criteria get propagated instead of rediscovered.
- Read `/Users/andersaamodt/git/wizardry-apps/.github/adversarial-testing.md` when doing adversarial testing, security-minded bug hunts, release hardening, or GUI edge-case sweeps.
- Read `/Users/andersaamodt/git/wizardry-apps/.github/GUI_LESSONS.md` for known host/WebView pitfalls and regression lessons.
- For new cross-platform app shells, reference `/Users/andersaamodt/git/wizardry-apps/templates/forge/web/reference-app/` first; for native-style desktop app shells, reference `/Users/andersaamodt/git/wizardry-apps/templates/forge/native-desktop/reference-app/` first; for native mobile app shells, reference `/Users/andersaamodt/git/wizardry-apps/templates/forge/native-mobile/reference-app/` first. Keep the relevant reference updated when Wizardry standards evolve; the native reference should show platform-owned controls plus live backend snapshot hydration, especially JSON-Glib-backed GTK row/detail rebuilding on Linux.
- Keep one user-facing repo README at `/Users/andersaamodt/git/wizardry-apps/README.md`; do not add app-local or template-local README files.
- Put app-specific implementation notes in `.github/` when they are AI-facing, or fold user-facing summaries into the root README.
- Treat HTTP Basic Auth, private staging domains, unpublished-site gates, and similar access restrictions as hard privacy boundaries; never remove, bypass, or temporarily disable them during migration, publish debugging, or deployment repair unless the user explicitly authorizes making the site public.
- When migrating a managed site, prefer the canonical managed-site architecture over legacy or ad hoc layouts; fix Deployments or template-update behavior so the site fits the standard model instead of normalizing around an idiosyncratic runtime setup.
- Before any site migration or publish validation, inventory privacy-sensitive surfaces first: access gates, unpublished content, `.sitedata` or other mutable state, and operator-local secrets; preserving those boundaries is part of correctness, not a later cleanup step.
- Publish verification for a site that is expected to stay private must include proving that unauthenticated access still fails as expected, not only that authenticated or live-release content is reachable.

## Canonicality
- Wizardry core ethos in `~/.wizardry/README.md` is upstream-canonical.
- Wizardry core push-readiness and repo-hygiene rules in `~/.wizardry/.github/PUSH_READY_CHECKLIST.md` are upstream-canonical.
- This repo may specialize rules for GUI/runtime concerns without violating upstream ethos.
- If specialization conflicts with upstream, prefer upstream unless user instruction overrides.

## Technical Repo Map
- `spells/web` and `spells/.arcana/web-wizardry` are migrated from `~/.wizardry`.
- `spells/.arcana/wizardry-apps` owns the top-level app pipeline arcana and menus.
- `templates/web` templates are migrated from `~/.wizardry/web`.
- `apps` desktop app surfaces are migrated from `~/.wizardry/apps`.
- `apps/.host` owns shared macOS, Linux, iOS, Android, and bridge host code.
- Android app assets are staged into disposable projects with `tools/release/prepare-android-host.sh`; do not commit staged Android assets under `apps/.host`.
- `apps/forge` owns the App Forge desktop control plane.
- `assets/stock/` is a flat convenience shelf of reusable non-app-specific icons/SVGs; canonical runtime assets stay under `apps/<slug>/assets`.
- `runtime/config/` defines production release allowlists and Forge template configuration.
- `runtime/schemas/` contracts define RPC, events, metadata, and native desktop IR formats.
- `runtime/core/` owns wizardry-core runtime contracts and implementation.
- `runtime/adapters/` contains shell and HTTP/CGI reference adapters.
- CI workflows in `.github/workflows/` implement lint, test, build, and release gates.

## Local Validation Commands
- Validate manifests with `sh tools/validate-manifest.sh`.
- Run core tests with `sh runtime/core/tests/test_core.sh`.
- Run adapter tests with `.tests/adapters/test-*.sh`.
- Run wizardry-apps arcana tests with `.tests/.arcana/wizardry-apps/test-*.sh`.
- Run flagship desktop app tests with `.tests/apps/test-*.sh`.
- Run release helper tests with `.tests/release/test-*.sh`.

## Arcana And Sync Notes
- Open the top-level apps arcana with `spells/.arcana/wizardry-apps/wizardry-apps`.
- Use `spells/.arcana/wizardry-apps/wizardry-apps web-admin` for web app administration.
- Use `spells/.arcana/wizardry-apps/wizardry-apps desktop-admin` for desktop app administration.
- Use `spells/.arcana/wizardry-apps/wizardry-apps mobile-admin` for mobile app administration.
- Use `mobile-debugging-menu` for Android platform-tools installation and `firewalled-adb` for adb invocation; the source-build adb path remains a documented future project.
- Use `tools/sync-from-wizardry.sh` for all upstream imports from `~/.wizardry`.
- No other import path is considered canonical.
- The sync preserves local `apps/.host` ownership for native desktop and mobile hosts.

## Authoring Style For AI Docs
- Keep docs as flat bullet lists.
- Keep bullets to short one-liners when possible.
- Keep guidance concrete, testable, and path-specific.
- Add new policy where agents will actually look first.

## Isolated app-action host slice — 2026-10-10

`__wizardry_host_app_action` uses the existing argv bridge. The host resolves only `scripts/app-actions.sh` inside its trusted current-app root, then invokes `/bin/sh` with literal arguments. Apps own closed action sets; the frontend cannot provide a backend executable, project root or working directory. Shared `apps/.host/shared/app-action.h` owns path resolution; existing native C/Objective-C integration is the boundary. A missing, escaping or non-file handler returns an error.

Serenity exposes `home-dir`, `read-text`, `list-directory` and `write-text-base64` with exact argument counts. The three built-ins and both web reference starters also use the fixed action route; app adapters own their backend layout. A compiled headless fixture and Mac compile/link pass; Linux full-host build requires absent GTK/WebKit dependencies, and installed GUI acceptance is unverified. Existing bridge permissions are unchanged. The Mac build cache watches the shared header; `.tests/apps/test-app-action-host-cache.sh` proves invalidation.

The compiled app-action test fixture uses one stable external scratch executable (`.tests/apps/prepare-app-action-fixture.sh`), with bounded cold startup before action checks. `.tests/apps/test-app-action-dispatch.sh` exercises actual built-in staging and starter emission. Mobile hosts still disable bridge.exec; no new mobile parity is claimed.

### Isolated install recovery and shared-theme staging — 2026-10-10
- Forge's backend and standalone installer prepare beside the target, retain existing recovery backups and distinguish `commit_failed_restored`, `validation_failed_restored`, `rollback_failed` and `rollback_blocked`. Existing backups and linked targets are refused. The standalone installer no longer hides an uncertain primary failure by installing to another location. Five backend callers explicitly propagate failure even when invoked conditionally.
- `.tests/apps/test-forge-install-rollback.sh` covers 24 backend/standalone/inert-elevated scenarios; `.tests/apps/test-forge-install-caller-status.sh` exercises five actual caller fragments and standalone fallback refusal. No real sudo, signature/security change, process observation, launch or installed update was executed. Existing signature/policy validators retain their behavior.
- Actual Forge build payload selection preserves the repaired backend and repeats its fixtures. This is source/staging evidence, not a native build or full installed ownership claim. Backup retention requires explicit maintenance before another replacement; no automatic recovery-data deletion is introduced.
- Web workspaces may opt in to packaging the real shared theme catalog using `shared_theme_subpath=app/.themes` (or another validated relative app path). All four web workspace copy callers propagate staging failure. Missing/empty catalogs, collisions, linked destinations, traversal and partial-copy errors fail without fabricated assets. `.tests/apps/test-workspace-shared-themes.sh` checks bytes and refusal behavior.
- Crash/concurrency/actual cross-mounted-filesystem and live ownership remain unvalidated. SwiftPM stale-lock/cache deletion and complete build/install/launch lifecycle review remain ordinary work.

- Shared-theme staging carries the existing repository licensing notice and texts inside `.themes`; the imported project’s root license and README remain untouched. Forge’s established workspace source-entry launch contract is preserved. Staged discovery/rendering evidence does not establish standalone installed WebView launch behavior.
- Packaged shared-theme bytes and carried notices now participate in macOS workspace install identity; changing either invalidates the marker, and hash failure propagates. The existing 47-case hash regression remains green. This does not change source-entry launch semantics.

### Native monitor acceptance remains incomplete — 2026-10-13

The current source includes `apps/.host/shared/monitor-worker.h`, its macOS/Linux entry hooks and injected-process-API fixtures in `.tests/host/`. Those fixtures do not establish real process ownership, cancellation, termination or reaping. Installed-host and real native monitor acceptance remain open; source publication does not close those gates.

The broader host lifecycle also still needs exact-target launch/stop/readiness acceptance. The macOS self-restart path still waits on a raw PID without a finite deadline. Linux GTK/WebKit prerequisites and the full native release matrix remain unvalidated in this source review. Keep these limits separate from passing shell, JavaScript, source-staging and mocked lifecycle checks.

The proposed Serenity Tor audio and owned media-task capabilities are excluded from this publication. They require separate source review, lifecycle/transport verification and repeated native playback acceptance before integration. No new native release artifact is asserted here.
