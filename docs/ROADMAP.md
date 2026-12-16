# Proposed release roadmap

These are planning targets. No release dates or additional platform support are promised. The macOS 0.4.1 behavior is the functional reference. Track [review findings](REVIEW.md) separately from new features.

| Sequence | Proposed scope | Evidence needed before proceeding |
| --- | --- | --- |
| 0.4.2 · Maintenance | Portable checksum manifest, complete bundled notices, Manual refresh rules, independent account tests, distinct freshness labels and handling incomplete responses | Verify a clean download, realistic session transitions and malformed or missing fields without converting unknown values into zero |
| 0.5 · macOS experience | Menu bar allowance, opt-in local history with retention and deletion controls, better exhaustion estimates and officially available account insights | Compare forecasts with synthetic histories. Check privacy and accessibility. Explain uncertainty and reporting delays |
| Distribution track | Plan signing now. Add repeatable macOS build and test checks in GitHub Actions, more fixtures, illustrated documentation with synthetic accounts and prominent latest-release links | Keep the disclosed beta approach until signing is approved separately. Validate artifacts and attribution before wider distribution |
| Desktop exploration | Linux first, then Windows, subject to runtime and credential checks | Demonstrate a native sign-in, account reads, session isolation and recovery on each platform |
| Mobile feasibility | Investigate Android first and iOS separately | Require supported authentication, account-service access, secure storage and a viable distribution model for each OS before implementation |

## Signed macOS distribution

**Proposal only.** No enrollment or certificate setup is needed to continue the existing beta. A future direct distribution plan would involve the following steps.

1. **Owner decision.** [Apple Developer Program membership](https://developer.apple.com/programs/whats-included/) lists USD 99 per membership year or local equivalent where available. Confirm local pricing and taxes before any commitment. Budget separately for runner minutes, storage and maintenance if used. [Enrollment](https://developer.apple.com/programs/enroll/) requires an Apple Account with two-factor authentication and identity verification. Choose individual or eligible legal entity enrollment deliberately. Organizations normally need a D‑U‑N‑S number and someone authorized to bind the entity.
2. **Identities.** The authorized team would provision [Developer ID Application and Developer ID Installer](https://developer.apple.com/help/account/certificates/create-developer-id-certificates/) identities for direct distribution outside the Mac App Store. Keep the private keys in protected signing storage. Track renewals and recovery responsibility.
3. **Build and sign.** Start from the approved tag and a clean macOS build. Verify the pinned third-party executable and its existing signature. Preserve it byte for byte. Stop if it cannot satisfy Apple's requirements. Sign owned nested code from the inside out, then the app with Developer ID Application, hardened runtime, minimal entitlements and a secure timestamp. Verify the bundle and sign the final PKG with Developer ID Installer.
4. **Notarize and validate.** Follow [Apple's notarization workflow](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution). Submit the signed PKG with notarytool, wait for acceptance, review diagnostics and staple the ticket to the PKG. Validate the ticket, installer signature and Gatekeeper assessment. Test a quarantined download on a clean Mac with protections enabled. Generate checksums only after stapling. Verify the public copy against the final digest.
5. **Minimize routine intervention.** Begin with a dedicated signing Mac and Keychain-backed notarization credentials. Automate checks and draft preparation. Reserve enrollment, agreements, sensitive access changes and final release approval for authorized people. An optional [GitHub Actions macOS signing job](https://docs.github.com/en/actions/use-cases-and-examples/deploying/installing-an-apple-certificate-on-macos-runners-for-xcode-development) would require a protected environment, reviewed tags, pinned actions, least privilege and an ephemeral keychain. Keep secrets out of pull requests, logs, caches and artifacts. Remove temporary keys after every outcome. Use a scoped notarization credential and plan rotation and revocation.

## Portability boundaries

Share a written protocol contract, sanitized example messages, data models and expected results for percentages, time windows, reset boundaries, missing balances, token deltas and forecasts. Reuse fixtures across languages before deciding whether sharing executable code is worthwhile. Keep UI, browser callbacks, secure storage, process lifecycle, packaging and notifications platform-specific.

The [pinned Codex release](https://github.com/openai/codex/releases/tag/rust-v0.178.0) lists x86-64 Linux musl and Windows MSVC packages. Artifact availability was checked. The monitor has not been qualified on either OS. Evaluate a Linux secret service and Windows credential storage independently, including failure when secure storage is unavailable.

Android and iOS remain unqualified for both managed sign-in and usage retrieval. Desktop executable availability does not establish a mobile integration. Require provider-supported access and platform-compatible callbacks before selecting an architecture. Do not copy desktop sessions, embed private credentials or rely on undocumented endpoints.
