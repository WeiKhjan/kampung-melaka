#!/bin/bash
# sign.sh IN.zip OUT.zip : gives the Mac app in IN.zip a real signature (Apple "Developer ID") and has Apple check it
# ("notarise"), so that macOS opens it without a warning. Runs on Linux or a Mac, with rcodesign (get_rcodesign.sh).
# It needs these in the environment, which the builds fill from GitHub's secrets (store/mac/README.md):
#   MAC_CERT_P12_BASE64, MAC_CERT_PASSWORD                    the Developer ID Application certificate with its key
#   APPLE_API_KEY_P8, APPLE_API_KEY_ID, APPLE_API_ISSUER_ID   the App Store Connect key, for the check
# NOTARISE=no leaves Apple's check out (to try the rest with a certificate of one's own making).
set -euo pipefail
in=$(realpath "$1"); out=$(realpath -m "$2")
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
(umask 077; mkdir "$work/keys")   # (only there: what is unpacked below must stay readable for everyone)
printf '%s' "$MAC_CERT_P12_BASE64" | base64 -d > "$work/keys/cert.p12"
printf '%s' "$MAC_CERT_PASSWORD" > "$work/keys/pass"
unzip -q "$in" -d "$work/app"
app=$(ls -d "$work"/app/*.app)
stamp=(); [ "${NOTARISE:-}" = no ] && stamp=(--timestamp-url none)
# "runtime" is Apple's hardened runtime, which the check asks for. The game needs no exceptions from it: no scripts
# compiled at run time, no plug-ins.
rcodesign sign --p12-file "$work/keys/cert.p12" --p12-password-file "$work/keys/pass" --code-signature-flags runtime "${stamp[@]}" "$app"
if [ "${NOTARISE:-}" != no ]; then
  printf '%s\n' "$APPLE_API_KEY_P8" > "$work/keys/key.p8"
  rcodesign encode-app-store-connect-api-key -o "$work/keys/key.json" "$APPLE_API_ISSUER_ID" "$APPLE_API_KEY_ID" "$work/keys/key.p8" > /dev/null
  rcodesign notary-submit --api-key-file "$work/keys/key.json" --max-wait-seconds 1500 --staple "$app"
fi
rm -f "$out"
(cd "$work/app" && zip -q -r -y "$out" "$(basename "$app")")
ls -la "$out"
