# PersonalAI Credit Monitor 0.4.1 review

**16 December 2026 · Independent AI source review by ChatGPT · 8.1/10 · Strong first public beta**

The reviewer inspected [commit d8d29e6](https://github.com/The8thDayAmsterdam/personalai-credit-monitor/tree/d8d29e6930c2e6d2b4541e18c71cf817c2d0d16c), including all application source, authentication design, build and packaging scripts, licensing information, documentation and tests. The score is the reviewer's overall judgment.

**Scope limit.** The reviewer could not independently run the native macOS app, execute the Swift tests or verify the actual published installer. This is a source review. It does not certify security or distribution readiness. The release checks below were separate maintainer checks.

| Area | Score / 10 |
| --- | ---: |
| Software architecture | 9.0 |
| Code quality | 8.0 |
| Authentication design | 8.5 |
| Security and privacy | 8.0 |
| Functional design | 8.5 |
| Test architecture | 7.5 |
| Documentation | 9.0 |
| Distribution readiness | 6.0 |
| Multiplatform potential | 8.0 |

## What to preserve

Keep the native Swift presentation, application state and core logic separate. The bundled, integrity-checked runtime avoids a separate CLI installation. Preserve official browser sign-in, a dedicated app profile, masked account details and monitoring without model inference.

Keep allowance, purchased credits, tokens and monetary cost distinct. Preserve conservative forecasts, clear documentation and separate unit, integration and portability checks. These provide a reference for [future ports](ROADMAP.md).

## Findings by priority

### High · Checksum path mismatch confirmed in local packaging

[package.sh](../package.sh) records a path beginning with `dist/`. The reviewer reproduced the mismatch with a synthetic file. Copying that manifest and the PKG into one flat download directory breaks the [guide's verification command](USER-GUIDE.md#verify-and-install).

**The published v0.4.1 pair is unaffected.** The maintainer retrieved [SHA256SUMS](https://github.com/The8thDayAmsterdam/personalai-credit-monitor/releases/download/v0.4.1/SHA256SUMS) and verified that it contains only the filename and checks the retained PKG successfully. Its SHA-256 also matches GitHub's asset digest and the previously verified public download.

For the next maintenance release, generate the entry from inside the output directory using the exact package basename. Test by copying only those two files into an empty directory and running the documented command. A modified copy must fail verification.

### High · Distribution limitation

The app is ad hoc signed. The installer is unsigned and has no Apple notarization. Gatekeeper can block it. A checksum alone cannot authenticate a publisher. Keep system protections enabled. See the [proposed distribution process](ROADMAP.md#signed-macos-distribution).

### Medium · Manual refresh can still receive automatic updates

Source inspection of [Monitor.swift](../Sources/App/Monitor.swift) confirms that Manual disables the timer. A rate-limit notification can still queue a refresh after five seconds if the session is eligible and the last read is more than a minute old. The callback does not recheck the selected interval. Account changes can also cause a read. Frequency in live use remains unmeasured.

The proposed behavior would allow initial loading, explicit refresh and measurement, and necessary sign-in or account transitions. Continue processing sign-out immediately. Suppress background usage reads in Manual, including queued callbacks. Recheck mode and session when callbacks run. Test switching to Manual during the delay, duplicate events, logout and return to automatic mode.

### Medium · Authentication qualification still open

Independently test separate Keychain sessions and preservation of an existing CLI session. Cover cancellation, interruption, account switching, logout and persistence after quitting and relaunching. Verify that cached account details clear across identities and that unrelated sessions remain usable. Use disposable test profiles and record outcomes only. This is a coverage gap, not evidence of credential leakage.

### Medium · Reporting time and freshness

The dashboard uses a shared retrieval time. A recent refresh can still show older token activity. Consider separate retrieval, last successful value and stale or unavailable states for allowance, balance and activity. Display the provider's reporting period separately where supplied. Never substitute a retrieval timestamp for an unknown period.

### Medium · License files differ between downloads

The release supplies the [application MIT license](../LICENSE), [third-party notices](../THIRD-PARTY-NOTICES.md), [Codex license](../Legal/LICENSE) and [upstream notice](../Legal/NOTICE). The maintainer checked the retained PKG payload listing. The app includes the two Codex files. The application MIT text and consolidated notices, including the Ratatui permission text, are absent from that installed bundle.

Include the application license and consolidated notices alongside the upstream files in a future package. Verify the source archive, standalone PKG and installed app separately against a dependency inventory. Completeness of transitive attributions remains unverified. No legal compliance determination is implied.
