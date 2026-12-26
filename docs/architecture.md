# Mimari

Bu belge Kepler Atölyesi'nin katmanlarını, veri akışını, Aşama 1–4'te ve
Aşama 5'in kayıt/determinizm çekirdeğinde alınan tasarım kararlarını ve sonraki
aşamalarda nereden genişletileceğini anlatır. Aşama 5'in kalan işleri ve devir
notları için [`HANDOFF.md`](../HANDOFF.md) ve
[`docs/phases/phase-05.md`](phases/phase-05.md) belgelerine bakın.

## 1. Tasarım Hedefleri

- **Gerçekçi fizik:** Newton mekaniği, SI birimleri, yörünge ölçeğinde sayısal
  hassasiyet, karşılıklı N-cisim çekimi ve uzun süreli enerji kararlılığı.
- **Determinizm:** Aynı başlangıç durumu ve aynı adım sayısı her zaman aynı
  sonucu verir.
- **Motor bağımsız çekirdek:** Fizik, çerçeve dönüşümleri ve simülasyon kuralları
  sahne ağacı olmadan, headless test edilebilir.
- **Veri odaklı içerik:** Gök cisimleri, görünüm stilleri, varsayılan çerçeve ve
  senaryolar JSON dosyalarından gelir.
- **Genişletilebilirlik:** Her aşama, mevcut sözleşmeleri bozmadan yeni sistemler
  ekleyebilmelidir.

## 2. Katmanlar ve Bağımlılık Kuralı

```text
┌──────────────────────────────────────────────────────────────┐
│ scenes/  boot.tscn, gravity_lab.tscn, nbody_lab.tscn          │
│   yalnızca düğüm bileşimi ve betik referansları               │
└───────────────────────────┬──────────────────────────────────┘
                            │
┌───────────────────────────▼──────────────────────────────────┐
│ app/  GravityLab, SimulationHost, ScenarioLoader              │
│   Godot yaşam döngüsü, girdi, senaryo, gerçek zaman → adım    │
└───────────────┬──────────────────────────────┬───────────────┘
                │                              │
┌───────────────▼──────────────┐  ┌────────────▼───────────────┐
│ view/ + ui/                  │  │ core/                       │
│ WorldCanvas, OrbitCamera,    │  │ Vec2d, states, GravityField,│
│ GravityLabHud, Telemetry...  │  │ Integrator, Simulation,     │
│ Durumu yalnızca OKUR.        │  │ ReferenceFrames, Orbital... │
└──────────────────────────────┘  └─────────────────────────────┘
```

**Kural:** Bağımlılıklar yukarıdan aşağıya doğrudur: `app` → `core`,
`app` → `view/ui` → `core`. `core` hiçbir Godot düğümü, `CanvasItem`, `Control`,
`Input`, `Time` veya `RenderingServer` API'si kullanmaz. `view/ui`, simülasyon
durumunu doğrudan değiştirmez; yalnızca okur. Görünüm çerçevesi seçimi bir
sunum tercihidir ve simülasyon durumuna yazılmaz.

`src/ui/telemetry_format.gd` ve `src/ui/ui_tokens.gd` yalnızca sunuma aittir.
Biçimlendirme, renk ve tipografi fizik koduna sızmaz.

## 3. Bir Karenin Veri Akışı

```text
Klavye/fare olayı
   │
   ▼
GravityLab._input()                 (src/app/gravity_lab.gd)
   ├─ eylemler → SimulationHost.toggle_pause / set_warp_index / reset_scenario
   ├─ T        → canvas.cycle_frame() + HUD çerçeve etiketi
   ├─ kamera   → WorldCanvas.zoom_at / pan_by_pixels / fit_camera
   ▼
SimulationHost._process(delta)      (src/app/simulation_host.gd)
   ├─ duraklatılmışsa: 0 adım
   ├─ efektif warp = istenen warp; olay penceresinde 1.000×'e kırpılır
   ├─ Canlı mod (≤10.000×):
   │     FixedStepAccumulator.advance(delta, efektif warp) → tam adım
   │     for adım: Simulation.step() → VelocityVerletIntegrator.step_system(...)
   │     _next_event geçildiyse event_triggered; steps_executed sinyali
   └─ Kepler kıyısı (≥100.000×, ≤2 gövde):
         yavaşlama sınırı / olay anına kırp → KeplerCoastPropagator.advance(...)
         olayda event_triggered + artık süreyi pending'e yaz; coast_advanced sinyali
   ▼
GravityLab sinyal işleyicileri
   ├─ WorldCanvas.on_steps_executed() / on_simulation_advanced()
   │     → zaman tabanlı iz örnekleme
   └─ GravityLab._refresh_telemetry()
         ├─ HUD uydu telemetrisi (birincil gövdeye göre)
         ├─ HUD Yörünge paneli: elements_from_state(rel_state, mu_primary)
         ├─ HUD sistem teşhisleri (tüm N-cisim sistemi)
         └─ _update_time_hud(): efektif warp, mod satırı, sonraki olay
   ▼
WorldCanvas._process() → queue_redraw()
   └─ _draw(): seçili görünüm çerçevesine göre göreli konumları OrbitCamera
              ile ekrana projekte eder; uydunun osculating koniğini çizer
```

Önemli ayrım: **Zaman hızı simülasyon adımını değiştirmez.** Her zaman aynı
`fixed_dt_s` kullanılır; zaman hızı yalnızca gerçek saniyede kaç adım
çalıştırılacağını belirler.

## 4. Çekirdek Bileşenler

| Bileşen | Sorumluluk | Önemli API |
|---|---|---|
| `Vec2d` | Çift duyarlıklı değiştirilemez 2B vektör | `add`, `sub`, `scale`, `add_scaled`, `dot`, `length`, `normalized`, `rotated`, `from_polar`, `to_vector2` |
| `PhysicalConstants` | SI referans sabitleri | `G`, `STANDARD_GRAVITY`, `ASTRONOMICAL_UNIT_M` |
| `CelestialBodyState` | Gök cismi anlık durumu | `mass_kg`, `radius_m`, `position`, `velocity`, `acceleration`, `is_fixed`, `standard_gravitational_parameter()`, `clone()` |
| `VesselState` | Gemi anlık durumu | `position`, `velocity`, `acceleration`, `primary_body_id`, `speed()`, `altitude_above(body)` |
| `FrameState` | Bir çerçevedeki konum + hız | `position`, `velocity`, `equals()` |
| `ReferenceFrames` | Çerçeve dönüşümleri | `barycenter`, `at_body`, `to_body_centered`, `from_body_centered`, `to_barycentric`, `from_barycentric`, `relative_to`, `to_inertial` |
| `GravityField` | Newton çekimi | `acceleration_at(point, bodies)`, `accelerations_for_bodies(bodies)`, `specific_potential_at`, `pairwise_potential_energy_j` |
| `VelocityVerletIntegrator` | Simplektik adım | `step_system(bodies, vessels, dt, gravity)`, `step(vessel, bodies, dt, gravity)` |
| `Simulation` | Durum, adım, teşhisler | `step()`, `advance_steps(n)`, `specific_energy_of(v)`, `center_of_mass()`, `total_momentum()`, `total_energy_j()`, `relative_energy_drift()`, `linear_momentum_relative_error()`, `center_of_mass_drift_m()` |
| `FixedStepAccumulator` | Gerçek zaman → tam adım | `advance(real_dt, warp) → int`, `pending_time_s()`, `reset()` |
| `OrbitalElements` | 2B osculating yörünge elemanları | `classification`, `semi_major_axis_m`, `eccentricity`, `semi_latus_rectum_m`, `argument_of_periapsis_rad`, `true_anomaly_rad`, `periapsis_radius_m`, `apoapsis_radius_m`, `orbital_period_s`, `specific_energy_j_per_kg`, `specific_angular_momentum_m2_s`, `is_bound()`, `is_prograde()` |
| `OrbitalElementsResult` | Açık sonuç / hata kodu | `status` (`OK`/`RADIAL`/`INVALID`), `elements`, `error_code` (`radial_orbit`, `invalid_radius`, `invalid_mu`, `non_finite_state`), `is_ok()` |
| `OrbitalMechanics` | Saf yörünge matematiği | `elements_from_state`, `state_from_elements`, `vis_viva_speed`, `sample_conic`, `point_at_true_anomaly` |
| `ScenarioLoader` / `ScenarioData` | JSON doğrulama ve taze simülasyon | `load_file`, `parse_text`, `build_simulation()`, `frame_options()`, `visual_style_for_body()`, `default_frame` |
| `KeplerPropagator` / `KeplerPropagationResult` | Evrensel değişkenli analitik iki-cisim yayılımı | `propagate(r, v, mu, dt)`, `stumpff_c2`, `stumpff_c3`; hata kodları `non_finite_input`, `invalid_mu`, `invalid_radius`, `kepler_not_converged` |
| `KeplerCoastPropagator` | ≤2 gövdeli sistemlerde atomik analitik kıyı yayılımı | `supports(simulation)`, `advance(simulation, delta_time_s) -> bool` |
| `CoastEvent` / `CoastEventScheduler` | Apsis, yüzey teması ve yarıçap geçişi olayları | `CoastEvent.create(...)`, `next_event(simulation, watch_events) -> CoastEvent` |
| `BitCodec` | 64-bit float/tamsayı için kayıpsız hex kodlama, SHA-256 | `encode_float`, `decode_float`, `is_valid_float_text`, `encode_int64`, `decode_int64`, `sha256_hex` |
| `SimulationSnapshot` | Sürümlü, bit düzeyinde çekirdek anlık görüntüsü | `capture(simulation, scenario_id)`, `restore()`, `to_payload()`, `from_payload(payload) -> SnapshotLoadResult`, `equals(other)` |
| `SimulationStore` / `SnapshotLoadResult` | Sağlama toplamlı kayıt zarfı ve dosya G/Ç | `encode`, `decode`, `save_file`, `load_file`; sonuç: `snapshot`, `simulation`, `error_code`, `error`, `is_ok()` |
| `RngStreams` | Tohumlanmış, ad bazlı bağımsız RNG akışları | `stream(name)`, `snapshot()`, `from_snapshot(data)` |
| `SimulationCommand` / `CommandLog` | Deterministik komutlar ve sıralı günlük | `advance_steps(n)`, `advance_coast(dt)`, `apply`, `record_steps`, `record_coast`, `apply_range`, `to_json_text`, `from_json_text` |
| `SimulationHost` | Godot yaşam döngüsü, mod/olay/zaman denetimi | `setup_scenario`, `advance_real_time`, `set_paused`, `set_warp_index`, `reset_scenario`, `is_analytic_coasting`, `effective_warp_multiplier`, `is_auto_slowing`, `next_event`, `last_event`, `pending_coast_time_s` |
| `OrbitCamera` | Çift duyarlıklı merkez + projeksiyon | `configure`, `world_to_screen`, `screen_to_world`, `pan_by_pixels`, `zoom_at`, `fit_view` |
| `WorldCanvas` | Çerçeve duyarlı harita, izler, konik | `bind_scenario`, `cycle_frame`, `set_frame`, `current_frame`, `frame_label`, `on_steps_executed`, `on_simulation_advanced`, `predicted_orbit_points` |
| `GravityLabHud` | Telemetri, Yörünge, teşhis, mod/olay, efsane, ipuçları | `set_scenario`, `update_telemetry`, `update_orbit_summary`, `update_system_diagnostics`, `set_frame_label`, `set_time_mode`, `set_coast_mode`, `set_event_info`, `set_warp`, `set_paused` |
| `GravityLab` | Sahne koordinatörü | `_ready`, `_input`, `cycle_view_frame`, `_update_time_hud`, sinyal işleyicileri |

### 4.1 Neden `RigidBody2D` Değil?

Godot'un hazır fizik motoru çarpışma ve oyun fiziği için tasarlanmıştır:

- Standart derlemede `Vector2` 32-bit bileşenler kullanır; 10⁷–10¹¹ m
  ölçeklerinde konum çözünürlüğü yetersizdir.
- Çarpışma çözücüleri ve yarı-örtük zaman adımları deterministik ve simplektik
  değildir.
- Zaman hızlandırma, analitik yörünge yayılımı ve olay tabanlı simülasyon için
  uygun değildir.
- Headless birim testleri sahne ağacına bağımlı hale gelir.

Bu yüzden fizik çekirdeği kendi sabit adımlı, çift duyarlıklı ve test edilebilir
hesaplama döngüsünü kullanır. Godot yalnızca girdi, çizim, ses ve sahne
yaşam döngüsünü sağlar.

### 4.2 `Vec2d` ve Sayısal Hassasiyet

GDScript'te `float` 64-bit (çift duyarlık) iken `Vector2` bileşenleri standart
derlemede 32-bittir. `Vec2d` iki GDScript `float`'ı tutar. Tüm yöntemler yeni
bir `Vec2d` döndürür; bu, yan etkiyi önler ve yörünge izi gibi geçmiş
kayıtlarının sonradan değişmemesini garanti eder.

Ekran koordinatları `Vector2` olarak kalır; dönüşüm yalnızca `OrbitCamera` ve
`WorldCanvas` sınırında yapılır. `OrbitCamera` merkezini metre cinsinden `Vec2d`
olarak saklar.

### 4.3 Yerçekimi Modeli (N-Cisim)

`GravityField.acceleration_at`, kütlesiz bir gemi için tüm gövdelerin alanını
toplar:

```text
Δr = r_body − r
a = Σ G · m_body · Δr / |Δr|³
```

`GravityField.accelerations_for_bodies`, her dinamik gövde çifti `(i, j)` için
tek bir `separation = r_j − r_i` ve `pair_factor = G / |separation|³` hesaplar:

```text
a_i += separation · pair_factor · m_j       (i dinamikse)
a_j −= separation · pair_factor · m_i       (j dinamikse)
```

- `is_fixed = true` gövde ivme biriktirmez ve hareket etmez; fakat kütlesi
  dinamik gövdeleri çekmeye devam eder.
- `|Δr| < 1 m` olan çiftler atlanır; çakışık konumda NaN/∞ oluşmaz. Çarpışma
  ve temas fiziği Aşama 21'de ayrı bir sistem olacaktır.
- `pairwise_potential_energy_j` her sırasız gövde çiftini tam bir kez sayar:
  `U = −Σ_{i<j} G·m_i·m_j / |r_i − r_j|`.
- `specific_potential_at` bir gemi için toplam potansiyeli birim kütle başına
  döndürür: `Φ = −Σ G·m_body / |Δr|`.

Aşama 2'de gemiler kütlesiz test parçacıklarıdır: alanı hissederler, gök
cisimlerini geri çekmezler. Toplam gövde momentumu ve enerjisi yalnızca
gövdelerden oluşur.

### 4.4 Velocity Verlet: `step_system`

`Speed` ve enerji kararlılığı için konum ve hız aynı anda güncellenir:

```text
1) Drift (tüm dinamik gövdeler ve gemiler):
   x(t+Δt) = x(t) + v(t)·Δt + ½·a(t)·Δt²
2) Yeni ivmeler yeni konumlarda hesaplanır:
   a_gövde(t+Δt) ← accelerations_for_bodies(bodies)
   a_gemi(t+Δt)  ← acceleration_at(x_gemi(t+Δt), bodies)
3) Kick:
   v_gövde(t+Δt) = v_gövde(t) + ½·[a_gövde(t) + a_gövde(t+Δt)]·Δt
   v_gemi(t+Δt)  = v_gemi(t)  + ½·[a_gemi(t)  + a_gemi(t+Δt)]·Δt
```

- `body.acceleration` ve `vessel.acceleration` alanları adım başında mevcut
  konumdaki ivmeyi tutar; `Simulation._init` bunları doldurur.
- Sabit gövdeler drift ve kick adımlarında atlanır; ivmeleri sıfır kalır.
- Tek gemili, verilmiş alan testleri için `step(vessel, bodies, dt, gravity)`
  korunmuştur.
- 100 turluk sentetik ikili testte azami bağıl enerji sapması `9,39×10⁻⁹`,
  periyot hatası `6,46×10⁻⁵` ölçüldü.

### 4.5 Sabit Adım ve Accumulator

`FixedStepAccumulator.advance(real_dt, warp)`:

1. Negatif veya sıfır girdileri yok sayar.
2. `_pending += real_dt × warp` ekler.
3. `steps = floor((_pending + 1e-9) / dt)` hesaplar.
4. `steps > max_steps_per_advance` ise adım sayısını tavanlar ve biriken
   zamanı sıfırlar (yavaş karelerde sonsuz birikmeyi önler).
5. Aksi halde `_pending -= steps × dt` ile kesirli artığı korur.

`1e-9` toleransı `10 × 0,1 s` gibi ondalık toplamların bir adım kaybolmasını
engeller. `SimulationHost._process` yalnızca bu sayıyı alıp `Simulation.step()`
çağırır.

### 4.6 Veri Odaklı Senaryo ve Doğrulama

`ScenarioData` doğrulanmış, değişmez kabul edilen tanımdır. `build_simulation()`
her çağrıda taze gövde ve gemi durumları üretir; `R` ile sıfırlama önceki
çalıştırmadan etkilenmez.

`ScenarioLoader` GDScript'te istisna olmadığı için `ScenarioLoadResult` kullanır.
Hatalar biriktirilir ve bağlamla raporlanır. Aşama 2 şeması:

| Alan | Kural |
|---|---|
| `schema_version` | `1` |
| `id`, `title`, `summary` | `id`/`title` zorunlu metin; `summary` isteğe bağlı |
| `default_frame` | İsteğe bağlı; `"barycenter"` (varsayılan) veya bir gövde kimliği |
| `simulation.fixed_dt_s` | `> 0` |
| `simulation.default_warp` | `1, 10, 100, 1000, 10000` değerlerinden biri |
| `simulation.trail_sample_interval_s` | İsteğe bağlı, varsayılan `30`, `> 0` |
| `bodies[].id` | Benzersiz, boş olmayan metin |
| `bodies[].mass_kg`, `radius_m` | Sonlu ve `> 0` |
| `bodies[].position_m`, `velocity_mps` | İsteğe bağlı iki sonlu sayı; varsayılan `[0, 0]` |
| `bodies[].is_fixed` | İsteğe bağlı boolean; varsayılan `true`. `false` dinamik gövde |
| `bodies[].visual_style` | İsteğe bağlı: `"earth"`, `"moon"`, `"generic"` (varsayılan `"generic"`) |
| `vessels[].orbit.body` | Var olan bir gövde kimliği |
| `vessels[].orbit.altitude_m` | `≥ 0` |
| `vessels[].orbit.phase_rad` | İsteğe bağlı; varsayılan `0` |

Gemi başlangıç durumu birincil gövdenin merkezinden `r = R + irtifa` uzaklıkta,
`phase_rad` açısında, saat yönünün tersine teğetsel `v = √(G·M_birincil/r)`
hızıyla, birincil gövdenin kendi hızına eklenerek kurulur. `VesselState.primary_body_id`
bu birincil gövdeyi taşır; HUD telemetrisi ve çizim bunu kullanır.

`ScenarioData.fit_radius_m`, gövde kütle merkezi etrafında tüm gövde ve
gemi başlangıç konumlarını kapsayan sistem görünümü yarıçapıdır. Gövde merkezli
çerçevelerin daha dar "sığdırma" yarıçapı `WorldCanvas` tarafından çalışma
anında hesaplanır.

**Dünya–Ay senaryosu (`earth_moon_lab.json`):**

- Dünya `(-4.668.280,176 m, 0)`, hız `(0, −12,4424 m/s)`;
  Ay `(379.731.719,824 m, 0)`, hız `(0, +1.012,1039 m/s)`.
- Toplam momentum sıfır, kütle merkezi başlangıçta orijinde ve hareketsizdir.
- Göreli yörünge: `d = 384.400 km`, `v_rel ≈ 1.024,546 m/s`,
  periyot `≈ 2.357.391 s ≈ 27,285 gün`.
- Deney uydusu Dünya çevresinde 12.000 km irtifada, `v_rel ≈ 4.658,045 m/s`.
- Varsayılan çerçeve `"barycenter"`, varsayılan zaman hızı `1.000×`.

### 4.7 Referans Çerçeveleri

`ReferenceFrames` saf (durumsuz) dönüşümler sunar. Tüm çerçeveler **dönmeyen
inertial** çerçevelerdir; yalnızca orijinleri farklıdır:

```text
Gövde merkezli:  r' = r − r_body ,   v' = v − v_body
Barycentric:     r' = r − r_cm   ,   v' = v − v_cm
```

- `barycenter(bodies)` kütle ağırlıklı konum ve hızı döndürür.
- `at_body(body)` gövdenin konum ve hızını orijin durumu yapar.
- `to_body_centered(inertial, body)` / `from_body_centered(relative, body)` ve
  `to_barycentric(inertial, bodies)` / `from_barycentric(relative, bodies)`
  gidiş-dönüş sağlar.
- Genel yardımcılar: `relative_to(inertial, origin)` ve `to_inertial(relative, origin)`.

**Önemli ayrım:** "Kütle merkezi görünümü" çizim için o anki kütle merkezini
orijin yapan barycentric inertial çerçevedir. Simülasyonun kendi koordinatları
keyfi bir inertial orijine sahiptir; başlangıçta kütle merkezi orijinde
seçildiği için pratikte örtüşür. İleride farklı bir orijinle başlayan senaryoda
`to_barycentric` yine doğru sonucu verir.

Dönen yüzey çerçeveleri (fırlatma alanı, gövde dönüşü) Aşama 19–20'de eklenecek.

### 4.8 Sistem Teşhisleri

`Simulation` başlangıçta şu referansları saklar: kütle merkezi ve hızı, toplam
momentum, momentum ölçeği ve toplam enerji. Güncel değerlerle karşılaştırarak:

- **Kütle merkezi sapması:** `|r_cm(t) − (r_cm(0) + v_cm(0)·t)|`. Dış kuvvet
  yoksa serbest kütle merkezi düzgün hareket etmelidir; sıfırdan büyüyen değer
  integratör veya yuvarlama hatasını gösterir.
- **Bağıl momentum hatası:** `|p(t) − p(0)| / Σm_i|v_i(0)|`. Başlangıç
  momentumu sıfır olsa bile anlamlı bir ölçek verir. 10.000 adım testinde
  `< 1×10⁻¹⁰` şartı aranır.
- **Toplam enerji:** `E = Σ ½m_i v_i² − Σ_{i<j} G m_i m_j / r_ij` (gövdeler;
  kütlesiz gemiler katkı vermez).
- **Bağıl enerji sapması:** `(E(t) − E(0)) / |E(0)|`. Simplektik integrasyonda
  hata sınırlı bir bantta kalır; 100 turluk testte azami sapma `< 5×10⁻⁴`
  (ölçülen `9,39×10⁻⁹`).

HUD'daki **Sistem** bloğu bu üç metriği canlı gösterir: kütle merkezi sapması
(metre/km), bağıl momentum hatası (yüzde, bilimsel gösterim) ve bağıl enerji
sapması (yüzde, işaretli).

**Uydu telemetrisi ile sistem teşhisi farkı:** Sağ paneldeki Görev süresi,
İrtifa, Yörünge yarıçapı, Hız ve Özgül enerji uydunun **birincil gövdesine
(Dünya'ya) göre** hesaplanır: `v_rel = v − v_Dünya`, `ε_iki-cisim =
½|v_rel|² − G·M_Dünya/r`. Yerçekimi ivmesi tüm cisimlerin net etkisinin
büyüklüğüdür. Böylece oyuncu, N-cisim pertürbasyonları sürerken bile tanıdık bir
yörünge telemetrisi görür; sistemin korunum yasaları ayrı blokta izlenir.

### 4.9 Yörünge Mekaniği ve Konik Tahmin (Aşama 3)

`src/core/orbital/` altındaki üç sınıf saf GDScript'tir ve sahne ağacından
bağımsızdır:

- **`OrbitalElements`** — bir yörüngenin 2B osculating elemanları: sınıflandırma,
  `a`, `e`, `p`, `ω`, `ν`, `r_p`, `r_a`, `T`, özgül enerji ve işaretli `h`.
- **`OrbitalElementsResult`** — `Status.OK`, `Status.RADIAL` veya
  `Status.INVALID`; hata durumunda `elements == null` ve makine okunur
  `error_code` bulunur.
- **`OrbitalMechanics`** — durum vektöründen eleman çıkarma, elemanlardan durum
  kurma, vis-viva hızı ve konik örnekleme.

Temel formüller (birincil gövdeye göre bağıl `r`, `v`, `μ = G·M_birincil`):

```text
ε = ½v² − μ/r
h = r_x v_y − r_y v_x                  (işaretli, m²/s)
e_vec = (v_y·h/μ − r_x/r, −v_x·h/μ − r_y/r)
e = |e_vec|,  p = h²/μ
a = −μ/(2ε)                            (parabolikte ∞, hiperbolikte negatif)
r_p = p/(1+e),  r_a = a(1+e)            (yalnızca bağlı yörüngede sonlu)
T = 2π√(a³/μ)                          (yalnızca bağlı yörüngede)
```

**Açı kuralı:** `ω = atan2(e_y, e_x)` periapsis'in inertial yönüdür.
`ν`, periapsisten **hareket yönünde** ölçülür:

```text
geometrik açı = atan2(e × r, e · r)
ν = sign(h) · geometrik açı
```

Böylece prograde (`h > 0`) ve retrograde (`h < 0`) yörüngelerde `ν` hareket
boyunca artar. Durum kurulumu:

```text
θ = ω + sign(h)·ν
r = p/(1 + e·cosν)
v_r = (μ/|h|)·e·sinν
v = v_r·r̂ + (h/r)·t̂_ccw
```

`t̂_ccw = (−sinθ, cosθ)` olduğundan `h < 0` iken teğetsel terim saat yönünü
gösterir. Dairesel yörüngede `ω = 0` kanonik seçilir, `e = 0`, `a = p`,
`ν = sign(h)·atan2(r_y, r_x)` olur; bu sayede dairesel yörüngeler de gidiş-dönüş
testini geçer.

**Sınıflandırma ve hata kodları:**

| Koşul | Sonuç |
|---|---|
| Konum/hızda NaN veya sonsuz | `INVALID`, `non_finite_state` |
| `|r| ≤ 0` veya sonlu değil | `INVALID`, `invalid_radius` |
| `μ ≤ 0` veya sonlu değil | `INVALID`, `invalid_mu` |
| `|h| ≤ 1×10⁻¹²·√(μr)` | `RADIAL`, `radial_orbit`, `elements = null` |
| `e ≤ 1×10⁻⁹` | `CIRCULAR` |
| `|ε| ≤ 1×10⁻¹⁰·(μ/r)` | `PARABOLIC` (`a = r_a = T = ∞`) |
| `ε < 0` | `ELLIPTIC` |
| `ε > 0` | `HYPERBOLIC` (`a < 0`, `r_a = T = ∞`) |

Öncelik sırası: sonlu değer → yarıçap → `μ` → açısal momentum → dairesel →
parabolik → elips/hiperbol. Radyal yörüngede konik elemanlar tanımsız olduğu
için sonuç `OK` dönmez; çağıran taraf `error_code` ile ne olduğunu bilir.

**Vis-viva:** `v = √(μ(2/r − 1/a))`; `a = ∞` parabolikte `1/a = 0` alınır,
hiperbolikte negatif `a` doğru sonucu verir. Geçersiz `μ`, `r`, `a = 0` veya
`NaN` için `NAN` döner.

**Konik örnekleme:** `sample_conic(elements, max_radius_m, segments)` odak
merkezli noktalar üretir. Bağlı yörüngede `ν` 0'dan `2π`'ye tam bir kapalı tur
atar. Parabolik/hiperbolikte `r(ν) ≤ max_radius` koşulundan
`ν_limit = acos((p/max_radius − 1)/e)` bulunur ve eğri
`[−ν_limit, +ν_limit]` aralığında periapsis çevresinde simetrik örneklenir.
Noktalar odak-doğrultman denklemini `r = p − e·(r·p̂_peri)` sağlar; bu denklem
testlerde doğrudan doğrulanır.

**Osculating yörünge:** HUD paneli ve haritadaki tahmini konik, uydunun o anki
durumundan **yalnızca birincil gövdeye göre** hesaplanır. Gerçek hareket
N-cisim olduğunda (örneğin Ay'ın uydu üzerindeki gelgit pertürbasyonu) bu
elemanlar zamanla hafifçe değişir; dairesel başlangıç yörüngesi kısa süre sonra
çok küçük dış merkezli bir elips olarak görünebilir. Bu bir hata değil,
osculating elemanların doğasıdır.

### 4.10 Analitik Kıyı, Olaylar ve Zaman Denetimi (Aşama 4)

**Evrensel değişkenli Kepler yayılımı (`KeplerPropagator`):** Bağıl durum
`(r₀, v₀)`, `μ` ve `Δt` için `α = 2/r₀ − v₀²/μ = 1/a`, `σ₀ = r₀·v₀/√μ` alınır
ve `z = αχ²` olmak üzere evrensel Kepler denklemi çözülür:

```text
F(χ) = σ₀χ²C(z) + (1 − αr₀)χ³S(z) + r₀χ − √μ·Δt = 0
dF/dχ = r(χ) = χ²C(z) + σ₀χ(1 − zS(z)) + r₀(1 − zC(z))
```

`C(z)` ve `S(z)` Stumpff fonksiyonlarıdır; `|z| < 1e-4` için Taylor serisi,
`z > 0` için `(1−cos√z)/z` ve `(√z−sin√z)/(√z)³`, `z < 0` için hiperbolik
karşılıkları kullanılır. Newton iterasyonu `|Δχ| ≤ 1e-13·max(1,|χ|)` ve
artık denetimiyle durur (en fazla 80 iterasyon). Yeni durum:

```text
f = 1 − (χ²/r₀)C(z),   g = Δt − (χ³/√μ)S(z)
r = f·r₀ + g·v₀,       v = ḟ·r₀ + ġ·v₀
```

Eliptik, parabolik ve hiperbolik durumlar aynı formülle çözülür; `e=1` veya
`a→∞` tekilliği yoktur. `Δt < 0` zamanı geri sarar. Başarısızlıkta
`KeplerPropagationResult` açık hata kodu döndürür.

**Analitik kıyı yayılımı (`KeplerCoastPropagator`):** En fazla iki büyük gövde
desteklenir:

- Tek gövde: sabit gövde durur; serbest dinamik gövde düzgün hareket eder.
- İki dinamik gövde: bağıl yörünge `μ = G(m₁+m₂)` ile yayılır; kütle merkezi
  `r_cm + v_cm·Δt` ile taşınır; gövde konum/hızları kütle oranlarıyla dağıtılır.
- Sabit + dinamik gövde: dinamik gövde sabit gövdeye göre `μ = G·m_sabit` ile
  yayılır.
- Gemiler: birincil gövdeye göre bağıl durum `μ = G·M_birincil` ile yayılır,
  sonra birincil gövdenin yeni durumuna eklenir. İki gövde dinamikken üçüncü
  gövde pertürbasyonu kıyı modunda ihmal edilir (on-rails yaklaşımı).
- `advance()` atomiktir; herhangi bir yayılım başarısız olursa hiçbir durum
  değişmez. Başarıda `Simulation.time_s` artar, `step_count` değişmez ve
  `Simulation.refresh_accelerations()` ile canlı moda dönüş için ivme
  önbellekleri tazelenir.

**Olaylar (`CoastEventScheduler`):** En erken kesin gelecek olayı döndürür:

- Otomatik periapsis/apoapsis: bağlı eliptik yörüngede `e ≥ 0.01` ise ortalama
  anomali `M = E − e·sinE` ve `n = 2π/T` ile sonraki geçiş zamanları.
- Yüzey teması: `r_p < R_gövde < r_a` ise giriş yönünde `r = R_gövde` geçişi.
- `RADIUS_CROSSING` izleme tanımları: `r(ν) = R` → `cosν = (p/R−1)/e`;
  giriş `ν = 2π − acos(...)`, çıkış `ν = acos(...)`; ortalama anomali farkından
  geçiş zamanı. Gelecekte atmosfer girişi, SOI sınırı, çarpışma ve manevra
  olayları bu kuyruğa eklenecek.
- Aynı olayın sıfır zamanlı tekrarını önlemek için `1e-9 × T` ölü bant; eş
  zamanlı olaylarda `event_id` sözlük sırasıyla deterministik seçim.

**Zaman hızı kademeleri ve mod seçimi:**

```text
WARP_LEVELS = [1, 10, 100, 1000, 10000, 100000, 1000000]
indeks 0..4  (≤ 10.000×)  → Canlı N-cisim: sabit adımlı Velocity Verlet
indeks 5..6  (≥ 100.000×) → Kepler kıyısı (≤2 gövde ise); aksi hâlde canlı mod
```

Bu hibrit kararın nedeni: Aşama 2'nin N-cisim pertürbasyonunu ve ≤10.000×
canlı deneyimini korumak; `100.000×` ve üzerinde ise sabit adımla saniyede
yüz binlerce/milyonlarca adım gerekmesini önlemek. İtki/aktif kuvvet geldiğinde
canlı sabit adım yolu aktif yaylarda kullanılacak; kıyı modu itkisiz uzun
yaylar içindir.

**Otomatik yavaşlama, olay anı ve artık telafisi:**

```text
AUTO_SLOW_WARP = 1000×,  LEAD = 600 sim s,  HOLD = 300 sim s
```

- Etkin efektif warp: `auto_slow ise min(istenen, 1000×)`, değilse istenen.
  `auto_slow` = (sonraki olay `≤ 600 s` sonra) veya (olay sonrası 300 s bekleme
  içinde) ve istenen warp `> 1000×`.
- Kıyı modunda henüz yavaşlama aktif değilken yüksek hızlı sıçrama yavaşlama
  başlangıcını (`t_olay − 600 s`) aşacaksa sıçrama o sınıra kırpılır; kalan
  süre düşürülür (warp rejimi değişti).
- Yavaşlama aktifken veya bekleme sırasında istek olayı aşacaksa yayılım tam
  olay zamanında durdurulur, olay tetiklenir ve aşan süre
  `pending_coast_time_s` olarak saklanır. Sonraki çağrıda bu süre normal
  isteğe eklenir (olayı aşan adımın sonraki karede telafisi). Örnek: olaya 600
  s kala 1.000×'te 1.000 s'lik bir çağrı → tam olayda durur, 400 s artık
  saklanır; `Δt=0` olan sonraki çağrı 400 s'yi tüketir.
- Canlı modda olay, kare adımları bittikten sonra önceden hesaplanan
  `_next_event.time_s` ile karşılaştırılarak tetiklenir; otomatik yavaşlama
  efektif warp'ı 1.000×'e indirir.
- Olay sonrası bekleme 300 s'dir; sonra bir sonraki olay uzaksa istenen yüksek
  warp'a dönülür.

### 4.11 Kamera ve Çoklu Cisim Çizimi

`OrbitCamera` projeksiyonu:

```text
screen.x = view_center.x + (world.x − center.x) · ppm
screen.y = view_center.y − (world.y − center.y) · ppm
```

- `zoom_at`: imlecin altındaki dünya noktasını sabit tutar; ölçek
  `[0.25×, 150×] × fit_ppm` aralığına sıkıştırılır.
- `pan_by_pixels`: içerik fareyle birlikte hareket eder.
- `fit_view`: geçerli çerçevenin sığdırma görünümüne döner.

`WorldCanvas` seçili görünüm çerçevesinin orijinini `ReferenceFrames` ile alır
ve tüm gövde/gemi konumlarını bu orijine göre çizer. Çerçeveye göre sığdırma:

- **Kütle merkezi:** Kütle merkezine göre en uzak gövde yüzeyi ve gemi konumu,
  `×1.12` marj. Dünya–Ay'da yaklaşık `427.000 km` yarıçap.
- **Gövde merkezli:** O gövde çevresinde tanımlı bir gemi yörüngesi varsa en
  büyük `R + irtifa`; yoksa `3.2 × R`. Earth–Moon'da Dünya çerçevesi 12.000 km
  uydu yörüngesine, Ay çerçevesi Ay'ın kendisine sığar.
- **Çerçeve değişimi:** Kamera yeni çerçeveye sıfırlanır; izler temizlenir ve
  yeni çerçevenin koordinatlarında sıfırdan birikir. Böylece Dünya merkezli
  iz, Dünya'nın geçmiş konumlarına göre değil, her örnekte Dünya'ya göre
  hesaplanır.

Çizim ayrıntıları:

- **Stiller:** `earth` (özgün kara parçaları, ızgara, ışıklı küre), `moon`
  (soğuk gri bej küre + kraterler), `generic` (jenerik sıcak tonlu küre).
- **Sistem ölçeğinde okunabilirlik:** Gerçek yarıçapı çok küçük kalan cisimler
  için görsel taban yarıçapı kullanılır (Dünya 5 px, Ay 3,5 px, jenerik 4 px).
  Konumlar ve yörüngeler gerçek ölçektedir; Dünya–Ay uzaklığı ve 12.000 km
  yörünge doğru orandadır. Yeterince büyük ölçekte gerçek yarıçap kullanılır.
- **İzler:** Dinamik gövdeler ve ilk gemi için en fazla 2048 nokta; eski
  noktalar saydamlaşır. Gemi yörüngesi sistem görünümünde 18 px'den küçük
  görünüyorsa gemi izi çizilmez (Dünya çevresinde okunaksız bir halka olmaması
  için); gemi küçük bir işaretçi olarak kalır. Dünya merkezli görünümde tam
  yörünge izi çizilir.
- **Tahmini yörünge (Aşama 3):** `predicted_orbit_points()`, uydunun birincil
  gövdeye göre bağıl durumundan `OrbitalMechanics.elements_from_state` ve
  `sample_conic` ile tam koniği üretir; noktalar birincil gövdenin görünüm
  çerçevesindeki konumuna eklenir. `_draw_predicted_orbit()`, odak görünüm
  alanına 120 px'den yakınsa ve koniğin ekrandaki en büyük yarıçapı 18 px'den
  büyükse ince camgöbeği (`COLOR_TELEMETRY`, alfa 0.52, 1.3 px) bir çizgi
  çizer. Çizim sırası: gövde izleri → tahmini konik → gemi izi (amber) →
  gövde ve gemi simgeleri. Böylece geçmiş iz, tahminin üzerine biner.
- **Etiketler:** Görünüm alanı dışındaki cisimler çizilmez; gemi simgesi
  birincil gövdesine 24 px'den yakınsa yalnızca küçük bir nokta olarak çizilir.

### 4.12 Arayüz

`GravityLabHud` düğüm ağacını kodla kurar ve iki laboratuvar sahnesi tarafından
paylaşılır. Tasarım dili `UiTokens` içinde merkezîleştirilmiştir:

- **Zemin:** petrol mürekkebi (`#07141b`), panel (`#0a1c24`)
- **Metin:** sıcak grafik kâğıdı (`#ece5d3`), soluk camgöbeği (`#94aaaa`)
- **Vurgu:** pirinç/amber (`#e5aa4b`), deniz camı telemetri (`#6fc7bb`)
- **Ay:** slate-gri (`#343d43` → `#b3b0a4`), krater (`#59636a`)
- **Tipografi:** Instrument Sans (yapı) + IBM Plex Mono (ölçülen değerler)

Bölümler:

- **Başlık:** senaryodan gelen başlık ve özet.
- **Sağ üst bilgi:** moda göre entegratör açıklaması (`... / Velocity Verlet`
  veya `Kepler kıyısı / Evrensel değişken yayılım`), geçerli görünüm çerçevesi
  (`Görünüm: Kütle merkezi / T ile değiştir`) ve varsa üçüncü satırda
  `Sonraki olay: {etiket} · {geri sayım}` (otomatik yavaşlamada amber).
- **Telemetri rayı:** warp satırı (32 px değer + `zaman hızı`), hemen altında
  tam genişlikte mod satırı (`Canlı N-cisim · sabit adım`, `Kepler kıyısı ·
  analitik yayılım`, `Otomatik yavaşlama`); görev süresi, irtifa, yörünge
  yarıçapı, hız, yerçekimi ivmesi, özgül enerji; kompakt **Yörünge** paneli;
  kompakt **Sistem** teşhis bloğu; iki sütunlu dinamik efsane; senaryoya özgü
  alt not.
- **Duraklatma bildirimi:** sağ üstte, yalnızca duraklatıldığında.
- **Alt kontrol çubuğu:** Boşluk, 1–7, Tekerlek, Sağ tık, T, F / R.

`update_orbit_summary(result)`, `OrbitalElementsResult`'ı Türkçe sınıf adına
(`Dairesel`, `Elips`, `Parabol`, `Hiperbol`, `Radyal`, `Geçersiz`) ve
`TelemetryFormat.format_orbit_distance` / `format_period` / `format_decimal_tr`
ile biçimlenmiş değerlere çevirir. Radyal veya geçersiz sonuçta eski değerler
temizlenir ve `—` gösterilir. Dış merkezlik 6 ondalıkla yazılır; böylece
N-cisim pertürbasyonuyla oluşan `0,000004` gibi küçük değerler görünür kalır.

Efsane `set_scenario()` çağrıldığında senaryodan yeniden üretilir ve
`GridContainer` (2 sütun) içinde tutulur. Aşama 3'te telemetri değerleri 21 px'e,
satır dikey boşlukları 5 px'e indirildi. Aşama 4'te `1.000.000×` yazısı 34 px
warp değeri + yan açıklamayla 269 px içeriğe sığmayınca ray 328 px'e taştı ve
sağa yaslı değerler ekran dışında kaldı. Çözüm: warp değeri 32 px, yanında
yalnızca `zaman hızı`; mod/otomatik yavaşlama bilgisi ayrı tam genişlik satırına
taşındı. Ray asgari boyutu artık `316 × 704 px`'tir (320 × 720'ye sığar);
yükseklik `test_hud_rail_fits_720p...` testiyle, genişlik ise ekran görüntüsüyle
doğrulanır. Otomatik satır kaydırma kullanılan etiketlerden kaçınılır (Aşama
1'de bu, minimum yüksekliği şişirmişti).

### 4.13 Deterministik Kayıt, RNG ve Komut Günlüğü (Aşama 5 — kısmi)

> **Durum:** Bu bölümdeki çekirdek sınıflar yazıldı ve test edildi; ancak
> `SimulationHost` durumu henüz anlık görüntüye dahil değildir, kayıt/yükleme
> arayüzü ve oynanış komut günlüğü entegrasyonu yoktur. Aşama 5 kapanmadı.
> Ayrıntılı kalan iş listesi: [`HANDOFF.md`](../HANDOFF.md).

**Neden bit düzeyinde kodlama?** JSON sayıları metin/tamsayı olarak tutulur ve
`JSON.stringify` bir `float`'ı ondalık metne çevirirken tüm 64 biti garanti
etmez; ayrıca 64-bit RNG durumları JSON tamsayı aralığını aşabilir. Bu yüzden
`BitCodec` her `float` ve `int64` değerini 8 ham bayt (küçük-endian) olarak 16
haneli onaltılık metne çevirir:

```text
float  → PackedByteArray.encode_double(0, value).hex_encode()
int64  → PackedByteArray.encode_s64(0, value).hex_encode()
```

- `-0.0` ile `+0.0` farklı bit desenleridir; kodlayıcı ikisini de korur.
- `decode_float`/`decode_int64` yalnızca tam 16 haneli onaltılık metin kabul
  eder; geçersiz metinde `NAN` / `0` döner. Çözülen `float`'ın sonlu olup
  olmadığı yük doğrulamasında ayrıca denetlenir.
- `sha256_hex`, `HashingContext` ile UTF-8 metnin SHA-256 özetini döndürür.

**Anlık görüntü (`SimulationSnapshot`, `schema_version = 1`):**

```text
{
  "schema_version": 1,
  "scenario_id": "earth_moon_lab",
  "fixed_dt_s":  "<hex float>",
  "time_s":      "<hex float>",
  "step_count":  250,
  "bodies":  [ { "id", "display_name", "mass_kg" <hex>, "radius_m" <hex>,
                 "position" [hex, hex], "velocity" [hex, hex],
                 "acceleration" [hex, hex], "is_fixed": bool }, ... ],
  "vessels": [ { "id", "display_name", "primary_body_id",
                 "position" [hex, hex], "velocity" [hex, hex],
                 "acceleration" [hex, hex] }, ... ],
  "diagnostics": { "initial_center_of_mass_m", "initial_center_of_mass_velocity_mps",
                   "initial_total_momentum_ns", "initial_momentum_scale_ns",
                   "initial_total_energy_j" }   // vec2'ler [hex, hex], skalerler hex
}
```

- `capture()` canlı simülasyonu değiştirmez; gövde/gemi listelerini ve ivme
  önbelleklerini kopyalar.
- `restore()` önce `Simulation.new(...)` ile yeni bir simülasyon kurar (bu
  çağrı ivmeleri ve başlangıç teşhislerini yeniden hesaplar), ardından
  kayıttaki ivme önbelleklerini, `time_s`, `step_count` ve başlangıç
  teşhislerini geri yazar. Böylece geri yüklenen simülasyonun bir sonraki canlı
  adımı veya kıyı sıçraması orijinaliyle aynı bitleri üretir.
- `from_payload()` sürümü, zorunlu alanları, hex biçimini, sonluluğu, pozitif
  kütle/yarıçap/`fixed_dt_s` değerlerini, gövde/gemi kimliklerinin benzersizliğini
  ve `step_count`'un negatif olmayan tam sayı olmasını doğrular; hataları
  `SnapshotLoadResult` içinde `invalid_payload` veya `unsupported_version` ile
  döndürür. `primary_body_id` referans bütünlüğü henüz denetlenmez (kalan iş).
- `equals()` iki anlık görüntüyü kanonik payload JSON metniyle karşılaştırır.

**Kayıt zarfı ve dosya G/Ç (`SimulationStore`):**

```json
{
  "format": "kepler_simulation_snapshot",
  "schema_version": 1,
  "checksum_sha256": "<payload_json UTF-8 baytlarının SHA-256'sı>",
  "payload_json": "<SimulationSnapshot.to_payload() JSON metni>"
}
```

- Sağlama toplamı, `payload_json` dizesi **tam olarak saklandığı haliyle**
  hesaplanır; doğrulama yeniden serileştirmeye bağlı değildir.
- `decode()` hata kodları: `invalid_json`, `invalid_envelope`,
  `unsupported_version`, `checksum_mismatch`, `invalid_payload`.
- `load_file()` ek olarak `file_not_found`, `file_read_error` döndürebilir;
  `save_file()` yazma başarısını `bool` olarak döndürür.
- Bu mekanizma bütünlük/yanlışlık denetimidir; kötü niyetli değiştirmeye karşı
  kriptografik imza değildir (saldırgan sağlama toplamını da yeniden
  hesaplayabilir).

**RNG akışları (`RngStreams`):**

```text
stream_seed = ilk 8 bayt( SHA-256("<master_seed>:<stream_name>") )  → int64
```

- Her akış kendi `RandomNumberGenerator` (PCG32) örneğidir; bir akıştan sayı
  çekmek veya yeni bir akış oluşturmak diğer akışların durumunu etkilemez.
- `snapshot()` her oluşturulmuş akışın `seed` ve `state` değerlerini hex
  int64 olarak saklar; `from_snapshot()` bunları geri yükler. Henüz
  oluşturulmamış bir akış, geri yüklemeden sonra da aynı ana tohum ve addan
  aynı diziyi türetir.
- `from_snapshot()` şu an geçersiz girdide sessizce varsayılana döner; host
  anlık görüntüsüne bağlanırken açık hata doğrulaması eklenmelidir.

**Komut deseni ve günlük (`SimulationCommand`, `CommandLog`):**

- `ADVANCE_STEPS { steps > 0 }` → `Simulation.advance_steps(steps)` (canlı sabit
  adım); `ADVANCE_COAST { delta_time_s > 0, sonlu }` →
  `KeplerCoastPropagator.advance(simulation, dt)` (analitik sıçrama).
- Her iki komut türü de yalnızca ileri zamanı kabul eder ve deterministiktir.
  `delta_time_s` JSON'da `delta_time_hex` olarak kayıpsız saklanır; `steps`
  JSON'da tam sayı olarak doğrulanır (en fazla 2⁵³−1).
- `CommandLog.apply_range(simulation, coast_propagator, start_index, count)`
  komutları sırayla uygular; geçersiz komut kaydı reddedilir.
- Günlük biçimi: `{ "format_version": 1, "commands": [ ... ] }`. Hata kodları:
  `invalid_json`, `invalid_format`, `unsupported_version`, `invalid_command`.
- Günlük henüz zarf/sağlama toplamı taşımaz ve host'un gerçek zamanlı kare
  akışına bağlı değildir; Aşama 5 kapanışında bu entegrasyon ve gerekirse
  sağlama/checksum ele alınmalıdır.

**Doğrulama özeti:** `test_bit_codec_and_snapshot.gd` (bit düzeyi kodlama,
anlık görüntü gidiş-dönüşü, 500 adımlık gelecek eşitliği, dosya gidiş-dönüşü,
bozuk/uyumsuz kayıt reddi), `test_rng_streams.gd` (tekrarlanabilirlik,
bağımsızlık, JSON üzerinden devam), `test_command_replay.gd` (10.000 komutluk
kesintisiz ↔ yeniden oynatma eşitliği, ara kayıttan devam, JSON gidiş-dönüşü,
geçersiz günlük/komut reddi).

### 4.14 Hata Yönetimi

- Senaryo hataları `ScenarioLoadResult.error` içinde birleştirilir; `GravityLab`
  başlangıçta hata varsa `push_error` ile konsola yazar ve tam ekran hata paneli
  gösterir.
- Kayıt hataları `SnapshotLoadResult` / `CommandLogLoadResult` içinde açık
  `error_code` + `error` çiftiyle döner; sessiz varsayılan yoktur (RNG hariç,
  yukarıdaki nota bakın).
- Girdi doğrulaması dış veri sınırındadır (JSON dosyaları güvenilmeyen veri
  sayılır).
- `assert` yerine açık sonuç tipleri ve testler tercih edilir.

## 5. Test Stratejisi

- **Çerçeve:** GUT 9.7.1, headless çalışır. 26 test dosyası, 177 test, 3175
  doğrulama (Aşama 5 kısmi çekirdek testleri dahil).
- **Birim testleri:**
  - Aşama 1: `test_vec2d`, `test_fixed_step_accumulator`, `test_gravity_field`,
    `test_velocity_verlet_integrator`, `test_simulation`, `test_scenario_loader`,
    `test_simulation_host`, `test_telemetry_format`, `test_orbit_camera`.
  - Aşama 2: `test_reference_frames` (gövde/barycentric dönüşümleri, Dünya–Ay
    kütle merkezinin Dünya içinde olması), `test_nbody_gravity` (eşit-zıt
    kuvvet, sabit gövde, süperpozisyon, çakışık çift, çift potansiyeli),
    `test_nbody_simulation` (10.000 adım momentum, düzgün kütle merkezi
    hareketi, analitik çift enerjisi, teşhis fonksiyonları).
  - Aşama 3: `test_orbital_mechanics` — dairesel, elips, retrograde elips,
    hiperbol ve parabol için elemanlar, Kepler bağıntıları, durum gidiş-dönüşü,
    vis-viva, radyal/dejenere hata kodları ve dört konik sınıfında odak-
    doğrultman denklemi.
  - Aşama 4: `test_kepler_propagator` (100 tur, bağımsız klasik/hiperbolik/
    Barker çözümleri, zaman tersinirliği, Stumpff sürekliliği, hata kodları),
    `test_kepler_coast_propagator` (sabit/çift gövde, on-rails gemiler, atomik
    başarısızlık, desteklenmeyen 3 gövde), `test_coast_event_scheduler` (apsis,
    yarıçap geçişi, yüzey teması, deterministik sıralama, yanlış olay üretmeme).
  - Aşama 5 (kısmi): `test_bit_codec_and_snapshot` (float/int64 hex gidiş-dönüşü,
    `-0.0`/NaN/sonsuz, anlık görüntünün tüm alanlarda bit eşitliği, 500 adımlık
    gelecek eşitliği, dosya gidiş-dönüşü, bozuk zarf/sağlama/sürüm/yük reddi),
    `test_rng_streams` (aynı tohum + ad tekrarlanabilirliği, akış bağımsızlığı,
    JSON snapshot'ından devam).
- **Entegrasyon testleri:**
  - `test_command_replay` — Aşama 5 (kısmi): 10.000 komutluk karışık günlüğün
    kesintisiz çalıştırmayla bit eşitliği, 5.000 komutta ara kayıttan devam,
    JSON gidiş-dönüşü sonrası yeniden oynatma, geçersiz günlük/komut reddi.
  - `test_analytic_coast_host` — warp mod seçimi, adımsız Kepler ilerlemesi,
    olay öncesi otomatik yavaşlama, tam olay zamanı ve artık telafisi,
    100.000× ↔ 1.000.000× olay tutarlılığı, canlı modda otomatik yavaşlama,
    20 gemi 1.000.000× performans bütçesi (`< 16 ms`).
  - `test_kepler_coast_lab_scene` — Aşama 4 sahnesi; HUD/olay satırı/tam elips,
    6/7/5 tuşlarıyla mod geçişi, yüksek hız → otomatik yavaşlama → sonraki olay
    → kıyı moduna dönüş.
  - `test_circular_orbit` — Aşama 1, 10 tur enerji/konum kararlılığı.
  - `test_binary_orbit` — sentetik ikili, 100 tur; periyot, enerji, yarıçap,
    momentum ve kütle merkezi.
  - `test_earth_moon_orbit` — gerçek Dünya–Ay senaryosu, `dt = 3600 s` ile 3 tur;
    periyot, enerji, momentum, kütle merkezi.
  - `test_gravity_lab_scene` — Aşama 1 sahnesi; HUD, Yörünge paneli, tahmini
    tam konik, girdi eylemleri, tekerlek, sağ tık kaydırma, `F` sığdırma,
    sıfırlama.
  - `test_nbody_lab_scene` — Dünya–Ay sahnesi; ilk HUD, Yörünge paneli ve
    teşhis değerleri, `T` ile üç çerçeve döngüsü, kamera ölçeği değişimi, tüm
    izlerin güncellenmesi, sıfırlamada varsayılan çerçeveye dönüş, `F` sığdırma,
    çerçeveye göre birincil merkezli tahmini konik, 720p ray yükseklik koruması
    ve radyal/geçersiz sonuçta panelin temizlenmesi.
- **Yaklaşım:** Kırmızı → yeşil → temizle. Yeni davranış için önce başarısız
  test yazılır. Testler gerçek nesnelerle çalışır; sabit ivme testindeki küçük
  `GravityField` alt sınıfı dışında mock yoktur.
- **Sıkı test betiği:** `scripts/test.ps1`; GUT'un parse hatası olan test
  dosyalarını atlayıp yine de 0 dönebilmesine karşı çıktıda `Ignoring script`,
  `[GUT WARNING]`, `Warnings > 0`, sıfır test veya eksik "All tests passed!"
  durumlarını hata sayar.

## 6. Tasarım Kararları (ADR Özeti)

| Karar | Alternatifler | Neden |
|---|---|---|
| Simülasyon öncelikli, katmanlı mimari | `RigidBody2D`; tam ECS | Determinizm, yörünge doğruluğu, headless test; ECS bu ölçek için gereksiz |
| Çift duyarlıklı özel `Vec2d` | `Vector2` | Standart Godot derlemesinde 32-bit bileşen sınırı |
| Çift bazlı simetrik N-cisim kuvveti | Her gövde için ayrı tam toplam | Newton'un üçüncü yasasını çift düzeyinde korur, işi yarıya indirir |
| Velocity Verlet `step_system` | Açık Euler; RK4 | Simplektik, enerjiyi sınırlı bantta tutar, ikinci mertebeden |
| Teşhisler `Simulation` içinde | Ayrı analiz motoru | Durumla senkron, ek kopya yok; ileride ayrı modüle taşınabilir |
| Çerçeveler saf statik fonksiyonlar | Çerçeve nesnesi hiyerarşisi | Basit, yan etkisiz, kolay test; dönen çerçeveler gelince genişletilebilir |
| Görünüm çerçevesi sunum durumu | Simülasyon durumunda çerçeve | Fizik çerçeveden bağımsız kalır; `T` sadece görünümü değiştirir |
| İzler görünüm çerçevesinde saklanır | İnertial iz + sonradan dönüştürme | Hareketli orijinde doğru görsel geçmiş; çerçeve değişiminde sıfırlama basit ve dürüst |
| HUD telemetrisi birincil gövdeye göre | Ham inertial değerler | Oyuncu için anlamlı yörünge değerleri; sistem korunumu ayrı blokta |
| Küçük cisimlerde görsel taban yarıçapı | Gerçek ölçekte 1–4 px noktalar | Sistem görünümünde okunabilirlik; konum/uzunluk ölçeği korunur |
| JSON senaryo + doğrulayıcı | `.tres` Resource; koda gömülü veri | Modlanabilirlik, okunabilirlik, güvenilmeyen veri doğrulaması |
| Sabit adım + accumulator + tamsayı warp | Değişken `delta` ile fizik | Determinizm, doğruluk; zaman hızı adım boyutunu değiştirmez |
| Programatik HUD | Büyük `.tscn` | Hızlı evrim, kolay test, küçük sahne dosyası |
| Açık `ScenarioLoadResult` | `assert` / sessiz varsayılan | Kullanıcıya anlamlı hata; release'de kaybolmaz |
| Açık `OrbitalElementsResult` | NaN'lı elemanlar; istisna | Radyal/dejenere durumlar açık hata koduyla ayrılır; UI eski değerleri temizler |
| 2B yörünge matematiği saf statik modül | Sınıf hiyerarşisi / Godot Physics | Formüller izole, hızlı ve doğrudan test edilebilir; Phase 4 ve 8 yeniden kullanır |
| Gerçek anomali hareket yönünde | Yalnızca prograde varsayımı | Retrograde yörüngelerde işaretli `h` ile doğru gidiş-dönüş |
| Osculating konik birincil gövdeye göre | Tüm N-cisim tahmini | Hızlı, öğretici ve mevcut iki-cisim matematiğiyle tutarlı; pertürbasyonu dürüstçe yansıtır |
| Tahmin camgöbeği, geçmiş iz amber | Tek renk / tek çizgi | Geçmiş ile tahmin görsel olarak ayrılır; iz tahminin üzerine biner |
| Yörünge paneli için ray sıkıştırma | Rayı büyütmek / paneli haritaya koymak | 1280×720 bütçesi korunur; okunabilirlik 21 px değer + 11 px kompakt satırlarla dengelenir |
| Evrensel değişkenli Kepler yayılımı | Klasik eleman bazlı yayılım | `e=1`, `a→∞` ve radyal durumlarda tekillik yok; ileri/geri zaman aynı çözücü |
| Hibrit mod: ≤10.000× canlı, ≥100.000× kıyı | Her hızda sabit adım; her hızda kıyı | Düşük hızda N-cisim pertürbasyonu korunur; yüksek hızda sabit adım maliyeti aşılır |
| Kıyı modunda gemi on-rails | Tam N-cisim yüksek hız | Analitik yayılımın doğal sınırı; Aşama 7'de yama konik/SOI ile genişletilecek |
| Olaylara tam kilitlenme + artık telafisi | Olayı aşan adımı yok saymak; büyük artığı taşımak | Olay atlanmaz; 1.000.000× sıçramasının yavaş modda saniyelerce geri ödenmesi önlenir |
| Efektif warp ve mod satırı ayrımı | İstenen warp'ı göstermeye devam etmek | Kullanıcı gerçekte hangi hızda ilerlediğini ve nedenini görür |
| Kayıtlarda float/int64 için hex bit kodlaması | JSON ondalık sayıları; `var_to_bytes` | JSON yuvarlaması olmadan tüm 64 bit ve `-0.0`/RNG durumları korunur; veri denetlenebilir metin kalır |
| Sağlama toplamı `payload_json` ham metni üzerinden | Ayrıştırılmış sözlük üzerinden | JSON anahtar sırası/numara biçimi doğrulamayı etkilemez; bozulma anında yakalanır |
| Kayıt zarfı + açık `SnapshotLoadResult` | Çıplak JSON; hata fırlatma | Sürüm, bütünlük ve şema hataları UI'da ayırt edilebilir; sessiz yükleme yok |
| RNG akışlarını addan SHA-256 ile türetmek | Tek global RNG; akışları sırayla tüketmek | Yeni sistem eklemek diğer akışları kaydırmaz; kayıt/geri yükleme ve gelecekteki çoklu sistem için bağımsız tekrarlanabilirlik |
| Komut deseni (`SimulationCommand`) | Kareleri doğrudan tekrar oynatmak | Aynı komut dizisi farklı makine/kare hızında aynı çekirdek sonucu üretir; kayıt ve yeniden oynatmanın temeli |
| Otomatik yükleme (autoload) yok | Global servisler | Gizli bağımlılık yok; bileşenler açıkça enjekte edilir |

## 7. Genişletme Noktaları

- **Kayıt/yükleme ve yeniden oynatma (Aşama 5 — kısmi):** Çekirdek
  `Simulation` anlık görüntüsü, sağlama toplamlı zarf, dosya G/Ç, RNG akışları
  ve komut günlüğü hazır. Kalan entegrasyon: `SimulationHost` durumunun (warp,
  duraklatma, `_next_event`/`_last_event`, `_hold_until_sim_s`,
  `pending_coast_time_s`, accumulator artığı, toplam sayaçlar) sürümlü bir host
  anlık görüntüsüne eklenmesi; `capture/restore/save/load` API'si ve sinyal
  yenileme; komut günlüğünün host/oynanış akışına bağlanması; senaryo kimliği
  ve sürüm uyumu; isteğe bağlı kayıt/yükleme arayüzü. Ayrıntılı sıra:
  [`HANDOFF.md`](../HANDOFF.md).
- **Yama konikler / SOI (Aşama 7):** `KeplerCoastPropagator`'un 2 gövde sınırı
  ve gemilerin on-rails yaklaşımı, baskın gövde seçimi ve SOI geçişlerinde
  otomatik yörünge parçası değiştirme ile genelleştirilecek. Olay kuyruğu
  `RADIUS_CROSSING` kancasını zaten sağlıyor.
- **İtki ve aktif kuvvetler (Aşama 14–16):** İtki varken canlı sabit adım yolu
  kullanılacak; kıyı modu itkisiz uzun yaylarda devrede kalacak.
- **Manevra düğümleri (Aşama 8):** Δv sonrası yeni hız vektörü
  `elements_from_state`'e verilerek yeni yörünge anında hesaplanabilir; Hohmann
  testleri `vis_viva_speed` ve eleman bağıntılarıyla doğrulanabilir. Planlanan
  yanma olayları `CoastEventScheduler` kuyruğuna eklenecek.
- **Parçalar ve araç derleme (Aşama 9–13):** `data/parts/*.json` →
  `PartCatalog`; `VehicleBlueprint.build()` → kütle, atalet, kaynaklar ve
  itki yetenekleri taşıyan `VehicleState`. Gemilerin kütlesi geldiğinde
  `GravityField` ve `Simulation` gemi kütle-çekim etkileşimini de içerecek
  şekilde genişletilir.
- **Komutlar (Aşama 8, 14, 16):** Girdi, `Simulation` alanlarını doğrudan
  yazmak yerine `Command` nesneleri üretir; komutlar günlüğe yazılarak kayıt ve
  yeniden oynatma desteklenir.
- **Dönen yüzey çerçeveleri (Aşama 19–20):** `ReferenceFrames`'e zaman ve gövde
  açısal hızı alan dönel dönüşümler eklenir; `FrameState` yeterli altyapıyı
  sağlar.
- **Sunum:** Yeni görseller `WorldCanvas`'a yeni gövde stilleri/çizim katmanları
  olarak eklenir; çekirdek durumu asla değiştirmez.

## 8. Aşama 5 (Kısmi) Durumundaki Bilinen Sınırlar

- **Host durumu kaydedilmiyor:** Anlık görüntü yalnızca `Simulation` çekirdeğini
  kapsar. `SimulationHost`'un warp'ı, duraklatma durumu, otomatik yavaşlama
  bekleme penceresi (`_hold_until_sim_s`), `pending_coast_time_s`, accumulator
  artığı, `_next_event` / `_last_event` ve toplam sayaçları kayda girmez.
  Kayıttan yükleme şimdilik yeni bir host + `SimulationSnapshot.restore()` ile
  yapılır; kare zamanlaması ve olay bekleme penceresi birebir devam etmez.
- **Kayıt/yükleme API'si yalnızca çekirdek seviyesinde:** `SimulationStore`
  vardır; `GravityLab` sahnelerinde kaydet/yükle düğmesi veya kısayolu yoktur.
  Kayıt dosyası yolu/uzantısı, kayıt yuvaları ve kullanıcı geri bildirimi
  henüz tasarlanmadı.
- **Komut günlüğü host'a bağlı değil:** Yalnızca `advance_steps` ve
  `advance_coast` çekirdek komutları vardır; gerçek zamanlı kare akışı, warp
  değişimi, duraklatma ve gelecekteki itki/manevra komutları günlüğe yazılmaz.
  Günlük zarf/sağlama toplamı taşımaz.
- **RNG akışları henüz oynanışta kullanılmıyor:** `RngStreams` ve testleri
  hazırdır; sözleşme/arıza/hava gibi rastgele sistemler geldiğinde host veya
  ilgili servis tarafından kullanılacak. `from_snapshot()` geçersiz girdiyi
  sessizce varsayılana çevirir.
- **`primary_body_id` referansı doğrulanmıyor:** Anlık görüntü yükünde gemi
  kimliği ve gövde kimlikleri benzersizdir, ancak geminin `primary_body_id`
  değerinin gerçekten bir gövdeye işaret ettiği henüz denetlenmez.
- **Taşınabilirlik garantisi sınırlı:** Bit düzeyinde yeniden oynatma aynı
  Godot sürümü ve aynı platform/derleme için test edilmiştir; farklı işlemci,
  işletim sistemi veya Godot sürümleri arasında kayan noktalı işlemlerin bit
  eşitliği garanti edilmez. Sağlama toplamı bütünlük denetimidir, kriptografik
  imza değildir.
- Gemiler kütlesiz test parçacıklarıdır; gök cisimlerini çekmez, itki üretmez.
- Çerçeveler yalnızca dönmeyen inertial çerçevelerdir; yüzey/dönme yok.
- Kepler kıyısı yalnızca en fazla iki büyük gövdeli sistemlerde çalışır (>2
  gövdeli sistemlerde yüksek warp canlı modun 5000 adım/kare tavanına düşer).
  Kıyı modunda gemi yörüngeleri birincil gövdeye göre on-rails yayılır; diğer
  gövdelerin pertürbasyonu ihmal edilir. Canlı mod (≤10.000×) N-cisim
  pertürbasyonunu korumaya devam eder.
- Otomatik apsis/yüzey olayları ve yarıçap geçişi izleme olayları şimdilik
  yalnızca bağlı eliptik yörüngeler için hesaplanır; hiperbolik/parabolik
  yörüngelerde otomatik apsis olayı yoktur.
- Canlı modda bir karede birden fazla olayın üstünden geçilirse yalnızca en
  erken olay tetiklenir; otomatik yavaşlama normal kare hızlarında bunu önler.
- Yüzey teması olayı yalnızca otomatik yavaşlama/tetikleme kancasıdır; çarpışma
  fiziği ve iniş Aşama 21'de gelecektir.
- Yörünge elemanları yalnızca iki cisimli (osculating) yaklaşımdır; çoklu gövde
  pertürbasyonları, güneş basıncı vb. elemanlara dahil edilmez.
- Radyal yörüngelerde konik eleman tanımlı değildir; HUD `Radyal` ve `—`
  gösterir, harita tahmini konik çizmez.
- Sistem görünümünde ekranda 18 px'den küçük kalan tahmini konikler ve gemi
  izleri çizilmez; yakınlaşınca görünür.
- Manevra düğümleri, Δv planlama, yörünge yayılımıyla karşılaşma tahmini henüz
  yoktur (Aşama 8).
- Görünüm çerçevesi değiştirilince yörünge izleri sıfırlanır; geçmiş farklı
  çerçevelere otomatik dönüştürülmez.
- Sistem görünümünde küçük cisimler için görsel taban yarıçapı kullanılır;
  gerçek yarıçap oranı ancak yeterince yakınlaşınca birebir görünür.
- Çarpışma/yüzey yoktur; cisimler birbirinin içinden geçebilir (Aşama 21).
- Kayıt/yükleme arayüzü, ses ve yerelleştirme altyapısı henüz yok (kayıt
  çekirdeği için yukarıdaki Aşama 5 notlarına bakın).
