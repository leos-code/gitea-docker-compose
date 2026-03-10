#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SSH_TARGET="${SSH_TARGET:-livi}"
REMOTE_DEPLOY_DIR="${REMOTE_DEPLOY_DIR:-/root/gitea}"
REMOTE_STAGE_DIR="${REMOTE_STAGE_DIR:-/tmp/gitea-deploy}"

if [[ ! -f "${SCRIPT_DIR}/.env" ]]; then
  echo "Missing ${SCRIPT_DIR}/.env. Copy .env.example to .env and fill in the admin credentials first." >&2
  exit 1
fi

set -a
# shellcheck disable=SC1091
. "${SCRIPT_DIR}/.env"
set +a

required_vars=(
  GITEA_IMAGE
  GITEA_DOMAIN
  GITEA_SSH_DOMAIN
  GITEA_ROOT_URL
  GITEA_HTTP_EXTERNAL_PORT
  GITEA_SSH_EXTERNAL_PORT
  GITEA_ADMIN_USERNAME
  GITEA_ADMIN_PASSWORD
  GITEA_ADMIN_EMAIL
)

for var_name in "${required_vars[@]}"; do
  if [[ -z "${!var_name:-}" ]]; then
    echo "Missing required variable: ${var_name}" >&2
    exit 1
  fi
done

echo "Preparing remote directories on ${SSH_TARGET}..."
ssh -tt "${SSH_TARGET}" "sudo mkdir -p '${REMOTE_DEPLOY_DIR}' '${REMOTE_STAGE_DIR}'"

echo "Copying compose assets to ${SSH_TARGET}:${REMOTE_STAGE_DIR}..."
scp "${SCRIPT_DIR}/compose.yaml" "${SCRIPT_DIR}/.env" "${SSH_TARGET}:${REMOTE_STAGE_DIR}/"

echo "Installing compose assets into ${REMOTE_DEPLOY_DIR}..."
ssh -tt "${SSH_TARGET}" "sudo mv '${REMOTE_STAGE_DIR}/compose.yaml' '${REMOTE_DEPLOY_DIR}/compose.yaml' && sudo mv '${REMOTE_STAGE_DIR}/.env' '${REMOTE_DEPLOY_DIR}/.env' && sudo rmdir '${REMOTE_STAGE_DIR}'"

echo "Pulling and starting Gitea..."
ssh -tt "${SSH_TARGET}" "cd '${REMOTE_DEPLOY_DIR}' && sudo docker compose pull && sudo docker compose up -d"

echo "Ensuring the admin user exists..."
ssh -tt "${SSH_TARGET}" "cd '${REMOTE_DEPLOY_DIR}' && sudo sh -lc 'set -a; . ./.env; set +a; docker compose exec -T gitea sh -lc \"gitea admin user create --admin --username \\\"\\\$GITEA_ADMIN_USERNAME\\\" --password \\\"\\\$GITEA_ADMIN_PASSWORD\\\" --email \\\"\\\$GITEA_ADMIN_EMAIL\\\" || true\"'"

echo "Deployment completed. Current container state:"
ssh -tt "${SSH_TARGET}" "cd '${REMOTE_DEPLOY_DIR}' && sudo docker compose ps"
