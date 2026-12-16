# Using the monitor

## Verify and install

Save the PKG and SHA256SUMS together in Downloads with their original filenames. In Terminal run

```sh
cd ~/Downloads
shasum -a 256 -c SHA256SUMS
```

Expect OK for PersonalAI-Credit-Monitor-0.4.1-arm64.pkg. Stop on mismatch. The checksum detects file changes but does not verify publisher identity. Download only from the project release. The unsigned installer may be blocked by macOS.

The published v0.4.1 checksum works in Downloads. Locally generated manifests from this version expect the PKG under `dist/`. See the [packaging finding](REVIEW.md).

Quit any earlier copy. The user installation goes in ~/Applications and the system installation in /Applications. Choose one location to avoid duplicates. The system option can require a Mac administrator. Installation itself requires no ChatGPT credentials.

## Reading the numbers

- **Allowance** is a percentage for the stated time window. A 168-hour window is a week. If 9% was consumed, 91% remains in that window. Other limits can still apply.
- **Credits** are a separate balance reported by Codex. The display is not a purchase or billing ledger.
- **Reset** is the reported reset time. The countdown is based on the Mac clock. Estimates depend on recent usage and may change.
- **Activity** uses reported dates. A missing day is unknown. The latest reported date may be earlier than today. Select a bar for its total. The delta compares the last two reported dates. Peak day can be outside the chart.
- **Measurement** compares two account snapshots. Work on another device and delayed reporting can affect the result. A token is a piece of text or code. Counts do not establish credit cost.

## Controls and recovery

Refresh defaults to 15 minutes. In 0.4.1, Manual stops scheduled polling. Server notifications and account changes can still trigger updates. Choose manual or 5, 15, 30 or 60 minutes. After four successive failures polling pauses. Check connectivity and choose Refresh. Notifications run while the app is open. Zero disables a usage threshold. Rate thresholds use percentage points per hour.

Use Account to sign out or switch. Your browser may remember an OpenAI session. If sign-in fails, cancel and retry with a new browser tab. Check Keychain availability. Never copy a CLI profile into the app. If the bundled component fails validation, restore a verified build.

To remove the app, sign out first if you want to end its session, quit and move the installed app to Trash. Removing the app alone may leave user preferences and session data. Keep profile files private.
