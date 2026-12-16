# Architecture and data boundaries

The SwiftUI views in Sources/App are hosted by AppKit. Monitor.swift owns refresh scheduling, sign-in state, measurements and notifications. Sources/Core contains protocol handling, response parsing, formatting, estimates and help text.

## Connection lifecycle

1. Server.swift resolves Contents/Helpers/codex inside the bundle and checks the expected SHA-256. Missing, linked or altered helpers are rejected. There is no system CLI fallback.
2. Launch Codex App Server 0.178.0 over local standard input/output with an explicit environment, a private CODEX_HOME and managed ChatGPT sign-in. The real user home supports macOS Keychain access.
3. Initialize the session and read account/read. The monitor requires its own enrollment marker. When needed, account/login/start opens the official browser flow. The server handles the callback. The client handles account/login/completed and supports cancellation and account/logout.
4. Refresh reads account/rateLimits/read and account/usage/read. Response fields and availability depend on the service and runtime. There is no model request in the monitoring path.

## Privacy and limitations

The profile is under ~/Library/Application Support/PersonalAI Credit Monitor Standalone/ManagedCodex-Encrypted. The internal name preserves compatibility. The runtime requests Keychain-backed storage. The app rejects unexpected auth.json or config.toml and checks profile ownership and permissions. Local preferences include the optional display alias and alert settings. Treat the entire profile as private.

The helper is a full Codex executable, not an OS-enforced read-only sandbox. Its digest check does not defend against replacement of the entire unsigned distribution. Browser sessions and provider-side effects are outside the monitor’s control. This project has no developer-operated account service. OpenAI handles authentication and usage requests. The upstream runtime may maintain its own local state.

[Codex App Server](https://developers.openai.com/codex/app-server/) · [Pinned runtime source](https://github.com/openai/codex/tree/rust-v0.178.0)
