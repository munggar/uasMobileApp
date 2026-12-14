# Stage 4 security report

## Findings

- No hardcoded Football-Data.org token was found in application source or docs; token is read from `FOOTBALL_DATA_API_KEY` and sent as `X-Auth-Token` over HTTPS.
- No matching API-key environment variable or local secret config file was present during this audit.
- The APK was built without a dart-define token. `dart-define` is build configuration, not secret storage; a token embedded in a mobile client can be extracted from the APK.
- API service does not print request headers or token. A test verifies an invalid-token error does not include the token value.
- Android main manifest includes the normal `INTERNET` permission, required by the release variant for HTTPS API traffic.
- Cache/preferences currently contain football data and user favorites, not API credentials.
- Debug APK is signed by the standard Android debug key and is for QA only, not store release.

## Production requirement

Keep the provider token on a server-side proxy with user-level rate controls and endpoint allowlisting. Do not ship a production provider token in Flutter build defines, assets, preferences, or source control.
