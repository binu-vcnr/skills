---
name: vcnr-mobile
description: VCNR's architecture and design rules for mobile apps on Android and iOS, on any stack (React Native or Expo, Flutter, native Kotlin and Swift). Read BEFORE starting a mobile app, adding a mobile screen or feature, changing the app shell, navigation, offline sync, push notifications, device features, releases or over-the-air updates. Covers server-driven UI as the default architecture (a native shell and component registry, versioned screen documents from the server, declarative actions, capability and version negotiation, fallbacks and minimum versions), the hybrid rule for what stays native, Android (Material) and iOS (Human Interface Guidelines) conventions, accessibility, performance and battery budgets, offline-first sync, device permissions, security, store releases, staged rollouts and over-the-air updates.
---

# VCNR mobile apps (Android and iOS)

Every VCNR app runs on **both Android and iOS** from one product, built on **server-driven UI (SDUI)**: the app is
a native shell with a library of components, and the server decides which screens exist and what they show. New
screens and changes ship from the server without a store release. Visual rules are in `vcnr-frontend-design`
(section 11, the mobile pattern), client engineering in `vcnr-frontend-engineering`, tests in
`vcnr-mobile-testing`. The project's CLAUDE.md names the stack.

## 1. Ask before building

- Platforms and minimum OS versions (for example Android 8 or later, iOS 15 or later), phones only or tablets too.
- Which journeys must work **offline**, and for how long.
- Device features needed: camera, location (foreground or background), biometrics, files, NFC, Bluetooth, kiosk
  or shared-device mode.
- Distribution: public stores, private or enterprise distribution, managed devices (MDM).
- Update policy: over-the-air updates allowed or not, forced-update rules, support window for old versions.

## 2. Server-driven UI: the architecture

**The shell (native, shipped in the store build):** start-up, sign-in, navigation container, theme and tokens, the
component registry, the screen renderer, network and cache layer, offline store and write queue, push
notifications, device-feature bridges, crash reporting.

**Screen documents (from the server):** a declarative description of one screen.

- A **versioned schema** (JSON or an equivalent) is the contract between server and app, published and validated on
  both sides. A screen document has: an id and version, title, layout, a tree of components with their properties,
  data (inline, or a data source the app fetches), and actions.
- **Components** come only from the registry: layout (stack, grid, section, card), content (text, figure, list row,
  avatar, badge, chart), input (text, number, date, choice, toggle, file, signature), and the product's own (the
  hero card, the tab bar items, icon tiles). Each component has a documented property schema and the minimum app
  version that knows it.
- **Actions are declarative and allow-listed:** navigate to a screen, open a URL or deep link, submit a form to a
  named REST endpoint, call a native feature (scan, capture photo, pick location), refresh, show a confirm, share.
  Never executable code in a screen document.
- **Writes go through the normal API**, with the same validation, permissions and audit as the web. The screen
  endpoint only describes UI; it is not a back door for data.
- **The server shapes the screen per user:** it includes only what the user may see and do (permissions, role,
  tenant, feature flags, language), so the app never hides restricted data by itself.

**Negotiation and compatibility**

- Every screen request sends the app version, schema version, platform, OS version, locale, text scale and dark
  mode. The server answers with a document the app can render.
- The server never sends a component or action the app version does not know; it falls back to an older form or a
  simpler component. The app renders an unknown component as a neutral "update the app to see this" card, never a
  crash or a blank.
- A **minimum supported version** per platform: below it the app shows a friendly forced-update screen with a store
  link. Deprecated components have a published removal date.
- Caching: each document has an ETag or version; the app keeps the last good copy, renders it at once, and refreshes
  in the background. Critical screens (home, sign-in, the offline journeys) have a **bundled default** so a first
  launch without network still works.
- Keep documents small (budget per screen), paginate lists inside them the same way as the web (10 rows).

## 3. What stays native (the hybrid rule)

SDUI for content, lists, forms, dashboards, settings and most journeys. **Native** (in the shell, reached by an
action) for what must be fast, offline or close to the device: sign-in and biometrics, camera and scanning,
location and geofencing, punch or check-in style actions that must work offline, signature capture, kiosk and
shared-device modes, payments SDK screens, and anything with strict animation or latency needs. A native screen
still reads its texts and options from the server where it can.

## 4. Platform design: Android and iOS

Follow each platform's conventions (Material on Android, the Human Interface Guidelines on iOS) inside the
product's own identity: same brand, platform-correct behaviour.

- **Navigation:** Android system back (button and gesture) always goes back or closes the top layer, predictive back
  where supported; iOS swipe-from-edge back on every pushed screen. Tabs for top-level sections, at most five.
- **Layout:** safe areas on both (notches, home indicator, Android edge-to-edge and system bars); respect the
  keyboard (inputs scroll into view, the primary button stays reachable); one-handed reach for the main action.
- **Touch targets:** at least 44 by 44 points on iOS and 48 by 48 dp on Android, 8 apart.
- **Text:** honour Dynamic Type on iOS and font scale on Android up to the largest setting without clipping;
  layouts grow, never truncate key information.
- **Dark mode** from the system setting, with a manual override; **reduced motion** honoured.
- **Platform controls** where users expect them: date and time pickers, share sheet, photo picker, system
  notifications settings. Haptics for confirmations, used sparingly.
- **Permissions:** asked just in time, after a screen that explains why (never at first launch for everything);
  "denied" and "allow once" handled with a way forward; background location only with a clear reason and the
  store's declaration.
- **Notifications:** Android notification channels per kind; iOS provisional or explicit permission; every
  notification opens the exact screen (deep link) and respects quiet hours and the user's choices.
- **Accessibility:** every component in the registry has labels, roles and states for TalkBack and VoiceOver, a
  logical reading order and visible focus; colour contrast as on the web (WCAG 2.2 AA).
- **Tablets and foldables:** layouts adapt to width (two panes where useful); rotation keeps the user's place.
- **Languages:** all texts from the server or resource files, right-to-left ready, Indian number grouping where the
  user is in India.

## 5. Performance and battery

- Budgets, measured on a mid-range Android phone and an older supported iPhone: cold start to first usable screen
  under 2 seconds, screen transitions under 300 ms, 60 frames per second on scroll (no dropped frames on lists),
  app download size budget set per project.
- Lists virtualised; images sized for the device, cached, placeholder while loading.
- Network: timeouts, retries with backoff for safe requests only, idempotency keys on writes, an offline banner.
- Background work only through the platform schedulers (WorkManager on Android, BGTaskScheduler on iOS, or the
  stack's wrapper), batched, and never a polling loop. Location in the background only when the feature needs it.

## 6. Offline first

- A local database (for example SQLite through the stack's binding, Room, Core Data, Drift, WatermelonDB) holds the
  data the offline journeys need, encrypted where it holds personal data.
- Writes made offline go to a **queue** with an idempotency key, the time of the action and the device id; the
  server accepts them later and applies explicit conflict rules (server wins, last write wins per field, or a
  review queue) that the developer agrees up front.
- The user always sees the sync state (synced, waiting, failed with a reason and a retry).
- Sign-out wipes local data and tokens.

## 7. Security

- Tokens in secure storage (Keychain, Keystore-backed storage), short-lived access tokens with refresh rotation;
  biometrics unlock a stored session, they are not the identity.
- TLS only; certificate pinning where the risk justifies it, with a rotation plan. No secrets or third-party keys in
  the app bundle.
- Deep links and app or universal links validated; screen documents only from the product's own server.
- Sensitive screens (bank details, identity numbers) hidden from the app switcher snapshot and, where required,
  from screenshots. Root or jailbreak detection only where the risk and the project ask for it.
- Store privacy declarations (App Store privacy labels, Google Play data safety) kept true to what the app does.

## 8. Releases and updates

- One versioning scheme for both platforms; release notes per version.
- Store builds signed with keys kept out of the repository (a secrets store or the build service); staged rollout
  (for example 5, 20, 50, 100 percent) with a crash-free gate (for example 99.5 percent sessions) before widening.
- **Over-the-air updates** of the app's own code and assets where the stack and store rules allow it (for example
  Expo Updates or a self-hosted update server for React Native, code push for Flutter with its limits): signed
  bundles, tied to the native runtime version they need, staged, with one-step rollback. Native changes always go
  through the store.
- SDUI changes are the normal way to change screens; they are versioned, reviewed and can be rolled back like code.
- Crash reporting and privacy-respecting usage analytics (consent where required) from the first release.

## 9. Definition of done for a mobile feature

1. Works on Android and iOS at the minimum and latest supported versions, phone and (if in scope) tablet.
2. Screens are SDUI documents from the registry, or native for a reason in section 3; unknown-component fallback
   and minimum-version rules hold.
3. Platform conventions in section 4 met: back behaviour, safe areas, text scale, dark mode, permissions,
   TalkBack and VoiceOver.
4. Offline journeys work with the network off and sync correctly when it returns.
5. Performance budgets met on the reference devices.
6. Tests in `vcnr-mobile-testing` pass, including old-app-version against new-server compatibility.
