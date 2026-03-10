# Gitea deployment for `livi`

This directory contains the assets for deploying Gitea to `/root/gitea` on the `livi` host.

## Files

- `compose.yaml`: single-container Gitea stack using SQLite and a named Docker volume.
- `.env.example`: deployment variables and initial admin credentials template.
- `deploy-to-livi.sh`: copies the deployment files to `livi`, starts the stack, and creates the first admin user.

## Expected remote layout

- `/root/gitea/compose.yaml`
- `/root/gitea/.env`

## Usage

1. Copy `.env.example` to `.env`.
2. Update `GITEA_ROOT_URL`, `GITEA_DOMAIN`, `GITEA_SSH_DOMAIN`, and the admin credentials if `livi` is not the hostname you want users to see.
3. Run `bash deploy/gitea/deploy-to-livi.sh`.

## Result

- Web UI: `http://livi:8099/`
- SSH clone: `ssh://git@livi:10022/<owner>/<repo>.git`

The script assumes `ssh livi` works and that the remote user can run `sudo docker compose` against `/root/gitea`.
