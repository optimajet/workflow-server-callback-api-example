#!/usr/bin/env bash
set -euo pipefail
umask 077

if [[ $# != 1 || -e "$1" ]]; then
    echo "Usage: $0 NEW_OUTPUT_DIRECTORY" >&2
    exit 2
fi

release_root=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
release_revision=$(git -C "$release_root" rev-parse HEAD)
[[ "$release_revision" =~ ^[a-f0-9]{40}$ ]]

release_stage=$(mktemp -d "$(dirname "$1")/.callback-release.XXXXXXXX")
trap 'rm -rf -- "$release_stage"' EXIT

mkdir "$release_stage/source" "$release_stage/output"
git -C "$release_root" archive "$release_revision" | tar -xf - -C "$release_stage/source"
release_compose=$(sha256sum "$release_stage/source/docker-compose.yml" | cut -d ' ' -f 1)

reference="workflow-server-callback-api-example-wfs-callback-api:git-$release_revision"
archive="$release_stage/output/wfs-callback-api.tar.gz"
docker build \
    --platform linux/amd64 \
    --file "$release_stage/source/docker-files/Dockerfile" \
    --tag "$reference" \
    --label "org.opencontainers.image.source=https://github.com/optimajet/workflow-server-callback-api-example" \
    --label "org.opencontainers.image.revision=$release_revision" \
    "$release_stage/source"
read -r image_id platform <<< "$(docker image inspect --format '{{.Id}} {{.Os}}/{{.Architecture}}' "$reference")"
[[ "$image_id" =~ ^sha256:[a-f0-9]{64}$ && "$platform" == linux/amd64 ]]
docker image save "$reference" | gzip -1 > "$archive"
archive_sha256=$(sha256sum "$archive" | cut -d ' ' -f 1)

printf '{"schema_version":1,"revision":"%s","compose_sha256":"%s","images":[{"service":"wfs-callback-api","reference":"%s","image_id":"%s","archive_sha256":"%s"}]}\n' \
    "$release_revision" "$release_compose" "$reference" "$image_id" "$archive_sha256" > "$release_stage/output/release.json"
mv -- "$release_stage/output" "$1"
