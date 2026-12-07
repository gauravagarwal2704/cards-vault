# Branch workflow

- Before making changes for a new feature, create and switch to a feature branch.
  Use the `codex/` prefix by default.
- Use one branch per feature. Keep refinements, follow-up changes, and validation
  repairs for the same feature on its existing branch, including in future chats.

# Versioning and change records

Only change the app version and build number when the user explicitly requests
a release.

- Between releases, collect completed user-visible changes under a single
  `## [Unreleased]` section at the top of `CHANGELOG.md`. Keep the version and
  build number in `pubspec.yaml` and the in-app release history unchanged.
- When preparing a release, verify the latest published version and the build
  numbers already used in Play Console. Use the published version to determine
  the next release version. Use a patch bump for bug fixes and small
  improvements, a minor bump for new backward-compatible features, and a major
  bump for breaking changes. Use the highest applicable bump for the combined
  changes and choose a build number higher than those already used.
- Consolidate all changes since the previous release into one dated, versioned
  entry in `CHANGELOG.md`. Prepend one matching entry in
  `lib/models/app_release.dart` so Settings → About → Change history shows the
  same release. Preserve prior release entries.
- Verify that `pubspec.yaml`, the new changelog entry, and the new in-app
  entry agree on the version and build number, and run the appropriate release
  checks.
