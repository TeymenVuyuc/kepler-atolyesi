# Aşama 1 Raporu — Temel Kurulum ve Yerçekimi Laboratuvarı

**Durum:** Tamamlandı  
**Tarih:** 25 Aralık 2026  
**Çalışma adı:** Kepler Atölyesi  
**Proje yolu:** `C:\Users\KerimAlp\Projects\kepler-atolyesi`

![Aşama 1 ekran görüntüsü](../screenshots/phase-01-gravity-lab.png)

## 1. Amaç ve Sonuç

Aşama 1'in amacı, sonraki 49 aşamanın üzerine inşa edileceği güvenilir teknik
temeli kurmak ve bunu çalışan gerçek bir fizik prototipiyle kanıtlamaktı.
Sonuçta:

- Godot 4.8, Git ve GUT kuruldu; proje Git deposu olarak başlatıldı.
- Motor bağımsız, deterministik bir fizik çekirdeği yazıldı.
- Dünya ve 12.000 km irtifadaki dairesel yörüngede bir deney uydusu içeren
  "Yerçekimi Laboratuvarı" sahnesi çalışır durumda.
- Türkçe telemetri paneli, özgün vektörel harita, yörünge izi, zaman kontrolü ve
  kamera etkileşimleri tamamlandı.
- 11 test dosyasında **75 test / 277 doğrulama** yeşil.

## 2. Kurulum ve Ortam

| Bileşen | Sürüm | Not |
|---|---|---|
| Windows | 11 Home 64-bit | PowerShell 5.1 |
| Godot Engine | 4.8.stable | WinGet (`GodotEngine.GodotEngine`), standart/Mono değil |
| Git | 2.56.1.windows.2 (MinGit) | Yönetici izni istemeyen taşınabilir zip |
| GUT | 9.7.1 | `addons/gut/` altında sabitlendi (MIT) |
| Instrument Sans | değişken | `assets/fonts/` (SIL OFL 1.1) |
| IBM Plex Mono | Regular/Medium/SemiBold | `assets/fonts/` (SIL OFL 1.1) |

Kurulum notları:

- `winget install GodotEngine.GodotEngine` Godot 4.8'i indirdi ve kullanıcı
  PATH'ine ekledi; yönetici izni olmadığı için `godot` komut takma adı
  oluşturulamadı. Bu yüzden `C:\Users\KerimAlp\Tools\bin\godot.cmd` sarmalayıcısı
  oluşturuldu ve kullanıcı PATH'inin başına eklendi.
- Git'in winget kurulumu yönetici izni istedi ve iptal edildi. Bunun yerine
  GitHub sürümünden **MinGit** zip'i indirilip `C:\Users\KerimAlp\Tools\Git`
  altına açıldı; `...\Git\cmd` kullanıcı PATH'ine eklendi.
- `scripts/test.ps1` Godot'u `GODOT_BIN`, WinGet paket klasörü veya PATH
  üzerinden otomatik bulur.
- Yeni açılan terminallerde `godot --version` ve `git --version` çalışır.

## 3. Teslimatlar

### 3.1 Çekirdek (`src/core/`)

- `math/vec2d.gd` — iki GDScript `float`'ı (64-bit) tutan, yeni nesne döndüren
  2B vektör. Çarpışma, iz ve simülasyon durumlarının yanlışlıkla paylaşılan
  referansla bozulmasını engeller.
- `math/physical_constants.gd` — `G`, standart yerçekimi ivmesi, AU, zaman
  dönüşümleri.
- `model/celestial_body_state.gd`, `model/vessel_state.gd` — gök cismi ve gemi
  anlık durumları; `clone()`, `speed()`, `altitude_above()`,
  `standard_gravitational_parameter()`.
- `physics/gravity_field.gd` — Newton çekimi ve özgül potansiyel; 1 m altındaki
  mesafelerde katkıyı atlayarak NaN oluşumunu engeller.
- `physics/velocity_verlet_integrator.gd` — kick-drift-kick simplektik
  integratör.
- `simulation/simulation.gd` — gövde/gemi listeleri, sabit adım, adım sayacı,
  simülasyon zamanı ve özgül enerji.
- `simulation/fixed_step_accumulator.gd` — gerçek zamanı (warp sonrası) tam
  sayıda sabit adıma çevirir; kesirli artığı korur; adım tavanına ulaşınca
  birikmiş zamanı bırakır.

### 3.2 Uygulama (`src/app/`)

- `scenario_data.gd`, `vessel_orbit_definition.gd`, `scenario_loader.gd`,
  `scenario_load_result.gd` — JSON senaryolarını doğrular, anlamlı hatalar
  üretir ve her çağrıda taze simülasyon durumu oluşturur.
- `simulation_host.gd` — `_process` içinde accumulator'ı çalıştırır; duraklatma,
  5 zaman hızı kademesi, sıfırlama ve sinyaller (`simulation_reset`,
  `steps_executed`, `pause_changed`, `warp_changed`).
- `gravity_lab.gd` — sahne koordinatörü: senaryoyu yükler, host'u başlatır,
  HUD'u besler, klavye ve fare girdilerini işler.
- `boot.gd` — ana sahne girişi; `gravity_lab.tscn`'e yönlendirir.

### 3.3 Görünüm ve Arayüz (`src/view/`, `src/ui/`)

- `orbit_camera.gd` — çift duyarlıklı merkez, `pixels_per_meter` ölçeği,
  imleç altına yakınlaştırma, piksel kaydırma, sığdırma.
- `world_canvas.gd` — 130 yıldız, nokta ızgarası, ışıklı Dünya küresi, özgün
  kara kütleleri, en fazla 2048 noktalık yörünge izi, gemi simgesi, etiketler ve
  1-2-5 adımlı ölçek çubuğu.
- `gravity_lab_hud.gd` — başlık, telemetri rayı, efsane, duraklatma bildirimi ve
  tuş ipucu çubuğu; tümü kodla kurulur.
- `telemetry_format.gd` — Türkçe ondalık/binlik biçimlendirme, görev saati,
  birimli değerler, ölçek çubuğu için 1-2-5 "güzel uzunluk".
- `ui_tokens.gd` — renk paleti, tipografi ve düzen sabitleri.

### 3.4 Veri, Sahne ve Araçlar

- `data/scenarios/gravity_lab.json` — Dünya ve 12.000 km dairesel yörünge;
  `fixed_dt_s = 1.0`, `default_warp = 1000`, yörünge izi örnekleme aralığı 30 s.
- `scenes/boot.tscn`, `scenes/gravity_lab.tscn`.
- `scripts/test.ps1`, `scripts/run.ps1`, `scripts/capture.ps1`.
- `tools/capture_screenshot.gd` — yaklaşık 1,2 turu hızlı ileri sarıp yoğun izli
  ekran görüntüsü üretir.
- `ROADMAP.md` — 50 aşamanın tamamı için hedef, teslimat, test kriteri ve
  öğrenme odağı.

## 4. Doğrulama Kanıtı

### 4.1 Otomatik testler

Komut: `.\scripts\test.ps1` (içinde Godot 4.8 headless + GUT 9.7.1)

- Test dosyası: **11**
- Test: **75**
- Geçen: **75**, kalan: **0**
- Doğrulama (assert): **277**
- GUT çıkış kodu: **0**, `scripts/test.ps1` çıkış kodu: **0**

Test dağılımı:

| Dosya | Kapsam |
|---|---|
| `tests/unit/test_vec2d.gd` | Vektör işlemleri, sıfır vektör güvenliği, kutuplu dönüşüm |
| `tests/unit/test_fixed_step_accumulator.gd` | Kesirli artık, warp, 10×0,1 s hassasiyeti, adım tavanı, negatif girdi, sıfırlama |
| `tests/unit/test_gravity_field.gd` | Yüzey yerçekimi 9,82, ters kare, süperpozisyon, çakışık konum, potansiyel, sabitler |
| `tests/unit/test_velocity_verlet_integrator.gd` | Sabit ivmede analitik kinematik, yeni konumda ivme sorgusu |
| `tests/unit/test_simulation.gd` | Başlangıç ivmesi, sabit adım, enerji özdeşliği, negatif adım, bit düzeyinde determinizm |
| `tests/integration/test_circular_orbit.gd` | 10 tur sonunda enerji ve konum kararlılığı |
| `tests/unit/test_scenario_loader.gd` | Gerçek senaryo, dairesel yörünge, bağımsız kopyalar, 10 hatalı veri senaryosu |
| `tests/unit/test_simulation_host.gd` | Kurulum, warp, duraklatma, accumulator artığı, adım tavanı, sıfırlama, otomatik `_process` |
| `tests/unit/test_telemetry_format.gd` | Görev saati, Türkçe sayı biçimi, birimler, 1-2-5 ölçek |
| `tests/unit/test_orbit_camera.gd` | Projeksiyon, kaydırma yönü, imleç sabitliği, yakınlaştırma sınırları, aşırı ölçekler |
| `tests/integration/test_gravity_lab_scene.gd` | Sahne kurulumu, ilk HUD değerleri, canlı güncelleme, klavye eylemleri, `F` sığdırma, tekerlek, sağ tık kaydırma |

### 4.2 Oynanış ve görsel doğrulama

- `godot --path . --resolution 1280x720 --quit-after 120` → çıkış kodu 0, konsolda
  hata yok; `boot.tscn` → `gravity_lab.tscn` geçişi çalışıyor.
- `.\scripts\capture.ps1` → 1280×720 ekran görüntüsü üretildi; 30.000 simülasyon
  saniyesi (1,21 tur) sonunda HUD `T+ 08:20:00`, irtifa `12.000 km`, yörünge
  yarıçapı `18.371 km`, hız `4.658 m/s`, yerçekimi ivmesi `1,18 m/s²`, özgül
  enerji `-10,85 MJ/kg` gösteriyor.
- İlk görsel incelemede sağ telemetri rayındaki efsane ve alt notun ekran dışına
  taştığı görüldü; nedeni ve düzeltmesi Bölüm 5'tedir. Düzeltme sonrası ray
  yüksekliği 720 px'e oturdu ve ekran görüntüsü yenilendi.

### 4.3 Kabul kontrol listesi

Aşağıdaki maddeler otomatik entegrasyon testleri, birim testleri, ana sahne
duman testi ve ekran görüntüsü incelemesiyle doğrulanmıştır.

- [x] Ana sahne açılıyor ve Yerçekimi Laboratuvarı'na geçiyor (`--quit-after` duman testi).
- [x] Dünya, uydu, yörünge izi ve yıldızlı harita görünüyor (ekran görüntüsü).
- [x] Telemetri değerleri fiziksel beklentilerle uyumlu (birim + sahne testi).
- [x] `Boşluk` duraklatıyor; "Duraklatıldı" durumu ve bildirim görünür oluyor (sahne testi).
- [x] `1`–`5` zaman hızını değiştiriyor; HUD anında güncelleniyor (sahne testi).
- [x] Tekerlek yalnızca harita alanında yakınlaştırıyor (sahne testi).
- [x] Sağ tık sürükleme haritayı kaydırıyor; hareket dışı olaylar kamerayı oynatmıyor (sahne testi).
- [x] `F` sığdırma görünümünü geri getiriyor (birim + sahne testi).
- [x] `R` simülasyonu ve kamerayı sıfırlıyor (sahne testi).
- [x] Sağ panel ve alt çubuk fare olaylarını haritaya geçirmiyor (sahne + görsel inceleme).
- [x] Konsolda hata/uyarı yok (test, duman testi ve yakalama çalıştırması).

## 5. Karşılaşılan Sorunlar ve Çözümler

1. **Git kurulumu yönetici izni istedi.** Kullanıcı hesabı yönetici değildi.
   Çözüm: MinGit taşınabilir zip'i kullanıcı klasörüne açıldı ve PATH'e eklendi.
2. **Winget Godot komut takma adı oluşturamadı.** Çözüm:
   `C:\Users\KerimAlp\Tools\bin\godot.cmd` sarmalayıcısı oluşturuldu.
3. **GDScript'te çok satırlı zincirleme sözdizimi.** `vessel.position` satırından
   sonra noktayla devam eden ifade "Expected statement" hatası verdi. Çözüm:
   zincirleme ifade parantez içine alındı. Bu, GDScript'in satır sonu kuralları
   hakkında iyi bir ders oldu.
4. **GUT "hiç test çalışmadı" durumunda 0 dönebiliyor.** Test dosyası parse
   hatası içerdiğinde GUT 0 koduyla çıkabiliyor. Çözüm: `scripts/test.ps1`
   çıktıda hem `All tests passed!` hem de sıfırdan büyük test sayısı arıyor.
5. **Yanlış test beklentileri.** Süperpozisyon testinde işaret ve 12.000 km
   yörüngedeki yerçekimi ivmesi (`v²/r ≈ 1,18 m/s²`, yüzeydeki 9,82 değil) yanlış
   beklendi. Testler düzeltildi; bu, testin fiziksel büyüklükleri doğru
   adlandırmasının önemini gösterdi.
6. **`String.num` ondalık sıfırları kısaltıyor.** `2,0` yerine `2` döndürdü.
   Çözüm: biçimlendirme `"%.2f"` biçim dizgisi ve virgül değişimiyle yapıldı;
   negatif sıfır normalize edildi.
7. **HUD rayı ekranın dışına taştı.** Otomatik satır kaydırma (`autowrap`) açık
   olan alt not, yerleşim öncesi sıfır genişlikte hesaplandığı için devasa bir
   minimum yükseklik üretip paneli 720 px yerine 1201 px yaptı. Çözüm: not tek
   satır yapıldı (269 px genişliğe sığıyor). Hata ekran görüntüsünde simgelerin
   kaybolmasıyla fark edildi; düğüm dikdörtgenleri ölçülerek doğrulandı. Ders:
   ekran görüntüsü testi, birim testlerin yakalayamadığı yerleşim hatalarını
   yakalar.
8. **Testlerde fare koordinatları.** `Viewport.push_input(event)` varsayılan
   olarak koordinatları pencere dönüşümünden geçiriyor; testte bu, tıklamaların
   grafik alanı dışında sanılmasına yol açtı. Çözüm: testlerde
   `push_input(event, true)` ile olayların zaten yerel koordinatta olduğu
   belirtildi.

## 6. Bu Aşamada Kullanılan Programlama Kavramları

- **Katmanlı mimari ve bağımlılık yönü:** `core` katmanı Godot sahnesini
  tanımaz; `app` onu sarar; `view/ui` yalnızca okur. Bu, fiziği headless test
  etmeyi ve ileride aynı çekirdeği farklı arayüzlerle kullanmayı sağlar.
- **Bileşim (composition) ve açık bağımlılık:** `GravityLab` sahnesi
  `SimulationHost`, `WorldCanvas` ve `GravityLabHud` düğümlerini açıkça
  birleştirir. Gizli global autoload yoktur.
- **Değer benzeri davranış:** `Vec2d` metotları yeni nesne döndürür; `clone()`
  durum kopyalar. Paylaşılan referansın geçmiş izleri bozması engellenir.
- **Sayısal hassasiyet:** GDScript `float` 64-bit iken `Vector2` 32-bittir.
  Yörünge ölçeğinde metre altı hassasiyet için özel `Vec2d` kullanıldı.
- **Newton çekimi ve süperpozisyon:** Her gövdenin ivme katkısı vektörel olarak
  toplanır. Kuvvet değil, birim kütle başına ivme hesaplanır (noktasal gemi).
- **Enerji ve potansiyel:** Özgül mekanik enerji `ε = ½v² − Σ μ/r`; bağlı
  yörüngede negatif, dairesel yörüngede `−½v²`.
- **Simplektik integrasyon:** Velocity Verlet, enerjiyi uzun vadede sınırlı bir
  bantta tutar. Açık Euler gibi yöntemler enerjiyi yapay olarak artırır/azaltır.
- **Sabit adım ve accumulator:** Fizik asla değişken kare süresiyle ilerlemez.
  Accumulator, gerçek zamandaki artığı biriktirip tam adımlara böler; adım tavanı
  "ölüm sarmalı"nı (spiral of death) engeller.
- **Determinizm:** Aynı durum + aynı adım sayısı = aynı sonuç. Testte 3000 adım
  sonunda iki bağımsız çalıştırmanın konum ve hızları bit düzeyinde karşılaştırılır.
- **Veri odaklı tasarım ve şema doğrulama:** Senaryo bir JSON dosyasıdır;
  yükleyici tür, aralık, benzersizlik ve çapraz referansları denetler. Hatalar
  istisna yerine `ScenarioLoadResult` nesnesiyle döner.
- **Saf üretici (factory) fonksiyonu:** `ScenarioData.build_simulation()` her
  çağrıda yeni durum üretir; sıfırlama eski durumdan etkilenmez.
- **Gözlemci deseni ve sinyaller:** `SimulationHost` sinyalleri yayar; görünüm
  ve HUD bunlara abone olur. Host, HUD'un varlığından haberdar değildir.
- **Projeksiyon ve kamera matematiği:** Dünya koordinatları (metre, +Y yukarı)
  ile ekran koordinatları (+Y aşağı) arasında dönüşüm; imleç altındaki noktayı
  koruyan yakınlaştırma denklemi.
- **Hemen çizim (immediate mode):** `WorldCanvas._draw()` içinde `draw_circle`,
  `draw_polyline_colors`, `draw_colored_polygon`, `draw_arc`, `draw_dashed_line`
  ve `draw_string` ile prosedürel görsel üretimi.
- **Programatik arayüz ve tasarım belirteçleri:** `Container` tabanlı düzen,
  `StyleBoxFlat`, `FontVariation` ile değişken yazı tipi ağırlıkları; renk ve
  tipografi sabitlerinin tek yerde toplanması.
- **Test güdümlü geliştirme (TDD):** Kırmızı → yeşil → temizle döngüsü; kayan
  noktalı sonuçlarda toleranslı karşılaştırma; entegrasyon testinde gerçek sahne
  ve gerçek Godot girdi ardışık düzeni kullanımı.
- **Görsel QA:** Ekran görüntüsü alıp inceleme; düğüm dikdörtgenlerini ölçerek
  yerleşim hatasının kök nedenini bulma.

## 7. Sonraki Aşama İçin Açık Kapılar

Aşama 2'de `CelestialBodyState.is_fixed = false` desteği etkinleştirilecek,
`Simulation.step()` gök cisimlerini de entegre edecek ve referans çerçevesi
dönüşümleri eklenecek. Bu aşamaya **kullanıcı onayı olmadan başlanmaz**.

- Sonraki aşama: **Aşama 2 — N-Cisim Yerçekimi ve Referans Çerçeveleri**
- İlgili yol haritası maddesi: [`ROADMAP.md`](../../ROADMAP.md), Aşama 2.
