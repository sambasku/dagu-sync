<p align="center">
  <img src="sambasku-v2.svg" alt="SambasKu" width="160" />
</p>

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
| `heartbeat.yaml` | `*/5 * * * *` | ping `HEARTBEAT_URL` |
| `alert-test.yaml` | manual | kirim satu pesan uji ke `ALERT_WEBHOOK_URL` |

Nama DAG = nama file. Jangan menulis `name:`, karena `dagu validate` menolaknya.

Job API memakai `max_active_runs: 1` (cegah overlap).

`ping-supabase` tidak memakai `API_SAMBASKU_CONTAINER`. Secret-nya `prod/supabase-url` dan `prod/supabase-secret-key`.

## Alarm

Semua DAG terjadwal punya `handler_on.exit` yang sama. Setelah `ALERT_AFTER` run gagal berturut-turut, handler memanggil `ALERT_WEBHOOK_URL` sekali, lalu mengirim pesan pulih sekali. Webhook yang gagal dicoba lagi di run berikutnya. Isi pesannya format Discord (`{"content": "..."}`).

`ALERT_AFTER` bernilai 3, kecuali job 6 jam (`achievement-scan`, `ping-supabase`) yang bernilai 1. Penghitung ada di `/tmp` container Dagu dan mulai dari 0 lagi kalau container dibuat ulang.

Alarm ikut mati kalau Dagu mati. Karena itu `heartbeat` mem-ping pemantau di luar homelab, dan pemantau itulah yang memberi kabar kalau ping berhenti.

### Aktivasi (per server)

1. Isi `ALERT_WEBHOOK_URL` dan `HEARTBEAT_URL` di **Global environment** server Dagu, tempat yang sama dengan `API_SAMBASKU_CONTAINER`. Env container Dagu (compose) saja tidak cukup, karena Dagu tidak meneruskannya ke step. Jangan menulis URL di file DAG.
2. Untuk `HEARTBEAT_URL`, buat satu check per server di pemantau luar (mis. Healthchecks.io) dengan period 5 menit dan grace 10 menit.
3. Salin semua file YAML ke folder dags.
4. Jalankan `alert-test` dari UI dan pastikan pesannya masuk.
5. Pastikan `heartbeat` hijau dan pemantau menerima ping.

## Validasi

`scripts/check.sh` menjalankan `dagu validate` untuk semua DAG dan memastikan blok alarm ada dan seragam. CI menjalankannya di setiap push dan PR. Untuk sekaligus mencocokkan perintah `pnpm` dengan repo API:

```sh
scripts/check.sh ../api/package.json
```
