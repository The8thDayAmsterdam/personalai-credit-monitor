<img src="Resources/Logo.png" width="92" alt="PersonalAI Credit Monitor icon">

# PersonalAI Credit Monitor

**A fuel gauge for Codex on Apple silicon.** Developed by The8thDay.

When I drive, a glance at the fuel gauge tells me whether I can reach my destination. I wanted the same reassurance while working with AI. This little Mac app helps me decide whether to start another task now or wait for my allowance to reset.

[Independent review and known limitations](docs/REVIEW.md) · [Proposed roadmap and signing plan](docs/ROADMAP.md)

## Get started

1. Open **Releases → v0.4.1** and download the arm64 PKG and SHA256SUMS. [Verify the download](docs/USER-GUIDE.md) before opening it.
2. Choose **Install for me only** or install for all users. Open PersonalAI Credit Monitor from Applications.
3. Choose **Sign in with ChatGPT** and complete sign-in directly with OpenAI in your browser. An existing monitor session can be reused.

Requires an Apple silicon Mac, macOS 13 or later (build target), internet and a ChatGPT account with Codex access. English interface. Codex is bundled. No separate CLI, API key or PersonalAI setup is required.

**Early release.** The installer is unsigned and the app is ad hoc signed. This release has no Apple notarization. Gatekeeper may block it. Keep macOS protections enabled. You can [build from source](docs/BUILD.md).

## What you can see

| View | What it tells you |
| --- | --- |
| Overview | Remaining and used allowance, reported windows, resets, credit balance and change during a measurement |
| Activity | Daily token totals, peak day, latest change and explanations for the numbers |
| Account | Plan and sign-in state, with controls to switch accounts or sign out |
| Settings | Appearance, refresh frequency, usage thresholds and optional notifications |

A zero credit balance can coexist with remaining plan allowance. Token activity is account-wide and cannot be converted into a bill from this display. Checking usage does not start a model turn.

[User guide](docs/USER-GUIDE.md) · [Build and test](docs/BUILD.md) · [Architecture and privacy](docs/ARCHITECTURE.md) · [Release history](CHANGELOG.md) · [Contributing](CONTRIBUTING.md) · [Security](SECURITY.md)

Independent community project. No affiliation with or endorsement by OpenAI. Original work is [MIT licensed](LICENSE). The bundled runtime has [separate terms](THIRD-PARTY-NOTICES.md).
