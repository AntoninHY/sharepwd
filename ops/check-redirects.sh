#!/usr/bin/env bash
# SharePwd ops — redirect sanity check.
#
# Asserts that the locale redirect of a share link is both PRESENT and
# reachable: a redirect must happen, it must not carry a port, and following
# it must land on a 200.
#
# Background: the locale middleware builds absolute redirect URLs. Behind a
# reverse proxy that terminates TLS on 443 while the app listens on 3000, a
# naive implementation emits Location: https://host:3000/... which no client
# can reach. Recipients of a share link then see a timeout, while the home
# page still answers 3xx and looks perfectly healthy. This check makes that
# failure mode loud, including after a dependency bump changes the
# framework's redirect behaviour.
#
# An absent redirect is a FAILURE, not a skip: when the middleware throws, the
# app answers 500 and issues no redirect at all. Treating that as "nothing to
# check" would report success during a full outage.
#
# Usage:
#   ./ops/check-redirects.sh [base_url]
#
# Default base_url: https://sharepwd.io
# Exit code: 0 every path behaved, 1 at least one did not.

BASE_URL="${1:-https://sharepwd.io}"

# Paths that must redirect through the locale middleware. The tokens are
# deliberately non-existent: the redirect happens before any lookup, which is
# exactly the code path under test, and the locale-prefixed page answers 200
# with a "not found or already burned" message.
PATHS=(
    "/"
    "/s/redirect-check-token"
    "/f/redirect-check-token"
)

FAILED=0

for path in "${PATHS[@]}"; do
    read -r code location <<< "$(curl -sS -o /dev/null --max-time 10 \
        -w '%{http_code} %{redirect_url}' "${BASE_URL}${path}" 2>/dev/null)"

    if [[ -z "${code}" || "${code}" == "000" ]]; then
        echo "[FAIL] ${path} -> no response (timeout or connection refused)"
        FAILED=1
        continue
    fi

    # The redirect itself must be there.
    if [[ "${code}" != 3* || -z "${location}" ]]; then
        echo "[FAIL] ${path} -> HTTP ${code}, no redirect  *** expected a locale redirect ***"
        FAILED=1
        continue
    fi

    # Strip scheme, then the authority: anything before the first '/'.
    authority="${location#*://}"
    authority="${authority%%/*}"

    # Reject an explicit port. Bracketed IPv6 literals keep their colons
    # inside the brackets, so only look after the closing bracket.
    if [[ "${authority}" == \[*\]* ]]; then
        port_part="${authority##*\]}"
    elif [[ "${authority}" == *:* ]]; then
        port_part=":${authority#*:}"
    else
        port_part=""
    fi

    if [[ -n "${port_part}" ]]; then
        echo "[FAIL] ${path} -> ${location}  *** Location leaks port ${port_part#:} ***"
        FAILED=1
        continue
    fi

    # And following it must actually land somewhere usable.
    final_code=$(curl -sS -L -o /dev/null --max-time 15 -w '%{http_code}' \
        "${BASE_URL}${path}" 2>/dev/null)
    if [[ "${final_code}" != "200" ]]; then
        echo "[FAIL] ${path} -> ${location} then HTTP ${final_code}  *** destination unusable ***"
        FAILED=1
        continue
    fi

    echo "[OK]   ${path} -> ${location} -> 200"
done

if [[ "${FAILED}" -ne 0 ]]; then
    echo
    echo "FAILED: share links are not reachable as published."
    exit 1
fi

echo
echo "OK: every redirect is present, port-free and reachable."
exit 0
