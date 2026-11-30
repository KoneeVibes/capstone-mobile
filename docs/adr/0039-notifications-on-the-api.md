# 0039 — Notifications on the API, and the device registered at sign-in

- **Status:** Accepted; how push reaches a device settled by [0040](0040-push-delivered-by-installation-id.md)
- **Recorded:** 2026-11-28; mark all read added 2026-11-30
- **Supersedes:** the mock and "opening marks all read" in
  [0031](0031-notifications-built-as-a-mock.md)

## Context

The backend shipped notifications, and changed sign-in to register the device
for push. Checked against the live API on 28 Nov 2026:

- `GET /notification` lists the user's notifications, newest first, in the
  usual paged envelope. An empty list has `totalPages: 0`.
- `GET /notification/{id}` returns one notification and marks it `opened`.
  There was no mark-all call. `PATCH /notification/mark-as-opened` came on
  30 Nov 2026: no body, it marks every one `opened` and answers
  `{matchedCount, modifiedCount}`. Live, `modifiedCount` counted rows that
  were already opened, despite the swagger.
- A record has `title`, `message`, `category`, `status` and a free `data`
  object. `data.caseId` is the case's path id (the UUID, not `PI-…`).
  `dispute.rejected` also carries `data.disputeId`.
- `status` is `pending`, `sent`, `opened`, `failed` or `partial`. Most of
  these are delivery states; only `opened` means the user has read it.
- `POST /auth/signin` now needs `firebaseInstallationId` (the Firebase
  Installation ID, FID) and `platform` (`android` / `ios`), and refuses
  without them. `POST /auth/signout` needs the same FID, and deactivates that
  device's registration.

## Decision

- **A remote repository replaces the mock.** The list walks
  `ApiClient.getAllPages`. The screen re-reads it on every visit and on
  pull-to-refresh, because the bell keeps the provider alive.
- **Read per tap.** A tap marks that row read at once, then calls
  `GET /notification/{id}`. A failed receipt isn't shown; the next load brings
  back the server's state. Unread rows show a dot, and the bell's dot stays
  while any row is unread. Opening the list no longer marks anything read.
- **Mark all read from the app bar** (30 Nov 2026). The icon shows while
  anything is unread. Every row turns read at once, then the app calls
  `PATCH /notification/mark-as-opened`. The counts aren't read. Unlike a
  tap's receipt, the write is the whole point, so a failure puts the rows
  back and shows `AppFailure.message`.
- **The category decides where a tap goes** (`AppNotification.target`):

  | Category | Opens |
  | --- | --- |
  | `case.pending-information` | the case chat |
  | `dispute.rejected` with a `disputeId` | that dispute |
  | every other known category with a `caseId` | the case detail |
  | no `caseId`, or a category this build doesn't know | nothing (marked read) |

  An unknown category still shows, with a generic icon, so a new backend
  category never breaks the list.
- **Route names are passed in.** The router gives `NotificationsScreen` each
  role's case detail, chat and dispute routes. Chat and dispute are top-level
  routes, so they are pushed over the list. Case detail lives in the Cases
  tab, so the app goes there (`goNamed`) instead of pushing a second shell.
- **The FID comes from a core wrapper.** `DeviceIdentity`
  (`core/utils/device_identity.dart`) wraps `firebase_app_installations` and
  returns a `Result` (ADR 0009). The auth datasource sends the FID and
  platform on sign-in and the FID on sign-out. Without an FID, sign-in fails
  with `AppFailures.deviceUnregistered` before calling the API. Sign-out stays
  best effort. `main` calls `Firebase.initializeApp` before `runApp`.

## Consequences

- Sign-in needs Firebase to answer, so a device that can't reach it can't
  sign in.
- One FID is one registration. Signing in as another user on the same
  install moves that registration to them. Signing out the earlier user then
  answers 404 "Device registration not found", which best-effort sign-out
  absorbs.
- Push delivery (`firebase_messaging`, permission prompts, opening a
  notification from the tray) is the next step. The backend registers the
  FID, not an FCM token, so how it addresses a device needs confirming first.
- A tap on a case notification leaves the list behind. Back from the case
  goes to the Cases list, not to Notifications.
