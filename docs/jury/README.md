# Пакет для жюри: CASE / SHIFT «Минута 22:11»

| Файл | Что |
|---|---|
| `build/submit/CASE_SHIFT_jury.pdf` | 6 стр. A4 landscape |
| `build/submit/CASE_SHIFT_jury_film.mp4` | 70 с, 1920×1080, запись из самой игры, без озвучки |
| `docs/jury/CASE_SHIFT_jury.html` | исходник PDF (кадры в `img/`) |
| `video/scripts/trailer.gd` | сценарий записи ролика |

PDF: напечатать HTML через Edge или Chrome (`--headless --print-to-pdf`).

Ролик:

```text
godot --path . --resolution 1600x900 --write-movie <out.avi> --fixed-fps 30 --script res://video/scripts/trailer.gd
ffmpeg -i <out.avi> -vf scale=1920:1080:flags=lanczos:in_range=pc:out_range=tv,format=yuv420p -af loudnorm=I=-16 -c:v libx264 -crf 20 -c:a aac <out.mp4>
```

Прежние материалы старой кампании: `build/submit/old-campaign/`.
