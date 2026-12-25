# Kepler Atölyesi

Gerçekçi fizik tabanlı, 2B uzay ve roket mühendisliği simülasyonu.
Godot 4.8 ve GDScript ile geliştirilir; fizik çekirdeği motordan bağımsız,
deterministik ve test edilebilir biçimde tasarlanır.

**Durum:** Aşama 2 tamamlandı — N-Cisim Yerçekimi ve Referans Çerçeveleri.
Sonraki aşamaya kullanıcı onayı olmadan geçilmez. Ayrıntılı plan:
[`ROADMAP.md`](ROADMAP.md).

![Aşama 2 — Dünya–Ay N-Cisim Laboratuvarı, kütle merkezi görünümü](docs/screenshots/phase-02-earth-moon.png)

![Aşama 2 — Dünya merkezli görünüm, uydu yörüngesi](docs/screenshots/phase-02-earth-frame.png)

## Şu An Ne Var?

### Aşama 2 — N-Cisim ve Referans Çerçeveleri

- Karşılıklı Newton çekimi: Dünya ve Ay artık dinamik gövdeler; kütle çekimleri
  birbirini dengeler ve kütle merkezleri etrafında dolanırlar.
- Dünya–Ay N-Cisim Laboratuvarı: gerçek kütle/yarıçap ve 384.400 km ortalama
  uzaklıkla dairesel ikili yörünge; Dünya çevresinde 12.000 km irtifada deney
  uydusu.
- **Görünüm çerçeveleri (`T`):** Kütle merkezi → Dünya merkezli → Ay merkezli.
  Kamera her çerçeveye göre sığdırılır; yörünge izleri çerçeveye göre tutulur.
- **Sistem teşhisleri:** kütle merkezi sapması, bağıl momentum hatası ve bağıl
  enerji sapması canlı olarak HUD'da izlenir.
- `ReferenceFrames`: gövde merkezli ve kütle merkezli inertial çerçevelerle
  gidiş-dönüş dönüşümleri.
- Aşama 1 uyumluluğu: tek gövdeli, sabit Dünya laboratuvarı
  (`scenes/gravity_lab.tscn`) korunuyor.

### Aşama 1'den Devam Edenler

- `Vec2d` ile çift duyarlıklı 2B fizik matematiği ve SI birimleri.
- Simplektik **Velocity Verlet** integratörü, 1 saniyelik sabit adım.
- Deterministik simülasyon çekirdeği; gerçek zamandan sabit adıma dönüştüren
  accumulator ve 5 zaman hızı kademesi (`1×`–`10.000×`).
- JSON senaryolarından doğrulamalı yükleme; dairesel başlangıç yörüngeleri.
- Yakınlaştırılabilir, kaydırılabilir 2B harita; özgün vektörel Dünya, Ay ve
  gemi çizimi; yörünge izi, ölçek çubuğu ve Türkçe telemetri paneli.
- 109 GUT testi (466 doğrulama): birim, fizik, N-cisim, çerçeve dönüşümü,
  senaryo doğrulama, zaman kontrolü ve sahne entegrasyonu.

**Kapsam dışı (sonraki aşamalar):** yörünge elemanları paneli, manevra düğümleri,
roket/parça sistemi, atmosfer, kayıt sistemi, ses. Bunlar `ROADMAP.md` içinde
sırayla tanımlıdır.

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

## Çalıştırma

```powershell
# Ana laboratuvar: Dünya–Ay N-Cisim Laboratuvarı
.\scripts\run.ps1

# Aşama 1 laboratuvarı: sabit Dünya, tek gövde
.\scripts\run.ps1 res://scenes/gravity_lab.tscn

# Editörü aç
godot --path . --editor
```

PowerShell betik çalıştırma politikası engellerse:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\run.ps1
```

İpucu: Dünya–Ay laboratuvarı `1.000×` ile başlar; Ay'ın yörüngesini hızlı
ilerlerken görmek için `5` tuşuyla `10.000×` hızına geçin. `T` ile görünüm
çerçevesini değiştirince kamera yeni çerçeveye sığar ve yörünge izleri sıfırdan
o çerçevede birikmeye başlar.

## Kontroller

| Girdi | Eylem |
|---|---|
| `Boşluk` | Duraklat / devam et |
| `1`–`5` | Zaman hızı: `1×`, `10×`, `100×`, `1.000×`, `10.000×` |
| `T` | Görünüm çerçevesini değiştir: Kütle merkezi → Dünya → Ay |
| Fare tekerleği | Harita alanında imlecin altına yakınlaştır |
| Sağ tık / orta tık sürükle | Haritayı kaydır |
| `F` | Kamerayı geçerli çerçeveye sığdır |
| `R` | Simülasyonu ve görünüm çerçevesini senaryo varsayılanına sıfırla |

Sağ telemetri paneli ve alt kontrol çubuğu fare olaylarını yakalar; bu alanların
üzerinde tekerlek/sürükleme haritayı hareket ettirmez.

## Testler ve Ekran Görüntüleri

```powershell
# Tüm GUT testleri (önce Godot içe aktarmasını tazeler, sonra testleri koşar)
.\scripts\test.ps1

# Aynı komut elle
godot --headless --path . -s addons/gut/gut_cmdln.gd

# Aşama 2 ekran görüntülerini yeniden üret (yaklaşık 45 sn sürer)
.\scripts\capture.ps1

# Aşama 1 ekran görüntüsünü yeniden üret
.\scripts\capture.ps1 -Scene res://scenes/gravity_lab.tscn `
  -Output res://docs/screenshots/phase-01-gravity-lab.png `
  -Calls 1000 -Steps 30 -SecondOutput '' -SecondCycles 0
```

`test.ps1`; GUT "hiç test çalışmadı" durumunda 0 dönmesini, atlanmış test
dosyalarını ve GUT uyarılarını da hata sayar. Çıkış kodu 0 yalnızca tüm test
dosyaları yüklendiğinde, uyarı olmadığında ve "All tests passed!" görüldüğünde
döner.

## Proje Yapısı

```text
kepler-atolyesi/
├─ project.godot
├─ ROADMAP.md
├─ data/scenarios/
│  ├─ gravity_lab.json        # Aşama 1: sabit Dünya, 12.000 km yörünge
│  └─ earth_moon_lab.json     # Aşama 2: dinamik Dünya–Ay + uydu
├─ scenes/
│  ├─ boot.tscn               # Ana giriş → nbody_lab.tscn
│  ├─ gravity_lab.tscn        # Aşama 1 laboratuvarı
│  └─ nbody_lab.tscn          # Aşama 2 laboratuvarı
├─ src/
│  ├─ core/
│  │  ├─ math/                vec2d.gd, physical_constants.gd
│  │  ├─ model/               celestial_body_state.gd, vessel_state.gd, frame_state.gd
│  │  ├─ physics/             gravity_field.gd, velocity_verlet_integrator.gd
│  │  ├─ frames/              reference_frames.gd
│  │  └─ simulation/          simulation.gd, fixed_step_accumulator.gd
│  ├─ app/                    scenario_loader.gd, scenario_data.gd, simulation_host.gd, gravity_lab.gd, boot.gd
│  ├─ view/                   orbit_camera.gd, world_canvas.gd
│  └─ ui/                     gravity_lab_hud.gd, telemetry_format.gd, ui_tokens.gd
├─ tests/
│  ├─ unit/
│  └─ integration/
├─ scripts/                   test.ps1, run.ps1, capture.ps1
├─ tools/                     capture_screenshot.gd
├─ addons/gut/                GUT 9.7.1 (MIT)
├─ assets/fonts/              Instrument Sans, IBM Plex Mono + OFL lisansları
└─ docs/
   ├─ architecture.md
   ├─ phases/phase-01.md, phase-02.md
   ├─ LEARNING_LOG.md
   ├─ THIRD_PARTY.md
   └─ screenshots/
```

## Fizik Modeli (Aşama 2)

- **N-cisim:** `is_fixed = false` olan her gök cismi diğer tüm cisimlerin
  çekimini hisseder. İvme çiftleri:
  `a_i = Σ_{j≠i} G·m_j·(r_j − r_i)/|r_j − r_i|³`.
  Kuvvetler eşit ve zıttır; kütle merkezi korunur.
- **Gemi:** Aşama 2'de hâlâ kütlesiz bir test parçacığıdır; gök cisimlerinin
  alanını hisseder, onları geri çekmez. Roket kütlesi ve itkisi sonraki
  aşamalarda gelecek.
- **Simülasyon:** `VelocityVerletIntegrator.step_system()` gövde ve gemilerin
  konumlarını önce günceller, yeni ivmeleri hesaplar, sonra hızları ortalama
  ivmeyle günceller. `Simulation.step()` her zaman sabit adım kullanır.
- **Teşhisler:** toplam kütle, kütle merkezi ve hızı, toplam momentum, momentum
  ölçeği `Σm_i|v_i|`, bağıl momentum hatası, kütle merkezi sapması, toplam
  kinetik/potansiyel/enerji, bağıl enerji sapması.
- **Referans çerçeveleri:** `ReferenceFrames` gövde merkezli ve kütle merkezli
  (barycentric) non-rotating inertial çerçeveler arasında konum ve hız dönüşümü
  yapar. Dönen yüzey çerçevesi Aşama 19–20'de gelecek.
- **Dünya–Ay senaryosu:** `M_D = 5,9722×10²⁴ kg`, `M_Ay = 7,342×10²² kg`,
  `R_D = 6.371 km`, `R_Ay = 1.737,4 km`, merkezler arası `d = 384.400 km`.
  Dairesel bağıl yörünge hızı `v_rel = √(G(M_D+M_Ay)/d) ≈ 1.024,55 m/s`,
  periyot `≈ 27,285 gün`. Başlangıç durumları kütle merkezi sıfır hızda
  olacak şekilde seçildi; kütle merkezi Dünya'nın içinde, Dünya merkezinden
  yaklaşık `4.668 km` uzaktadır.
- **Uydu telemetrisi:** HUD'daki irtifa, yörünge yarıçapı, hız ve özgül enerji
  uydunun birincil gövdesine (Dünya) göre hesaplanır; yerçekimi ivmesi tüm
  cisimlerin net etkisidir. Sistem teşhisleri ise tüm N-cisim sistemini anlatır.
- **Aşama 1 senaryosu:** Sabit Dünya çevresinde 12.000 km dairesel yörünge;
  tüm eski davranış ve testler korunur.

### Doğrulanan Sayısal Sonuçlar

| Senaryo | Ölçüm | Sonuç | Eşik |
|---|---|---|---|
| Sentetik ikili, 100 tur (dt = 1,1 s) | Periyot bağıl hatası | `6,46×10⁻⁵` | `< 1×10⁻⁴` |
| Sentetik ikili, 100 tur | Azami bağıl enerji sapması | `9,39×10⁻⁹` | `< 5×10⁻⁴` |
| Sentetik ikili, 100 tur | Azami bağıl yarıçap hatası | `9,69×10⁻⁵` | `< 1×10⁻³` |
| Sentetik ikili, 10.000 adım | Bağıl momentum hatası | `≈ 0` | `< 1×10⁻¹⁰` |
| Dünya–Ay, 3 tur (dt = 3600 s) | Periyot bağıl hatası | `3,07×10⁻⁵` | `< 1×10⁻⁴` |
| Dünya–Ay, 3 tur | Azami bağıl enerji sapması | `2,12×10⁻⁹` | `< 5×10⁻⁴` |
| Tüm çerçeve dönüşümleri | Gidiş-dönüş hatası | Test fikstürlerinde tam (bit düzeyinde) | `< 1×10⁻⁶ m` |

## Belgeler

- [`ROADMAP.md`](ROADMAP.md) — 50 aşamanın hedefleri, teslimatları, test
  kriterleri ve öğrenme odakları.
- [`docs/architecture.md`](docs/architecture.md) — katmanlar, veri akışı,
  N-cisim, çerçeveler, teşhisler ve genişletme noktaları.
- [`docs/phases/phase-01.md`](docs/phases/phase-01.md) — Aşama 1 raporu.
- [`docs/phases/phase-02.md`](docs/phases/phase-02.md) — Aşama 2 raporu,
  karşılaşılan sorunlar ve öğrenilen kavramlar.
- [`docs/LEARNING_LOG.md`](docs/LEARNING_LOG.md) — aşama aşama öğrenme günlüğü.
- [`docs/THIRD_PARTY.md`](docs/THIRD_PARTY.md) — üçüncü taraf bileşenler ve
  lisansları.

## Sonraki Adım

Sıradaki aşama **Aşama 3 — Yörünge Elemanları ve Konik Kesit Tahmini**.
Kullanıcı açıkça onaylayıp istemeden başlanmaz.
