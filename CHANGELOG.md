# Changelog

All notable changes to Spotless Bridge are documented here.

## [0.2.4] - Unreleased

- Increase the default idle timeout for the shared daemon from 30 minutes to two hours.
- Skip the IntelliJ loading notification when only the daemon needs to restart.

### Upgrading from 0.2.3

Update the Gradle plugin to `0.2.4` for the longer idle timeout and the IntelliJ plugin to `0.2.4`
for quieter restarts. Existing Spotless rules and hook commands stay the same.

## [0.2.3] - 2026-11-06

### IntelliJ IDEA plugin

- Extend the supported build range through `263.*` and add IntelliJ IDEA 2026.3 (`263.7307.200`) to the pinned verification matrix.
- Release version 0.2.3 using the shared Gradle/native/IDE release version.
- Replace three deprecated read-action API usages with the public `Application.runReadAction` API,
  preserving synchronous read locking and IntelliJ IDEA 2025.3–2026.3 compatibility.
- Reject deprecated API usages in the IntelliJ compatibility verification task.
- Add regression coverage for read locking and discarding formatting results after document changes,
  cancellation or disabling the plugin.
- Expand the English and Korean setup instructions and IDE change notes.
- Verify the identical 0.2.3 ZIP on all seven pinned IDE builds: `Compatible`, zero deprecated API usages; all six IDE regression tests pass.

### CI

- Move the native macOS ARM64 build to the supported `macos-15` runner after macOS 14 retirement.

## [0.2.2] - 2026-10-22

### Gradle plugin and publishing

- Add project, developer, and source repository metadata to published POMs.
- Automate signed releases to Gradle Plugin Portal and Maven Central, with repository-specific retries.
- Improve Maven Central installation and development documentation. Maven Central availability started with 0.2.1.

### IntelliJ IDEA plugin

- Add the Spotless Bridge plugin icon.
- Include the published English and Korean setup instructions in the plugin descriptor and update the README links.
- Update README installation instructions with JetBrains Marketplace links.

No changes to formatting behavior, configuration, or compatibility requirements.

### Upgrading from 0.2.1

Change the Bridge Gradle plugin version to `0.2.2`. If you use IntelliJ IDEA, update the IDE plugin to `0.2.2`
from JetBrains Marketplace. Existing Spotless rules, AI hook commands, and IDE settings remain unchanged.

## [0.2.1] - 2026-10-16

- Update the Gradle Plugin Portal description, tags and website link. No change to plugin behavior.

### Upgrading from 0.2.0

Change the Bridge plugin version to `0.2.1`. No other changes are needed.

## [0.2.0] - 2026-10-16

- Bundle a Rust hook client in the Gradle plugin, selected and installed per OS/CPU without a separate user runtime.
- Apply hook batches inside the existing Java daemon, avoiding a new client JVM on warm requests.
- Refresh through Gradle once when needed; never automatically retry an ambiguous response after sending an apply request.
- Add native packaging and consumer checks for macOS, Linux and Windows on x64 and ARM64.

### Upgrading from 0.1.1

Change the Bridge plugin version to `0.2.0` and run Gradle once to refresh the hook launcher.
Keep the existing hook command; the native client is installed automatically for supported platforms.

## [0.1.1]

First release published to the Gradle Plugin Portal.

### Added

- The plugin writes an AI hook launcher to `.gradle/spotless-bridge/` (`spotless-bridge` for macOS and Linux,
  `spotless-bridge.cmd` for Windows) on every Gradle run. Nothing has to be installed or committed.
- The launcher prepares the engine again when it is missing, for example after part of `.gradle` was removed.
- Hook errors are reported in one line, such as `Spotless Bridge: file not found: <path>`, with exit code 1.
- Gradle and Spotless version checks: Gradle 8.14.3 or newer and below 10.0, and Spotless 8.x, are accepted.
  Versions outside the verified list warn; versions outside the range stop with the detected version and the accepted range.
- `spotlessBridgeApply` without arguments formats every Spotless Java target, matching `spotlessApply`.
  `-PspotlessBridgeFiles` also accepts comma-separated paths, and the task reports how many files changed.
- Bridge tasks are grouped as `spotlessBridge` in `./gradlew tasks`, with a description for each task.

### Changed

- **The AI hook no longer needs Python or a copied script.** The hook command changes from
  `python3 tools/spotless-bridge/ai-hook.py <root> <files>` to `.gradle/spotless-bridge/spotless-bridge <files>`,
  and the hook logic moved into the engine.
- **Gradle can run on JDK 17.** The minimum was JDK 21. Formatters may still require a newer JDK.
- Error messages and the IntelliJ settings page are in English.

### Upgrading from 0.1.0

Point your AI hook at `.gradle/spotless-bridge/spotless-bridge` and delete `tools/spotless-bridge/`.
The launcher appears after the next Gradle run, and its first call prepares the new engine through Gradle once.

## [0.1.0]

Initial GitHub release with the Gradle plugin, the IntelliJ adapter, and a Python AI hook script.
It was not published to the Gradle Plugin Portal.

[0.2.4]: https://github.com/pozafly/spotless-bridge/compare/v0.2.3...HEAD
[0.2.3]: https://github.com/pozafly/spotless-bridge/releases/tag/v0.2.3
[0.2.2]: https://github.com/pozafly/spotless-bridge/releases/tag/v0.2.2
[0.2.1]: https://github.com/pozafly/spotless-bridge/releases/tag/v0.2.1
[0.2.0]: https://github.com/pozafly/spotless-bridge/releases/tag/v0.2.0
[0.1.1]: https://github.com/pozafly/spotless-bridge/releases/tag/v0.1.1
[0.1.0]: https://github.com/pozafly/spotless-bridge/releases/tag/v0.1.0
