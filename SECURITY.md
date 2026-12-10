# Security

If you find a security or privacy issue in WordCache, please tell us privately first.

## Reporting

Use the repository's **Security** tab → **Report a vulnerability**
([direct link](https://github.com/ertembiyik/WordCache/security/advisories/new)). It opens a private advisory only
the maintainer can see.

Please don't open a public issue, pull request or discussion about it. Include what you found, how to reproduce it
and what someone could do with it. You'll get a reply within a week, updates while it's fixed, and credit when the
fix ships, unless you'd rather not.

## Scope

The iOS app, the latest version on the App Store or TestFlight, and the code in this repository. WordCache has no
server, so the most likely issues are about data on the device: words or practice history ending up somewhere they
shouldn't, or anything leaving the device at all.

Out of scope: issues in Apple's frameworks and services (Translation, Speech, notifications) that aren't caused by how
the app uses them, and attacks that need an unlocked, jailbroken or already compromised device.
