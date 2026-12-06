# Releasing Kawa

Releases are built by GitHub Actions (`.github/workflows/release.yml`) when a
version tag is pushed. The workflow tests the app, archives a universal build,
signs and notarizes it if the signing secrets are set, and publishes a GitHub
Release with:

* `Kawa.dmg`: the app and a link to Applications to drag it onto
* `Kawa.zip`: the app alone
* `SHA256SUMS.txt`: checksums of both

The release notes are the version's section of `CHANGELOG.md`.

## Publishing a release

1. In `CHANGELOG.md`, replace `(Unreleased)` in the version's heading with the
   date, e.g. `## 2.0.0 (6 Dec 2026)`, and merge that into `master`.
2. Tag the commit and push the tag:

   ```bash
   git tag v2.0.0
   git push origin v2.0.0
   ```

3. Follow the run under Actions › Release. The release appears under Releases
   when it finishes.

The tag sets the version: `v2.0.0` builds version 2.0.0, and the build number
is the workflow's run number. A tag with a suffix, such as `v2.1.0-beta.1`, is
published as a pre-release (the app's version is then 2.1.0).

Pushing a tag again after deleting it, or re-running the workflow, replaces the
files of the existing release.

To try the build without publishing anything, run the workflow by hand
(Actions › Release › Run workflow) and enter a version; the packages are
attached to the run as an artifact.

## Signing and notarization

Without the secrets below, the app is ad-hoc signed. macOS then blocks it the
first time it is opened, and users have to allow it in System Settings ›
Privacy & Security; the release notes say so.

To ship a signed and notarized app, which opens without warnings, you need a
membership in the [Apple Developer Program](https://developer.apple.com/programs/).
Then add these repository secrets (Settings › Secrets and variables › Actions):

| Secret | What it is |
| --- | --- |
| `MACOS_CERTIFICATE_P12_BASE64` | Your **Developer ID Application** certificate and its private key, exported from Keychain Access as a `.p12` file, then Base64-encoded: `base64 -i Certificate.p12 \| pbcopy` |
| `MACOS_CERTIFICATE_PASSWORD` | The password you chose when exporting the `.p12` |
| `APP_STORE_CONNECT_API_KEY_BASE64` | An App Store Connect API key (`AuthKey_….p8`, created in App Store Connect › Users and Access › Integrations with the Developer role), Base64-encoded |
| `APP_STORE_CONNECT_KEY_ID` | That key's ID |
| `APP_STORE_CONNECT_ISSUER_ID` | The issuer ID shown above the list of keys |

The team ID is read from the certificate. With only the certificate secrets,
the app is signed but not notarized, and the run shows a warning.

The workflow imports the certificate into a temporary keychain, as described in
GitHub's guide [Installing an Apple certificate on macOS runners for Xcode
development](https://docs.github.com/en/actions/use-cases-and-examples/deploying/installing-an-apple-certificate-on-macos-runners-for-xcode-development),
exports the archive with the `developer-id` method, notarizes the app and the
DMG with `notarytool`, and staples the tickets to both, following Apple's
[Notarizing macOS software before distribution](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution).
The keychain and the API key are deleted at the end of every run.
