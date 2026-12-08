# 0041 — A push opens from its own category

- **Status:** Accepted
- **Recorded:** 2026-12-08
- **Supersedes:** "A tap opens what the list would" and "Read what is sent" in
  [0040](0040-push-delivered-by-installation-id.md)

## Context

ADR 0040 had a tapped push read its record with `GET /notification/{id}`
before opening. That read was never about the record: it was about the
`category`, the one field a push did not carry and the one that decides where
a tap goes (the table in [0039](0039-notifications-on-the-api.md)). It cost a
request in front of every tap — about 23 s over a cold host.

The backend added `category` to the push. On the wire (Android 15, Galaxy S21
Ultra, 8 Dec 2026), two pushes:

```
data {caseId: 7e3818a4-…, notificationId: 31813c57-…,
      category: case.pending-information}
data {caseId: 7e3818a4-…, notificationId: e2dc6306-…,
      category: case.accepted}
```

A push carries its record's `data` plus `category`. A `dispute.rejected`
record's `data` is `{caseId, disputeId}` — no `notificationId` — so a dispute
push should name its dispute and may name no record. No dispute push was
observed; the app is written for both.

## Decision

- **The push places itself.** `fromPush` reads `category` and `disputeId`
  alongside `notificationId` and `caseId`, and `AppNotification.target`
  decides the destination exactly as it does for a row in the list.
- **The record is still read, but nothing waits for it.** That read is what
  marks the notification `opened`, as a tap in the list does, so it stays —
  fired and not awaited, its failure unshown, the list re-read when it
  answers.
- **A push that cannot place itself reads first**, as before
  (`pushOpensItself` in `notification_links.dart`): a category missing or one
  this build doesn't know, or a rejected dispute that names no `disputeId` —
  which `target` would otherwise send to the case rather than the dispute. If
  that read fails the push still opens its case (`pushTarget`, unchanged).
- **A push with no `notificationId`** opens from its category and marks
  nothing read; there is no record to read.

## Consequences

- A tap opens with no request in front of it. The cold-host wait in 0040 is
  gone, and the destination no longer depends on the read succeeding.
- The snackbar's "View" now honours the category too: a
  `case.pending-information` push that arrives with the app open goes to the
  **chat**, where before it went to the case detail. That matches 0039's
  table; it is a visible change from the 28 Nov run.
- A dispute push would mark nothing read until the backend puts
  `notificationId` in a dispute's `data`.
- Checked live on Android 15 (Galaxy S21 Ultra), 8 Dec 2026, all three ways:
  app open (snackbar → View → chat), backgrounded (tray tap → case detail,
  from a `case.accepted` push) and not on screen (tray tap → chat). Each
  tapped record came back `opened`; untapped ones stayed unread. iOS still
  waits on the Apple developer account.
