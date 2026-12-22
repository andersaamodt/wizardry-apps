# Wizardry runtime packaging

Core owns shared commands. Apps owns templates, the local template adapters, installer extensions, apps and native hosts. Builds read the exact commit in `tools/release/wizardry-revision`. There is no scheduled import or write token.

To stage locally, run `sh tools/release/stage-wizardry.sh "$HOME/.wizardry" "$out"` with a new absolute output path outside both repositories. The Mac builder accepts a different Core checkout through `WIZARDRY_CORE_CHECKOUT`. The pinned object must be available locally. A different HEAD or working copy does not change the selected Core files.

Forge packages include the commands and helpers, demo template, themes, license, revision and checksums. The hosted bundle keeps its existing public layout. Normal command dependencies such as Pandoc and nginx still apply. Exported themes are ordinary files.

To change the pin, review Core changes against the Apps adapters, run the release tests with that checkout and compare two staged manifests. Test create, update and build with an empty home. Revert the pin to roll back. Retain the older source copies until all remaining consumers have migrated.
