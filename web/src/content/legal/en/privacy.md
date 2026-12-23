---
title: "Privacy Policy"
description: "Draft privacy policy for the DoMark website and app."
---

## Status and scope

This document is a draft and is not in effect. It covers the DoMark website and the DoMark Android app. They process data differently.

## Documents and conversion

The app copies a document you choose into its internal storage, then converts it on your device. Documents are not sent to a conversion service and are not processed by AI.

## Android backup and moving phones

Imported documents and conversion results are excluded from Android backup. The history database and its key are excluded too.

This means documents, results and history **do not move to a new phone**. Before you change phones or remove the app, share or save the results you want to keep.

Other app settings, such as display choices, may be included in the Android system backup.

## Data on your device

The app database uses SQLCipher and stores:

- Conversion history: source file name and format, output location, time, size, character count and asset count.
- Daily quota use: date, file count and reset time.
- Onboarding profile: display name and role, plus field or major if you enter it.
- Conversion resume points: state, progress, partial Markdown and a list of image names.

## Retention and deletion

Deleting a History entry removes its row and its output file. The retention period for imported document copies has not been set. Uninstalling the app removes the app data from the phone.

## Accounts, permissions and network

There is no account or sign-in. The app asks for notification permission. The main manifest does not ask for internet permission; the manifest of a release APK still has to be verified.

## Website

This website is static. It has no accounts, no document upload, no tracking and no ads. Your language and theme choices are kept in your browser local storage. The hosting provider may log page requests.

## Contact

For privacy questions, email [alfizilham@gmail.com](mailto:alfizilham@gmail.com).
