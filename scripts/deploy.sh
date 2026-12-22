#!/usr/bin/env bash
# deploy.sh - Build the portfolio image, replace the running container and
# verify the result with healthcheck.sh.
# Usage:    ./deploy.sh [IMAGE_TAG]        (default tag: 1.0)
# Example:  ./deploy.sh 1.0
# Exit codes: 0 success, 1 health check failed, 2 invalid input/environment,
#             3 image build failed, 4 container start/stop failed.

set -euo pipefail

IMAGE_NAME="portfolio-site"
CONTAINER_NAME="portfolio"
IMAGE_TAG="${1:-1.0}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

# --- input and environment checks -------------------------------------------
if [[ -z "$IMAGE_TAG" ]]; then
  echo "ERROR: image tag is empty." >&2
  exit 2
fi

if [[ ! "$IMAGE_TAG" =~ ^[A-Za-z0-9._-]+$ ]]; then
  echo "ERROR: invalid image tag '$IMAGE_TAG'. Use letters, digits, dot, underscore or dash." >&2
  exit 2
fi

if [[ ! -d "$REPO_DIR/site" ]]; then
  echo "ERROR: site/ folder not found in '$REPO_DIR'." >&2
  exit 2
fi

if ! command -v docker >/dev/null 2>&1; then
  echo "ERROR: docker is not installed on this machine." >&2
  exit 2
fi

if [[ ! -x "$SCRIPT_DIR/healthcheck.sh" ]]; then
  echo "ERROR: healthcheck.sh is missing or not executable." >&2
  exit 2
fi

IMAGE="${IMAGE_NAME}:${IMAGE_TAG}"

# --- build the image ---------------------------------------------------------
echo "==> Building ${IMAGE}"
if ! docker build -t "$IMAGE" "$REPO_DIR"; then
  echo "ERROR: docker build failed." >&2
  exit 3
fi

# --- stop and remove the old container if it exists --------------------------
echo "==> Replacing the old container (if any)"
if docker ps -a --format '{{.Names}}' | grep -qx "$CONTAINER_NAME"; then
  if ! docker stop "$CONTAINER_NAME" >/dev/null; then
    echo "ERROR: could not stop the old container." >&2
    exit 4
  fi
  if ! docker rm "$CONTAINER_NAME" >/dev/null; then
    echo "ERROR: could not remove the old container." >&2
    exit 4
  fi
fi

# --- start the new container ------------------------------------------------
echo "==> Starting ${CONTAINER_NAME} from ${IMAGE}"
if ! docker run -d --name "$CONTAINER_NAME" --restart unless-stopped -p 80:80 "$IMAGE"; then
  echo "ERROR: could not start the new container." >&2
  exit 4
fi

# --- health check (retry briefly while nginx starts) --------------------------
echo "==> Running health check"
HEALTH_OK=0
for attempt in 1 2 3 4 5 6 7 8 9 10; do
  if "$SCRIPT_DIR/healthcheck.sh"; then
    HEALTH_OK=1
    break
  fi
  sleep 1
done

if [[ "$HEALTH_OK" -ne 1 ]]; then
  echo "ERROR: deployment started but the health check failed." >&2
  exit 1
fi

echo "==> Deployment successful: ${IMAGE}"
exit 0
