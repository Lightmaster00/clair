# Security policy

## Reporting a vulnerability

Please **do not open a public issue** for a security problem. Use
[**Report a vulnerability**](../../security/advisories/new) on the *Security* tab of this
repository, which reaches the maintainer privately. Include what an attacker could do, the steps to
reproduce it and the version of Clair (*About* in the menu).

You should get an answer within a week. Once a fix is released, the advisory is published with
credit to you, if you wish.

## Supported versions

Only the latest release gets fixes: the app updates itself, so please update before reporting.

## What Clair does with your data

- Permissions: *Full Disk Access* for Mail and Safari folders; the administrator password for maintenance tasks.
- Data: nothing leaves your Mac except the update check and the App Store / Sparkle version lookups.
- Updates are downloaded from this repository's GitHub releases and installed only if the new app
  is signed with the same certificate as the running one.
