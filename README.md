# TheAye — Self-Hosted Photo Cloud

A full Google Photos replacement running on your own hardware, powered by
[Immich](https://immich.app). You keep using the **standard camera app** on your
phone; the Immich Android app silently backs up your camera roll to your server
and doubles as your gallery — timeline, albums, map view, face recognition, and
content search ("dog on a beach") — all processed locally on your server. No
Google, no cloud, no subscription.

**Your cloud, your pictures, your server.**

This repo contains the deployment (Docker Compose), configuration template, a
backup script, and run-books:

| File | Purpose |
|---|---|
| `docker-compose.yml` | The Immich stack (official upstream compose, version pinned via `.env`) |
| `.env.example` | Configuration template — copy to `.env` and edit |
| `scripts/backup.sh` | Nightly database + photo-library backup, cron-ready |
| `docs/backup.md` | Backup strategy and restore procedure |
| `docs/maintenance.md` | Upgrades, monitoring, troubleshooting |
| `docs/migration-from-google-photos.md` | Bulk-import your Google Takeout |
| `docs/remote-access-later.md` | Adding away-from-home sync later (Tailscale) |

---

## How it works

```
Android phone (stock camera app — nothing changes about how you shoot)
   └─ Immich app: background backup + gallery/search UI
        │  home Wi-Fi → http://<server-ip>:2283
        ▼
Home server (Docker Compose)
   ├─ immich-server            API + web UI (port 2283)
   ├─ immich-machine-learning  smart search (CLIP) + face recognition
   ├─ redis (valkey)           job queue
   └─ postgres (vectorchord)   metadata + vector search index
```

This setup is **LAN-only by design**: nothing is exposed to the internet.
Photos you take away from home queue on the phone and upload automatically when
you're back on your Wi-Fi. If you later want instant sync from anywhere, see
[`docs/remote-access-later.md`](docs/remote-access-later.md) — it's a small,
safe addition.

---

## 1. Server prerequisites

**Hardware** (a used mini PC / NUC / old desktop is perfect):

- x86_64 CPU, 4+ cores — machine learning runs on CPU and this is plenty
- 8 GB+ RAM (6 GB is the practical minimum with ML enabled)
- An **SSD** for the OS and database — Postgres must not live on an HDD or any
  network share
- Storage for photos sized to your library (an internal HDD is fine for the
  photo files themselves) — plus a **second disk or external drive for
  backups** (see `docs/backup.md`)

**OS**: Ubuntu Server LTS or Debian (fresh install is easiest).

**Install Docker Engine** (includes the compose plugin):

```bash
curl -fsSL https://get.docker.com | sudo sh
sudo usermod -aG docker $USER   # log out and back in afterwards
```

**Give the server a fixed address**: in your router's settings, add a DHCP
reservation (or set a static IP) for the server, e.g. `192.168.1.50`. The phone
app will point at this address, so it must not change.

## 2. Deploy Immich

```bash
git clone https://github.com/Bullsaye/TheAye.git
cd TheAye

cp .env.example .env
nano .env    # set UPLOAD_LOCATION, DB_DATA_LOCATION, DB_PASSWORD, TZ

# create the storage folders you configured
sudo mkdir -p /srv/immich/library /srv/immich/postgres

docker compose up -d
```

First start downloads ~2 GB of images and takes a few minutes. Check health:

```bash
docker compose ps    # all services should become "healthy"
```

Then open **`http://<server-ip>:2283`** in a browser and follow the prompt to
create your **admin account**.

## 3. Set up your Android phone

1. Install **Immich** from the Play Store.
2. Server endpoint: `http://<server-ip>:2283` — log in with your account.
3. In **Backup settings**, select the albums to back up: at minimum **Camera**;
   add Screenshots, WhatsApp Images, etc. if you want those too.
4. Enable **background backup**.
5. **Important:** exempt Immich from battery optimization
   (Android Settings → Apps → Immich → Battery → *Unrestricted*), otherwise
   Android will kill the background sync.

That's it — keep taking photos with your normal camera app. Every new photo
appears on the server within moments while you're on home Wi-Fi, and queued
ones upload as soon as you get home.

## 4. Turn on search by image content and faces

After your first batch of photos has uploaded, open the web UI as admin:

**Administration → Jobs** → run **Smart Search** and **Face Detection**
(they also run automatically for all future uploads).

First-time indexing takes roughly 1–2 seconds per photo on a 4-core CPU, so a
20,000-photo library finishes in a few hours to overnight. Once done:

- **Content search**: type "sunset over water", "birthday cake", "dog" in the
  search bar — matches by what's *in* the image, no manual tagging.
- **Metadata search**: filter by date, camera model, city/country (from GPS).
- **People**: Explore → People shows face clusters; name a person once and
  search by name from then on.
- **Map**: browse every geotagged photo on a world map.

## 5. Verify end-to-end

- [ ] `docker compose ps` shows all four services healthy
- [ ] Admin login works at `http://<server-ip>:2283`
- [ ] Take a photo with the stock camera app → it appears in Immich
- [ ] After Smart Search job: find that photo by describing its content
- [ ] Run one backup manually: `./scripts/backup.sh` (see `docs/backup.md`)

## Multiple users

Immich is multi-user: create accounts for family members under
**Administration → Users**. Each person gets their own library and phone
backup; you can share albums or set up **partner sharing** to see each other's
timelines.

## Before you delete anything from Google

1. Migrate your existing library first: [`docs/migration-from-google-photos.md`](docs/migration-from-google-photos.md)
2. Set up automated backups and **test a restore**: [`docs/backup.md`](docs/backup.md)

You are now your own cloud provider — backups are what make that safe.
