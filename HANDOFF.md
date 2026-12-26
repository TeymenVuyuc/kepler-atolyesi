# Kepler Atölyesi — Devir Teslim (Handoff) Rehberi

**Son güncelleme:** 26 Aralık 2026  
**Devreden:** Önceki geliştirici AI oturumu (DeepSeek V4.1 Flash)  
**Devralan:** Projeyi sürdürecek geliştirici veya AI  
**Çalışma adı:** Kepler Atölyesi  
**Dal:** `main`  
**Durum özeti:** Aşama 1–4 tamamlandı ve doğrulandı. **Aşama 5 kısmi
ilerliyor:** kayıt/yükleme çekirdeği, RNG akışları ve komut günlüğü yazıldı,
testleri yeşil; host entegrasyonu, arayüz kararı, kapanış raporu ve temiz klon
doğrulaması kaldı. Aşama 5 henüz kapanmadı.

> **İlk 10 dakikada oku:** Bu dosya → [`ROADMAP.md`](ROADMAP.md) (Aşama 5 ve
> sonrası) → [`docs/phases/phase-05.md`](docs/phases/phase-05.md) →
> [`docs/architecture.md`](docs/architecture.md) (özellikle 4.10 ve 4.13) →
> `git log --oneline -8` → `.\scripts\test.ps1`.

---

## 1. Proje Nedir?

Kepler Atölyesi, Godot 4.8 + GDScript ile geliştirilen, **gerçekçi fizik
tabanlı 2B uzay ve roket mühendisliği simülasyonudur**. Hedef, Spaceflight
Simulator (SFS) seviyesinde erişilebilir bir oynanış ("öğrenmesi kolay,
ustalaşması zor") sunarken fiziği sulandırmamaktır.

Temel ilkeler:

- **Simülasyon öncelikli, katmanlı mimari:** `src/core/` motordan bağımsız saf
  GDScript; `src/app/` Godot yaşam döngüsü; `src/view/` + `src/ui/` yalnızca
  okur ve çizer.
- **Çift duyarlıklı `Vec2d`** ve SI birimleri (m, kg, s, N, J). `Vector2`
  yalnızca ekran sınırında kullanılır.
- **Deterministik sabit adım:** `dt = 1 s`, Velocity Verlet; zaman hızı adım
  boyutunu değiştirmez. ≤10.000× canlı N-cisim, ≥100.000× analitik Kepler
  kıyısı (≤2 büyük gövde).
- **Test önce yazılır (TDD):** Kırmızı → yeşil → temizle. Her aşama test,
  rapor, ekran görüntüsü/ölçüm ve öğretici özetle kapanır.
- **Veri odaklı içerik:** Senaryolar `data/scenarios/*.json`; doğrulama dış
  veri sınırında yapılır; sessiz varsayılan yerine açık hata kodları.
- **Özgünlük:** Dünya, Ay, gemi, yıldızlar ve çizgiler prosedürel çizilir;
  harici oyun varlığı kullanılmaz. Üçüncü taraf lisansları:
  [`docs/THIRD_PARTY.md`](docs/THIRD_PARTY.md).

**Kullanıcı tercihleri (korunmalı):**

- Kullanıcıya görünen metinler, belgeler ve öğretici özetler **Türkçe**;
  kod tanımlayıcıları **İngilizce**.
- Çalışma adı **Kepler Atölyesi**.
- Kullanıcı (26 Aralık 2026) rutin aşama geçişlerinde onay beklenmemesini
  yetkilendirdi; yalnızca kullanıcının tercihini gerektiren kararlarda (proje
  lisansı, dünya ölçeği, kayıt arayüzü kapsamı, ses/müzik yönü vb.) danışılır.
- Zorluk hedefi SFS seviyesi; Normal/Zor/Gerçekçi ön ayarları ve dünya ölçeği
  kararı Aşama 28/40'a bırakıldı — bu karar kullanıcıya sorulmalıdır.
  Ayrıntı: [`docs/difficulty.md`](docs/difficulty.md).

---

## 2. Güncel Durum Tablosu

| Aşama | Durum | Özet |
|---|---|---|
| 1 — Temel Kurulum ve Yerçekimi Laboratuvarı | `[x]` | `Vec2d`, Velocity Verlet, sabit adım, dünya sabit laboratuvar, HUD, kamera, JSON senaryo |
| 2 — N-Cisim ve Referans Çerçeveleri | `[x]` | Karşılıklı çekim, Dünya–Ay laboratuvarı, kütle merkezi/Dünya/Ay çerçeveleri, korunum teşhisleri |
| 3 — Yörünge Elemanları ve Konik Tahmini | `[x]` | Osculating elemanlar, sınıflandırma, vis-viva, konik örnekleme, Yörünge paneli ve harita tahmini |
| 4 — Zaman Hızlandırma ve Analitik Yörünge Yayılımı | `[x]` | 7 warp kademesi, evrensel Kepler yayılımı, kıyı modu, olay zamanlayıcı, otomatik yavaşlama, artık telafisi |
| 5 — Deterministik Çekirdek, Kayıt ve Yükleme | `[~]` kısmi | **Tamam:** `BitCodec`, `SimulationSnapshot`, `SimulationStore`, `RngStreams`, `SimulationCommand`, `CommandLog` + testler. **Kalan:** host snapshot, host/oynanış entegrasyonu, arayüz kararı, rapor kapanışı, temiz klon |
| 6 — 2B Harita, Kamera ve Uzaklık Ölçeği | `[ ]` | Sıradaki tam aşama |
| 7–50 | `[ ]` | `ROADMAP.md` içinde ayrıntılı |

**Test durumu (son doğrulama):** `26` test dosyası, `177` test, `3175`
doğrulama, tümü geçti; `scripts/test.ps1` çıkış kodu `0`; atlanmış test dosyası
veya GUT uyarısı yok. Aşama 4 sonu: 23 dosya / 164 test / 2991 doğrulama.
Aşama 5 kısmi eklemeleri: +3 dosya, +13 test, +184 doğrulama.

**Git durumu:** `main` dalı; Aşama 4 sonu commit'i `4aafedb`; Aşama 5 çekirdek
kod/testleri ve bu devir belgeleri ayrı commit'lerde. Çalışma ağacı temiz
olmalıdır (`git status --short` boş). Uzak depo ve yayın durumu için bölüm 10'a
bakın.

---

## 3. Hemen Yapılacaklar (Sıradaki AI İçin Öncelikli Sıra)

### Adım 0 — Ortamı ve durumu doğrula

```powershell
git status --short
git log --oneline -8
.\scripts\test.ps1
```

Beklenen: temiz ağaç, son commit'lerde Aşama 5 çekirdeği ve devir belgeleri,
26/177/3175 yeşil. Test sayısı düşerse veya "Ignoring script" / "[GUT WARNING]"
görürsen yeşil sayma; `scripts/test.ps1` bunları zaten hata sayar.

### Adım 1 — Aşama 5'i kapat: Host anlık görüntüsü ve kaydet/yükle API'si

**Neden gerekli?** `SimulationSnapshot` yalnızca `Simulation` çekirdeğini
kaydeder. `SimulationHost` üzerindeki şu durumlar kaybolur:

- `warp_multiplier`, `paused`, `auto_step_enabled`
- `total_steps_run`, `total_coast_time_s`, `steps_last_advance`,
  `coast_time_last_advance_s`
- `pending_coast_time_s()` (olayı aşan ve sonraki karede tüketilecek süre)
- `_hold_until_sim_s` (olay sonrası otomatik yavaşlama bekleme penceresi;
  `-INF` ise yok)
- `accumulator.pending_time_s()` (canlı modda tam adıma dönüşmemiş artık)
- `_last_event` (HUD/geri bildirim için son olay)
- `_next_event` (simülasyon + senaryo `watch_events`'inden türetilebilir;
  yüklemeden sonra `_refresh_next_event()` ile yeniden hesaplanmalı)
- `_scenario` kimliği (`scenario_id`) ve senaryo uyumu (`fixed_dt_s`)

**Önerilen tasarım (uygulanmadı, karar devralana ait):**

1. `src/app/` içinde `HostSnapshot` (veya `SimulationHostSnapshot`) sınıfı:
   - içinde `SimulationSnapshot` + yukarıdaki host alanları;
   - `schema_version = 1` payload; `to_payload()` / `from_payload()`;
   - float/int64 alanları `BitCodec` ile hex kodla;
   - `_last_event` için `kind`, `event_id`, `label`, `vessel_id`, `body_id`,
     `time_s`, `radius_m`, `direction` alanlarını sakla (veya `CoastEvent`'e
     `to_dict/from_dict` ekle);
   - `hold_until_sim_s` yoksa `null`, varsa sonlu hex float; doğrula.
2. Zarf için mevcut `SimulationStore` desenini tekrar kullan: `format =
   "kepler_host_snapshot"`, `schema_version = 1`, `checksum_sha256`,
   `payload_json`. İstersen `SimulationStore` içindeki zarf kodunu ortak bir
   yardımcıya çıkarıp iki store'un aynı doğrulama hatalarını (`invalid_json`,
   `invalid_envelope`, `unsupported_version`, `checksum_mismatch`,
   `invalid_payload`, `file_not_found`, `file_read_error`) kullanmasını sağla.
   Mevcut `SimulationStore` hata kodlarını değiştirme.
3. `SimulationHost` API'si (isimler öneri):
   - `capture_snapshot() -> HostSnapshot`
   - `restore_snapshot(snapshot: HostSnapshot) -> HostLoadResult` (veya mevcut
     bir sonuç tipi): senaryo yoksa / kimlik uyuşmazsa / `fixed_dt_s`
     uyuşmazsa / geçersiz snapshot ise açık `error_code` döndür; hiçbir şeyi
     yarım değiştirme (atomik).
   - `save_snapshot(path: String) -> bool`
   - `load_snapshot(path: String) -> HostLoadResult`: dosyayı doğrula, senaryo
     uyumunu kontrol et, uygula.
   - Geri yüklemede `simulation = snapshot.simulation.restore()`,
     `accumulator = FixedStepAccumulator.new(fixed_dt, MAX_STEPS_PER_ADVANCE)`
     ve accumulator artığını geri yaz (ör. `set_pending_time_s` / `restore`
     yardımcı metodu). `_hold_until_sim_s`, `_pending_coast_time_s`,
     `_last_event`, `warp_multiplier`, `paused`, `auto_step_enabled`, toplam
     sayaçlar geri yüklenir; `_refresh_next_event()` çağrılır.
   - **Sinyaller:** Yüklemeden sonra dinleyicileri senkronlamak için
     `simulation_reset.emit(simulation)`, `warp_changed.emit(warp_multiplier)`
     ve `pause_changed.emit(paused)` yayınla. `GravityLab._on_simulation_reset`
     şu an `_update_time_hud()` çağırmıyor; HUD'un yükleme sonrası doğru
     görünmesi için `_on_simulation_reset` içinde `_update_time_hud()` ve
     `hud.set_paused(host.paused)` çağrılarını da kontrol et.
   - `reset_scenario()` davranışını bozma; mevcut `test_simulation_host.gd`
     ve `test_analytic_coast_host.gd` yeşil kalmalı.
4. `RngStreams` entegrasyonu: şu an host'ta RNG yok. Ya host snapshot'ına
   isteğe bağlı bir `rng_streams` alanı ekleyip `SimulationHost`'a bir
   `rng_streams` sahibi kazandır (dikkat: `from_snapshot` şu an geçersiz
   girdide sessiz) ya da RNG'nin oynanışa bağlanmasını ilgili aşamaya (ör.
   sözleşmeler Aşama 37) bırakıp bunu raporda açıkça yaz. İki durumda da
   `SimulationSnapshot`'ı RNG ile kirletme; ayrı tut.
5. **Testler (entegrasyon):**
   - Canlı + kıyı + olay öncesi/sonrası durumlarda host snapshot gidiş-dönüşü
     ve devam eden aynı gerçek zamanlı kare dizisinin bit düzeyinde aynı
     sonucu vermesi (özellikle `pending_coast_time_s > 0` ve bekleme penceresi
     aktifken).
   - `accumulator.pending_time_s() > 0` iken yükleme sonrası ilk adımların
     orijinalle aynı olması.
   - Bilinmeyen senaryo kimliği, farklı `fixed_dt_s`, bozuk/eksik alan,
     bilinmeyen sürüm, sağlama toplamı uyuşmazlığı → açık hata kodu ve canlı
     host durumunun değişmemesi.
   - Yükleme sonrası `next_event()` ve `last_event()` tutarlılığı; sinyal
     yayını; `GravityLab` sahnesinde HUD/harita senkronu (isteğe bağlı
     entegrasyon testi).

### Adım 2 — Komut günlüğü ve doğrulama boşlukları

- `CommandLog` şu an yalnızca `advance_steps` ve `advance_coast` komutlarını
  tanır. Oynanışta hangi eylemlerin (host üzerinden ilerletme, gerekirse
  warp/duraklatma) günlüğe yazılacağını tasarla; en azından deterministik
  ilerletmeleri komut olarak kaydedip yeniden oynatabilen bir host API'si
  (ör. `step_host_commands` veya `ReplayRunner`) ekle. Gelecekteki itki,
  kademe, manevra komutları için genişletilebilir bir `kind` alanı zaten var.
- Günlük için sağlama toplamı/zarf gerekip gerekmediğine karar ver; gerekiyorsa
  `SimulationStore` ile ortak zarf yardımcısını kullan.
- `SimulationSnapshot.from_payload`: gemi `primary_body_id` değeri boş değilse
  bir gövde kimliğine işaret ettiğini doğrula (şu an eksik). Boş `primary_body_id`
  geçerli mi? Mevcut senaryolarda her gemi bir gövdeye bağlı; kararını testle
  sabitle.
- `RngStreams.from_snapshot`: bozuk/eksik akış girdileri için sessiz düşüş
  yerine açık sonuç tipi döndürmeyi değerlendir (mevcut testleri kırma).
- `SimulationSnapshot.restore()` doğrudan elle kurulmuş bir snapshot'ta
  doğrulama yapmaz; dosya yolu `from_payload`'dan geçtiği için güvenlidir.
  Programatik kullanımda `capture()` çıktısı beklenir.

### Adım 3 — Aşama 5 kapanışı

- Testler yeşilse ve yeni davranışlar kapsandıysa:
  - `ROADMAP.md`: Aşama 5 başlığını `[x]` yap; kısmi notu tamamlanma notuyla
    değiştir; ilerleme tablosunu güncelle; "Sonraki aşama: Aşama 6" yaz.
  - `docs/phases/phase-05.md`: durumu "Tamamlandı" yap; kalan işleri
    tamamlananlarla değiştir; test kanıtlarını ve öğrenilenleri ekle.
  - `docs/architecture.md`: 4.13'teki kısmi uyarıları kaldır, sınırları
    güncelle, test sayılarını güncelle.
  - `README.md`, `docs/LEARNING_LOG.md`, gerekirse `HANDOFF.md`.
  - `scripts/test.ps1` çalıştır, çıktıyı kaydet.
  - **Temiz klon doğrulaması:** Projeyi geçici bir klasöre klonla (`.godot`
    olmadan), içinde `scripts/test.ps1` koş; aynı sayıları ve çıkış kodu 0'ı
    gör. Klonu sil.
  - Anlamlı commit'ler at (`feat: ...`, `docs: ...`); çalışma ağacını temiz
    bırak.
- Arayüz (kaydet/yükle kısayolu/menüsü) yapıp yapmamaya karar ver. Roadmap
  Aşama 5'te zorunlu değil; kullanıcıya sorulabilir veya Aşama 45'e
  bırakıldığı açıkça yazılabilir.

### Adım 4 — Aşama 6'ya geç (ve sonrası)

Aşama 5 kapanınca sıradaki tam aşama **Aşama 6 — 2B Harita, Kamera ve Uzaklık
Ölçeği**. Ayrıntılar `ROADMAP.md` içindedir. Kısa özet:

- 1 m'den 100 AU'ya kesintisiz yakınlaşan yumuşak kamera; odak ve ön ayarlar.
- Gök cismi/gemi seçme (picking), bilgi kartı, 1-2-5 adımlı ölçek çubuğu.
- Kare hızından bağımsız yumuşatma; girdi eylemleriyle uyum.
- Kabul: 1 m ve 1 AU'da ekran↔dünya gidiş-dönüşü piksel hassasiyetinde;
  imleç altındaki nokta yakınlaştırmada `< 0,5 px` kayma; 12 px seçim
  yarıçapıyla doğru seçim; 30/60/144 fps'te aynı sürede aynı kamera konumu;
  harita çizimi 60 fps bütçesinde.

Sonraki kilometre taşları:

- **Aşama 7:** SOI ve yama konikler; `KeplerCoastPropagator`'un ≤2 gövde
  sınırını ve on-rails gemileri baskın gövde/SOI geçişleriyle genelleştir.
  `CoastEventScheduler`'ın `RADIUS_CROSSING` kancası hazır.
- **Aşama 8:** Manevra düğümleri, çoklu düğüm, Δv bileşenleri, önizleme,
  yanma süresi; `OrbitalMechanics.elements_from_state` ve `vis_viva_speed`
  yeniden kullanılabilir.
- **Aşama 9–13:** Parça kataloğu, montaj editörü, kütle merkezi/atalet,
  kademeler. **Aşama 14–18:** Motorlar, yönelim/RCS/SAS, aerodinamik, yeniden
  giriş. **Aşama 19–27:** Yüzey/dönme/atmosfer, fırlatma alanları, iniş,
  uçuş HUD'u, yükseliş otopilotu, manevra arayüzü, kenetlenme, mürettebat.
  **Aşama 28–35:** Güneş sistemi, yerçekimi yardımı, transfer pencereleri,
  derin uzay, iletişim, bilim, ISRU, istasyonlar. **Aşama 36–43:** Kariyer,
  sözleşmeler, teknoloji, arıza, zorluk, başarımlar, arşiv, eğitimler.
  **Aşama 44–50:** Birleşik zaman, kayıt 2.0, performans, modlama, sanat/
  erişilebilirlik, ses, sürüm adayı.
- Kullanıcının "Roket üretip manevra yapıp Dünya'dan atmosferden
  çıkabilecek miyiz?" sorusu daha önce yanıtlandı: Evet, planlanan yol
  Aşama 8–25'tir (manevra planlayıcı 8, parçalar/editör 9–13, motorlar 14–15,
  yönelim 16, aero/yeniden giriş 17–18, yüzey/fırlatma/iniş 19–21, yükseliş
  otopilotu 24, yanma yürütme 25). Bu cevabı tekrar vermeye gerek yok.

---

## 4. Şu An Çalışan Özellikler ve Sahneler

### Sahne Akışı

- `scenes/boot.tscn` → ana giriş → `nbody_lab.tscn` (Dünya–Ay N-Cisim
  Laboratuvarı, Aşama 2+).
- `scenes/gravity_lab.tscn` → Aşama 1 sabit Dünya laboratuvarı.
- `scenes/kepler_coast_lab.tscn` → Aşama 4 Kepler Kıyı Laboratuvarı (eliptik
  yörünge, izleme olayı, otomatik yavaşlama).
- Tüm sahneler aynı `GravityLab` koordinatörünü ve `GravityLabHud`'u kullanır;
  fark `scenario_path` ve senaryo JSON'udur.

### Kontroller

| Girdi | Eylem |
|---|---|
| `Boşluk` | Duraklat / devam et (`sim_toggle_pause`) |
| `1`–`7` | Warp: `1×, 10×, 100×, 1.000×, 10.000×, 100.000×, 1.000.000×` |
| `T` | Görünüm çerçevesi: kütle merkezi → Dünya → Ay |
| Tekerlek | Harita alanında imlecin altına yakınlaştır |
| Sağ/orta tık sürükle | Haritayı kaydır |
| `F` | Kamerayı geçerli çerçeveye sığdır |
| `R` | Senaryoyu ve görünüm çerçevesini sıfırla |

### Aşama 4'ün Kritik Davranışları (kırılmaması gerekenler)

- `WARP_LEVELS = [1, 10, 100, 1000, 10000, 100000, 1000000]`.
- `SimulationHost.ANALYTIC_COAST_MIN_WARP_INDEX = 5`,
  `LIVE_WARP_MAX_INDEX = 4`, `MAX_STEPS_PER_ADVANCE = 5000`.
- `AUTO_SLOW_WARP_MULTIPLIER = 1000.0`, `EVENT_SLOW_LEAD_SIM_S = 600.0`,
  `EVENT_SLOW_HOLD_SIM_S = 300.0`, `TIME_EPSILON = 1e-9`.
- Kıyı modu yalnızca `KeplerCoastPropagator.supports(simulation)` (≤2 büyük
  gövde) iken devreye girer. Gemi yörüngeleri birincil gövdeye göre on-rails
  yayılır; iki gövde dinamikken üçüncü gövde pertürbasyonu ihmal edilir. Bu
  bilinçli bir yaklaşımdır, Aşama 7'de genelleştirilecek.
- Yüksek hızdan yavaşlama penceresine ilk girişte sıçrama `t_olay − 600 s`
  sınırına kırpılır ve kalan süre düşürülür. Yavaşlama aktifken olay anına
  kadar gidilir, aşan süre `pending_coast_time_s` olarak saklanır ve sonraki
  karede tüketilir. Olay sonrası 300 s bekleme uygulanır.
- Canlı modda olay, adımlar bittikten sonra `simulation.time_s` ile
  `_next_event.time_s` karşılaştırılarak tetiklenir; kare başına 5000 adım
  tavanı vardır. >2 gövde + yüksek warp isteği canlı moda düşer.
- Otomatik olaylar yalnızca bağlı eliptik yörüngelerde (`e ≥ 0.01` apsis;
  periapsis yüzeyin altındaysa yüzey teması); `RADIUS_CROSSING` izleme
  olayları Kepler Kıyı senaryosunda kullanılır.
- Ayrıntılı formüller ve veri akışı: `docs/architecture.md` §4.10.

### Sahnelerin HUD/ray bütçesi

- Pencere 1280×720; sağ telemetri rayı asgari `316 × 704 px` (320×720'ye
  sığar); warp değeri 32 px, yanında yalnızca "zaman hızı"; mod satırı tam
  genişlikte; sağ üstte olay geri sayımı.
- `test_nbody_lab_scene` içindeki ray yüksekliği testi ve ekran görüntüleri bu
  bütçeyi korur. HUD'a yeni satır eklerken testi ve 1280×720 görünümü
  doğrula. Otomatik satır kaydırma kullanılan etiketlerden kaçınılır.
- `docs/.gdignore` sayesinde `docs/screenshots/*.png` Godot tarafından içe
  aktarılmaz; belge görselleri için bu koruma korunmalıdır.

### Girdi Eylemleri (`project.godot`)

`sim_toggle_pause`, `sim_warp_1` … `sim_warp_7`, `sim_reset`, `camera_fit`,
`sim_cycle_frame`. Yeni kısayol eklerken `project.godot`'a eylem tanımı ekle;
sahne testlerinde `InputEventAction` kullanılıyor (mevcut testlere bak).

---

## 5. Mimari Özet ve Dosya Haritası

```text
src/core/                      Motor bağımsız; Node/CanvasItem/Input/Time kullanmaz
├─ math/          vec2d.gd, physical_constants.gd
├─ model/         celestial_body_state.gd, vessel_state.gd, frame_state.gd
├─ physics/       gravity_field.gd, velocity_verlet_integrator.gd
├─ frames/        reference_frames.gd
├─ orbital/       orbital_elements.gd, orbital_elements_result.gd,
│                 orbital_mechanics.gd, kepler_propagator.gd,
│                 kepler_propagation_result.gd, coast_event.gd,
│                 coast_event_scheduler.gd
├─ simulation/    simulation.gd, fixed_step_accumulator.gd,
│                 kepler_coast_propagator.gd
├─ persistence/   bit_codec.gd, simulation_snapshot.gd, simulation_store.gd,
│                 snapshot_load_result.gd                     # Aşama 5 kısmi
└─ determinism/   rng_streams.gd, simulation_command.gd, command_log.gd,
                  command_log_load_result.gd                  # Aşama 5 kısmi

src/app/                      Godot yaşam döngüsü ve köprü
├─ boot.gd                    boot.tscn → nbody_lab.tscn
├─ scenario_loader.gd, scenario_data.gd, scenario_load_result.gd,
│  vessel_orbit_definition.gd
├─ simulation_host.gd         accumulator, warp, kıyı modu, otomatik yavaşlama, olaylar
└─ gravity_lab.gd             sahne koordinatörü, girdi, HUD güncelleme

src/view/                     orbit_camera.gd, world_canvas.gd (yalnızca okur/çizer)
src/ui/                       gravity_lab_hud.gd, telemetry_format.gd, ui_tokens.gd

data/scenarios/
├─ gravity_lab.json           Aşama 1 sabit Dünya
├─ earth_moon_lab.json        Aşama 2+ Dünya–Ay
└─ kepler_coast_lab.json      Aşama 4 eliptik yörünge + olay

scenes/                       boot.tscn, gravity_lab.tscn, nbody_lab.tscn,
                              kepler_coast_lab.tscn
tests/unit/                   hızlı, izole birim testleri
tests/integration/            host, sahne, yörünge, N-cisim, yeniden oynatma
scripts/                      test.ps1, run.ps1, capture.ps1
tools/                        capture_screenshot.gd
addons/gut/                   GUT 9.7.1 (MIT, vendored)
assets/fonts/                 Instrument Sans, IBM Plex Mono + OFL lisansları
docs/                         architecture.md, difficulty.md, phases/, screenshots/,
                              LEARNING_LOG.md, THIRD_PARTY.md, .gdignore
HANDOFF.md                    bu belge
ROADMAP.md                    50 aşamalık plan + ilerleme
```

**Bağımlılık kuralı:** `app → core`, `app → view/ui → core`; `core` hiçbir üst
katmanı tanımaz. Sunum katmanı simülasyon durumunu doğrudan değiştirmez.
Autoload/global servis yoktur; bağımlılıklar açıkça enjekte edilir.

**Aşama 5 çekirdek API'leri (mevcut):**

- `SimulationSnapshot.capture(simulation, scenario_id)`,
  `snapshot.restore()`, `snapshot.to_payload()`,
  `SimulationSnapshot.from_payload(payload) -> SnapshotLoadResult`,
  `snapshot.equals(other)`.
- `SimulationStore.encode(snapshot)`, `decode(text)`, `save_file(path, snap)`,
  `load_file(path)`.
- `RngStreams.new(master_seed)`, `stream(name)`, `snapshot()`,
  `RngStreams.from_snapshot(data)`.
- `SimulationCommand.advance_steps(n)`, `advance_coast(dt)`, `apply(...)`,
  `to_dict()`, `from_dict(data)`.
- `CommandLog.record_steps(n)`, `record_coast(dt)`, `apply_range(...)`,
  `to_json_text()`, `CommandLog.from_json_text(text)`.

**Aşama 5'in bilinen sınırları:** `docs/architecture.md` §8'in ilk yedi
maddesi ve `docs/phases/phase-05.md` §6.

---

## 6. Çalıştırma, Test ve Ekran Görüntüsü Komutları

### Ortam

- Windows + PowerShell; Godot **4.8.stable** (GL Compatibility, 1280×720).
- `scripts/*.ps1` Godot'u sırayla `GODOT_BIN` ortam değişkeninden, WinGet
  paket klasöründen (`%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine*`)
  ve `godot_console`/`godot` PATH komutlarından bulur. Godot'u farklı bir yere
  kurduysan `GODOT_BIN` ayarla.
- GUT 9.7.1 depoya dahildir. Git MinGit veya normal Git olabilir.
- PowerShell betik çalıştırma politikası engellerse:
  `powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\test.ps1`.
- Konsolda Türkçe karakterler bozuk görünebilir (kod sayfası); dosyalar
  UTF-8'dir. Dosyaları `Get-Content -Encoding UTF8` ile oku veya araçların
  `read`/`write` yeteneklerini kullan; `project.godot` gibi dosyaları console
  çıktısına göre yeniden yazma.

### Komutlar

```powershell
# Tüm testler (önce Godot --editor --quit ile sınıf önbelleğini/içe aktarmayı tazeler)
.\scripts\test.ps1

# Elle GUT (scripts/test.ps1'in sıkı denetimleri olmadan)
godot --headless --path . -s addons/gut/gut_cmdln.gd

# Oyunu çalıştır: ana sahne (Dünya–Ay)
.\scripts\run.ps1
.\scripts\run.ps1 res://scenes/kepler_coast_lab.tscn
.\scripts\run.ps1 res://scenes/gravity_lab.tscn

# Editör
godot --path . --editor

# Aşama 4 ekran görüntüleri (varsayılan: kepler_coast_lab, iki görüntü, ~6 sn)
.\scripts\capture.ps1
```

Eski aşamaların ekran görüntüsü komutları README'de ayrıntılıdır; `capture.ps1`
varsayılanları Aşama 4'e ayarlıdır, eski aşamalar için `-SecondMode
fast-forward -SecondCycles ...` gibi açık argümanlar gerekir.

### Test Altyapısı Tuzakları

- **GUT parse hatası olan test dosyasını atlayıp yine de 0 dönebilir.**
  `scripts/test.ps1` çıktıda "All tests passed!" yoksa, "Ignoring script",
  "[GUT WARNING]" veya "Warnings 1+" varsa hata verir. Test sayısı beklenenden
  düşükse mutlaka nedenini ara.
- **Yeni `.gd` sınıfları:** Godot global `class_name` önbelleğini güncellemek
  için `scripts/test.ps1` başında `godot --headless --path . --editor --quit`
  çalışır. Yeni sınıf ekledikten sonra ilk testte parse hatası görürsen bu
  adımın çalıştığından emin ol. Yeni `.gd.uid` dosyaları Godot 4.8 tarafından
  üretilir; commit'e dahil et.
- **`autofree(...)` dönüş tipi:** `var host := autofree(SimulationHost.new())`
  GDScript'te tür çıkarımı hatası verir; `var host: SimulationHost =
  autofree(SimulationHost.new())` kullan.
- **`-0.0` sabit katlaması:** GDScript testte `-0.0` veya `-1.0 * 0.0` üretmeyi
  deneyince `+0.0` olabilir; negatif sıfırı `BitCodec.decode_float(
  "0000000000000080")` ile ham bit deseninden üret. `BitCodec.encode_float`
  gerçek `-0.0` bit desenini korur.
- **GDScript `String` değiştirilemez:** `s[i] = "x"` çalışmaz; `substr` ile
  yeni metin kur.
- **`scripts/test.ps1` çıktıyı yakalar:** PowerShell'de `*> dosya` kullanarak
  log almak yararlıdır; çıkış kodunu `$LASTEXITCODE` ile kontrol et.
- **`user://` dosyaları:** Snapshot dosya testi `user://` altında geçici dosya
  yazıp siler. Test sonrası artık dosya görürsen `ProjectSettings.
  globalize_path("user://...")` ile bak; kalıcı test artığı bırakma.

---

## 7. Aşama Kapanış Kapısı ve Çalışma Kuralları

Her aşama aşağıdaki kapıdan geçmeden kapanmaz (`ROADMAP.md`):

1. Tüm otomatik testler yeşil; `scripts/test.ps1` çıkış kodu 0.
2. Yeni davranışlar için birim + entegrasyon testleri var.
3. Oynanış/kabul senaryosu çalıştırıldı; ekran görüntüsü veya ölçüm raporu var.
4. Konsol hatasız; belgelenmiş uyarılar dışında uyarı yok.
5. `README.md`, `docs/architecture.md`, `docs/phases/phase-NN.md` güncel.
6. Kullanıcıya "ne yapıldı + hangi kavramlar kullanıldı" özeti anlatıldı
   (Türkçe).
7. Kullanıcı rutin geçişe izin verdi; tercih gerektiren kararlar danışıldı.

**Her aşamada beklenen teslim biçimi:**

- Çalışan kod + testler (kırmızı → yeşil kanıtı).
- `docs/phases/phase-NN.md`: amaç, teslimatlar, doğrulama kanıtı (test sayıları,
  ölçümler, ekran görüntüleri, duman testleri), karşılaşılan sorunlar/çözümler,
  öğrenilen kavramlar, kendini kontrol soruları, kalan işler.
- `ROADMAP.md`: ilgili aşama `[x]` + tamamlanma notu; ilerleme tablosu.
- `docs/architecture.md`: yeni bileşenler, veri akışı, ADR, sınırlar.
- `docs/LEARNING_LOG.md`: kavram tablosu ve kendini kontrol soruları.
- `README.md`: durum, özellikler, test sayıları, yapı, belge bağlantıları.
- Ekran görüntüsü/ölçüm kanıtı (`docs/screenshots/` veya test çıktısı).
- Anlamlı commit'ler; çalışma ağacı temiz; tercihen temiz klonda test.

**TDD yaklaşımı:** Yeni davranış için önce başarısız test yaz; testin doğru
sebepten kırmızı olduğunu gör; minimum kodla yeşile getir; gerekirse temizle.
Testler gerçek nesnelerle çalışır (sabit ivme testindeki küçük `GravityField`
alt sınıfı dışında mock yoktur).

---

## 8. Bilinen Tuzaklar, Sınırlar ve Dikkat Edilecekler

### Fizik / simülasyon

- Gemiler kütlesiz test parçacıklarıdır; gök cisimlerini çekmez, itki üretmez.
- Çerçeveler dönmeyen inertial çerçevelerdir; yüzey/dönme yoktur. Görünüm
  çerçevesi yalnızca sunum tercihidir, simülasyona yazılmaz.
- Kıyı modu ≤2 büyük gövdeyle sınırlıdır; gemi yörüngeleri on-rails'tır. >2
  gövdeli sistemlerde yüksek warp canlı moda düşer ve 5000 adım/kare tavanına
  takılır. Aşama 7'de SOI/yama koniklerle genelleştirilecek.
- `KeplerCoastPropagator` kıyı modunda gemi için üçüncü gövde pertürbasyonunu
  ihmal eder; canlı mod (≤10.000×) N-cisim pertürbasyonunu korur. Bu fark
  bilinçlidir ve testlerde belgelenmiştir.
- Otomatik apsis/yüzey ve yarıçap geçişi olayları şimdilik bağlı eliptik
  yörüngelerle sınırlıdır. Hiperbol/parabolde otomatik apsis olayı yoktur.
- Canlı modda bir karede birden fazla olayın üstünden geçilirse yalnızca en
  erken olay tetiklenir; otomatik yavaşlama normal kare hızlarında bunu önler.
- Yüzey teması olayı yalnızca otomatik yavaşlama/tetikleme kancasıdır; çarpışma
  ve iniş fiziği Aşama 21'de gelecek.
- Yörünge elemanları ve haritadaki camgöbeği konik **osculating** iki-cisim
  tahminidir; N-cisim pertürbasyonuyla hafifçe değişir (dairesel yörünge
  `Dış merkezlik: 0,000004` gibi görünebilir — bu hata değil, beklenen fiziktir).
- Radyal yörüngelerde konik eleman yoktur; HUD `Radyal` ve `—` gösterir.
- 18 px'den küçük tahmini konikler/gemi izleri sistem görünümünde çizilmez.
- Görünüm çerçevesi değişince yörünge izleri sıfırlanır; geçmiş çerçeveler
  arasında dönüştürülmez.
- Çarpışma/yüzey yoktur; cisimler birbirinin içinden geçebilir (Aşama 21).

### Kalıcılık / determinizm (Aşama 5 kısmi)

- Anlık görüntü yalnızca `Simulation` çekirdeğini kapsar; host durumu (warp,
  paused, olay bekleme, `pending_coast_time_s`, accumulator artığı, son olay)
  kaydedilmez. Kayıttan yükleyip devam etmek şimdilik host'u sıfırdan kurar.
- `SimulationSnapshot.from_payload` şu an `primary_body_id` referansını
  doğrulamaz; geminin birincil gövdesi olmayan bir kimlik gösterirse
  `GravityLab._find_primary_body` ilk gövdeye düşer. Kapatılacak boşluk.
- `RngStreams.from_snapshot` geçersiz/eksik girdide sessizce kısmi geri yükleme
  veya varsayılana düşer; host snapshot'ına bağlanmadan önce açık hata sonucu
  eklenmeli.
- `SimulationStore` sağlama toplamı bütünlük içindir; kriptografik imza değildir.
  Yükü değiştiren biri sağlama toplamını da güncelleyebilir.
- `CommandLog` yalnızca `advance_steps` ve `advance_coast` komutlarını tanır;
  zarf/sağlama toplamı yoktur; gerçek zamanlı kare akışına bağlı değildir.
- Bit düzeyinde yeniden oynatma aynı Godot sürümü ve platformda test edilmiştir;
  farklı platform/derleyici/sürümlerde kayan noktalı sonuçların bit eşitliği
  garanti edilmez. Gelecekte gerekirse determinizm sözleşmesi ve platform
  testleri Aşama 45'te ele alınmalıdır.
- Kayıt yükünde `bodies` boş olamaz, kimlikler benzersiz olmalı, tüm float'lar
  sonlu olmalı, `fixed_dt_s`/kütle/yarıçap pozitif olmalı, `step_count`
  negatif olmayan tam sayı (≤ 2⁵³−1) olmalı. Yeni alan eklerken
  `SimulationSnapshot.from_payload` doğrulamasını da güncelle ve
  `schema_version`'ı artırmayı düşün; eski kayıtların reddedilmesi beklenen
  davranıştır (`unsupported_version`).
- `SimulationSnapshot.capture` canlı simülasyonu değiştirmez; `restore()`
  ivme önbelleklerini ve başlangıç teşhislerini kayıttan geri yazar. Bu
  satırları kaldırma; aksi halde ilk canlı adım veya teşhisler kayabilir.
- `Simulation.refresh_accelerations()` kıyı yayılımından sonra çağrılır;
  `KeplerCoastPropagator.advance()` atomiktir (başarısızlıkta hiçbir şeyi
  değiştirmez).

### Görsel / UI / araçlar

- `GravityLabHud` kodla kurulur; 1280×720 ray bütçesine dikkat. Yeni satır
  eklerken `test_nbody_lab_scene` ray yüksekliği testini ve ekran görüntüsünü
  kontrol et. Metin taşması durumunda satır kaydırma yerine sıkıştırma/ayırma
  desenlerine bak (Aşama 4'te warp 32 px + ayrı mod satırı).
- `capture.ps1` varsayılanları Aşama 4'tür; `tools/capture_screenshot.gd`
  `auto-slow` modunu destekler. Görüntüleri `docs/screenshots/` altına yaz ve
  `docs/.gdignore` dosyasını koru.
- Sahnelerde `@onready` düğüm yolları `GravityLab`'a sabittir
  (`$SimulationHost`, `$WorldCanvas`, `$HudLayer`); yeni sahne kopyalarken
  düğüm adlarını koru.
- `project.godot` içinde `config/name` ve açıklama Türkçe karakter içerir;
  konsolda bozuk görünse de dosya UTF-8'dir. `read`/`write` araçlarıyla
  düzenle; terminal çıktısına göre kodlama düzeltmeye kalkma.

---

## 9. Açık Kararlar (Kullanıcıya Sorulması Gerekenler)

1. **Proje lisansı:** Depo public yayınlanıyor; proje kodu için henüz proje
   düzeyi lisans seçilmedi (üçüncü taraf lisansları `docs/THIRD_PARTY.md`'de).
   MIT / Apache-2.0 / GPL vb. tercih kullanıcıya ait; seçilene kadar "tüm
   hakları saklıdır" geçerlidir. README/HANDOFF'a lisans notu eklendi.
2. **Kayıt/yükleme arayüzü kapsamı:** Aşama 5'te kısayol/menü yapılacak mı,
   yoksa API + test yeterli mi? Hangi tuşlar, kaç yuva, dosya yolu/uzantısı?
3. **Dünya ölçeği ve zorluk ön ayarları (Aşama 28/40):** Normal için SFS
   benzeri 1:20 kompakt ölçek mi, laboratuvarlar gibi gerçek ölçek mi?
   `ROADMAP.md` bu kararı bilinçli olarak Aşama 28/40'a ve kullanıcıya bıraktı.
4. **Ses/müzik yönü (Aşama 49):** Özgün prosedürel ses mi, lisanslı varlıklar
   mı? Şimdilik ses yok.
5. **GitHub deposu:** Kullanıcı bu devirde "public repo olarak yayınla"
   talimatı verdi. Depo adı `kepler-atolyesi` önerilir; yayın durumu ve URL
   bölüm 10'dadır. Yayınlandıktan sonra fork/PR akışı için dal koruması ve
   lisans kararı kullanıcıya sorulabilir.

---

## 10. GitHub Yayını

- **Hedef:** Bu projeyi kullanıcının GitHub hesabında **public** depo olarak
  yayınlamak (talimat: 26 Aralık 2026).
- **Yerel git:** `main` dalı, yazar `KerimAlp <kerim@localhost>` (yerel repo
  kimliği). Uzak depo eklenmeden önce commit'lerin tamamlanması gerekir.
- **Kimlik doğrulama notu:** Bu oturumda GitHub'a oturum açmış bir tarayıcı,
  `gh` CLI veya kayıtlı GitHub kimlik bilgisi bulunamadı; yayın için
  kullanıcının GitHub hesabıyla kimlik doğrulaması gerekir. Yayın adımları:
  1. Kullanıcı GitHub'a giriş yapar / `gh auth login` veya PAT sağlar
     (bkz. aşağıdaki "Yayın sonrası").
  2. Public depo oluşturulur: `kepler-atolyesi` (kullanıcı farklı ad isterse
     ona göre).
  3. `git remote add origin <url>` ve `git push -u origin main`.
  4. `gh repo edit --visibility public --accept-visibility-change-consequences`
     gerekmez; depo doğrudan `--public` ile oluşturulur.
  5. URL bu bölüme ve README'ye işlenir; `git status` temiz doğrulanır.
- **Yayın öncesi güvenlik/giizeleme kontrolü:**
  - `.godot/`, `build/`, `captures/`, `*.tmp` `.gitignore` ile dışarıda.
  - Token/parola/anahtar içeren dosya yok. `docs/screenshots/` yalnızca oyun
    ekran görüntüleridir.
  - `scripts/*.ps1` kullanıcıya özgü mutlak yol içermez; Godot'u dinamik bulur.
  - README'deki eski yerel araç yolları genelleştirildi; tarihsel Aşama 1
    raporunda ve git geçmişinde eski Windows kullanıcı adı geçebilir. Yeni
    dosyalarda kişisel mutlak yol/parola kullanma.
- **Yayın sonucu (doğrulandı):** Depo **public** olarak oluşturuldu ve
  `main` dalı push edildi: <https://github.com/TeymenVuyuc/kepler-atolyesi>
  (hesap: `TeymenVuyuc`).
  - Kullanıcı, OpenCode uygulama içi tarayıcısında GitHub'a Google hesabıyla
    giriş yaptı; depo bu oturumla GitHub web arayüzünden (`github.com/new`,
    Public, README/.gitignore/lisans eklenmeden) oluşturuldu.
  - Yerel `origin`: `https://github.com/TeymenVuyuc/kepler-atolyesi.git`;
    `main` dalı `origin/main`'i takip ediyor.
  - İlk push, GitHub web arayüzünde geçici olarak oluşturulan 7 günlük
    `public_repo` kapsamlı klasik PAT ile Git Credential Manager'a kaydedilerek
    yapıldı; token değeri belgelere/komut çıktılarına yazılmadı. Token push
    doğrulamasından sonra GitHub ayarlarından **iptal edildi/silindi**; bu
    yüzden gelecekteki push'lar için kullanıcının yeniden kimlik doğrulaması
    gerekir (`gh auth login --web`, GitHub Desktop veya yeni bir PAT).
  - Doğrulama: `git ls-remote origin` `refs/heads/main` gösterdi; anonim GitHub
    API `private=false`, `visibility=public`, `default_branch=main` döndürdü;
    `raw.githubusercontent.com/.../main/README.md` anonim olarak HTTP 200 ile
    okundu. Güncel HEAD ve uzak durumu için `git log -1`, `git status -sb`,
    `git ls-remote origin` komutlarını kullan.
  - Not: İlk yayın öncesi `gh` CLI indirme denemesi yavaş kaldı; CLI kurulu
    değildir. İstenirse `winget install --id GitHub.cli -e` veya portable zip
    ile kurulabilir.

**Yayın için kullanılabilecek komutlar (kimlik doğrulandıktan sonra):**

```powershell
# GitHub CLI ile (gh kurulu ve giriş yapılmışsa):
gh repo create kepler-atolyesi --public --source . --remote origin --push

# Ya da GitHub'da boş public depo açtıktan sonra:
git remote add origin https://github.com/<kullanici>/kepler-atolyesi.git
git push -u origin main
```

`gh` yoksa kurulum: `winget install --id GitHub.cli -e`; ardından
`gh auth login --web` (kullanıcı etkileşimi gerekir; AI parola/2FA giremez).

---

## 11. Belgeler Dizini

| Belge | İçerik |
|---|---|
| [`README.md`](README.md) | Tanıtım, güncel durum, kurulum, kontroller, testler, yapı, fizik özeti |
| [`HANDOFF.md`](HANDOFF.md) | Bu devir rehberi |
| [`ROADMAP.md`](ROADMAP.md) | 50 aşamalık yol haritası, SFS zorluk ilkesi, ilerleme özeti |
| [`docs/architecture.md`](docs/architecture.md) | Katmanlar, veri akışı, fizik/orbit/kayıt tasarımı, ADR, sınırlar |
| [`docs/phases/phase-01.md`](docs/phases/phase-01.md) | Aşama 1 raporu |
| [`docs/phases/phase-02.md`](docs/phases/phase-02.md) | Aşama 2 raporu |
| [`docs/phases/phase-03.md`](docs/phases/phase-03.md) | Aşama 3 raporu |
| [`docs/phases/phase-04.md`](docs/phases/phase-04.md) | Aşama 4 raporu (tam) |
| [`docs/phases/phase-05.md`](docs/phases/phase-05.md) | Aşama 5 **kısmi** raporu ve kalan işler |
| [`docs/LEARNING_LOG.md`](docs/LEARNING_LOG.md) | Aşama aşama öğrenilen kavramlar, kendini kontrol soruları |
| [`docs/difficulty.md`](docs/difficulty.md) | SFS araştırması ve erişilebilirlik ilkeleri |
| [`docs/THIRD_PARTY.md`](docs/THIRD_PARTY.md) | Üçüncü taraf bileşenler ve lisanslar |
| [`docs/screenshots/`](docs/screenshots/) | Aşama 1–4 ekran görüntüleri |

---

## 12. Son Doğrulama Kayıtları (Devir Anı)

- `.\scripts\test.ps1` — **26 test dosyası, 177 test, 3175 doğrulama, tümü
  geçti, çıkış 0** (Aşama 5 kısmi çekirdek ve devir belgeleri commit'lerinden
  hemen önce/sonra; güncel sayıyı komutla tekrar doğrula).
- Aşama 4 kapanışında temiz klon testi: 23 test dosyası / 164 test / 2991
  doğrulama, çıkış 0 (Aşama 4 commit'i `4aafedb`).
- Devir anı temiz klon testi (Aşama 5 kısmi commit'leri sonrası, `.godot`
  olmadan): **26 test dosyası / 177 test / 3175 doğrulama**, çıkış 0; `[perf]`
  ortalama `1.606 ms`, azami `2.882 ms`. Klon silindi.
- Aşama 4 duman testleri: `boot → nbody_lab`, `kepler_coast_lab.tscn`,
  `gravity_lab.tscn` çıkış 0; ekran görüntüleri:
  `docs/screenshots/phase-04-coast-high-warp.png`,
  `docs/screenshots/phase-04-auto-slow.png`.
- Performans: 20 gemi `1.000.000×` Kepler kıyısı, 120 kare — son koşuda
  ortalama `1.406 ms`, azami `2.098 ms` (`< 16 ms` bütçesi); Aşama 4
  raporundaki aralık ~1,3 ms / ~2–4 ms. Test her koşuda güncel değeri `[perf]`
  satırına yazar; donanıma göre değişebilir, eşik sabittir.
- Son duman testleri (headless, `--quit-after 3`): `boot.tscn`,
  `kepler_coast_lab.tscn`, `gravity_lab.tscn` → çıkış 0, `SCRIPT ERROR` yok.

**Devir teslim özeti:** Proje derlenebilir, testleri yeşil, mimarisi ve
belgeleri büyük ölçüde güncel. Sıradaki tek iş Aşama 5'i kapatmak (öncelikle
host snapshot + entegrasyon), ardından Aşama 6'ya geçmektir. Sorular için
kullanıcıya Türkçe, kısa ve net dönüt ver; tercih gerektiren kararları
bölüm 9'a göre sor.
