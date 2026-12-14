# UAS Arizal API Security Report

Tanggal audit: 14 Desember 2026

## Credential findings

- A local Football-Data.org credential was found in `api_keys.local.json`.
- The local file is ignored by Git and was not listed among tracked local credential files.
- The credential value was removed from `api_keys.local.json` and replaced with an empty configuration value.
- Because a real credential was present in the local workspace, it must be treated as exposed and rotated at Football-Data.org.
- The credential was not printed in this report or committed into application source.

## Tracked-file review

- No tracked local key file was detected.
- Launch configuration references only `api_keys.local.json`, not a credential value.
- PowerShell scripts reference the local Dart define file.
- Documentation examples use placeholders.
- Application source reads `FOOTBALL_DATA_API_KEY` through Dart defines.

## Public deployment

The Football-Data.org shared key must not be distributed in Flutter Web JavaScript or APK assets. The production design is:

1. Store the provider key only in backend environment/secret storage.
2. Flutter calls a same-origin or HTTPS backend proxy.
3. The proxy verifies Firebase ID tokens when applicable.
4. The proxy applies endpoint allowlists, quota enforcement, caching, and timeout handling.
5. The proxy adds `X-Auth-Token` server-side and never returns it to the client.
6. Browser origin/CORS and backend rate limits are configured separately.

## Existing provider restrictions

The app communicates 401, 403, 404, 429, timeout, network, malformed-response, and server failures without fabricating success. A 403 marks the endpoint as restricted for the account/package.

## Verification

- `api_keys.local.json` remains ignored.
- The local key value is empty.
- No process-environment Football-Data.org key was configured for live verification.
- Live browser/device API verification: NOT VERIFIED.
