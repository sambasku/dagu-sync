# DAGs Sync

Sumber DAG Dagu SambasKu. Satu file satu job. Grup semuanya `sambasku-api`.

Runbook: `docs/api/ADR-dagu-scheduler.md` di repo sambasku.

## Pasang

Salin file YAML ke folder dags Dagu di homelab (default `~/.config/dagu/dags/`). Server tidak punya checkout repo API, jadi tidak ada symlink dan tidak ada `working_dir`.

## Env

Cron tidak memilih profile. `profile` pada entri `schedule` hanya filter, jadi cron di file ini polos.

`API_SAMBASKU_CONTAINER` dibaca dari **Global environment** server Dagu (Profiles & Secrets, baris Global). Staging dan produksi beda nilai, di server masing-masing, bukan di file ini.

Uji manual:

```sh
dagu start <nama-dag>
```

Kalau `API_SAMBASKU_CONTAINER` kosong, Docker mencari container dengan nama literal `${API_SAMBASKU_CONTAINER}`.

Step memakai `docker.run` ke container API yang sedang jalan. Script dan secret ikut env container itu. Container Dagu wajib mount `/var/run/docker.sock` dan `group_add` GID socket. Image API harus sudah memuat script job sebelum DAG jalan.

## Daftar

| File | Jadwal | Perintah |
| --- | --- | --- |
| `achievement-scan.yaml` | `0 */6 * * *` | `pnpm scan:achievements` |
| `baleho-release.yaml` | `*/5 * * * *` | `pnpm run:baleho-release` |
| `feed-trending.yaml` | `*/15 * * * *` | `pnpm sync:feed-trending` |
| `hashtag-trending.yaml` | `*/15 * * * *` | `pnpm sync:hashtag-trending` |
| `hot-viewed-slots.yaml` | `*/5 * * * *` | `pnpm sync:hot-viewed-slots` |
| `jinye-circle-purge.yaml` | `0 * * * *` | `pnpm purge:jinye-views` |
| `leaderboard.yaml` | `*/15 * * * *` | `pnpm run:leaderboard-jobs` |
| `notification-campaigns.yaml` | `* * * * *` | `pnpm run:notification-campaigns` |
| `streak-reminder.yaml` | `*/10 * * * *` | `pnpm run:streak-reminder` |
| `ping-supabase.yaml` | `0 */6 * * *` | curl ke Supabase, bukan `docker.run` |


Job API memakai `max_active_runs: 1` (cegah overlap). Job kritis (feed-trending, hashtag-trending, leaderboard, baleho-release, notification-campaigns) punya `handler_on` alarm ke `ALERT_WEBHOOK_URL` (isi di `.env` host Dagu, mode 600 - bukan di file DAG).

`ping-supabase` tidak memakai `API_SAMBASKU_CONTAINER`. Secret-nya `prod/supabase-url`, `prod/supabase-anon-key`, dan `prod/supabase-secret-key`.
