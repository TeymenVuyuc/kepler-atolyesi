# Kepler Atölyesi

**GitHub (public):** <https://github.com/TeymenVuyuc/kepler-atolyesi>

Gerçekçi fizik tabanlı, 2B uzay ve roket mühendisliği simülasyonu.
Godot 4.8 ve GDScript ile geliştirilir; fizik çekirdeği motordan bağımsız,
deterministik ve test edilebilir biçimde tasarlanır.

**Durum:** Aşama 1–4 tamamlandı ve doğrulandı. **Aşama 5 (Deterministik
Çekirdek, Kayıt ve Yükleme) kısmi ilerliyor:** kayıt/yükleme çekirdeği,
tohumlanmış RNG akışları ve komut günlüğü yazıldı, testleri yeşil; host
entegrasyonu, kayıt/yükleme arayüzü ve kapanış raporu kaldı. Ayrıntılı plan:
[`ROADMAP.md`](ROADMAP.md). Zorluk hedefi: Spaceflight Simulator seviyesinde
erişilebilirlik — [`docs/difficulty.md`](docs/difficulty.md).

> **Projeyi devralacak geliştirici/AI için:** Güncel durum, çalıştırma
> komutları, mimari, tuzaklar ve sıradaki adımlar tek yerde:
> [`HANDOFF.md`](HANDOFF.md). Aşama 5'in yarım kalan işleri:
> [`docs/phases/phase-05.md`](docs/phases/phase-05.md).

![Aşama 4 — Kepler kıyısı modu, 1.000.000× hızda eliptik yörünge](docs/screenshots/phase-04-coast-high-warp.png)

![Aşama 4 — Apoapsis öncesi otomatik yavaşlama](docs/screenshots/phase-04-auto-slow.png)

## Şu An Ne Var?

### Aşama 5 (kısmi) — Deterministik Çekirdek, Kayıt ve Yükleme

- **`BitCodec`:** `float` ve 64-bit tamsayıları 16 haneli onaltılık metne
  kayıpsız kodlar (`-0.0`, NaN, büyük RNG durumları dahil). JSON'un ondalık
  sayı yuvarlamasına güvenmeden bit düzeyinde gidiş-dönüş sağlar.
- **`SimulationSnapshot`:** gövde/gemi konum, hız, ivme önbellekleri, zaman,
  adım sayısı, sabit `dt`, senaryo kimliği ve başlangıç teşhislerini sürümlü
  yükle (`schema_version = 1`). Geri yüklenen simülasyon sonraki adımları
  orijinaliyle bit düzeyinde aynı çalıştırır.
- **`SimulationStore`:** anlık görüntüyü SHA-256 sağlama toplamlı bir JSON
  zarfına sarar; `encode` / `decode` / `save_file` / `load_file`. Bozuk JSON,
  yanlış biçim, sağlama toplamı uyuşmazlığı, bilinmeyen sürüm, geçersiz yük ve
  dosya hataları açık `error_code` değerleriyle reddedilir.
- **`RngStreams`:** tek ana tohumdan ad bazlı bağımsız PCG32 akışları türetir
  (`"<tohum>:<akış adı>"` SHA-256'sının ilk 64 biti). Bir akışı çekmek veya yeni
  akış açmak diğerlerini etkilemez; anlık görüntü JSON üzerinden tam durumla
  geri yüklenir.
- **`SimulationCommand` / `CommandLog`:** `advance_steps` ve `advance_coast`
  komutlarını sırayla kaydeder, JSON'a yazıp okur ve bir simülasyona uygular.
  `10.000` komutluk karışık günlük, kesintisiz çalıştırmayla bit düzeyinde aynı
  durumu üretir; ara kayıttan devam da aynı sonucu verir.
- **Henüz yok:** `SimulationHost` durumunun (warp, duraklatma, olay bekleme
  penceresi, bekleyen kıyı süresi, accumulator artığı, son olay) kayda dahil
  edilmesi; oynanış komutlarının günlüğe bağlanması; kayıt/yükleme arayüzü;
  Aşama 5 kapanış raporu ve temiz klon doğrulaması. Bunlar
  [`HANDOFF.md`](HANDOFF.md) içinde sıraya kondu.

### Aşama 4 — Zaman Hızlandırma ve Analitik Yörünge Yayılımı

- **7 zaman hızı kademesi (`1`–`7`):** `1×, 10×, 100×, 1.000×, 10.000×,
  100.000×, 1.000.000×`.
- **Canlı N-cisim (≤10.000×):** Sabit adımlı Velocity Verlet, yüksek doğruluklu
  yerel fizik; Dünya–Ay pertürbasyonu görülmeye devam eder.
- **Kepler kıyısı (≥100.000×):** Evrensel değişkenli `KeplerPropagator` ile
  sabit adım harcamadan analitik yayılım. 20 gemi `1.000.000×` hızda ortalama
  ~1,3 ms, azami ~2–4 ms kare süresiyle ilerler.
- **Olay zamanlayıcısı:** Otomatik periapsis/apoapsis, yüzey teması ve veri
  odaklı yarıçap geçişi (atmosfer/SOI/çarpışma kancası) olayları Kepler
  denkleminden tam zamanıyla hesaplanır.
- **Otomatik yavaşlama:** Olaya 600 sim saniyesi kala efektif hız `1.000×`'e
  iner; olay anına tam ulaşılır, olayı aşan süre sonraki karede telafi edilir;
  300 s bekleme sonrası istenen yüksek hıza dönülür.
- **Kepler Kıyı Laboratuvarı:** Dış merkezli yörünge (a = 120.000 km,
  e = 0,6), atmosfer sınırı izleme olayı ve olay geri sayımı.
- **HUD:** Efektif warp, mod satırı (`Canlı N-cisim`, `Kepler kıyısı`,
  `Otomatik yavaşlama`) ve `Sonraki olay` satırı.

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
- 26 test dosyasında 177 GUT testi (3175 doğrulama): birim, fizik, N-cisim,
  çerçeve dönüşümü, yörünge elemanları, konik kesit, Kepler yayılımı, olay
  zamanlama, otomatik yavaşlama, performans bütçesi, senaryo doğrulama, sahne
  entegrasyonu, kayıt gidiş-dönüşü, komut yeniden oynatma ve RNG akışları.

**Kapsam dışı (sonraki aşamalar):** manevra düğümleri, roket/parça sistemi,
atmosfer, ses, kayıt/yükleme arayüzü ve host durumu kaydı. Bunlar
`ROADMAP.md` içinde sırayla tanımlıdır; Aşama 5'in kalanları
[`HANDOFF.md`](HANDOFF.md) içindedir.

## Kurulum

Bu makinede kurulan araçlar:

| Araç | Sürüm | Konum / Not |
|---|---|---|
| Godot Engine | 4.8.stable | Sistem aracı; `godot` komutu PATH'te olmalı (WinGet kurulumu desteklenir) |
| Git | 2.56.1 veya üzeri | `git` komutu PATH'te olmalı |
| GUT | 9.7.1 | `addons/gut/` altında depoya dahil (MIT) |
| Instrument Sans | değişken TTF | `assets/fonts/` (SIL OFL 1.1) |
| IBM Plex Mono | Regular / Medium / SemiBold | `assets/fonts/` (SIL OFL 1.1) |

> `scripts/*.ps1` betikleri Godot'u `PATH` üzerinden, yoksa WinGet paket
> klasöründen otomatik bulur. Yeni bir terminalde `godot --version` ve
> `git --version` çalışmıyorsa terminali yeniden açın veya betikleri doğrudan
> kullanın. Ayrıntılı yerel ortam notları `HANDOFF.md` içindedir.

## Çalıştırma

```powershell
# Ana laboratuvar: Dünya–Ay N-Cisim Laboratuvarı
.\scripts\run.ps1

# Aşama 4 laboratuvarı: Kepler Kıyı Laboratuvarı (olaylar ve otomatik yavaşlama)
.\scripts\run.ps1 res://scenes/kepler_coast_lab.tscn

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
- Kepler Kıyı Laboratuvarı'nda `7` tuşuyla `1.000.000×` Kepler kıyısı moduna
  geçin; apoapsis yaklaşırken HUD'un otomatik olarak `1.000×`'e düşüp olayı
  kaçırmadan geçtiğini izleyin. `6` tuşu `100.000×`, `5` tuşu `10.000×` canlı
  N-cisim modunu seçer.
- N-cisim pertürbasyonları yüzünden uydu yörüngesi zamanla çok küçük bir dış
  merkezlik kazanır; HUD'da `Sınıf: Elips`, `Dış merkezlik: 0,000004` gibi
  değerler bunu dürüstçe gösterir.

## Kontroller

| Girdi | Eylem |
|---|---|
| `Boşluk` | Duraklat / devam et |
| `1`–`7` | Zaman hızı: `1×`, `10×`, `100×`, `1.000×`, `10.000×`, `100.000×`, `1.000.000×` |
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

# Aşama 4 ekran görüntülerini yeniden üret (yaklaşık 6 sn)
.\scripts\capture.ps1

# Aşama 3 ekran görüntülerini yeniden üret (yaklaşık 10 sn)
.\scripts\capture.ps1 -Scene res://scenes/nbody_lab.tscn `
  -Output res://docs/screenshots/phase-03-system.png `
  -SecondOutput res://docs/screenshots/phase-03-orbit-earth.png `
  -SecondMode fast-forward -SecondCycles 1 -SecondCalls 90 -SecondSteps 250 `
  -FinalWarpIndex 3 -Calls 60 -Steps 2000

# Aşama 2 ekran görüntülerini yeniden üret (yaklaşık 47 sn)
.\scripts\capture.ps1 -Scene res://scenes/nbody_lab.tscn `
  -Output res://docs/screenshots/phase-02-earth-moon.png `
  -SecondOutput res://docs/screenshots/phase-02-earth-frame.png `
  -SecondMode fast-forward -SecondCycles 1 -SecondCalls 250 -SecondSteps 240 `
  -FinalWarpIndex 3 -Calls 360 -Steps 2000

# Aşama 1 ekran görüntüsünü yeniden üret
.\scripts\capture.ps1 -Scene res://scenes/gravity_lab.tscn `
  -Output res://docs/screenshots/phase-01-gravity-lab.png `
  -Calls 1000 -Steps 30 -FinalWarpIndex 3 -SecondOutput '' `
  -SecondMode fast-forward -SecondCycles 0
```

`test.ps1`; GUT "hiç test çalışmadı" durumunda 0 dönmesini, atlanmış test
dosyalarını ve GUT uyarılarını da hata sayar. Çıkış kodu 0 yalnızca tüm test
dosyaları yüklendiğinde, uyarı olmadığında ve "All tests passed!" görüldüğünde
döner.

## Proje Yapısı

```text
kepler-atolyesi/
├─ project.godot
├─ README.md
├─ HANDOFF.md                 # devralan geliştirici/AI için güncel durum ve yol haritası
├─ ROADMAP.md
├─ data/scenarios/
│  ├─ gravity_lab.json        # Aşama 1: sabit Dünya, 12.000 km yörünge
│  ├─ earth_moon_lab.json     # Aşama 2+: dinamik Dünya–Ay + uydu
│  └─ kepler_coast_lab.json   # Aşama 4: eliptik yörünge, olaylar, otomatik yavaşlama
├─ scenes/
│  ├─ boot.tscn               # Ana giriş → nbody_lab.tscn
│  ├─ gravity_lab.tscn        # Aşama 1 laboratuvarı
│  ├─ nbody_lab.tscn          # Dünya–Ay N-Cisim Laboratuvarı
│  └─ kepler_coast_lab.tscn   # Kepler Kıyı Laboratuvarı
├─ src/
│  ├─ core/
│  │  ├─ math/                vec2d.gd, physical_constants.gd
│  │  ├─ model/               celestial_body_state.gd, vessel_state.gd, frame_state.gd
│  │  ├─ physics/             gravity_field.gd, velocity_verlet_integrator.gd
│  │  ├─ frames/              reference_frames.gd
│  │  ├─ orbital/             orbital_elements.gd, orbital_elements_result.gd, orbital_mechanics.gd,
│  │  │                       kepler_propagator.gd, kepler_propagation_result.gd,
│  │  │                       coast_event.gd, coast_event_scheduler.gd
│  │  ├─ simulation/          simulation.gd, fixed_step_accumulator.gd, kepler_coast_propagator.gd
│  │  ├─ persistence/         bit_codec.gd, simulation_snapshot.gd, simulation_store.gd,
│  │  │                       snapshot_load_result.gd          # Aşama 5 (kısmi)
│  │  └─ determinism/         rng_streams.gd, simulation_command.gd, command_log.gd,
│  │                          command_log_load_result.gd      # Aşama 5 (kısmi)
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
   ├─ difficulty.md           # Spaceflight Simulator seviyesi zorluk araştırması
   ├─ phases/phase-01.md ... phase-04.md, phase-05.md (kısmi durum raporu)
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

### Analitik Yayılım, Olaylar ve Zaman Hızı (Aşama 4)

- **Evrensel değişkenli Kepler:** `√μ·Δt = σ₀χ²C(z) + (1−αr₀)χ³S(z) + r₀χ`,
  `z = αχ²`, `α = 1/a`; Stumpff `C(z)`, `S(z)`; Newton çözücüsü; Lagrange
  `f, g` fonksiyonları. Dairesel, elips, parabol, hiperbol ve radyal
  yörüngelerde tekillik yok; `Δt` negatif alınabilir (zaman tersinirliği).
- **İki mod:** `1×–10.000×` isteklerinde canlı N-cisim (sabit adımlı Velocity
  Verlet); `100.000×–1.000.000×` isteklerinde ≤2 büyük gövdeli sistemlerde
  Kepler kıyısı (analitik yayılım, sabit adım yok). Kıyı modunda iki dinamik
  gövde `μ = G(m₁+m₂)` ile, gemiler birincil gövdeye göre `μ = G·M_birincil`
  ile yayılır; çok gövdeli pertürbasyon kıyı modunda ihmal edilir (on-rails;
  Aşama 7'de SOI/yama konikler).
- **Olaylar:** Bağlı eliptik yörüngelerde `e ≥ 0,01` için periapsis/apoapsis;
  periapsis yüzeyin altındaysa yüzey teması; veri odaklı `radius_crossing`
  izleme olayları (atmosfer/SOI/çarpışma kancası).
- **Otomatik yavaşlama:** Olaya `600 s` kalınca efektif warp `1.000×`'e iner;
  olay anına tam ulaşılır; olayı aşan süre `pending_coast_time_s` olarak
  saklanır ve sonraki karede tüketilir; olay sonrası `300 s` bekleme uygulanır.
  İlk yüksek hızlı sıçrama yavaşlama sınırına kırpılır ve kalanı düşürülür.
- **İz örnekleme:** Sabit adım sayısına değil simülasyon zamanına göre yapılır;
  canlı ve analitik modda aynı davranır.
- >2 büyük gövdeli sistemlerde yüksek warp istenirse canlı mod ve 5000 adım/kare
  tavanı geçerlidir (gelecekte yama koniklerle genelleştirilecek).

### Deterministik Kayıt, RNG ve Komut Günlüğü (Aşama 5 — kısmi)

- **Bit düzeyinde kodlama:** `BitCodec.encode_float` / `decode_float` ve
  `encode_int64` / `decode_int64`, IEEE-754 `double` ve işaretli 64-bit
  tamsayının ham baytlarını küçük-endian 16 haneli onaltılık metne çevirir.
  `0.0` ile `-0.0` ayrı kodlanır; `NaN`/sonsuz değerler kodlanabilir, ancak
  anlık görüntü yükü sonlu değerleri kabul eder.
- **Anlık görüntü zarfı:** `SimulationStore.encode` yükü JSON'a çevirip
  `payload_json` olarak saklar ve `checksum_sha256 = SHA-256(payload_json)`
  hesaplar. Zarf:
  `{ format: "kepler_simulation_snapshot", schema_version: 1, checksum_sha256, payload_json }`.
  Sağlama toplamı doğrulaması JSON anahtar sırasından bağımsızdır; zarf veya
  yük sürümü uyuşmazsa `unsupported_version`, sağlama tutmazsa
  `checksum_mismatch`, bozuk JSON'da `invalid_json`, yanlış yapıda
  `invalid_envelope` / `invalid_payload`, eksik dosyada `file_not_found`
  döner. Bu bir bütünlük denetimidir; kriptografik imza değildir.
- **Geri yükleme:** `SimulationSnapshot.restore()`, ivme önbellekleri ve
  başlangıç teşhisleri dahil yeni bir `Simulation` kurar; `Simulation.new`'in
  tazelediği ivmeler kayıttaki değerlerle geri yazılır. Böylece canlı
  Velocity Verlet adımları ve analitik kıyı sıçramaları kayıttan sonra da
  orijinaliyle aynı bitleri üretir.
- **RNG akışları:** `RngStreams.new(tohum).stream("ad")` her akış için
  `SHA-256("<tohum>:<ad>")` özetinin ilk 64 bitini tohum yapar. Akışlar
  birbirinden bağımsızdır; `snapshot()` / `from_snapshot()` her akışın tohum
  ve iç durumunu 64-bit hex olarak taşır. Gelecekte sözleşmeler, arızalar ve
  hava gibi sistemler bu akışları kullanacak.
- **Komut günlüğü:** `SimulationCommand.advance_steps(n)` ve
  `SimulationCommand.advance_coast(dt)` yalnızca ileri zamanı kabul eder.
  `CommandLog` bunları sırayla JSON'a yazar; `apply_range()` bir simülasyona
  uygular. Günlük biçimi `{ format_version: 1, commands: [...] }` olup
  `delta_time_hex` kayıpsız hex floats kullanır.

### Doğrulanan Sayısal Sonuçlar

| Senaryo | Ölçüm | Sonuç | Eşik |
|---|---|---|---|
| Kepler yayılımı, dairesel/elips 100 tur | Konum bağıl hatası | Çift duyarlık çözünürlüğünde ihmal edilebilir | `< 1×10⁻⁶ r` |
| Kepler yayılımı, elips 0,37 periyot | Bağımsız klasik çözüme karşı konum/hız | Geçti | `< 1×10⁻⁹` bağıl |
| Kepler yayılımı, hiperbol/parabol | Bağımsız çözüme karşı ve zaman tersinirliği | Geçti | `< 1×10⁻⁹` / `< 1×10⁻⁶ r` |
| 20 gemi, 1.000.000× Kepler kıyısı | Kare süresi (120 kare) | Ortalama ~1,3 ms, azami ~2–4 ms | `< 16 ms` |
| 100.000× ve 1.000.000× kıyı | Aynı olayın zamanı ve durumu | Geçti | `< 1×10⁻⁶` bağıl |
| Snapshot gidiş-dönüşü (karışık canlı + kıyı) | Tüm alanların bitleri ve sonraki 500 adım | Birebir aynı | Bit eşitliği |
| 10.000 komutluk günlük (5.000 adım + 5.000 kıyı komutu; toplam 10.000 adım) | Kesintisiz çalıştırma ve ara kayıttan devam | Birebir aynı | Bit eşitliği |
| Bozuk JSON / sağlama / sürüm / yük | Açık hata kodu | Reddedildi | Hata kodu zorunlu |
| Farklı RNG akışları, aynı ana tohum | Bir akışı çekmek diğerini etkilemez | Geçti | Dizi eşitliği |
| Sentetik ikili, 100 tur (dt = 1,1 s) | Periyot bağıl hatası | `6,46×10⁻⁵` | `< 1×10⁻⁴` |
| Sentetik ikili, 100 tur | Azami bağıl enerji sapması | `9,39×10⁻⁹` | `< 5×10⁻⁴` |
| Sentetik ikili, 10.000 adım | Bağıl momentum hatası | `≈ 0` | `< 1×10⁻¹⁰` |
| Dünya–Ay, 3 tur (dt = 3600 s) | Periyot bağıl hatası | `3,07×10⁻⁵` | `< 1×10⁻⁴` |
| Dairesel/elips/hiperbol/parabol | Durum → eleman → durum | Test eşiğinin çok altında | `< 1×10⁻⁹` bağıl |
| Elips ve hiperbol | Apoapsis/periapsis ↔ `a(1±e)`, periyot ↔ `2π√(a³/μ)` | Test eşiğinin çok altında | `< 1×10⁻⁹` bağıl |
| Tüm konik sınıfları | Odak-doğrultman (focus-directrix) artığı | Test eşiğinin çok altında | `< 1×10⁻⁶·ölçek` |
| Radyal/dejenere girdiler | NaN sayısı | `0`, açık hata kodu | Hata kodu zorunlu |

## Lisans

Bu depo public olarak yayınlansa da proje kodu için henüz proje düzeyi bir
lisans seçilmedi; aksi yazılı izin olmadan tüm hakları saklıdır. Üçüncü taraf
bileşenler (Godot, GUT, yazı tipleri) kendi lisanslarına tabidir; ayrıntılar:
[`docs/THIRD_PARTY.md`](docs/THIRD_PARTY.md). Proje lisansı kullanıcı tercihiyle
belirlenecektir.

## Belgeler

- [`HANDOFF.md`](HANDOFF.md) — **devir teslim rehberi:** güncel durum, çalışma
  komutları, mimari özet, Aşama 5'in kalanları, tuzaklar ve sıradaki adımlar.
- [`ROADMAP.md`](ROADMAP.md) — 50 aşamanın hedefleri, teslimatları, test
  kriterleri ve öğrenme odakları.
- [`docs/architecture.md`](docs/architecture.md) — katmanlar, veri akışı,
  N-cisim, çerçeveler, yörünge modülü, teşhisler, kayıt çekirdeği ve
  genişletme noktaları.
- [`docs/phases/phase-01.md`](docs/phases/phase-01.md) — Aşama 1 raporu.
- [`docs/phases/phase-02.md`](docs/phases/phase-02.md) — Aşama 2 raporu.
- [`docs/phases/phase-03.md`](docs/phases/phase-03.md) — Aşama 3 raporu.
- [`docs/phases/phase-04.md`](docs/phases/phase-04.md) — Aşama 4 raporu,
  Kepler yayılımı, olay güdümlü zaman denetimi ve öğrenilen kavramlar.
- [`docs/phases/phase-05.md`](docs/phases/phase-05.md) — Aşama 5 **kısmi
  durum raporu**: yapılan çekirdek işler, kanıtlar ve kalan işler.
- [`docs/difficulty.md`](docs/difficulty.md) — Spaceflight Simulator seviyesi
  zorluk araştırması ve erişilebilirlik ilkeleri.
- [`docs/LEARNING_LOG.md`](docs/LEARNING_LOG.md) — aşama aşama öğrenme günlüğü.
- [`docs/THIRD_PARTY.md`](docs/THIRD_PARTY.md) — üçüncü taraf bileşenler ve
  lisansları.

## Sonraki Adım

Aşama 1–4 tamamlandı. Aşama 5'in çekirdek kayıt/RNG/komut günlüğü işleri
tamamlanmış ve test edilmiş durumda; sıradaki iş bu aşamayı kapatmak (host
durumu kaydı, entegrasyon, arayüz kararı, rapor ve temiz klon doğrulaması),
ardından **Aşama 6 — 2B Harita, Kamera ve Uzaklık Ölçeği**'ne geçmektir.
Devralan geliştirici/AI için ayrıntılı sıra: [`HANDOFF.md`](HANDOFF.md).

Kullanıcı (26 Aralık 2026) yeni aşamalara onay beklemeden geçilmesini
yetkilendirdi; yalnızca kullanıcı tercihi gerektiren kararlarda (ör. proje
lisansı, dünya ölçeği, kayıt arayüzü kapsamı) danışılır.
