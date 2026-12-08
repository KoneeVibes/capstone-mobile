# 0040 — Push delivered to the Firebase Installation ID

- **Status:** Accepted; how a tap finds its destination settled by
  [0041](0041-a-push-opens-from-its-own-category.md)
- **Recorded:** 2026-11-28; push names its record from 2026-11-30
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

On 30 Nov 2026 the backend said a push now carries the notification `id`
and `category`. On the wire (Android, two pushes) `data` is
`{caseId, notificationId}`: the id, but still no category.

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
- **A tap opens what the list would.** The app reads the push's record with
  `GET /notification/{notificationId}`, which also marks it opened, as a tap
  in the list does. The record's `target` decides where the tap goes, through
  the same `openNotificationTarget` the list uses. If that read fails, or the
  category is one this build doesn't know, the push opens its case
  (`pushTarget`). Until 30 Nov a push had no id and was matched to the
  newest record for its case in the list. That guess is gone. A tap that launched the app waits until the session is
  restored and the splash has handed off, and is dropped if the user signs
  out first. The role's routes are passed in (`clientNotificationLinks` /
  `staffNotificationLinks` in `app_router.dart`). The chat, opened by path id
  alone, titles itself from the case's `trackingId` once loaded.
- **On screen, a snackbar.** The system shows no banner while the app is in
  front, so a push that arrives then shows its title in a snackbar with
  "View", and re-reads the list for the bell. Resuming the app re-reads it
  too, for pushes that landed in the background.
- **Read what is sent.** FCM `data` values are strings. `fromPush` reads
  `notificationId` and `caseId` flattened onto the push, and the title and
  body from the `notification` block. Everything else comes from the record.

## Consequences

- iOS needs the APNs auth key uploaded in the Firebase console, the Push
  Notifications entitlement (`Runner/Runner.entitlements`, `aps-environment`)
  and the `remote-notification` background mode. Real APNs delivery needs a
  device.
- Android shows pushes on FCM's default channel, with the launcher icon. A
  heads-up channel and a monochrome icon were considered and dropped.
- A push with no `notification` block (data only) shows nothing in the tray.
  The backend sends one today.
- A tapped push costs one request before it opens. Over a cold host that can
  take ~23 s, so the push opens late rather than at the wrong place.
- Checked live on Android 15 (Galaxy S21 Ultra), 28 Nov 2026: registration;
  with the app open, the snackbar's View opening the case; backgrounded and
  closed, a tray tap opening the chat. Each marked its notification read.
  iOS waits on the Apple developer account.
- The app has no background message handler. Nothing needs one while pushes
  are display notifications.
