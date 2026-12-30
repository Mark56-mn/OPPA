# Project Inventory

Date of this check: 19 December 2026.
This workspace holds one product, called OPPA. It has three parts that can be worked on separately: the server (the part that stores data and does the rules), the phone app, and a public web page. I list each part below.

I checked each claim in this document on 19 December 2026 unless I say otherwise.

---

## 1. NAME

OPPA server (the "OPPA API")

## 2. PURPOSE

This is the part of OPPA that runs on a computer, not on a phone. It handles sign-in by phone number, user accounts, messages, a money wallet, payments from outside payment companies, business shops and orders, voice and video call set-up, safety checks, and a control area for staff. Every rule about money, accounts and safety lives here, so the phone app cannot break them.

## 3. STAGE

Partially built. The code and its automated checks exist. It has never been shown to run with a real database, real SMS company or real payment company from this workspace.

## 4. WHAT WORKS

Checked and seen to pass today:

- The server's code passes its strict code check (the step that finds type mistakes).
- 154 automated tests pass and 0 fail. They cover login, accounts, devices, messages, wallet, payments, business orders, calls set-up, safety checks, staff control area, SMS failover and payment webhook handling. These tests use stand-in versions of the database and outside companies.
- The server starts without a database and answers its public "health" check with a success reply.
- 23 database update files exist (0023 added on 30 December 2026). A runner exists to apply them in order.

Not checked today, so treated as UNVERIFIED:

- 8 tests that need a real database were skipped because no database address is set here.
- Earlier notes say all 22 database updates were applied to the owner's live database on 10 September 2026. I did not confirm that.
- Real SMS delivery through BulkSMS or Termii. UNVERIFIED.
- Real Paystack or Flutterwave payments. UNVERIFIED.
- Real audio and video call media. UNVERIFIED.
- Any deployed copy of the server on the internet. UNKNOWN.

## 5. WHAT IS BLOCKED

- Live database. Unblocked by: the owner adds a line named `DATABASE_URL` (the database address with its password) to the server's secret settings, then runs the database update runner and the 8 skipped tests.
- SMS codes to real phones. Unblocked by: the owner adds BulkSMS or Termii account keys to the server's secret settings and registers the delivery webhook addresses.
- Real payments. Unblocked by: the owner adds Paystack or Flutterwave keys to the server's secret settings and registers the payment webhook addresses in those companies' dashboards.
- A public address for the webhooks. Unblocked by: the owner puts the server online at the web address named in the notes (api.oppa-technologies.online) or another public address.

## 6. EFFORT TO FINISH

1. Add the database address and login secrets to the server's secret settings.
2. Run the database update runner against the real database.
3. Run the 8 skipped tests against the real database and fix anything they find.
4. Add SMS company keys and register the two SMS callback addresses.
5. Send one real code to one real phone and sign in with it.
6. Add payment company keys and register the two payment callback addresses.
7. Make one small real payment and confirm the money reaches the wallet once.
8. Put the server online and repeat the health check on the public address.
9. Have the phone app connect to that online server and walk through the main path once.

## 7. WHY IT MATTERS

People in Nigeria and nearby markets would use OPPA as one phone app for chat, calls, payments and small-business selling. The server is what makes the money and accounts safe enough to trust. No one can pay for it until it runs for real, but it is the foundation everything else stands on.

---

## 1. NAME

OPPA phone app (the "OPPA Mobile" app)

## 2. PURPOSE

The app a person installs on an Android phone. It lets a person sign in with a phone number, chat, make calls, hold and send money, pay a small business, and manage their account. It also has a built-in phrasebook helper for short translations between English, Hausa, Yoruba, Igbo, Nigerian Pidgin and French. It keeps working when the network drops and sends queued messages when the network returns.

## 3. STAGE

Built, not yet installed on a phone. Screens and logic are written, the OPPA PULSE look and app icon are added, it runs as a web build against a local server, and a release Android file (APK) now builds.

## 4. WHAT WORKS

Checked on 30 December 2026 with Flutter 3.50.4 and Android SDK 36:

- The app's code check (`flutter analyze`) finds 0 issues.
- 19 of 19 automated tests pass (`flutter test`).
- A release web build succeeds. With it I opened the app in a browser at phone size, signed in with a real phone code from a local server, and viewed: onboarding, home, chats, a chat thread, notifications, wallet, profile, settings, workspace switcher, business dashboard, orders, products, business analytics and contacts. Data came from the real API and a local Postgres database.
- A release APK builds: `app-release.apk`, 21.2 MB, app name `OPPA`, package `online.oppa.oppa_mobile`, version 1.0.0. The file is kept at `preview/oppa-release.apk`. It is signed with the test key that comes with the build setup, not a store key.
- The Android build needed `speech_to_text` raised from 6.6.0 to 7.5.0 (6.6.0 used `jcenter`, which Gradle 9 no longer has). One deprecated call (`localeId`) moved into `SpeechListenOptions`.

Not checked, so treated as UNVERIFIED:

- Installing the APK and using it on a real phone.
- Real call audio and video, and the offline queue on a phone.
- Voice input and text-to-speech on a phone.

## 5. WHAT IS BLOCKED

- Installing on a real phone. Unblocked by: copy `preview/oppa-release.apk` to an Android phone and allow install from this file.
- Signing in on a phone. Unblocked by: the server being online and able to send real SMS codes (see the server entry).
- Real call audio and video. Unblocked by: two real devices, plus a relay server for calls between networks.
- Adding the app to a phone store. Unblocked by: a store signing key and a store account. UNKNOWN which store or account the owner plans to use.

## 6. EFFORT TO FINISH

1. Install `preview/oppa-release.apk` on an Android phone and point it at a running server.
2. Walk the main path: sign in, change profile, chat, send money, pay a business, start and answer a call, sign out.
3. Test voice input and text-to-speech on the phone.
4. Test the offline queue on the phone by turning the network off and on.
5. Test a real call between two phones.
6. Make a store signing key and prepare store listing items.

## 7. WHY IT MATTERS

This is the only part a normal person touches. Without it, OPPA has no users. People would use it to chat, call and move money in one place, including on slow or unreliable networks.

---

## 1. NAME

OPPA web page (the "web/trust surface")

## 2. PURPOSE

One public web page that explains what OPPA is, states its trust and safety rules, gives privacy information, and says clearly that OPPA is not WhatsApp and is not connected to WhatsApp. It is a fixed page with no sign-in and no forms.

## 3. STAGE

Built, not yet published. The page was rebuilt on 30 December 2026 in the OPPA PULSE look (dark purple, orb logo, phone picture, features, trust, privacy, support).

## 4. WHAT WORKS

Checked on 30 December 2026: the page opens in a browser, shows the orb logo, headline, phone picture and all sections, with no broken pictures and no side-scroll at desktop and phone widths.

Not checked, so treated as UNVERIFIED:

- The page is not published on the internet.
- The text is not reviewed by the owner.

## 5. WHAT IS BLOCKED

- Being reachable by the public. Unblocked by: the owner publishes the page to their web host (the notes name Vercel) and points a domain at it.
- UNKNOWN whether the text is final or needs owner review.

## 6. EFFORT TO FINISH

1. Confirm the privacy, support and safety statements match how the product really behaves.
2. Publish the page on the owner's web host.
3. Connect the public address to the page.

## 7. WHY IT MATTERS

It gives a new person a place to check what OPPA is before installing the app, and it reduces confusion with WhatsApp. It brings no direct money, but it is needed before any public launch.

---

## 8. RANKING

1. OPPA server — closest to useful: it already passes 154 checks and only needs real keys and one database run to work for real, and everything else depends on it.
2. OPPA phone app — second: the source exists, but it has never been built or opened on a phone, so it needs a full build-and-install pass before anyone can use it.
3. OPPA web page — last: it is a single static page that only needs a browser check and a publish step, but it helps no one until the app exists.

---

---

## Server faults found and fixed on 30 December 2026

I ran the server against a local Postgres database and a stand-in SMS endpoint. Two real faults showed up, and both are now fixed in this branch:

1. Asking for a sign-in code failed with a server error after the SMS went out. The SMS attempt was saved with the text `unattributed` in a column that only took an ID (`challenge_id` in `oppa_sms_delivery_attempts`). Fix: new update `0023_sms_attempt_challenge_text.sql` makes that column text. The OTP service now passes the real challenge ID with each send, so the attempt ledger and the per-challenge rate budget work.
2. Creating a business failed with a server error. `createBusiness` wrote the business ID instead of the owner's user ID into `oppa_business_staff.user_id`. Fix: the owner's user ID is written.

Checked on the local database after the fixes: asking for a code returns 202 and the attempt row holds the real challenge ID; creating a business returns 201 and the staff row is the owner; the server tests pass (154 pass, 8 skipped, 0 fail). The new update 0023 must still be applied to the owner's live database with the update runner.

Two app display faults were found and fixed in this branch:

- Own chat messages showed on the left like other people's messages. The app now gets the signed-in user's ID and aligns own messages right.
- The business Products tab and the shop list showed a grey screen. Prices come from the server as text, and the app now reads them as numbers. Contact rows now show the saved nickname instead of a long user ID.

---

## Notes that may help the other assistant

- The repository is `oppatechng-afk/OPPA`; the default branch is `main`.
- The project notes name the planned hosting: Render for the server, Supabase for the database, Vercel for web pages, Cloudflare at the edge. None of these was checked from here.
- Earlier notes also list these items as deliberately not done: phone push notifications, refunds sent back to a bank or card by the payment company, and WhatsApp features (planned for a later version only).
- I found no other projects in this workspace.
- Last full check of the phone app and web page: 30 December 2026. Latest work is on branch `freebuff/3ead87b00d19d36ac453ee12`, pull request #8.
