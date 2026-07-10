# Migrating your existing library out of Google Photos

Do this **before** deleting anything from Google, and only after backups
(`docs/backup.md`) are in place.

## 1. Export with Google Takeout

1. Go to https://takeout.google.com
2. Deselect everything except **Google Photos**.
3. Choose `.zip`, the largest archive size (50 GB), and start the export.
4. Google emails you download links after a few hours/days. Download all parts
   to the server (or a machine that can reach it).

Keep the zips as-is — don't extract or reorganize them. Takeout stores photo
metadata (original timestamps, GPS, album membership, favorites) in JSON
sidecar files next to the images, and the import tool below reads the archives
directly.

## 2. Bulk-import with immich-go

[immich-go](https://github.com/simulot/immich-go) is the community-standard
importer built specifically for Takeout quirks: it merges the JSON metadata
back into the photos, recreates albums, restores original dates (Takeout
often strips them from the files themselves), and skips duplicates.

```bash
# download the latest release binary for linux-amd64 from
# https://github.com/simulot/immich-go/releases, then:

# get an API key from the Immich web UI: Account settings -> API Keys

# dry run first — parses everything, uploads nothing:
./immich-go upload from-google-photos \
  --server http://<server-ip>:2283 --api-key <key> \
  --dry-run ~/takeout/takeout-*.zip

# then for real:
./immich-go upload from-google-photos \
  --server http://<server-ip>:2283 --api-key <key> \
  ~/takeout/takeout-*.zip
```

Point it at **all** the zip parts at once — albums and their photos are often
split across archives.

## 3. Afterwards

- Spot-check: photo count, a few old albums, that dates and locations look
  right on the map view.
- Run **Smart Search** and **Face Detection** jobs over the imported library
  (Administration → Jobs).
- Your phone's camera roll will overlap with the Takeout import; Immich
  detects duplicates by file hash, so letting the app back up everything is
  safe.
- Once you've lived with it for a while and backups have proven themselves,
  reclaim your Google storage.
