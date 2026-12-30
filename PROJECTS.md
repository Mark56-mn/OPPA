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
- 22 database update files exist. A runner exists to apply them in order.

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

Partially built. All the screens and logic are written. The app has never been built into a file that can be installed on a phone.

## 4. WHAT WORKS

- Earlier project notes say the app's code check found no issues and 19 automated tests passed on 7 and 8 September 2026. I did not re-run them today because the phone-app tool set (Flutter) is not installed in this workspace. So this is UNVERIFIED here.
- In this workspace today: the app has not been built, installed or opened. UNVERIFIED.

## 5. WHAT IS BLOCKED

- Building the app. Unblocked by: a computer with the Flutter tools and Android tools installed runs the build.
- The app folder has no Android platform files. Unblocked by: generating them in that same environment.
- Signing in on a phone. Unblocked by: the server being online and able to send real SMS codes (see the server entry).
- Real call audio and video. Unblocked by: two real devices, plus a relay server for calls between networks.
- Adding the app to a phone store. Unblocked by: a built, signed app file and a store account. UNKNOWN which store or account the owner plans to use.

## 6. EFFORT TO FINISH

1. Set up a computer with the Flutter and Android tools.
2. Add the Android platform files to the app folder.
3. Run the app's code check and tests; fix what appears.
4. Build an installable app file for Android.
5. Install it on a real phone and point it at a running server.
6. Walk the main path: sign in, change profile, chat, send money, pay a business, start and answer a call, sign out.
7. Test the offline queue on the phone by turning the network off and on.
8. Test a real call between two phones.
9. Sign the app and prepare store listing items.

## 7. WHY IT MATTERS

This is the only part a normal person touches. Without it, OPPA has no users. People would use it to chat, call and move money in one place, including on slow or unreliable networks.

---

## 1. NAME

OPPA web page (the "web/trust surface")

## 2. PURPOSE

One public web page that explains what OPPA is, states its trust and safety rules, gives privacy information, and says clearly that OPPA is not WhatsApp and is not connected to WhatsApp. It is a fixed page with no sign-in and no forms.

## 3. STAGE

Prototype. One page of text and layout exists.

## 4. WHAT WORKS

UNVERIFIED. I did not open the page in a browser or put it online. The page file exists in the workspace.

## 5. WHAT IS BLOCKED

- Being reachable by the public. Unblocked by: the owner publishes the page to their web host (the notes name Vercel) and points a domain at it.
- UNKNOWN whether the text is final or needs owner review.

## 6. EFFORT TO FINISH

1. Open the page in a browser and check the text and layout.
2. Confirm the privacy, support and safety statements match how the product really behaves.
3. Publish the page on the owner's web host.
4. Connect the public address to the page.

## 7. WHY IT MATTERS

It gives a new person a place to check what OPPA is before installing the app, and it reduces confusion with WhatsApp. It brings no direct money, but it is needed before any public launch.

---

## 8. RANKING

1. OPPA server — closest to useful: it already passes 154 checks and only needs real keys and one database run to work for real, and everything else depends on it.
2. OPPA phone app — second: the source exists, but it has never been built or opened on a phone, so it needs a full build-and-install pass before anyone can use it.
3. OPPA web page — last: it is a single static page that only needs a browser check and a publish step, but it helps no one until the app exists.

---

## Notes that may help the other assistant

- The repository is `Mark56-mn/OPPA`; the default branch is `main`.
- The project notes name the planned hosting: Render for the server, Supabase for the database, Vercel for web pages, Cloudflare at the edge. None of these was checked from here.
- Earlier notes also list these items as deliberately not done: phone push notifications, refunds sent back to a bank or card by the payment company, and WhatsApp features (planned for a later version only).
- I found no other projects in this workspace.
