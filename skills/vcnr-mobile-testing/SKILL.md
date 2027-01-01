---
name: vcnr-mobile-testing
description: VCNR's testing rules for mobile apps on Android and iOS, on any stack (React Native or Expo, Flutter, native Kotlin and Swift). Read BEFORE writing or changing mobile tests and before calling any mobile feature or release done. Covers the test layers for a server-driven UI app (unit, component per registry item, screen-document contract tests across app versions, renderer tests, API integration, end-to-end on emulators, simulators and real devices), the device and OS matrix, network and offline tests, permissions and app lifecycle, accessibility with TalkBack and VoiceOver, performance, memory and battery, security checks, push and deep links, upgrade and over-the-air update tests, release gates and safe use of test devices.
---

# VCNR mobile testing

Mobile apps fail in ways the web does not: many devices and OS versions, no network, permissions taken away, the
app killed in the background, old app versions still in use for months. This skill adds those to the general rules
in `vcnr-testing` (layer order, coverage floors, test data isolation). Tool names are examples; the project's
CLAUDE.md names its own.

## 1. Layers for a server-driven UI app

| Layer | What it proves | Examples of tools |
|---|---|---|
| Unit | view models, state, formatters, money, the offline queue, the screen-document parser | JUnit or Kotest, XCTest, Jest, Flutter test |
| Component | each registry component renders every state (loading, empty, error, long text, largest text size, dark mode, right-to-left) and fires its actions | Compose UI tests, XCTest or SwiftUI previews with snapshots, React Native Testing Library, Flutter widget tests, screenshot tests (for example Paparazzi, swift-snapshot-testing) |
| Contract | every screen document the server can send validates against the schema, **for every app version still supported** | JSON Schema validation in the server's test suite, golden screen fixtures |
| Renderer | the app renders each golden fixture without errors; unknown components show the update card; below the minimum version shows the forced-update screen | component or widget tests fed with fixtures |
| API integration | the app's client against the real API on a test database: auth, pagination, validation errors, idempotent offline writes | the stack's HTTP test tools against a test server |
| End to end | real journeys on emulators, simulators and real devices, as each persona | Maestro, Detox, Appium, Espresso, XCUITest, Flutter integration tests |

- The server owns the contract tests: a change to a screen document cannot merge unless it validates for the oldest
  supported app version.
- Keep golden screen fixtures in the repo and record new ones when the server changes a screen on purpose.

## 2. Device and OS matrix

- Test on: the minimum and latest supported Android and iOS versions, a small phone, a large phone, a tablet if in
  scope, and a **low-end Android** phone (slow CPU, little memory). Notch and no-notch, gesture and button
  navigation on Android.
- Emulators and simulators for every commit; a device cloud (for example Firebase Test Lab, BrowserStack, AWS Device
  Farm) or a device lab for the matrix before release; at least one real device of each platform for every release.

## 3. Conditions the web never meets

- **Network:** offline from the start, offline in the middle of a journey, airplane mode during sync, slow and
  flaky networks (throttled), switching Wi-Fi to mobile data. Writes made offline sync exactly once when the network
  returns; conflicts follow the agreed rule; the user sees the sync state.
- **Permissions:** allow, deny, allow once, "don't ask again", and permission revoked later in system settings while
  the app is in the background. Each path has a way forward.
- **Lifecycle:** send to background and return, the OS killing the app, cold start from a notification or deep
  link, rotation, split screen, low memory, incoming call during a form. The user returns to the same place with
  their input kept.
- **Settings:** largest text size, bold text, dark mode, reduced motion, a right-to-left language, the device's
  time zone and 12 or 24 hour clock, Indian number grouping.
- **Time:** device clock wrong or changed; actions record server time, not only device time.

## 4. Accessibility

- Every screen passes the platform accessibility scanner (Android Accessibility Scanner, Xcode Accessibility
  Inspector or the equivalent automated checks in UI tests) with no serious issues.
- Manual pass with TalkBack and VoiceOver on each new journey: every control announced with its name, role and state,
  a logical order, no trapped focus; the journey can be completed without sight.
- Touch targets at least 44 points (iOS) and 48 dp (Android), checked in component tests.

## 5. Performance, memory and battery

- Measured on the reference low-end Android and an older supported iPhone, in a release build: cold start, screen
  transition, scroll frame rate, app size. Compare with the budgets in `vcnr-mobile` section 5 and fail the build on a
  regression beyond the agreed margin.
- Memory: open and close the heaviest screens 20 times; memory returns to its baseline (no leak). Profile with the
  platform tools (Android Studio profiler, Instruments).
- Battery and background: no wake locks or polling left running; background tasks only through the platform
  schedulers; location in the background only where the feature needs it.

## 6. Security checks

- A static and dynamic scan of the release build (for example MobSF): no secrets or keys in the bundle, no debug
  flags, no cleartext traffic, exported components locked down on Android.
- Tokens only in secure storage; local data encrypted where it holds personal data; sign-out wipes both.
- Deep links and app or universal links with bad or hostile parameters are refused safely.
- Certificate pinning (where used) refuses a proxy certificate; sensitive screens hidden from the app switcher.
- IDOR as a second user through the app's own API calls, as in `vcnr-testing`.

## 7. Push notifications and deep links

- Each notification type arrives on both platforms (foreground, background, app killed), opens the exact screen,
  and respects the user's choices and quiet hours. Android channels exist and are named.
- Every deep link works from a cold start and when already signed in or signed out (signed out: sign in, then land
  on the target).

## 8. Upgrades and updates

- **Old app, new server:** the oldest supported app version runs its main journeys against the new server build
  (the contract tests cover documents; this proves the journeys).
- **App upgrade:** install the previous store version with data, upgrade, and check the local database migration,
  the queued offline writes and the signed-in session all survive.
- **Over-the-air update:** an update applies on the next start, a bad update rolls back in one step, and an update
  never lands on a native runtime it was not built for.
- **Forced update:** below the minimum version, the app shows the forced-update screen and nothing else.

## 9. Release gates

1. All layers green; contract tests pass for every supported app version.
2. The device matrix run passes; real-device check on both platforms.
3. Accessibility scan clean and the TalkBack and VoiceOver pass done for new journeys.
4. Performance within budget; no memory leak.
5. Security scan clean.
6. Internal testing track or TestFlight build used by the team; store pre-launch reports reviewed.
7. Staged rollout watched: crash-free sessions above the gate (for example 99.5 percent) before each widening.

## 10. Test devices and data

- Automated and destructive tests run only on emulators, simulators, device-cloud devices or dedicated test phones.
  **Never** clear data, uninstall or reset apps on a person's own phone; ask first even for a harmless reinstall.
- Test accounts and fictitious data only; no real personal data on test devices or in device clouds.
- Screens recorded for bug reports follow the same privacy rules (no real people's data).
