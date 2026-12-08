# Navigation and auth

[go_router](https://pub.dev/packages/go_router), configured in
`core/navigation/app_router.dart`. Navigate by **name**
(`context.goNamed(AppRoutes.loginName)`), so a path change is made in one place.

## Route map

```
/splash                          wordmark; waits for the session restore
/onboarding                      once per install
/login
/register
  /register/verify               sign-up code
/forgot-password
  /forgot-password/verify        reset code
  /forgot-password/reset         new password
  /forgot-password/done          password changed

/staff  → /staff/dashboard       staff shell
  Dashboard  /staff/dashboard    (+ track/:trackingId, search-property,
                                    quote/:invoiceId?trackingId=)
  Cases      /staff/cases        (+ :caseId)
  Staff      /staff/members
  Profile    /staff/profile

/client → /client/home           client shell
  Home       /client/home        (banner and recent searches go to Search)
  Search     /client/search      (+ track/:trackingId, property,
                                    quote/:invoiceId?trackingId=)
  Cases      /client/cases       (+ :caseId, :caseId/pay,
                                    :caseId/track/:trackingId)
  Profile    /client/profile

Full screen, above the shells (no bottom bar):
  /staff/chat/:caseId                    case conversation (staff side)
  /staff/disputes/:caseId/:disputeId     answer a dispute
  /client/chat/:caseId                   case conversation (client side)
  /client/disputes/:caseId/new           raise a dispute
  /client/disputes/:caseId/:disputeId    follow a dispute
  /{staff|client}/account/edit           update profile
  /{staff|client}/account/password       "Check your mail": the reset code
    .../password/reset, .../password/done  new password; password changed
  /{staff|client}/notifications          notifications (ADRs 0031, 0039)

/legal/privacy-policy, /legal/terms   the legal pages, full screen; linked
                                      from Register and Profile
```

Each shell is a `StatefulShellRoute.indexedStack`, so every tab keeps its own
history. `AppShell` draws the bottom bar from `AppShell.staffTabs` or
`AppShell.clientTabs`. **Tab order must match branch order**; a debug assert
fails if the counts differ. A branch can be hidden (`hiddenBranches`) without
changing that order: the Staff tab is dropped for roles that cannot list staff.
Both shells mount the same Cases screens; the detail screen reads the session
and draws a staff or a client layout ([ADR 0017](adr/0017-case-actions-and-disputes.md)).
The full-screen routes sit under `/staff` or `/client`, so the redirect keeps
each role on its own copy without a rule of its own. The tracking lookup and the property search are mounted the
same way — staff Dashboard and client Search — with route names passed in.
The quote is a sibling of the form, not its child: the form replaces itself
with the quote once the case exists, so back never returns to a filled-in form
that would file it twice.
Why two shells: [ADR 0005](adr/0005-one-app-two-role-shells.md).

## The redirect

One pure function, `redirectFor` (`core/navigation/app_redirect.dart`), decides
every redirect and is unit-tested on its own:

| Who | Where | Goes to |
| --- | --- | --- |
| anyone | `/splash`, `/legal/*` | stays |
| signed out, onboarding not seen | anywhere else | `/onboarding` |
| signed out, onboarding seen | `/onboarding` | `/login` |
| signed out, onboarding seen | a sign-in screen | stays |
| signed out, onboarding seen | anything else | `/login` |
| signed in | `/`, onboarding or a sign-in screen | their home tab |
| signed in | the other role's shell | their home tab |
| staff without `canViewStaff` | `/staff/members` | the dashboard |

The router re-runs it whenever `sessionProvider` or `hasSeenOnboardingProvider`
changes (`refreshListenable`). So **a successful sign-in or sign-out needs no
navigation code**: change the session, and the user is moved.

## The session

```
SecureStore ◀── AuthRepository ◀── AuthSessionNotifier ──▶ sessionProvider (core)
  (token, staff role)              (AuthSession?)           (SessionUser?)
```

- **Sign-in** returns a JWT, stored in the Keychain / Keystore. Its payload is
  `{id, type, iat, exp}`; `type` is `staff`, `registered-client` or
  `guest-client`. Both client types share the client shell. An unknown type is
  refused with `AppFailures.unsupportedAccount` and never stored.
- **The token is decoded on the device, never verified.** The device has no key,
  and the server checks every request. There is no `/me` endpoint, so the app
  knows the user's id and type from the token, and keeps the email typed at
  sign-in alongside it (`SessionUser.email`). The property search locks a
  client's applicant email to it, because a client's cases are listed by
  `applicantEmail`. A session stored before this has no email until the next
  sign-in.
- **Device.** Sign-in sends this install's Firebase Installation ID and
  platform, and the API refuses it without them; sign-out sends the same ID to
  deactivate the registration. No ID, no sign-in
  ([ADR 0039](adr/0039-notifications-on-the-api.md)). Push is sent to that ID;
  the app asks permission once signed in, and a tapped push opens what the
  notification list would, from the category the push itself carries
  ([ADR 0040](adr/0040-push-delivered-by-installation-id.md),
  [ADR 0041](adr/0041-a-push-opens-from-its-own-category.md)).
- **Staff role.** For a staff token, sign-in also reads `GET /staff/{id}` for
  the role and fails if it cannot (a 403 reads as `regular`). The role is
  stored with the token, and `SessionUser.permissions` (`StaffPermissions`,
  `core/session/`) turns it into what the UI may show. Rules and reasoning:
  [ADR 0011](adr/0011-staff-role-from-own-record.md).
- **Restore.** On launch the splash waits for `sessionRestoreProvider`: the
  stored token, minus one that has expired. A staff session opens with its
  stored role and re-reads it in the background. Tokens last 24 hours; there is no
  refresh, so an expired session means signing in again. A fresh install that
  has not seen onboarding discards any token left in the Keychain, which
  survives an uninstall on iOS.
- **Expiry while in use.** A 401 on an authenticated request calls
  `AuthSessionNotifier.expire()`. It clears the session once, however many
  requests failed together, and leaves a notice that the login screen shows
  ("Your session has expired").
- **Sign-out** tells the server (best effort), then forgets the token whatever
  the server says. The sign-out call's own 401 is not mistaken for an expiry;
  the login screen confirms with "You've been logged out."
- **Deleting the account** (registered clients only, Profile → Delete account)
  calls `DELETE /profile`, then ends the session through
  `accountClosedHandlerProvider` without a sign-out call; the login screen
  confirms with "Your account has been deleted."
  ([ADR 0035](adr/0035-account-deletion-through-the-profile-endpoint.md)).
  All three notices are one `sessionEndNoticeProvider` value, consumed once.
- **Per-user data** resets on any session change; see
  [State management](state-management.md#one-users-data-watches-the-session).

## The code flows

Codes are six digits, emailed, valid for about ten minutes, and the server
refuses a second code for the same email for ten minutes. The code screen counts
those ten minutes down before offering "Send code again".

**Sign-up (clients only):** register form → `POST /auth/signup` → code screen →
`POST /auth/verify-otp` (`otpType: sign-up`, every user field again) → automatic
sign-in with the password just typed → client home. The form's details stay in
memory (`signUpFlowProvider`) until then; a restart mid-flow starts again.

**Password reset:** email → `POST /auth/forgot-password` → code screen →
new-password screen → `POST /auth/verify-otp` (`otpType: password-reset`, only
`password` and `confirmPassword`) → "Password changed". The API checks the code
**only together with the new password**, so the code screen just collects it. A
rejected code sends the user back to the code screen with "Wrong code, please
try again".

**New passwords** (sign-up and reset) need at least 8 characters, a number and
a special character (anything not a letter, digit or space) —
`Validators.password`. Whether the backend enforces the same rule is
unconfirmed. Sign-in only asks for a value, so a password set before the rule
still works.

Staff accounts are created by a super-admin or admin (`POST /staff`) and never
register. No
password is issued: a new staff member sets one through "Forgot password".

Signed in, Profile → Reset password runs the same code-and-password flow on
full-screen routes of its own: the code goes to the sign-in email, is typed on
"Check your mail", and "Back to profile" ends it
([ADR 0032](adr/0032-signed-in-password-reset-and-account-deletion.md)).

## Not yet built

- Deep links. None are configured and Flutter's own handling is switched off
  on both platforms
  ([ADR 0038](adr/0038-android-backup-and-deep-linking-off.md)), so the app
  always starts at `/splash`. If they are added, `redirectFor` must hold a cold-start link until the session
  restore finishes. Otherwise the link is judged while the session still reads
  as signed out, and lands on onboarding or login.
