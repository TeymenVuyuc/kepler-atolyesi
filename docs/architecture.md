# Mimari

Bu belge Kepler Atölyesi'nin katmanlarını, veri akışını, Aşama 1'de alınan
tasarım kararlarını ve sonraki aşamalarda nereden genişletileceğini anlatır.

## 1. Tasarım Hedefleri

- **Gerçekçi fizik:** Newton mekaniği, SI birimleri, yörünge ölçeğinde sayısal
  hassasiyet ve uzun süreli enerji kararlılığı.
- **Determinizm:** Aynı başlangıç durumu ve aynı adım sayısı her zaman aynı
  sonucu verir. Bu, test edilebilirlik, kayıt ve hata ayıklama için gereklidir.
- **Motor bağımsız çekirdek:** Fizik ve simülasyon kuralları sahne ağacı olmadan,
  headless test edilebilir.
- **Veri odaklı içerik:** Gök cisimleri, senaryolar ve ileride parçalar JSON
  dosyalarından gelir; kod içine gömülü içerik tutulmaz.
- **Genişletilebilirlik:** Her aşama, mevcut sözleşmeleri bozmadan yeni sistemler
  ekleyebilmelidir.

## 2. Katmanlar ve Bağımlılık Kuralı

```text
┌──────────────────────────────────────────────────────────────┐
│ scenes/  boot.tscn, gravity_lab.tscn                         │
│   yalnızca düğüm bileşimi ve betik referansları              │
└───────────────────────────┬──────────────────────────────────┘
                            │
┌───────────────────────────▼──────────────────────────────────┐
│ app/  GravityLab, SimulationHost, ScenarioLoader             │
│   Godot yaşam döngüsü, girdi, senaryo, gerçek zaman → adım   │
└───────────────┬──────────────────────────────┬───────────────┘
                │                              │
┌───────────────▼──────────────┐  ┌────────────▼───────────────┐
│ view/ + ui/                  │  │ core/                       │
│ WorldCanvas, OrbitCamera,    │  │ Vec2d, states, GravityField,│
│ GravityLabHud, Telemetry...  │  │ Integrator, Simulation,     │
│ Durumu yalnızca OKUR.        │  │ FixedStepAccumulator        │
└──────────────────────────────┘  └─────────────────────────────┘
```

**Kural:** Bağımlılıklar yukarıdan aşağıya doğrudur: `app` → `core`,
`app` → `view/ui` → `core`. `core` hiçbir Godot düğümü, `CanvasItem`, `Control`,
`Input`, `Time` veya `RenderingServer` API'si kullanmaz. `view/ui`, simülasyon
durumunu doğrudan değiştirmez; yalnızca okur ve kullanıcı niyetini `app`
katmanına iletir.

`src/ui/telemetry_format.gd` ve `src/ui/ui_tokens.gd` yalnızca sunuma aittir.
Biçimlendirme, renk ve tipografi fizik koduna sızmaz.

## 3. Bir Karenin Veri Akışı

```text
Klavye/fare olayı
   │
   ▼
GravityLab._input()                 (src/app/gravity_lab.gd)
   ├─ eylemler → SimulationHost.toggle_pause / set_warp_index / reset_scenario
   ├─ kamera  → WorldCanvas.zoom_at / pan_by_pixels / fit_camera
   ▼
SimulationHost._process(delta)      (src/app/simulation_host.gd)
   ├─ duraklatılmışsa: 0 adım
   ├─ FixedStepAccumulator.advance(delta, warp) → tam sayı adım
   ├─ for adım: Simulation.step() → VelocityVerletIntegrator.step(...)
   └─ steps_executed sinyali
          ├─ WorldCanvas.on_steps_executed() → yörünge izine örnek ekle
          └─ GravityLab._refresh_telemetry() → HUD etiketlerini güncelle
   ▼
WorldCanvas._process() → queue_redraw()
   └─ _draw(): simülasyon durumunu OrbitCamera ile ekrana projekte eder
```

Önemli ayrım: **Zaman hızı simülasyon adımını değiştirmez.** Her zaman aynı
`fixed_dt_s = 1.0 s` adım kullanılır; zaman hızı yalnızca gerçek saniyede kaç
adım çalıştırılacağını belirler. Böylece `10.000×` hızda bile yörünge doğruluğu
`1×` ile aynıdır.

## 4. Çekirdek Bileşenler

| Bileşen | Sorumluluk | Önemli API |
|---|---|---|
| `Vec2d` | Çift duyarlıklı değiştirilemez 2B vektör | `add`, `sub`, `scale`, `add_scaled`, `dot`, `length`, `normalized`, `rotated`, `from_polar`, `to_vector2` |
| `PhysicalConstants` | SI referans sabitleri | `G`, `STANDARD_GRAVITY`, `ASTRONOMICAL_UNIT_M` |
| `CelestialBodyState` | Gök cismi anlık durumu | `mass_kg`, `radius_m`, `position`, `velocity`, `is_fixed`, `standard_gravitational_parameter()`, `clone()` |
| `VesselState` | Gemi anlık durumu | `position`, `velocity`, `acceleration`, `speed()`, `altitude_above(body)` |
| `GravityField` | Newton çekimi ve potansiyel | `acceleration_at(position, bodies)`, `specific_potential_at(position, bodies)` |
| `VelocityVerletIntegrator` | Tek adım simplektik integrasyon | `step(vessel, bodies, dt_s, gravity)` |
| `Simulation` | Durum + sabit adım + enerji | `_init(bodies, vessels, dt)`, `step()`, `advance_steps(n)`, `specific_energy_of(vessel)` |
| `FixedStepAccumulator` | Gerçek zaman → tam adım | `advance(real_dt, warp) → int`, `pending_time_s()`, `reset()` |
| `ScenarioLoader` / `ScenarioData` | JSON doğrulama ve taze simülasyon üretimi | `load_file`, `parse_text`, `build_simulation()`, `focus_body()`, `fit_radius_m` |
| `SimulationHost` | Godot yaşam döngüsü, sinyaller | `setup_scenario`, `advance_real_time`, `set_paused`, `set_warp_index`, `reset_scenario` |
| `OrbitCamera` | Çift duyarlıklı merkez + piksel projeksiyonu | `configure`, `world_to_screen`, `screen_to_world`, `pan_by_pixels`, `zoom_at`, `fit_view` |
| `WorldCanvas` | Harita, yörünge izi, gövde/gemi çizimi | `bind_scenario`, `on_steps_executed`, `zoom_at`, `pan_by_pixels`, `fit_camera` |
| `GravityLabHud` | Başlık, telemetri rayı, efsane, ipucu çubuğu | `set_scenario`, `update_telemetry`, `set_warp`, `set_paused` |
| `GravityLab` | Sahne koordinatörü | `_ready`, `_input`, sinyal işleyicileri |

### 4.1 Neden `RigidBody2D` Değil?

Godot'un hazır fizik motoru oyun içi çarpışmalar için tasarlanmıştır. Yörünge
mekaniğinde gereken özellikler açısından uygun değildir:

- Standart derlemede `Vector2` 32-bit bileşenler kullanır; 10⁷–10¹¹ m
  ölçeklerinde konum çözünürlüğü yetersizdir.
- Çarpışma çözücüleri ve yarı-örtük zaman adımları deterministik ve simplektik
  değildir.
- Zaman hızlandırma fizik motorunun gerçek zamanına bağlıdır; analitik yörünge
  yayılımı ve olay tabanlı simülasyon için uygun değildir.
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
olarak saklar, `pixels_per_meter` ölçeğiyle projeksiyon yapar.

### 4.3 Yerçekimi Modeli (Aşama 1)

`GravityField.acceleration_at`, her gövde için:

```text
Δr = r_body − r
a += G · m_body · Δr / |Δr|³
```

toplamını hesaplar. `|Δr| < 1 m` olan katkılar atlanır; böylece çakışık konumda
NaN/∞ oluşmaz. Çarpışma ve temas fiziği Aşama 21'de ayrı bir sistem olarak
gelecektir.

`specific_potential_at` potansiyel enerjiyi birim kütle başına döndürür:
`Φ = −Σ G·m_body / |Δr|` (sonsuzda sıfır). Özgül mekanik enerji:
`ε = ½v² + Φ`. Bağlı yörüngelerde `ε < 0`; dairesel yörüngede `ε = −½v²`.

### 4.4 Velocity Verlet

`speed` sağlamak için konum ve hız aynı anda güncellenir:

```text
x(t+Δt) = x(t) + v(t)·Δt + ½·a(t)·Δt²
a(t+Δt) = gravity(x(t+Δt))
v(t+Δt) = v(t) + ½·[a(t) + a(t+Δt)]·Δt
```

Bu "kick-drift-kick" biçimi simplektiktir: enerji hatası uzun sürede büyümez,
sınırlı bir bant içinde salınır. Aşama 1'de 12.000 km irtifada 1 s adımla 10 tur
sonunda bağıl enerji sapması `< 1e-4`, bağıl konum hatası `< 1e-3` test
eşiklerinin oldukça altındadır.

`vessel.acceleration` alanı, adım başlamadan önce mevcut konumdaki ivmeyi tutmak
zorundadır. `Simulation._init` bunu tüm gemiler için hesaplar; sonraki adımlarda
integratör yeni ivmeyi kendisi yazar.

### 4.5 Sabit Adım ve Accumulator

`FixedStepAccumulator.advance(real_dt, warp)`:

1. Negatif veya sıfır girdileri yok sayar.
2. `_pending += real_dt × warp` ekler.
3. `steps = floor((_pending + 1e-9) / dt)` hesaplar.
4. `steps > max_steps_per_advance` ise adım sayısını tavanlar ve biriken
   zamanı sıfırlar (yavaş karelerde sonsuz birikmeyi önler).
5. Aksi halde `_pending -= steps × dt` ile kesirli artığı korur.

`1e-9` toleransı, `10 × 0.1 s` gibi ondalık toplamların `0.999999...` vermesi
durumunda bir adımın kaybolmasını engeller. `SimulationHost._process` yalnızca
bu sayıyı alıp `Simulation.step()` çağırır.

### 4.6 Veri Odaklı Senaryo ve Doğrulama

`ScenarioData` doğrulanmış, değişmez kabul edilen tanımdır. `build_simulation()`
her çağrıda gövde ve gemi durumlarını yeniden üretir; böylece `R` ile sıfırlama
önceki çalıştırmadan etkilenmez.

`ScenarioLoader` GDScript'te istisna olmadığı için açık bir sonuç tipi
(`ScenarioLoadResult`) kullanır. Hatalar biriktirilir ve `scenario`, `bodies[i]`,
`vessels[i].orbit`, alan adı gibi bağlamlarla raporlanır. Doğrulanan kurallar:

- `schema_version == 1`
- `simulation.fixed_dt_s > 0`
- `simulation.default_warp ∈ {1, 10, 100, 1000, 10000}`
- gövde: benzersiz kimlik, pozitif kütle/yarıçap, sonlu 2B vektörler,
  Aşama 1'de yalnızca `is_fixed = true`
- gemi: benzersiz kimlik, var olan gövdeye referans, `altitude_m ≥ 0`

Gemi başlangıç durumu, birincil gövdenin merkezinden `r = R + irtifa` uzaklıkta,
`phase_rad` açısında ve saat yönünün tersine teğetsel `v = √(μ/r)` hızıyla
kurulur. Dünya merkezli olmayan gelecek senaryolar için teğetsel hız gövdenin
kendi hızına eklenir.

### 4.7 Kamera ve Çizim

`OrbitCamera` projeksiyonu:

```text
screen.x = view_center.x + (world.x − center.x) · ppm
screen.y = view_center.y − (world.y − center.y) · ppm
```

- `zoom_at(imleç, faktör)`: imlecin altındaki dünya noktasını sabit tutacak
  şekilde `center_m`'yi yeniden hesaplar; ölçek `[0.25×, 150×] × fit_ppm`
  aralığına sıkıştırılır.
- `pan_by_pixels(Δ)`: içerik fareyle birlikte hareket eder.
- `fit_view()`: senaryo yarıçapına göre başlangıç görünümüne döner.

`WorldCanvas` hemen çizim (immediate mode) kullanır: yıldızlar tohumlanmış RNG
ile bir kez üretilir; ızgara noktaları, Dünya'nın ışıklı küre görünümü, orijinal
kara parçaları, yörünge izi, gemi simgesi, etiketler ve ölçek çubuğu her karede
çizilir. Yörünge izi sunum verisidir ve en fazla 2048 nokta tutar; çekirdek
durumu etkilemez.

### 4.8 Arayüz

`GravityLabHud` düğüm ağacını kodla kurar. Bu, Aşama 1'de `.tscn` dosyasını küçük
tutmayı ve arayüzü testlerde doğrudan incelemeyi kolaylaştırır. Tasarım dili
`UiTokens` içinde merkezîleştirilmiştir:

- **Zemin:** petrol mürekkebi (`#07141b`), panel (`#0a1c24`)
- **Metin:** sıcak grafik kâğıdı (`#ece5d3`), soluk camgöbeği (`#94aaaa`)
- **Vurgu:** pirinç/amber (`#e5aa4b`), deniz camı telemetri (`#6fc7bb`)
- **Tipografi:** Instrument Sans (yapı) + IBM Plex Mono (ölçülen değerler)

`GravityLab` kare başına telemetri anlık görüntüsünü HUD'a geçirir; HUD
biçimlendirmeyi `TelemetryFormat` üzerinden yapar. Türkçe ondalık virgül ve
binlik nokta kullanılır.

### 4.9 Hata Yönetimi

- Senaryo hataları `ScenarioLoadResult.error` içinde birleştirilir; `GravityLab`
  başlangıçta hata varsa `push_error` ile konsola yazar ve tam ekran bir hata
  paneli gösterir.
- Girdi doğrulaması dış veri sınırındadır (senaryo dosyaları güvenilmeyen veri
  olarak ele alınır).
- `assert` yerine açık sonuç tipleri ve testler tercih edilir; çünkü release
  derlemesinde `assert` kaldırılabilir.

## 5. Test Stratejisi

- **Çerçeve:** GUT 9.7.1, headless çalışır.
- **Birim testleri:** `tests/unit/` — `Vec2d`, `PhysicalConstants`,
  `GravityField`, `VelocityVerletIntegrator`, `FixedStepAccumulator`,
  `Simulation`, `ScenarioLoader`, `SimulationHost`, `TelemetryFormat`,
  `OrbitCamera`.
- **Entegrasyon testleri:** `tests/integration/` — 10 turluk dairesel yörünge
  enerji/konum kararlılığı; `gravity_lab.tscn` sahnesinin yüklenmesi, HUD
  güncellemeleri, klavye eylemleri, fare tekerleği ve sağ tık kaydırma.
- **Yaklaşım:** Yeni davranış için önce kırmızı test yazılır; testin doğru
  nedenle başarısız olduğu görülür; sonra minimum kod yazılır. Testler gerçek
  nesnelerle çalışır; mock yalnızca sabit ivme testindeki küçük `GravityField`
  alt sınıfı gibi zorunlu durumlarda kullanılır.
- **Toleranslar:** Kayan nokta karşılaştırmaları açık toleranslarla yapılır.
  Determinizm testi ise aynı makinede bit düzeyinde eşitlik arar.
- **CI/komut:** `scripts/test.ps1` önce Godot içe aktarmasını tazeler, sonra GUT
  çalıştırır; "hiç test çalışmadı" durumunu da hata sayar.

## 6. Tasarım Kararları (ADR Özeti)

| Karar | Alternatifler | Neden |
|---|---|---|
| Simülasyon öncelikli, katmanlı mimari | `RigidBody2D`; tam ECS | Determinizm, yörünge doğruluğu, headless test; ECS bu ölçek için gereksiz karmaşık |
| Çift duyarlıklı özel `Vec2d` | `Vector2` | Standart Godot derlemesinde 32-bit bileşen sınırı |
| Velocity Verlet | Açık Euler; RK4 | Simplektik, enerjiyi sınırlı hata bandında tutar, ikinci mertebeden |
| JSON senaryo + doğrulayıcı | `.tres` Resource; koda gömülü veri | Modlanabilirlik, okunabilirlik, güvenilmeyen veri doğrulaması |
| Sabit adım + accumulator + tamsayı warp | Değişken `delta` ile fizik | Determinizm, doğruluk; zaman hızı adım boyutunu değiştirmez |
| Programatik HUD | Büyük `.tscn` | Aşama 1'de hızlı evrim, kolay test, küçük sahne dosyası |
| Açık `ScenarioLoadResult` | `assert` / sessiz varsayılan | Kullanıcıya anlamlı hata; release'de kaybolmaz |
| Otomatik yükleme (autoload) yok | Global servisler | Gizli bağımlılık yok; bileşenler açıkça enjekte edilir |

## 7. Genişletme Noktaları

- **N-cisim (Aşama 2):** `CelestialBodyState.is_fixed` zaten ayrımı taşır;
  `Simulation.step()` gövde ivmelerini de güncelleyecek şekilde genişletilir.
  `GravityField` tüm cisimler için ivme döndürecek yardımcıyla büyütülür.
- **Yörünge elemanları (Aşama 3):** `src/core/orbital/` altında saf fonksiyonlar;
  `Simulation` durumundan türetilir. HUD'a yeni satırlar eklenir.
- **Analitik yayılım (Aşama 4):** `Simulation` içindeki "serbest uçuş" ve "itki"
  ayrımı; `SimulationHost` zaman programlayıcısı olaylara duyarlı hale gelir.
- **Parçalar ve araç derleme (Aşama 9–13):** `data/parts/*.json` →
  `PartCatalog`; `VehicleBlueprint.build()` → `VesselState` yerine daha zengin
  `VehicleState` (konum, hız, yönelim, kütle, atalet, kaynaklar).
- **Komutlar (Aşama 8, 14, 16):** Girdi, `Simulation` üzerinde doğrudan alan
  yazmak yerine `Command` nesneleri üretir; komutlar günlüğe yazılarak kayıt ve
  yeniden oynatma desteklenir.
- **Sunum:** Yeni görseller `WorldCanvas`'a yeni çizim yöntemleri veya ayrı
  `Node2D` katmanları olarak eklenir; çekirdek durumu asla değiştirmez.

## 8. Aşama 1'in Bilinen Sınırları

- Yalnızca sabit birincil gövdeler; N-cisim Aşama 2'de.
- Yalnızca dairesel başlangıç yörüngesi; rastgele durum vektörü Aşama 3'te.
- Analitik yayılım yok; `10.000×` üstü zaman hızı Aşama 4'te.
- Gemi noktasal kütle; yönelim, kütle ve itki yok (Aşama 11–16).
- Çarpışma/yüzey yok; gemi gövdenin içinden geçebilir (Aşama 21).
- Tek senaryo ve tek gemi varsayımı görünüm katmanında sabit kodlanmıştır;
  çekirdek çoklu gemi listesini zaten destekler.
- Pencere yeniden boyutlandırılınca kamera sığdırma görünümüne döner.
- Kayıt/yükleme, ses ve yerelleştirme altyapısı henüz yok.
