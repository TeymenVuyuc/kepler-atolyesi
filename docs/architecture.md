# Mimari

Bu belge Kepler Atölyesi'nin katmanlarını, veri akışını, Aşama 1–3'te alınan
tasarım kararlarını ve sonraki aşamalarda nereden genişletileceğini anlatır.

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
   ├─ FixedStepAccumulator.advance(delta, warp) → tam sayı adım
   ├─ for adım: Simulation.step()
   │     └─ VelocityVerletIntegrator.step_system(bodies, vessels, dt, gravity)
   └─ steps_executed sinyali
          ├─ WorldCanvas.on_steps_executed() → gövde ve gemi izlerine örnek ekle
          └─ GravityLab._refresh_telemetry()
                ├─ HUD uydu telemetrisi (birincil gövdeye göre)
                ├─ HUD Yörünge paneli: elements_from_state(rel_state, mu_primary)
                └─ HUD sistem teşhisleri (tüm N-cisim sistemi)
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
| `SimulationHost` | Godot yaşam döngüsü, sinyaller | `setup_scenario`, `advance_real_time`, `set_paused`, `set_warp_index`, `reset_scenario` |
| `OrbitCamera` | Çift duyarlıklı merkez + projeksiyon | `configure`, `world_to_screen`, `screen_to_world`, `pan_by_pixels`, `zoom_at`, `fit_view` |
| `WorldCanvas` | Çerçeve duyarlı harita, izler, konik | `bind_scenario`, `cycle_frame`, `set_frame`, `current_frame`, `frame_label`, `on_steps_executed`, `predicted_orbit_points` |
| `GravityLabHud` | Telemetri, Yörünge, teşhis, efsane, ipuçları | `set_scenario`, `update_telemetry`, `update_orbit_summary`, `update_system_diagnostics`, `set_frame_label`, `set_warp`, `set_paused` |
| `GravityLab` | Sahne koordinatörü | `_ready`, `_input`, `cycle_view_frame`, sinyal işleyicileri |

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

### 4.10 Kamera ve Çoklu Cisim Çizimi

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

### 4.11 Arayüz

`GravityLabHud` düğüm ağacını kodla kurar ve iki laboratuvar sahnesi tarafından
paylaşılır. Tasarım dili `UiTokens` içinde merkezîleştirilmiştir:

- **Zemin:** petrol mürekkebi (`#07141b`), panel (`#0a1c24`)
- **Metin:** sıcak grafik kâğıdı (`#ece5d3`), soluk camgöbeği (`#94aaaa`)
- **Vurgu:** pirinç/amber (`#e5aa4b`), deniz camı telemetri (`#6fc7bb`)
- **Ay:** slate-gri (`#343d43` → `#b3b0a4`), krater (`#59636a`)
- **Tipografi:** Instrument Sans (yapı) + IBM Plex Mono (ölçülen değerler)

Bölümler:

- **Başlık:** senaryodan gelen başlık ve özet.
- **Sağ üst bilgi:** entegratör/adım açıklaması ve geçerli görünüm çerçevesi
  (`Görünüm: Kütle merkezi / T ile değiştir`).
- **Telemetri rayı:** görev süresi, irtifa, yörünge yarıçapı, hız, yerçekimi
  ivmesi, özgül enerji; ardından kompakt **Yörünge** paneli (Sınıf, Apoapsis,
  Periapsis, Periyot, Dış merkezlik, Yarı-büyük eksen); ardından kompakt
  **Sistem** teşhis bloğu; iki sütunlu dinamik efsane (senaryodaki gövde ve
  gemiler + yörünge izi); senaryoya özgü alt not.
- **Duraklatma bildirimi:** sağ üstte, yalnızca duraklatıldığında.
- **Alt kontrol çubuğu:** Boşluk, 1–5, Tekerlek, Sağ tık, T, F / R.

`update_orbit_summary(result)`, `OrbitalElementsResult`'ı Türkçe sınıf adına
(`Dairesel`, `Elips`, `Parabol`, `Hiperbol`, `Radyal`, `Geçersiz`) ve
`TelemetryFormat.format_orbit_distance` / `format_period` / `format_decimal_tr`
ile biçimlenmiş değerlere çevirir. Radyal veya geçersiz sonuçta eski değerler
temizlenir ve `—` gösterilir. Dış merkezlik 6 ondalıkla yazılır; böylece
N-cisim pertürbasyonuyla oluşan `0,000004` gibi küçük değerler görünür kalır.

Efsane `set_scenario()` çağrıldığında senaryodan yeniden üretilir ve
`GridContainer` (2 sütun) içinde tutulur. Aşama 3'te Yörünge paneli eklenirken
ray bütçesi için telemetri değerleri 21 px'e, satır dikey boşlukları 5 px'e
indirildi; warp göstergesi 40 px yapıldı ve efsane tek sütundan iki sütuna
alındı. Rayın asgari yüksekliği 705 px'tir ve 720 px'lik pencereye 15 px
boşlukla sığar; bu, `test_hud_rail_fits_720p...` entegrasyon testiyle korunur.
Otomatik satır kaydırma kullanılan etiketlerden kaçınılır (Aşama 1'de bu,
minimum yüksekliği şişirmişti).

### 4.12 Hata Yönetimi

- Senaryo hataları `ScenarioLoadResult.error` içinde birleştirilir; `GravityLab`
  başlangıçta hata varsa `push_error` ile konsola yazar ve tam ekran hata paneli
  gösterir.
- Girdi doğrulaması dış veri sınırındadır (JSON dosyaları güvenilmeyen veri
  sayılır).
- `assert` yerine açık sonuç tipleri ve testler tercih edilir.

## 5. Test Stratejisi

- **Çerçeve:** GUT 9.7.1, headless çalışır. 18 test dosyası, 123 test, 2596
  doğrulama.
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
- **Entegrasyon testleri:**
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
| Otomatik yükleme (autoload) yok | Global servisler | Gizli bağımlılık yok; bileşenler açıkça enjekte edilir |

## 7. Genişletme Noktaları

- **Analitik yayılım (Aşama 4):** `Simulation` içinde "serbest uçuş" ve "itki"
  ayrımı; `SimulationHost` olaylara duyarlı zaman programlayıcısı kazanır.
  Dünya–Ay gibi uzun periyotlu sistemlerde yüksek zaman hızı burada açılır.
  `OrbitalMechanics.elements_from_state` ve `state_from_elements` Kepler
  yayılımının başlangıç ve bitiş durumlarını kurmak için doğrudan kullanılabilir;
  `sample_conic` de yeni konik türlerini çizmeye hazırdır.
- **Manevra düğümleri (Aşama 8):** Δv sonrası yeni hız vektörü
  `elements_from_state`'e verilerek yeni yörünge anında hesaplanabilir; Hohmann
  testleri `vis_viva_speed` ve eleman bağıntılarıyla doğrulanabilir.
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

## 8. Aşama 3'ün Bilinen Sınırları

- Gemiler kütlesiz test parçacıklarıdır; gök cisimlerini çekmez, itki üretmez.
- Çerçeveler yalnızca dönmeyen inertial çerçevelerdir; yüzey/dönme yok.
- Analitik yayılım yoktur; Dünya–Ay gibi uzun periyotlu hareketler `dt = 1 s`
  ve en fazla `10.000×` hızla sınırlıdır (tam Ay turu `10.000×`'te yaklaşık
  236 gerçek saniye sürer). Aşama 4 bunu çözecek.
- Yörünge elemanları yalnızca iki cisimli (osculating) yaklaşımdır; çoklu gövde
  pertürbasyonları, güneş basıncı vb. elemanlara dahil edilmez. Çizilen konik
  bu yüzden gerçek N-cisim yoluyla zamanla hafifçe ayrışabilir.
- Radyal yörüngelerde konik eleman tanımlı değildir; HUD `Radyal` ve `—`
  gösterir, harita tahmini konik çizmez.
- Sistem görünümünde ekranda 18 px'den küçük kalan tahmini konikler ve gemi
  izleri çizilmez; yakınlaşınca görünür.
- Manevra düğümleri, Δv planlama, yörünge yayılımıyla karşılaşma tahmini henüz
  yoktur (Aşama 4 ve 8).
- Görünüm çerçevesi değiştirilince yörünge izleri sıfırlanır; geçmiş farklı
  çerçevelere otomatik dönüştürülmez.
- Sistem görünümünde küçük cisimler için görsel taban yarıçapı kullanılır;
  gerçek yarıçap oranı ancak yeterince yakınlaşınca birebir görünür.
- Çarpışma/yüzey yoktur; cisimler birbirinin içinden geçebilir (Aşama 21).
- Kayıt/yükleme, ses ve yerelleştirme altyapısı henüz yok.
