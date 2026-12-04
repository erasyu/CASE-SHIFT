# Пакет для жюри: CASE / SHIFT «Минута 22:11»

| Файл | Что |
|---|---|
| `build/submit/CASE_SHIFT_jury.pptx` | **основная сдача жюри** · 6 слайдов · v1.0.2 |
| `build/submit/CASE_SHIFT_jury.pdf` | запасной A4 landscape (если форма всё ещё принимает PDF) |
| `build/submit/CASE_SHIFT_jury_film.mp4` | 70 с, 1920×1080, запись из игры |
| `docs/jury/CASE_SHIFT_jury.html` | исходник (кадры в `img/`) |
| `tools/make_jury_pptx.py` | пересборка PPTX |

```powershell
python tools/make_jury_pptx.py
```

Ролик:

```text
godot --path . --resolution 1600x900 --write-movie <out.avi> --fixed-fps 30 --script res://video/scripts/trailer.gd
ffmpeg -i <out.avi> -vf scale=1920:1080:flags=lanczos:in_range=pc:out_range=tv,format=yuv420p -af loudnorm=I=-16 -c:v libx264 -crf 20 -c:a aac <out.mp4>
```

Прежние материалы старой кампании: `build/submit/old-campaign/`.
