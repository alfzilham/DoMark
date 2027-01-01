---
title: "Privacy Policy"
description: "Privacy policy for the DoMark website and app."
---

## Who runs it

DoMark is an open source project run by Alfiz Ilham. This policy covers the website domark.xyz and the DoMark Android app, and is written with reference to Indonesian Law Number 27 of 2022 on Personal Data Protection (PDP Law).

## Documents and conversion

The app copies a document you choose into its internal storage, then converts it on your device. Documents and results are not sent to our servers, not sent to a conversion service and not processed by AI. If you choose a document from cloud storage, that storage app downloads it under its own policy.

## Account and data on our server

An account is optional for the first conversion and needed after it. When you create one we store:

- Name, email address and a hash of your password (never the password itself).
- Sessions: a session token, IP address, user agent and times, so you can see and sign out your devices.
- Short-lived email codes for verification, password reset and email change, and counters used to limit repeated attempts.
- Activity per day and per device: number of characters converted, number of files and format counts. No document content and no file names.
- Subscriptions and payments: PayPal subscription and transaction identifiers, plan, status, amounts and dates. We never receive your card or bank details.

If you sign in with Google, we receive your name, email address, whether the email is verified and your Google account identifier. We never receive your Google password, we do not store your profile picture, and we ask for no access to Gmail, Drive or other Google data. Google handles the sign-in under its own privacy policy.

The server runs on Vercel, the database on Neon, and email codes are sent by Resend. These providers may process data outside Indonesia.

## PayPal

Payments are made on PayPal's own pages. PayPal receives what you enter there and handles it under its privacy policy. We send PayPal the plan and an internal account identifier, and PayPal tells us the status of the subscription and its payments.

## Data on your device

The app keeps the following only on your phone:

- Conversion history: source file name and format, output location, time, size, character count and image count.
- Converted files, and copies of documents that are being processed or did not finish.
- Daily quota use: date, file count and reset time.
- Profile: display name and role, plus field or major if you enter it.
- Your profile photo, if you choose one. It is never sent to our server.
- Settings: language and wikilink choices.
- Conversion resume points: location of the document copy, state, progress, partial result and extracted images.

The app database (history, quota, profile, settings and the resume index) is encrypted with SQLCipher and its key is protected by the Android Keystore. Document files, converted files and resume point contents are kept in private app storage without extra encryption from DoMark.

## Why it is processed

Data on your device is used to convert the documents you ask for, show history and your greeting, count limits and resume an interrupted conversion. Data on our server is used to run your account, apply your plan, show your activity across devices and protect the service against abuse. We do not sell data and do not use it for ads.

## Retention and deletion

- A document copy is deleted after its conversion succeeds or is cancelled, or when you remove the file from your selection. Other leftover copies, for example from a failed conversion, are deleted when the app is opened more than 24 hours later, unless the Continue button still needs them.
- A resume point is kept until the conversion finishes, is cancelled, or you press Dismiss.
- History and converted files are kept until you delete the entry or use Delete all history.
- Your profile is kept until you change it. Quota records and settings are kept while the app is installed.
- Uninstalling the app removes all app data from the phone.
- Account data is kept until you delete the account, in the app or on the [account deletion page](/en/delete-account/). Deleting it cancels an active subscription first and removes the account, sessions, activity numbers and subscription records. Backups held by our providers expire on their own schedule. PayPal keeps its records under its policy.

## Android backup and moving phones

Document copies, converted files, resume points, the profile photo and the database with its key are excluded from Android backup and device-to-device transfer. This means documents, results, history and profile **do not move to a new phone**. Before you change phones or uninstall the app, share or save the results you want to keep.

## Permissions, network and other apps

The app asks for notification permission and permission to install updates. It uses the internet, over HTTPS, only for signing in, checking your subscription, syncing daily activity numbers, and checking for and downloading app updates. It checks domark.xyz when opened and about once a day, and downloads the file from GitHub. Both services receive your IP address, as with any web request. Installing always waits for your confirmation. Conversion works offline and documents never leave your device. A paid plan is remembered on the phone for up to 7 days without a connection. When you share or copy a result, or open a link, the receiving app handles what you send or open under its own policy.

## Website

The website has no document upload, tracking or ads. Your language and theme choices are kept in your browser local storage. A cookie is set only if you sign in on the account deletion page, to carry out that request. The hosting provider may log page requests, such as IP address and browser type, to run and protect its service. APK downloads and issue reports are on GitHub, which has its own policy.

## Messages you send

If you contact us by email, WhatsApp or GitHub, we receive your address or number and your message. They are used only to reply and follow up, and you can ask us to delete them.

## Your rights

Under the PDP Law you have rights including to be informed, to access, correct, delete and restrict processing of your personal data, and to withdraw consent. You can view, change and delete the data in the app directly on your phone. For data you have sent us, use the contact below.

## Changes to this policy

If this policy changes, the new version is published on the website and in an app update with its effective date.

## Contact

For privacy questions or requests, email [support@domark.xyz](mailto:support@domark.xyz).
