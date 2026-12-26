#!/usr/bin/env bash
# Gives an image that is already in the registry one more tag, without copying it.
# Usage: tag.sh REPOSITORY DIGEST TAG      GITHUB_ACTOR and TOKEN sign in
set -euo pipefail

registry="${1%%/*}"
name="${1#*/}"
manifests="https://${registry}/v2/${name}/manifests"
request() { curl --fail --silent --show-error --retry 5 --retry-all-errors --config "${login}" "$@"; }

login="$(mktemp)"
trap 'rm -f "${login}" manifest.json' EXIT
printf 'user = "%s:%s"\n' "${GITHUB_ACTOR}" "${TOKEN}" >"${login}"
bearer="$(request "https://${registry}/token?service=${registry}&scope=repository:${name}:pull,push" | jq -r .token)"
printf 'header = "Authorization: Bearer %s"\n' "${bearer}" >"${login}"

type="$(request --output manifest.json --write-out '%{content_type}' \
    --header 'Accept: application/vnd.oci.image.manifest.v1+json' \
    --header 'Accept: application/vnd.docker.distribution.manifest.v2+json' "${manifests}/$2")"
sha256sum --check --status <<<"${2#sha256:}  manifest.json"
request --request PUT --header "Content-Type: ${type}" --data-binary @manifest.json "${manifests}/$3"

tagged="$(request --head --header "Accept: ${type}" "${manifests}/$3" |
    tr -d '\r' | sed -n 's/^docker-content-digest: //Ip')"
if [[ "${tagged}" != "$2" ]]; then
    echo "$3 is ${tagged}, not $2" >&2
    exit 1
fi
echo "$3 is now ${tagged}"
