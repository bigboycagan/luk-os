#!/usr/bin/env bash
# Makes updates of LUK OS count only when they are signed with its key.
set -euo pipefail

policy=/etc/containers/policy.json

updated="$(jq '.transports.docker["ghcr.io/bigboycagan/luk-os-nvidia"] = [{
    type: "sigstoreSigned",
    keyPath: "/etc/pki/containers/luk-os.pub",
    signedIdentity: {type: "matchRepository"}
}]' "${policy}")"
printf '%s\n' "${updated}" >"${policy}"
