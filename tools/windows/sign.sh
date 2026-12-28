#!/bin/bash
# sign.sh FILE.exe... : puts the publisher's signature on Windows programs, on Linux, when there is a certificate:
#   WINDOWS_CERT_P12_BASE64, WINDOWS_CERT_PASSWORD   (from GitHub's secrets, store/windows/README.md)
# Without them it says so and leaves the files as they are.
set -euo pipefail
if [ -z "${WINDOWS_CERT_P12_BASE64:-}" ]; then echo "no Windows certificate: not signed"; exit 0; fi
command -v osslsigncode > /dev/null || sudo apt-get install -y -qq osslsigncode > /dev/null
work=$(umask 077; mktemp -d); trap 'rm -rf "$work"' EXIT
(umask 077; printf '%s' "$WINDOWS_CERT_P12_BASE64" | base64 -d > "$work/cert.p12"; printf '%s' "$WINDOWS_CERT_PASSWORD" > "$work/pass")
stamp=(-ts "${TIMESTAMP_URL:-http://timestamp.digicert.com}")   # (so that it stays good after the certificate runs out)
[ "${TIMESTAMP_URL:-}" = none ] && stamp=()
for f in "$@"; do
  rm -f "$work/out.exe"   # (it does not write over a file)
  osslsigncode sign -pkcs12 "$work/cert.p12" -readpass "$work/pass" -h sha256 -n "Kampung Malaysia" "${stamp[@]}" -in "$f" -out "$work/out.exe"
  cat "$work/out.exe" > "$f"
done
