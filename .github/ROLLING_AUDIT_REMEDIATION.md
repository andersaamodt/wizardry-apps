# Rolling Audit Remediation - 2026-07-19

The following ordinary app behavior now delegates to Theurgy's named
macos-ui capability rather than invoking AppleScript directly:

- Forge: app lifecycle and workspace-folder selection.
- Counterspell: Finder trash and storage-folder selection.
- Hegelizer: text-file selection.
- Matchbook: storage-folder selection.
- Simplerchat: system trash.
- Wizardry Desktop: automatic Terminal injection removed; commands are shown for
  the user to run in their preferred terminal.

The remaining direct AppleScript references are recorded in repository-local
MACOS_AUTOMATION_LEDGER.yaml files. They are limited to macOS-only package
proofs, optional host accessibility automation, or host-native integration
features, and must be re-audited on the recorded date.

Pieplate's Python session-state fallback was removed. Its state server now
uses the existing Rust/Theurgy runtime or exits with an explicit diagnostic.
