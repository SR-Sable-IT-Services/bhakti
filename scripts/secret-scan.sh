#!/usr/bin/env bash
# Fails if the repository tracks something that looks like a secret: key material, signing files,
# real env files, or well-known token formats. Run before every push to a public place.
#   scripts/secret-scan.sh
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
fail=0

files="$(git ls-files | grep -iE '\.jks$|\.keystore$|\.p12$|\.pem$|(^|/)\.env$|(^|/)key\.properties$|google-services\.json$|GoogleService-Info\.plist$|(^|/)bhakti\.env$' || true)"
if [ -n "$files" ]; then echo "FAIL  tracked files that should stay private:"; echo "$files"; fail=1; fi

hits="$(git grep -nIE '(sk-ant-[A-Za-z0-9_-]{10,}|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{30,}|-----BEGIN (RSA |EC |OPENSSH )?PRIVATE KEY|gh[pousr]_[A-Za-z0-9]{20,})' -- . ':!scripts/secret-scan.sh' || true)"
if [ -n "$hits" ]; then echo "FAIL  text that looks like a key or token:"; echo "$hits" | sed 's/\(.\{140\}\).*/\1.../'; fail=1; fi

[ "$fail" = 0 ] && echo "PASS  no key material, signing files or token formats are tracked"
exit "$fail"
