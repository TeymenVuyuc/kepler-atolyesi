# Kepler Atölyesi

Gerçekçi fizik tabanlı, 2B uzay ve roket mühendisliği simülasyonu.
Godot 4.8 ve GDScript ile geliştirilir; fizik çekirdeği motordan bağımsız,
deterministik ve test edilebilir biçimde tasarlanır.

**Durum:** Aşama 3 tamamlandı — Yörünge Elemanları ve Konik Kesit Tahmini.
Sonraki aşamaya kullanıcı onayı olmadan geçilmez. Ayrıntılı plan:
[`ROADMAP.md`](ROADMAP.md).

![Aşama 3 — Dünya merkezli görünüm: tahmini yörünge (camgöbeği) ve geçmiş iz (amber)](docs/screenshots/phase-03-orbit-earth.png)

![Aşama 3 — Kütle merkezi görünümü ve Yörünge paneli](docs/screenshots/phase-03-system.png)

## Şu An Ne Var?

### Aşama 3 — Yörünge Elemanları ve Konik Kesit Tahmini

- **Yörünge elemanları:** Birincil gövdeye göre bağıl konum ve hızdan 2B Kepler
  elemanları: yarı-büyük eksen `a`, dış merkezlik `e`, periapsis argümanı `ω`,
  gerçek anomali `ν`, periapsis/apoapsis uzaklıkları, periyot, özgül enerji ve
  açısal momentum.
- **Sınıflandırma:** Dairesel, elips, parabol ve hiperbol; ters yönlü
  (retrograde) yörüngeler işaretli açısal momentumla doğru işlenir.
- **Radyal ve dejenere girdiler:** Sıfır açısal momentumda `radial_orbit`,
  geçersiz girdilerde `invalid_radius`, `invalid_mu`, `non_finite_state` gibi
  açık hata kodları döner; NaN üretilmez.
- **Vis-viva:** `v = √(μ(2/r − 1/a))`; dairesel, eliptik, hiperbolik ve
  parabolik yörüngelerde durum vektörüyle doğrulanır.
- **Haritada tahmini yörünge:** Uydunun o anki durumuna karşılık gelen osculating
  konik kesit, ince camgöbeği çizgiyle çizilir; gerçek geçmiş iz amber kalır.
  Sistem görünümünde 18 px'den küçük kalan yörüngeler kalabalık yapmaması için
  gizlenir, Dünya merkezli görünümde tam görünür.
- **HUD Yörünge paneli:** Sınıf, Apoapsis, Periapsis, Periyot, Dış merkezlik
  (6 ondalık) ve Yarı-büyük eksen. Panel, Sistem teşhisleri ve iki sütunlu
  efsaneyle birlikte 1280×720'ye sığar.

### Aşama 2 — N-Cisim ve Referans Çerçeveleri

- Karşılıklı Newton çekimi: Dünya ve Ay dinamik gövdeler; kütle merkezleri
  etrafında dolanırlar. Dünya–Ay N-Cisim Laboratuvarı ana sahne olarak açılır.
- **Görünüm çerçeveleri (`T`):** Kütle merkezi → Dünya merkezli → Ay merkezli.
  Kamera her çerçeveye sığdırılır; yörünge izleri çerçeveye göre tutulur.
- **Sistem teşhisleri:** kütle merkezi sapması, bağıl momentum hatası ve bağıl
  enerji sapması canlı izlenir.
- `ReferenceFrames`: gövde merkezli ve kütle merkezli inertial çerçevelerle
  gidiş-dönüş dönüşümleri.
- Aşama 1 uyumluluğu: sabit Dünya laboratuvarı (`scenes/gravity_lab.tscn`)
  korunuyor.

### Aşama 1'den Devam Edenler

- `Vec2d` ile çift duyarlıklı 2B fizik matematiği ve SI birimleri.
- Simplektik **Velocity Verlet** integratörü, 1 saniyelik sabit adım.
- Deterministik çekirdek; accumulator ve 5 zaman hızı kademesi (`1×`–`10.000×`).
- JSON senaryolarından doğrulamalı yükleme; dairesel başlangıç yörüngeleri.
- Yakınlaştırılabilir, kaydırılabilir 2B harita; özgün vektörel Dünya, Ay ve
  gemi çizimi; ölçek çubuğu ve Türkçe telemetri.
- 123 GUT testi (2596 doğrulama): birim, fizik, N-cisim, çerçeve dönüşümü,
  yörünge elemanları, konik kesit, senaryo doğrulama, zaman kontrolü ve sahne
  entegrasyonu.

**Kapsam dışı (sonraki aşamalar):** manevra düğümleri, analitik yüksek hızlı
zaman yayılımı, roket/parça sistemi, atmosfer, kayıt sistemi, ses. Bunlar
`ROADMAP.md` içinde sırayla tanımlıdır.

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

İpuçları:

- Dünya–Ay laboratuvarı `1.000×` ile başlar; Ay'ın yörüngesini hızlı izlemek
  için `5` tuşuyla `10.000×` hızına geçin.
- `T` ile görünüm çerçevesini değiştirin. Dünya merkezli görünümde uydunun
  camgöbeği tahmini yörüngesini ve amber geçmiş izini birlikte görürsünüz.
- N-cisim pertürbasyonları yüzünden uydu yörüngesi zamanla çok küçük bir dış
  merkezlik kazanır; HUD'da `Sınıf: Elips`, `Dış merkezlik: 0,000004` gibi
  değerler bunu dürüstçe gösterir.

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

# Aşama 3 ekran görüntülerini yeniden üret (yaklaşık 10 sn)
.\scripts\capture.ps1

# Aşama 2 ekran görüntülerini yeniden üret (yaklaşık 47 sn)
.\scripts\capture.ps1 `
  -Output res://docs/screenshots/phase-02-earth-moon.png `
  -SecondOutput res://docs/screenshots/phase-02-earth-frame.png `
  -Calls 360 -Steps 2000 -SecondCalls 250 -SecondSteps 240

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
│  └─ earth_moon_lab.json     # Aşama 2+: dinamik Dünya–Ay + uydu
├─ scenes/
│  ├─ boot.tscn               # Ana giriş → nbody_lab.tscn
│  ├─ gravity_lab.tscn        # Aşama 1 laboratuvarı
│  └─ nbody_lab.tscn          # Dünya–Ay N-Cisim Laboratuvarı
├─ src/
│  ├─ core/
│  │  ├─ math/                vec2d.gd, physical_constants.gd
│  │  ├─ model/               celestial_body_state.gd, vessel_state.gd, frame_state.gd
│  │  ├─ physics/             gravity_field.gd, velocity_verlet_integrator.gd
│  │  ├─ frames/              reference_frames.gd
│  │  ├─ orbital/             orbital_elements.gd, orbital_elements_result.gd, orbital_mechanics.gd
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
   ├─ phases/phase-01.md, phase-02.md, phase-03.md
   ├─ LEARNING_LOG.md
   ├─ THIRD_PARTY.md
   └─ screenshots/
```

## Fizik Modeli

### N-Cisim (Aşama 2)

- `is_fixed = false` olan her gök cismi diğer tüm cisimlerin çekimini hisseder:
  `a_i = Σ_{j≠i} G·m_j·(r_j − r_i)/|r_j − r_i|³`. Kuvvetler eşit-zıttır.
- Gemiler Aşama 3'te hâlâ kütlesiz test parçacıklarıdır; gök cisimlerini geri
  çekmezler.
- `VelocityVerletIntegrator.step_system()` gövde ve gemileri birlikte ilerletir.
- Teşhisler: kütle merkezi sapması, bağıl momentum hatası, toplam enerji ve
  bağıl enerji sapması.
- Dünya–Ay: `v_rel ≈ 1.024,55 m/s`, periyot `≈ 27,285 gün`; kütle merkezi
  Dünya'nın içinde, merkezden `≈ 4.668 km` uzakta.

### Yörünge Elemanları (Aşama 3)

Birincil gövdeye göre bağıl durum `(r, v)` ve `μ = G·M_birincil` için:

- Özgül enerji: `ε = ½v² − μ/r`
- Özgül açısal momentum: `h = r_x v_y − r_y v_x` (işaretli)
- Dış merkezlik vektörü: `e_vec = (v_y·h/μ − r_x/r, −v_x·h/μ − r_y/r)`,
  `e = |e_vec|`
- Yarı-latus rektum: `p = h²/μ`
- Yarı-büyük eksen: `a = −μ/(2ε)`; parabolikte `∞`, hiperbolikte negatif
- Periapsis: `r_p = p/(1+e)`; elipste apoapsis: `r_a = a(1+e)`
- Periyot (bağlı yörünge): `T = 2π√(a³/μ)`
- Gerçek anomali `ν`, periapsisten hareket yönünde ölçülür; dairesel yörüngede
  `ω = 0` kanonik seçilir ve `ν` hareket yönündeki kutup açısıdır.
- Durum yeniden kurulumu: `θ = ω + sign(h)·ν`,
  `r = p/(1+e·cosν)`, `v_r = (μ/|h|)·e·sinν`,
  `v = v_r·r̂ + (h/r)·t̂_ccw`.
- Sınıflandırma: `e ≤ 1×10⁻⁹` dairesel; `|ε| ≤ 1×10⁻¹⁰·(μ/r)` parabolik;
  `ε < 0` elips; `ε > 0` hiperbol. `|h| ≤ 1×10⁻¹²·√(μr)` radyal kabul edilir
  ve `radial_orbit` hata kodu döner.
- Vis-viva: `v = √(μ(2/r − 1/a))`; parabolikte `1/a = 0`.
- Konik örnekleme: bağlı yörüngede `ν ∈ [0, 2π]` kapalı eğri; parabol/hiperbolde
  `|r| ≤ max_radius` olacak şekilde periapsis çevresinde simetrik yay.
- HUD'daki Yörünge paneli birincil gövdeye göre **osculating** (anlık iki-cisim)
  elemanları gösterir. N-cisim pertürbasyonu yüzünden bu elemanlar ve
  dolayısıyla çizilen camgöbeği konik zamanla hafifçe değişebilir; bu beklenen
  fiziksel davranıştır.

### Doğrulanan Sayısal Sonuçlar

| Senaryo | Ölçüm | Sonuç | Eşik |
|---|---|---|---|
| Sentetik ikili, 100 tur (dt = 1,1 s) | Periyot bağıl hatası | `6,46×10⁻⁵` | `< 1×10⁻⁴` |
| Sentetik ikili, 100 tur | Azami bağıl enerji sapması | `9,39×10⁻⁹` | `< 5×10⁻⁴` |
| Sentetik ikili, 10.000 adım | Bağıl momentum hatası | `≈ 0` | `< 1×10⁻¹⁰` |
| Dünya–Ay, 3 tur (dt = 3600 s) | Periyot bağıl hatası | `3,07×10⁻⁵` | `< 1×10⁻⁴` |
| Dairesel/elips/hiperbol/parabol | Durum → eleman → durum | Test eşiğinin çok altında | `< 1×10⁻⁹` bağıl |
| Elips ve hiperbol | Apoapsis/periapsis ↔ `a(1±e)`, periyot ↔ `2π√(a³/μ)` | Test eşiğinin çok altında | `< 1×10⁻⁹` bağıl |
| Tüm konik sınıfları | Odak-doğrultman (focus-directrix) artığı | Test eşiğinin çok altında | `< 1×10⁻⁶·ölçek` |
| Radyal/dejenere girdiler | NaN sayısı | `0`, açık hata kodu | Hata kodu zorunlu |

## Belgeler

- [`ROADMAP.md`](ROADMAP.md) — 50 aşamanın hedefleri, teslimatları, test
  kriterleri ve öğrenme odakları.
- [`docs/architecture.md`](docs/architecture.md) — katmanlar, veri akışı,
  N-cisim, çerçeveler, yörünge modülü, teşhisler ve genişletme noktaları.
- [`docs/phases/phase-01.md`](docs/phases/phase-01.md) — Aşama 1 raporu.
- [`docs/phases/phase-02.md`](docs/phases/phase-02.md) — Aşama 2 raporu.
- [`docs/phases/phase-03.md`](docs/phases/phase-03.md) — Aşama 3 raporu,
  formüller, sorunlar ve öğrenilen kavramlar.
- [`docs/LEARNING_LOG.md`](docs/LEARNING_LOG.md) — aşama aşama öğrenme günlüğü.
- [`docs/THIRD_PARTY.md`](docs/THIRD_PARTY.md) — üçüncü taraf bileşenler ve
  lisansları.

## Sonraki Adım

Sıradaki aşama **Aşama 4 — Zaman Hızlandırma ve Analitik Yörünge Yayılımı**.
Kullanıcı açıkça onaylayıp istemeden başlanmaz.
