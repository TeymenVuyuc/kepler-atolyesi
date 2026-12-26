# Üçüncü Taraf Bileşenler ve Lisanslar

Kepler Atölyesi'nin kendi kodu ve prosedürel görselleri bu depoda özgün olarak
geliştirilir. Aşağıdaki üçüncü taraf bileşenler kullanılır:

| Bileşen | Sürüm | Lisans | Konum / Kaynak |
|---|---|---|---|
| Godot Engine | 4.8.stable | MIT | Sistem aracı (WinGet); depoya dahil değil. <https://godotengine.org/license/> |
| GUT (Godot Unit Test) | 9.7.1 | MIT | `addons/gut/`, lisans: `addons/gut/LICENSE.md`. <https://github.com/bitwes/Gut> |
| Instrument Sans | değişken TTF | SIL Open Font License 1.1 | `assets/fonts/InstrumentSans-Variable.ttf`, lisans: `assets/fonts/InstrumentSans-OFL.txt`. <https://github.com/google/fonts/tree/main/ofl/instrumentsans> |
| IBM Plex Mono | Regular / Medium / SemiBold | SIL Open Font License 1.1 | `assets/fonts/IBMPlexMono-*.ttf`, lisans: `assets/fonts/IBMPlexMono-OFL.txt`. <https://github.com/google/fonts/tree/main/ofl/ibmplexmono> |
| Git for Windows (MinGit) | 2.56.1.windows.2 | GPLv2 (araç) | Geliştirme aracı; oyunla bağlantılı değil. <https://github.com/git-for-windows/git> |

## Notlar

- Dünya, kıtalar, gemi simgesi, yıldızlar, çizgiler ve simgeler çalışma anında
  kodla çizilir; harici resim veya ses varlığı kullanılmaz.
- Godot'un kendi MIT lisansı ve GUT'un MIT lisansı, ilgili dağıtımlarda
  korunmalıdır. GUT lisans metni `addons/gut/LICENSE.md` içinde yer alır.
- Gelecek aşamalarda eklenecek her yeni varlık ve kütüphane bu dosyaya kaynağı
  ve lisansıyla birlikte işlenir. Lisansı belirsiz veya telif hakkı ihlal eden
  içerik kullanılmaz.
- **Proje kodunun lisansı:** Bu depoda proje kodunun tamamı için ayrı bir
  lisans dosyası (ör. `LICENSE`) henüz yoktur; proje lisansı kullanıcı tercihiyle
  belirlenecektir. Yukarıdaki üçüncü taraf bileşenlerin lisansları bu durumdan
  bağımsız olarak geçerlidir.
