# Kepler Atölyesi

Gerçekçi fizik tabanlı, 2B uzay ve roket mühendisliği simülasyonu.
Godot 4.8 ve GDScript ile geliştirilir; fizik çekirdeği motordan bağımsız,
deterministik ve test edilebilir biçimde tasarlanır.

**Durum:** Aşama 1 tamamlandı — Temel Kurulum ve Yerçekimi Laboratuvarı.
Sonraki aşamaya kullanıcı onayı olmadan geçilmez. Ayrıntılı plan:
[`ROADMAP.md`](ROADMAP.md).

![Aşama 1 — Yerçekimi Laboratuvarı](docs/screenshots/phase-01-gravity-lab.png)

## Aşama 1'de Ne Var?

- `Vec2d` ile çift duyarlıklı 2B fizik matematiği ve SI birimleri.
- Newton evrensel çekimi; şu an için sabit birincil gövdeler (Dünya).
- Simplektik **Velocity Verlet** integratörü, 1 saniyelik sabit adım.
- Deterministik simülasyon çekirdeği; gerçek zamandan sabit adıma dönüştüren
  accumulator ve 5 zaman hızı kademesi (`1×`–`10.000×`).
- JSON senaryosundan doğrulamalı yükleme; dairesel başlangıç yörüngesi.
- "Yerçekimi Laboratuvarı" sahnesi: Dünya, 12.000 km irtifada dairesel
  yörüngedeki deney uydusu, yörünge izi, yakınlaştırılabilir harita ve Türkçe
  telemetri paneli.
- 74 GUT testi (275 doğrulama): birim, fizik, senaryo, zaman kontrolü ve sahne
  entegrasyonu.

**Kapsam dışı (sonraki aşamalar):** N-cisim, yörünge elemanları paneli, manevra
düğümleri, roket/parça sistemi, kayıt sistemi, ses.

## Kurulum

Bu makinede kurulan araçlar:

| Araç | Sürüm | Konum / Not |
|---|---|---|
| Godot Engine | 4.8.stable | WinGet paketi; `C:\Users\KerimAlp\Tools\bin\godot.cmd` sarmalayıcısı kullanıcı PATH'inde |
| Git (MinGit) | 2.56.1.windows.2 | `C:\Users\KerimAlp\Tools\Git\cmd\git.exe`; kullanıcı PATH'inde |
| GUT | 9.7.1 | `addons/gut/` altında depoya dahil (MIT) |
| Instrument Sans | değişken TTF | `assets/fonts/` (SIL OFL 1.1) |
| IBM Plex Mono | Regular / Medium / SemiBold | `assets/fonts/` (SIL OFL 1.1) |

> Yeni açılan bir terminalde `godot --version` ve `git --version` çalışır.
> Açık terminal PATH değişikliğini görmediyse terminali yeniden açın veya
> `scripts/` altındaki betikleri kullanın (Godot'u otomatik bulurlar).
> Proje, WinGet'in oluşturamadığı komut takma adlarına ihtiyaç duymaz.

## Çalıştırma

```powershell
# Oyunu aç (PowerShell betiğiyle)
.\scripts\run.ps1

# veya doğrudan Godot ile
godot --path .

# Editörü aç
godot --path . --editor
```

PowerShell betik çalıştırma politikası engellerse:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\run.ps1
```

## Testler ve Ekran Görüntüsü

```powershell
# Tüm GUT testleri (önce Godot içe aktarmasını tazeler, sonra testleri koşar)
.\scripts\test.ps1

# Aynı komut elle
godot --headless --path . -s addons/gut/gut_cmdln.gd

# 1280x720 ekran görüntüsünü yeniden üret
.\scripts\capture.ps1
```

`test.ps1`, GUT "hiç test çalışmadı" durumunda 0 dönmesini de hata sayar;
çıkış kodu 0 yalnızca "All tests passed!" ve en az bir test varsa döner.

## Kontroller

| Girdi | Eylem |
|---|---|
| `Boşluk` | Duraklat / devam et |
| `1`–`5` | Zaman hızı: `1×`, `10×`, `100×`, `1.000×`, `10.000×` |
| Fare tekerleği | Harita alanında imlecin altına yakınlaştır |
| Sağ tık / orta tık sürükle | Haritayı kaydır |
| `F` | Kamerayı yörüngeye sığdır |
| `R` | Simülasyonu sıfırla (varsayılan zaman hızına döner) |

Sağ telemetri paneli ve alt kontrol çubuğu fare olaylarını yakalar; bu alanların
üzerinde tekerlek/sürükleme haritayı hareket ettirmez.

## Proje Yapısı

```text
kepler-atolyesi/
├─ project.godot
├─ ROADMAP.md
├─ data/scenarios/gravity_lab.json
├─ scenes/
│  ├─ boot.tscn
│  └─ gravity_lab.tscn
├─ src/
│  ├─ core/
│  │  ├─ math/            vec2d.gd, physical_constants.gd
│  │  ├─ model/           celestial_body_state.gd, vessel_state.gd
│  │  ├─ physics/         gravity_field.gd, velocity_verlet_integrator.gd
│  │  └─ simulation/      simulation.gd, fixed_step_accumulator.gd
│  ├─ app/                scenario_loader.gd, simulation_host.gd, gravity_lab.gd, boot.gd
│  ├─ view/               orbit_camera.gd, world_canvas.gd
│  └─ ui/                 gravity_lab_hud.gd, telemetry_format.gd, ui_tokens.gd
├─ tests/
│  ├─ unit/
│  └─ integration/
├─ scripts/               test.ps1, run.ps1, capture.ps1
├─ tools/                 capture_screenshot.gd
├─ addons/gut/            GUT 9.7.1 (MIT)
├─ assets/fonts/          Instrument Sans, IBM Plex Mono + OFL lisansları
└─ docs/
   ├─ architecture.md
   ├─ phases/phase-01.md
   ├─ LEARNING_LOG.md
   ├─ THIRD_PARTY.md
   └─ screenshots/
```

## Fizik Modeli (Aşama 1)

- Konum, hız ve ivme SI birimleriyle `Vec2d` içinde tutulur. Fiziksel `+Y`
  yukarı, açılar radyan ve saat yönünün tersinedir; ekranda `+Y` aşağı çevrilir.
- Dünya sabit bir birincil gövdedir. Uydu noktasal ve kütlesiz kabul edilir.
- İvme: `a = Σ G·M·(r_body − r) / |r_body − r|³`.
- Özgül mekanik enerji: `ε = ½v² − Σ G·M / |r_body − r|` (J/kg).
- Başlangıç hızı dairesel yörünge için `v = √(μ/r)`, `μ = G·M`.
- Dünya: `M = 5,9722×10²⁴ kg`, `R = 6.371.000 m`.
  Dairesel uydu yörüngesi: 12.000 km irtifa → `r = 18.371 km`,
  `v ≈ 4.658 m/s`, `ε ≈ −10,85 MJ/kg`.

## Belgeler

- [`ROADMAP.md`](ROADMAP.md) — 50 aşamanın hedefleri, teslimatları, test
  kriterleri ve öğrenme odakları.
- [`docs/architecture.md`](docs/architecture.md) — katmanlar, veri akışı,
  tasarım kararları ve genişletme noktaları.
- [`docs/phases/phase-01.md`](docs/phases/phase-01.md) — Aşama 1 raporu,
  karşılaşılan sorunlar ve öğrenilen kavramlar.
- [`docs/LEARNING_LOG.md`](docs/LEARNING_LOG.md) — aşama aşama öğrenme günlüğü.
- [`docs/THIRD_PARTY.md`](docs/THIRD_PARTY.md) — üçüncü taraf bileşenler ve
  lisansları.

## Sonraki Adım

Sıradaki aşama **Aşama 2 — N-Cisim Yerçekimi ve Referans Çerçeveleri**.
Kullanıcı açıkça onaylayıp istemeden başlanmaz.
