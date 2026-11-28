# 0040 — Push delivered to the Firebase Installation ID

- **Status:** Accepted
- **Recorded:** 2026-11-28
- **Settles:** the open question in [0039](0039-notifications-on-the-api.md)'s
  consequences: how the backend addresses a device

## Context

ADR 0039 registers the Firebase Installation ID (FID) at sign-in, and noted
that FCM had been addressed by a registration token. The backend lead
confirmed on 28 Nov 2026 that token sends are deprecated and the backend
sends to the FID instead. FCM's HTTP v1 `Message` now has an `fid` target,
and `token` is deprecated in its favour. On the device, firebase_messaging 17
adds `register()` / `onRegistered` for FID registration and deprecates
`getToken()` / `onTokenRefresh`. FID registration is opt-in:
`firebase_messaging_installation_id_enabled` in the Android manifest,
`FirebaseMessagingInstallationIdEnabled` in the iOS `Info.plist`.

The backend lead also said a push carries the same fields as the
`GET /notification` record. On the wire (28 Nov 2026, Android) it does not.
`data` is only `{caseId}`, with the title and body in the `notification`
block, and no notification `id` or `category`. He confirmed:

- Every category is pushed.
- Re-registering at the next sign-in is enough when the FID changes. There
  is no call to update it mid-session.

## Decision

- **No token ever leaves the device.** Sign-in already sends the FID (ADR
  0039). The app turns FID registration on and calls `register()`, and never
  reads a token.
- **`PushMessaging`** (`core/utils/push_messaging.dart`) wraps
  firebase_messaging (ADR 0009). `enable()` asks permission, registers and
  returns a `Result`. A refusal is `AppFailures.notificationsOff`, which
  nothing shows yet. `received` streams pushes that arrive on screen;
  `opened` streams taps, replaying the push that launched the app first.
- **Ask once signed in.** `PushNotificationHandler` (notifications feature,
  mounted in `app.dart` above the router) calls `enable()` when a session
  starts or is restored, not on first launch.
- **A tap opens what the list would.** Without an id, a push is matched to
  the newest record for its `caseId` in a fresh read of the list
  (`resolvePush`). That record's `target` decides where the tap goes, through
  the same `openNotificationTarget` the list uses. It is marked read with
  `GET /notification/{id}`, as a tap in the list is. A push with no matching
  record, or of a category this build doesn't know, opens its case
  (`pushTarget`). A tap that launched the app waits until the session is
  restored and the splash has handed off, and is dropped if the user signs
  out first. The role's routes are passed in (`clientNotificationLinks` /
  `staffNotificationLinks` in `app_router.dart`). The chat, opened by path id
  alone, titles itself from the case's `trackingId` once loaded.
- **On screen, a snackbar.** The system shows no banner while the app is in
  front, so a push that arrives then shows its title in a snackbar with
  "View", and re-reads the list for the bell. Resuming the app re-reads it
  too, for pushes that landed in the background.
- **Read defensively.** FCM `data` values are strings. `fromPush` reads
  `caseId` and `disputeId` flattened onto the push (as sent), as JSON text,
  or as a map. It reads the id from `id`, `_id` or `notificationId`, so a
  later payload that names its record skips the list lookup.

## Consequences

- iOS needs the APNs auth key uploaded in the Firebase console, the Push
  Notifications entitlement (`Runner/Runner.entitlements`, `aps-environment`)
  and the `remote-notification` background mode. Real APNs delivery needs a
  device.
- Android shows pushes on FCM's default channel, with the launcher icon. A
  heads-up channel and a monochrome icon were considered and dropped.
- A push with no `notification` block (data only) shows nothing in the tray.
  The backend sends one today.
- Two notifications for the same case arriving close together both open the
  newer one's target, until pushes carry their own `id` (asked of the
  backend).
- Checked live on Android 15 (Galaxy S21 Ultra), 28 Nov 2026: registration;
  with the app open, the snackbar's View opening the case; backgrounded and
  closed, a tray tap opening the chat. Each marked its notification read.
  iOS waits on the Apple developer account.
- The app has no background message handler. Nothing needs one while pushes
  are display notifications.
