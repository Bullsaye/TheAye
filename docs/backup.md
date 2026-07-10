# Backups

Google kept copies of your photos across datacenters. Now that's your job.
Without backups, a single disk failure loses everything — treat this page as
part of the installation, not an optional extra.

## What must be backed up

| Data | Location | Why |
|---|---|---|
| Photo/video originals | `UPLOAD_LOCATION` (e.g. `/srv/immich/library`) | The irreplaceable part |
| Database | Postgres (dumped by `scripts/backup.sh`) | Albums, people/faces, metadata, users |

Thumbnails, encoded videos, and ML indexes can be regenerated, but they live
inside `UPLOAD_LOCATION` too and backing them up makes restores much faster —
just back up the whole folder.

## The 3-2-1 rule

**3** copies of your data, on **2** different devices, **1** of them off-site.

A pragmatic home setup:

1. The live copy on the server.
2. A nightly backup to a second disk (internal or USB) via `scripts/backup.sh`.
3. Off-site: sync the backup disk to a drive at a relative's house you swap
   monthly, or an encrypted cloud bucket via [restic](https://restic.net)
   (encrypted before upload — the provider can't see your photos).

## Nightly automated backup

`scripts/backup.sh` dumps the database (compressed, dated, keeps the last 14 by
default) and rsyncs the photo library to a destination you choose.

Test it once manually:

```bash
BACKUP_DIR=/mnt/backup/immich ./scripts/backup.sh
```

Then schedule it nightly at 03:00 via cron:

```bash
crontab -e
# add:
0 3 * * * BACKUP_DIR=/mnt/backup/immich /path/to/TheAye/scripts/backup.sh >> /var/log/immich-backup.log 2>&1
```

Configuration (environment variables):

| Variable | Default | Meaning |
|---|---|---|
| `BACKUP_DIR` | *(required)* | Destination folder (your second disk) |
| `KEEP_DB_DUMPS` | `14` | How many nightly DB dumps to retain |
| `SKIP_LIBRARY_SYNC` | unset | Set to `1` to only dump the DB |

## Restore procedure

Practice this once before you need it.

1. Fresh server: install Docker, clone this repo, restore your `.env` values
   (same `DB_PASSWORD`!).
2. Copy the library back: `rsync -a /mnt/backup/immich/library/ /srv/immich/library/`
3. Start **only** the database: `docker compose up -d database`
4. Load the newest dump (drops and recreates the schema):

   ```bash
   gunzip < /mnt/backup/immich/db/immich-db-<date>.sql.gz \
     | docker exec -i immich_postgres psql --dbname=postgres --username=postgres
   ```

5. Start the rest: `docker compose up -d`

Official reference: https://docs.immich.app/administration/backup-and-restore
