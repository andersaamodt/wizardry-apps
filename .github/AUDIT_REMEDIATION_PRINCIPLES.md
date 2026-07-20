# Audit Remediation Principles

- Cross-platform app code calls named Theurgy capabilities for macOS behavior;
  it does not embed AppleScript or generic host automation.
- A capability migration includes package staging, release scripts, generated
  artifacts, and the narrow platform proof that exercises the former path.
- Test adapters under .tests are transitional. Move the underlying legacy
  suite into the standard entrypoint during its next harness refresh.
- Every retained Python runtime has a path-specific owner, rationale, and
  re-audit date. A broad tooling exception is not sufficient.
