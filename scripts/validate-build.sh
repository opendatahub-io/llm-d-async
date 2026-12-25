#!/usr/bin/env bash
set -euo pipefail

IMAGE_TAG="${IMAGE_TAG:-llm-d-async:pr-build}"
CHART="charts/llm-d-async"
VALUES="manifests/pr-testing/values.yaml"

for command in docker helm python3; do
  if ! command -v "$command" >/dev/null 2>&1; then
    echo "FAIL: required command '$command' is not installed" >&2
    exit 1
  fi
done

if ! python3 -c 'import yaml' >/dev/null 2>&1; then
  echo "FAIL: Python PyYAML is required" >&2
  exit 1
fi

workdir="$(mktemp -d)"
trap 'rm -rf "$workdir"' EXIT

echo "Building Konflux image $IMAGE_TAG"
docker build \
  --platform linux/amd64 \
  --build-arg TARGETOS=linux \
  --build-arg TARGETARCH=amd64 \
  -f Dockerfile.konflux \
  -t "$IMAGE_TAG" \
  .

echo "Checking image user"
user="$(docker image inspect "$IMAGE_TAG" --format '{{.Config.User}}')"
if [ "$user" != "1001:1001" ]; then
  echo "FAIL: image user is '$user', expected '1001:1001'" >&2
  exit 1
fi

echo "Checking entrypoint --help"
if ! docker run --rm "$IMAGE_TAG" --help >"$workdir/help.txt" 2>&1; then
  echo "FAIL: entrypoint --help exited non-zero" >&2
  exit 1
fi
if [ ! -s "$workdir/help.txt" ]; then
  echo "FAIL: entrypoint --help produced no output" >&2
  exit 1
fi

echo "Rendering chart flag contract"
helm template llm-d-async "$CHART" \
  --namespace llm-d-async \
  -f "$VALUES" \
  >"$workdir/rendered.yaml"

python3 scripts/check_chart_flags.py "$workdir/rendered.yaml" "$workdir/help.txt"

echo "PASS: Konflux image and chart flag contract validated"
