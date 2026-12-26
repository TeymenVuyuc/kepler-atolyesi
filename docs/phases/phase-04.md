# Aşama 4 Raporu — Zaman Hızlandırma ve Analitik Yörünge Yayılımı

**Durum:** Tamamlandı  
**Tarih:** 26 Aralık 2026  
**Çalışma adı:** Kepler Atölyesi  
**Önceki aşama:** [Aşama 3 — Yörünge Elemanları ve Konik Kesit Tahmini](phase-03.md)

![Yüksek hızda Kepler kıyısı modu (1.000.000×)](../screenshots/phase-04-coast-high-warp.png)

![Apoapsis öncesi otomatik yavaşlama (efektif 1.000×)](../screenshots/phase-04-auto-slow.png)

## 1. Amaç ve Sonuç

Aşama 4'ün amacı; itkisiz uzun yörünge parçalarını evrensel değişkenli Kepler
denklemiyle analitik olarak yaymak, zaman hızını `1.000.000×` seviyesine
çıkarmak, olayları kaçırmadan otomatik yavaşlama uygulamak ve bunu ölçülebilir
bir performans bütçesiyle sunmaktı.

Sonuçta:

- `KeplerPropagator` evrensel değişkenli yayılımı dairesel, elips, parabol,
  hiperbol ve radyal yörüngelerde ileri/geri zaman için çalışıyor.
- `KeplerCoastPropagator` tek gövdeli ve iki gövdeli sistemleri analitik olarak
  yayıyor; gemileri birincil gövdelerine göre Kepler koniğinde taşıyor.
- `CoastEventScheduler`, apsis geçişleri, yüzey teması ve veri odaklı yarıçap
  geçişi olaylarını Kepler denkleminden tam zamanlarıyla hesaplıyor.
- `SimulationHost` artık 7 zaman hızı kademesi sunuyor (`1×`–`1.000.000×`).
  `100.000×` ve `1.000.000×` isteklerinde **Kepler kıyısı** modu devreye giriyor;
  sabit adımlı canlı N-cisim motoru `≤10.000×`'te korunuyor.
- Olay öncesi **otomatik yavaşlama** (efektif `1.000×`), olay anına tam
  yaklaşma, olayı aşan sürenin sonraki karede telafisi ve olay sonrası kısa
  bekleme penceresi çalışıyor.
- Yeni **Kepler Kıyı Laboratuvarı** (dış merkezli yörünge, atmosfer sınırı
  izleme olayı) ve HUD'da mod/olay satırları eklendi.
- 23 test dosyasında **164 test / 2991 doğrulama** yeşil.

## 2. Teslimatlar

### 2.1 Çekirdek (`src/core/orbital/`, `src/core/simulation/`)

- **`kepler_propagator.gd` / `kepler_propagation_result.gd`:**
  - `KeplerPropagator.propagate(r0, v0, mu, delta_t)` — evrensel değişkenli
    Kepler denklemi, Stumpff `C2(z)` / `C3(z)` fonksiyonları (kapalı form +
    sıfır yakınında Taylor serisi), Newton çözücüsü, Lagrange `f, g` fonksiyonları.
  - `stumpff_c2(z)`, `stumpff_c3(z)` doğrudan test edilebilir.
  - `KeplerPropagationResult`: `OK` / `INVALID_INPUT` / `NOT_CONVERGED`,
    `error_code`: `non_finite_input`, `invalid_mu`, `invalid_radius`,
    `kepler_not_converged`; `iterations`.
  - `delta_t` negatif olabilir (zaman tersinirliği).
- **`kepler_coast_propagator.gd` — `KeplerCoastPropagator`:**
  - `supports(simulation)` — 1 veya 2 büyük gövde.
  - `advance(simulation, delta_time_s) -> bool` — atomik: herhangi bir yayılım
    başarısızsa zaman, gövde ve gemi durumları değişmez.
  - Tek gövde: sabit gövde durur; serbest dinamik gövde düzgün hareket eder.
  - İki gövde: iki dinamik gövde kütle merkezleri düzgün hareket ederken bağıl
    yörüngeleri `μ = G(m₁+m₂)` ile; sabit + dinamik gövde çifti
    `μ = G·m_sabit` ile yayılır.
  - Gemiler birincil gövdeye göre `μ = G·M_birincil` ile sürüklenir ve birincil
    gövdenin yeni durumuna eklenir. İki gövde dinamikken üçüncü gövde
    pertürbasyonu kıyı modunda ihmal edilir (on-rails yaklaşımı; Aşama 7'de
    yama konikler/SOI geçişleriyle genelleştirilecek).
  - Yayılım sonrası `Simulation.refresh_accelerations()` çağrılarak canlı moda
    dönüş için ivme önbellekleri tazelenir; `Simulation.step_count` artmaz.
- **`coast_event.gd` — `CoastEvent`:**
  - `Kind { PERIAPSIS, APOAPSIS, RADIUS_CROSSING }`
  - `event_id`, `label`, `vessel_id`, `body_id`, `time_s`, `radius_m`,
    `direction` (`ANY=0`, `INBOUND=-1`, `OUTBOUND=1`).
- **`coast_event_scheduler.gd` — `CoastEventScheduler`:**
  - `next_event(simulation, watch_events = []) -> CoastEvent` — en erken kesin
    gelecek olay veya `null`.
  - Otomatik olaylar (bağlı eliptik yörüngeler): `e ≥ 0.01` ise sonraki
    periapsis ve apoapsis; periapsis < gövde yarıçapı ise yüzey teması (giriş
    yönünde).
  - Veri odaklı `RADIUS_CROSSING` izleme olayları: verilen yarıçapı giriş/çıkış
    yönünde geçiş; gelecekte atmosfer girişi, SOI sınırı ve çarpışma alarmları
    için kanca.
  - Zamanlar Kepler'in ortalama-anomali bağıntısıyla analitik hesaplanır;
    zaman hızından bağımsızdır. Tam apsis/geçiş anında aynı olayın sıfır
    zamanlı tekrarını önlemek için `1e-9 × periyot` ölü bant ve deterministik
    `event_id` sıralaması vardır.
  - Hiperbolik/parabolik yörüngeler için otomatik apsis olayı henüz yoktur
    (elips kapsamı); yarıçap geçişi de şimdilik eliptik yörüngelerle sınırlıdır.

### 2.2 Uygulama (`src/app/`)

- **`simulation_host.gd`:**
  - `WARP_LEVELS = [1, 10, 100, 1000, 10000, 100000, 1000000]`.
  - `ANALYTIC_COAST_MIN_WARP_INDEX = 5`, `LIVE_WARP_MAX_INDEX = 4`.
  - Yeni sinyaller: `coast_advanced(advanced_time_s)`,
    `event_triggered(event)`.
  - Yeni API: `is_analytic_coasting()`, `effective_warp_multiplier()`,
    `is_auto_slowing()`, `is_event_slow_condition_active()`, `next_event()`,
    `last_event()`, `pending_coast_time_s()`, `coast_time_last_advance_s`,
    `total_coast_time_s`.
  - **Canlı mod (≤10.000×):** eski accumulator + `Simulation.step()` yolu;
    yeni olay zamanlayıcısı her kareden sonra güncellenir; olay geçilince
    tetiklenir; otomatik yavaşlama etkinse efektif warp `1.000×`'e iner.
  - **Kepler kıyısı (≥100.000×, ≤2 gövde):** sabit adım harcanmaz.
    - `EVENT_SLOW_LEAD_SIM_S = 600 s`: olaya 600 sim saniyesi kalınca otomatik
      yavaşlama etkinleşir; ilk yüksek hızlı sıçrama yavaşlama sınırına
      kırpılır ve o karenin kalan kısmı düşürülür (warp rejimi değiştiği için).
    - Etkin yavaşlamada efektif warp `1.000×`'tir; olaya ulaşan ileri yayılım
      tam olay zamanında durur, olay tetiklenir ve **aşan süre sonraki karede
      tüketilmek üzere saklanır** (`pending_coast_time_s`).
    - `EVENT_SLOW_HOLD_SIM_S = 300 s`: olay sonrası kısa süre yavaş kalınır;
      sonra bir sonraki olay uzaktaysa istenen yüksek warp'a dönülür.
  - `reset_scenario()` olayları, bekleyen süreyi, bekleme penceresini ve
    sayaçları sıfırlar.
  - >2 büyük gövdeli sistemlerde yüksek warp istenirse `is_analytic_coasting()`
    false kalır ve canlı sabit adım yolu (kare başına 5000 adım tavanıyla)
    kullanılır; bu durum gelecek aşamalarda yama koniklerle iyileştirilecek.
- **`vessel_orbit_definition.gd` / `scenario_data.gd` / `scenario_loader.gd`:**
  - Eliptik gemi yörüngesi desteği: `periapsis_altitude_m`, `eccentricity`
    (`0 ≤ e < 1`), isteğe bağlı `periapsis_argument_rad`, `retrograde`;
    gemi periapsiste başlar. Dairesel `altitude_m`/`phase_rad` biçimi korunur.
  - `characteristic_orbit_radius_m()` — elipste apoapsis yarıçapı
    `r_p(1+e)/(1-e)`; kamera sığdırma ve fit hesabı bunu kullanır.
  - `watch_events` şeması: `id`, `kind = "radius_crossing"`, `vessel`, `body`,
    `radius_m > 0`, isteğe bağlı `direction` (`inbound`/`outbound`/`any`),
    isteğe bağlı `label`; kimlik ve referans doğrulamaları yapılır.
  - `ScenarioLoader.WARP_LEVELS` yeni kademeleri içerir.
- **`data/scenarios/kepler_coast_lab.json`:** Sabit Dünya; `Kıyı Sondası`
  (`a = 120.000 km`, `e = 0,6`, periapsis 48.000 km, apoapsis 192.000 km,
  periyot ≈ 4,79 gün); giriş yönünde `Atmosfer sınırı (53.629 km)` izleme olayı
  (`radius = 60.000 km`).

### 2.3 Arayüz, Sahne ve Araçlar

- **`world_canvas.gd`:**
  - İz örnekleme artık **simülasyon zamanına** göre yapılır
    (`_next_trail_time_s`); canlı adım ve analitik sıçrama için aynı çalışır.
  - `on_simulation_advanced()` eklendi; `on_steps_executed()` buna delege eder.
  - Çerçeve sığdırma eliptik yörüngelerde tüm apoapsisi kapsar; kütle merkezi
    görünümünde gemi yörüngesinin karakteristik yarıçapı da hesaba katılır.
- **`gravity_lab_hud.gd`:**
  - Zaman modu satırı: `Canlı N-cisim · sabit adım` (gri),
    `Kepler kıyısı · analitik yayılım` (camgöbeği), `Otomatik yavaşlama` (amber).
  - Sağ üstte olay satırı: `Sonraki olay: {etiket} · {geri sayım}`; otomatik
    yavaşlamada amber renk.
  - Üst açıklama canlı modda `... / Velocity Verlet`, kıyı modunda
    `Kepler kıyısı / Evrensel değişken yayılım`.
  - `set_time_mode`, `set_coast_mode`, `set_event_info`; alt çubukta `1–7`.
  - Düzen: warp değeri 32 px, mod satırı tam genişlikte; ray asgari boyutu
    `316 × 704 px` (1280×720'ye sığar).
- **`gravity_lab.gd`:** `coast_advanced` ve `event_triggered` sinyallerine
  bağlanır; efektif warp, mod ve olay satırını güncelleyen `_update_time_hud()`;
  `canvas.on_simulation_advanced()` çağrısı.
- **`scenes/kepler_coast_lab.tscn`:** Yeni laboratuvar sahnesi; `boot.tscn`
  ana giriş olarak `nbody_lab.tscn`'de kalır.
- **`project.godot`:** `sim_warp_6` (`6`) ve `sim_warp_7` (`7`) girdi eylemleri.
- **`tools/capture_screenshot.gd` / `scripts/capture.ps1`:** İkinci görüntü
  modu `auto-slow`; Aşama 4 varsayılanlarıyla iki ekran görüntüsünü tek
  çalıştırmada üretir.

## 3. Doğrulama Kanıtı

### 3.1 Otomatik testler

Komut: `.\scripts\test.ps1`

- Test dosyası: **23**, test: **164**, geçen: **164**, doğrulama: **2991**.
- Çıkış kodu **0**; atlanmış test dosyası / GUT uyarısı yok.

| Yeni test dosyası | Test | Kapsam |
|---|---|---|
| `tests/unit/test_kepler_propagator.gd` | 10 | 100 tur dairesel/elips, klasik anomali çözücüsüyle bağımsız karşılaştırma, hiperbol (+,−, uzun dt), Barker parabol, zaman tersinirliği, Stumpff sürekliliği, hata kodları |
| `tests/unit/test_kepler_coast_propagator.gd` | 7 | sabit gövde 100 tur, hareketli kütle merkezli 100 turluk ikili, Dünya–Ay'da gemi on-rails yayılımı, sabit+dinamik çift, 3 gövde desteklenmez, negatif dt, atomik başarısızlık |
| `tests/unit/test_coast_event_scheduler.gd` | 9 | periapsis/apoapsis, giriş/çıkış yarıçap geçişi, aralık dışı eşik, yüzey teması, eşzamanlı olay sıralaması, dairesel yörüngede olaysızlık, Dünya–Ay'da yanlış olay üretmeme |
| `tests/integration/test_analytic_coast_host.gd` | 7 | yüksek/düşük warp mod seçimi, adımsız Kepler ilerlemesi, olay öncesi otomatik yavaşlama, tam olay zamanı, aşan sürenin sonraki karede telafisi ve bekleme sonu, 100.000× ↔ 1.000.000× olay tutarlılığı, canlı modda otomatik yavaşlama, 20 gemi 1.000.000× performans bütçesi |
| `tests/integration/test_kepler_coast_lab_scene.gd` | 3 | yeni sahnenin HUD/olay satırı/tam elips koniği, `6`/`7`/`5` tuşlarıyla mod geçişi, yüksek hız → otomatik yavaşlama → sonraki olay → kıyı moduna dönüş |
| `tests/unit/test_scenario_loader.gd` (eklemeler) | +5 | yüksek warp seviyeleri, eliptik yörünge ve doğrulaması, izleme olayları, Kepler Kıyı senaryosu |
| `tests/unit/test_simulation_host.gd` (güncelleme) | — | warp indeksi 99 artık `1.000.000`'e kırpılıyor |

### 3.2 Ölçülen sonuçlar

| Ölçüt | Test eşiği | Sonuç |
|---|---|---|
| Dairesel yörünge, 100 tur sonunda konum hatası | `< 1e-6 r` | Geçti (çift duyarlık çözünürlüğünde ihmal edilebilir) |
| Elips, 100 tur sonunda konum hatası | `< 1e-6 r` | Geçti |
| Elips, 0,37 periyot sonra bağımsız klasik çözümle konum/hız | `< 1e-9` bağıl | Geçti |
| Hiperbol, ileri/geri ve uzun `dt` bağımsız çözümle | `< 1e-9` bağıl | Geçti |
| Parabol, Barker zamanı ve geri dönüş | `< 1e-9` bağıl / `< 1e-6 r` | Geçti |
| Zaman tersinirliği (elips 12,345 tur; hiperbol; parabol) | `< 1e-6 r` | Geçti |
| Olay öncesi otomatik yavaşlama | Efektif warp `1.000×`, olaydan önce | Geçti (hem kıyı hem canlı mod) |
| Olay anına tam ulaşma ve aşan sürenin telafisi | `t = t_olay`, `pending = 400 s`, sonraki çağrı `dt=0` ile tüketim | Geçti |
| Aynı olay 100.000× ve 1.000.000× kıyı hızlarında | Zaman ve konum farkı `< 1e-6` bağıl | Geçti |
| 20 gemi, `1.000.000×`, 120 kare | Ortalama ve azami kare `< 16 ms` | Ortalama **~1,3 ms**, azami **~2–4 ms** |
| 20 gemi son durumu, tek seferlik Kepler yayılımıyla | `< 1e-6` bağıl | Geçti |

### 3.3 Görsel doğrulama

`.\scripts\capture.ps1` (5,7 sn) iki ekran görüntüsü üretti:

- **`phase-04-coast-high-warp.png`** — Kepler Kıyı Laboratuvarı, `T+ 25:00:00`
  (90.000 s), `1.000.000×`, mod satırı `Kepler kıyısı · analitik yayılım`,
  olay satırı `Sonraki olay: Kıyı Sondası · Apoapsis · 32:27:28`, tam elips
  tahmini yörünge, periapsisten apoapsise doğru amber iz ve dolu Yörünge/Sistem
  panelleri.
- **`phase-04-auto-slow.png`** — Aynı koşunun devamı, `T+ 57:19:08`
  (206.348 s): apoapsise 8 dk 20 sn kala otomatik yavaşlama etkin; büyük
  gösterge `1.000×`, mod satırı `Otomatik yavaşlama`, olay satırı amber ve
  `00:08:20` geri sayımı; iz neredeyse apoapsise ulaşmış.

### 3.4 Duman testleri

- Ana sahne (`boot → nbody_lab`): çıkış 0.
- `kepler_coast_lab.tscn`: çıkış 0.
- `gravity_lab.tscn` (Aşama 1): çıkış 0.

## 4. Karşılaşılan Sorunlar ve Çözümler

1. **Evrensel Kepler testinde parabol yardımcı hatası.** Testin bağımsız durum
   üreticisi hiperbolik dalda `p = R_p(e²−1)` kullanıyordu; `e=1` parabolde
   `p=0` olup beklenen durum sonsuza gitti. Test yardımcısı parabol için
   `p = 2R_p` kullanacak şekilde düzeltildi; üretim kodu doğru çalışıyordu.
   Ayrıca Stumpff serisi karşılaştırmasında `z=1e-6` için beklenen doğrusal
   yaklaşımla fark `O(z²) ≈ 1,4×10⁻¹⁵` olduğundan tolerans `1e-14`'e çekildi.
2. **GDScript tür çıkarımı ve `autofree`.** `var host := autofree(...)` ifadesi
   Variant döndürdüğü için tür çıkarımı yapılamadı; testlerde açık
   `var host: SimulationHost = ...` kullanıldı. `ScenarioLoader`'da
   `_read_required_number` sonucu `Variant` olduğundan `var eccentricity: Variant`
   yazıldı (yeni Godot sürümü bu uyarıyı hata sayıyor).
3. **Yeni warp girdi eylemleri eksikti.** `sim_warp_6` ve `sim_warp_7`
   `project.godot`'a eklenmeyince `GravityLab._input` her girdi olayında
   `InputMap` hatası üretti ve sahne testleri beklenmedik motor hatasıyla
   kırıldı. Eylemler eklendi; artık `6` ve `7` tuşları çalışıyor.
4. **Apoapsis yarıçapı formülü.** `VesselOrbitDefinition.characteristic_orbit_radius_m`
   ilk sürümde elips için `r_p(1+e)` döndürüyordu (76.800 km); doğrusu
   `r_p(1+e)/(1−e) = 192.000 km`'dir. Testler bu hatayı anında yakaladı;
   kamera sığdırma ve doğrulama testleri düzeltildi.
5. **HUD rayı `1.000.000×` yazısında taştı.** 34–40 px warp değeri + yanındaki
   açıklama 269 px içeriğe sığmayınca ray 328 px'e genişledi; sağa yaslı Yörünge
   ve Sistem değerleri ekran dışında kaldı. Çözüm: warp değeri 32 px (192 px
   genişlik), yanında yalnızca kısa `zaman hızı` açıklaması; mod/otomatik
   yavaşlama bilgisi tam genişlikte ayrı satıra taşındı. Ray yeniden
   `316 × 704 px` oldu ve ekran görüntüsüyle doğrulandı. Yine görsel QA sayesinde
   yakalanan bir düzen hatası.
6. **Yavaşlama sınırında kalan süre.** İlk kez yüksek warp'tan otomatik
   yavaşlama penceresine girerken kare sınırına kırpılıyor; kalan süre bilinçli
   olarak düşürülüyor (efektif warp o noktada değişiyor). Olay anını aşan süre
   ise kaybolmuyor, `pending_coast_time_s` olarak saklanıp sonraki karede
   tüketiliyor. `dt=0` ile yapılan testte 400 s'lik artığın sonraki çağrıda
   tamamen tüketildiği doğrulandı. Aksi hâlde 1.000.000× hızda 10.000 s'lik bir
   artık, 1.000× yavaşlamada 10 saniye gerçek zaman kaybı yaratırdı.
7. **Canlı N-cisim ile kıyı modu dengesi.** Aşama 2'nin Dünya–Ay gelgit
   pertürbasyonunu ve ≤10.000× canlı deneyimini korumak için düşük kademeler
   sabit adımlı N-cisim olarak bırakıldı; `100.000×` ve üzeri Kepler kıyısı
   kullanır. Sabit adım ileride itki/aktif kuvvet anlarında da kullanılacak;
   kıyı modu ise uzun itkisiz yaylar içindir. Bu hibrit tasarım ve on-rails
   yaklaşımı `docs/architecture.md`'de açıkça belgelenmiştir.

## 5. Bu Aşamada Kullanılan Programlama ve Fizik Kavramları

- **Evrensel değişkenli Kepler denklemi:** `χ` (evrensel anomali) için
  `√μ·Δt = σ₀χ²C(z) + (1−αr₀)χ³S(z) + r₀χ`, `z=αχ²`, `α=1/a`.
  `e=1` (parabol) veya `a→∞` durumunda tekillik yoktur; Newton iterasyonu
  `F/dF` ile `χ`'yi bulur. Türev, mevcut yarıçaptır (`dF/dχ = r`).
- **Stumpff fonksiyonları:** `C(z)` ve `S(z)`, `sin/cos` ile `sinh/cosh`
  arasındaki geçişi pürüzsüzleştirir. `z≈0`'da Taylor serisi, dışında kapalı
  form kullanılır. Seri–kapalı form sürekliliği test edildi.
- **Lagrange `f` ve `g` fonksiyonları:** Çözülen `χ`'den yeni konum ve hız
  `r = f r₀ + g v₀`, `v = ḟ r₀ + ġ v₀` ile kurulur. `Δt` işareti değişince
  `χ` işareti değişir; yöntem zaman tersinirdir.
- **Bağımsız doğrulama:** Testlerde elips için klasik eksantrik anomali
  çözücüsü, hiperbol için hiperbolik Kepler denklemi, parabol için Barker
  denklemi kullanıldı. Üretim koduyla aynı yöntemi kullanan bir test kendi
  hatasını gizleyebilir; bu yüzden referanslar ayrı türetildi.
- **Analitik kıyı yayılımı:** Tek/iki gövde problemleri kapalı biçimde
  çözülebilir. İki dinamik gövdede bağıl hareket `μ=G(m₁+m₂)` ile yayılır,
  kütle merkezi düzgün hareket eder. Gemiler birincil gövdeye göre osculating
  koniğinde taşınır; çok gövdeli pertürbasyon kıyı modunda ihmal edilir
  (on-rails yaklaşımı; Aşama 7'de SOI/yama konikler).
- **Atomik yayılım ve önbellek tazeliği:** `advance()` tüm yeni durumları
  hesaplamadan simülasyona yazmaz; herhangi bir gemi başarısız olursa hiçbir şey
  değişmez. Analitik sıçramadan sonra ivme önbellekleri tazelenir; yoksa canlı
  Velocity Verlet'e dönüldüğünde ilk adım eski ivmeyi kullanırdı.
- **Olay zamanı çözümü:** Elips üzerinde apsis ve yarıçap geçişi zamanları
  ortalama anomali `M = E − e sinE` üzerinden analitik bulunur. Odak-dışı
  noktalarda `r(ν) = R` denklemi `cosν = (p/R − 1)/e` ile çözülür; giriş
  (`ν = 2π − acos(...)`) ve çıkış (`ν = acos(...)`) ayrılır. Zaman hızından
  bağımsızlık buradan gelir.
- **Olay güdümlü simülasyon ve otomatik yavaşlama:** Gelecek olay önceden
  bilinir. `1.000×` güvenli warp, 600 s ön uyarı penceresi ve 300 s bekleme
  penceresiyle hız düşürülür. Yüksek hızlı sıçrama yavaşlama sınırına kırpılır;
  olaya ulaşan yayılım tam olay zamanında durur. Olayı aşan süre kaybolmaz,
  bir sonraki karede telafi edilir. Bu, "olayı atlamayan" deterministik bir
  zaman hızı denetleyicisidir.
- **Efektif ve istenen warp ayrımı:** Kullanıcı `1.000.000×` ister; sistem olay
  yakınında `1.000×` uygular. HUD büyük göstergede efektif hızı, mod satırında
  nedenini gösterir. İstenen hız `warp_multiplier` olarak korunur; bekleme
  bitince otomatik olarak geri döner.
- **Tür güvenliği ve test altyapısı:** GUT'un sessizce atladığı testleri
  engelleyen sıkı betik bu aşamada da iki gerçek sorunu (eksik InputMap eylemi,
  tür çıkarımı) yakaladı. `_read_required_number` gibi `Variant` dönen
  yardımcılarda açık tür belirtmek gerekir.
- **Performans bütçesi:** 20 geminin her biri için kare başına bir Kepler
  yayılımı + ivme tazeleme + olay taraması yapılır. Ölçülen ortalama ~1,3 ms,
  azami ~2–4 ms; 16 ms bütçesinin çok altında. Ölçüm `Time.get_ticks_usec()` ile
  test içinde yapılır ve test başarısız olursa regresyon yakalanır.
- **Arayüz genişlik bütçesi:** Büyük sayı + yan açıklama dar rayı taşırabilir.
  Çözüm, hiyerarşiyi yeniden kurmak (değer 32 px, mod ayrı satır) ve ekran
  görüntüsüyle doğrulamaktı. Otomatik testler yalnızca yükseklik sınırını
  (`≤720 px`) korur; genişlik taşması görsel incelemeyle yakalandı.

## 6. Kendini Kontrol Et

1. Evrensel Kepler denkleminde `α = 0` (parabol) olduğunda hangi terimler kalır?
   Neden bu formülasyon `a = ∞` tekilliğini ortadan kaldırır?
2. Stumpff fonksiyonları neden `z=0` yakınında seri, uzakta kapalı formla
   hesaplanır?
3. `KeplerPropagator.propagate` ile `Δt` ve `−Δt` arka arkaya çağrıldığında
   neden başlangıç durumuna döneriz? Bu, hangi fiziksel simetriyi test eder?
4. İki dinamik gövde için `μ = G(m₁+m₂)` kullanılırken gemi için neden yalnızca
   `μ = G·M_birincil` kullanılıyor?
5. Kepler kıyısı modunda Dünya–Ay'daki uydu neden artık Ay'ın gelgit
   pertürbasyonunu hissetmez? Bu hangi aşamada düzeltilecek?
6. Otomatik yavaşlama olmasaydı `1.000.000×` hızda bir karede 16.667 s
   ilerleyen sistem, 206.850 s'deki apoapsisi nasıl atlayabilirdi? Kırpma ve
   artık telafisi bunu nasıl engelliyor?
7. Olay anında biriken `pending_coast_time_s` neden hemen aynı karede
   tüketilmiyor? Hemen tüketilseydi "olayı geçmeme" garantisi nasıl zarar
   görürdü?
8. 20 gemi `1.000.000×` hızda neden sabit adımla değil de Kepler yayılımıyla
   ilerletiliyor? Sabit adımla saniyede kaç adım gerekirdi?

## 7. Sonraki Aşama

Sıradaki aşama **Aşama 5 — Deterministik Çekirdek, Kayıt ve Yükleme**:
sürümlü anlık görüntü, sağlama toplamı, kaydet/yükle, tohumlanmış RNG akışları
ve komut günlüğüyle deterministik yeniden oynatma. Kullanıcı yeni aşamalara
onay beklemeden geçme yetkisi verdi (26 Aralık 2026); yalnızca gerçekten
kullanıcı tercihi gereken kararlarda danışılacak. Zorluk hedefi için
`docs/difficulty.md` ve `ROADMAP.md` "Zorluk ve Erişilebilirlik Hedefi"
bölümüne bakın.
