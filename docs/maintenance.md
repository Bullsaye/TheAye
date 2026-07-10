# Maintenance

## Upgrading Immich

Immich releases frequently. The version is **pinned** in `.env`
(`IMMICH_VERSION`) so nothing upgrades behind your back.

1. Read the release notes: https://github.com/immich-app/immich/releases —
   breaking changes are flagged prominently at the top when they exist.
2. If a release changes `docker-compose.yml`, update this repo's copy from the
   release assets and commit it.
3. Bump the version and roll:

   ```bash
   nano .env                  # IMMICH_VERSION=v3.x.y
   docker compose pull
   docker compose up -d
   ```

4. Verify: `docker compose ps` all healthy, web UI loads, phone app still syncs.

The phone app updates itself via the Play Store; server and app occasionally
need each other to be reasonably current, which is another reason not to let
the server lag many months behind.

## Routine checks

- **Job queues**: Administration → Jobs. Stuck or failed jobs can be retried
  from there.
- **Disk space**: `df -h` on `UPLOAD_LOCATION` and the SSD. The web UI shows
  library size under Administration → Server Stats. Don't let the DB disk hit
  100% — Postgres reacts badly.
- **Backups ran**: check the newest file date in your `BACKUP_DIR`
  (`ls -lt /mnt/backup/immich/db | head`).
- **Logs** when something misbehaves:

  ```bash
  docker compose logs -f immich-server
  docker compose logs -f immich-machine-learning
  ```

## Common issues

| Symptom | Fix |
|---|---|
| Phone app can't connect | Is the phone on home Wi-Fi? Did the server IP change? (Set a DHCP reservation.) |
| Background backup stopped | Re-check battery optimization exemption — Android OEM updates sometimes reset it. |
| Smart search finds nothing | Run Administration → Jobs → Smart Search "All"; first indexing takes hours on big libraries. |
| Server unhealthy after power loss | `docker compose down && docker compose up -d`; Postgres data-checksums will surface real corruption in logs — that's what backups are for. |

## Keep the OS patched

```bash
sudo apt update && sudo apt upgrade   # monthly is fine for a LAN-only box
```

Enable unattended security updates: `sudo dpkg-reconfigure -plow unattended-upgrades`.
