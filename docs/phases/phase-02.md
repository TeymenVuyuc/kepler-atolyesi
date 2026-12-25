# Aşama 2 Raporu — N-Cisim Yerçekimi ve Referans Çerçeveleri

**Durum:** Tamamlandı  
**Tarih:** 25 Aralık 2026  
**Çalışma adı:** Kepler Atölyesi  
**Önceki aşama:** [Aşama 1 — Temel Kurulum ve Yerçekimi Laboratuvarı](phase-01.md)

![Dünya–Ay N-Cisim Laboratuvarı — kütle merkezi görünümü](../screenshots/phase-02-earth-moon.png)

![Dünya–Ay N-Cisim Laboratuvarı — Dünya merkezli görünüm](../screenshots/phase-02-earth-frame.png)

## 1. Amaç ve Sonuç

Aşama 2'nin amacı, Aşama 1'in sabit birincil gövde sınırlamasını kaldırmak;
karşılıklı N-cisim çekimi, kütle merkezi ve enerji/momentum teşhisleri ile
referans çerçevesi dönüşümlerini kurmaktı.

Sonuçta:

- Dünya ve Ay artık **dinamik gövdeler**; birbirlerinin çekimiyle kütle
  merkezleri etrafında dolanıyorlar.
- Gerçek kütle, yarıçap ve 384.400 km ortalama uzaklıkla **Dünya–Ay N-Cisim
  Laboratuvarı** kuruldu; Dünya çevresinde 12.000 km irtifada bir deney uydusu var.
- **Üç görünüm çerçevesi** (`T` ile döngü): Kütle merkezi → Dünya merkezli →
  Ay merkezli. Kamera her çerçeveye sığdırılıyor; izler çerçeveye göre tutuluyor.
- HUD'da canlı **Sistem** teşhisleri: kütle merkezi sapması, bağıl momentum
  hatası ve bağıl enerji sapması.
- `ReferenceFrames` ile gövde merkezli ve kütle merkezli inertial çerçeveler
  arasında saf, test edilebilir dönüşümler.
- Aşama 1'in sabit Dünya laboratuvarı ve tüm testleri korunarak çalışmaya devam
  ediyor.
- 17 test dosyasında **109 test / 466 doğrulama** yeşil.

## 2. Teslimatlar

### 2.1 Çekirdek (`src/core/`)

- `model/frame_state.gd` — bir çerçevedeki konum ve hızı taşıyan `FrameState`.
- `frames/reference_frames.gd` — `ReferenceFrames`:
  - `barycenter(bodies)` kütle ağırlıklı konum ve hız,
  - `at_body(body)` gövde orijin durumu,
  - `to_body_centered` / `from_body_centered`,
  - `to_barycentric` / `from_barycentric`,
  - `relative_to` / `to_inertial`.
- `model/celestial_body_state.gd` — `acceleration` alanı eklendi; `clone()` bunu
  da kopyalıyor.
- `model/vessel_state.gd` — `primary_body_id` alanı eklendi; HUD ve çizim birincil
  gövdeyi buradan öğreniyor.
- `physics/gravity_field.gd`:
  - `accelerations_for_bodies(bodies)` — çift bazlı simetrik karşılıklı ivmeler;
    sabit gövdeler ivme almaz ama kütleleriyle çeker.
  - `pairwise_potential_energy_j(bodies)` — her sırasız çifti bir kez sayan
    toplam potansiyel enerji.
- `physics/velocity_verlet_integrator.gd` — `step_system(bodies, vessels, dt, gravity)`:
  tüm dinamik gövdeleri ve gemileri birlikte ilerleten kick-drift-kick adımı.
  Tek gemi için `step()` korunuyor.
- `simulation/simulation.gd` — `step_system` kullanımı; başlangıç teşhis
  referanslarının yakalanması; şu API'ler:
  - `total_mass_kg()`, `center_of_mass()`, `center_of_mass_velocity()`
  - `total_momentum()`, `total_kinetic_energy_j()`, `total_potential_energy_j()`,
    `total_energy_j()`, `energy_drift_j()`, `relative_energy_drift()`
  - `linear_momentum_drift_ns()`, `linear_momentum_relative_error()`
  - `center_of_mass_drift_m()`

### 2.2 Senaryo, Veri ve Uygulama (`data/`, `src/app/`)

- `data/scenarios/earth_moon_lab.json` — dinamik Dünya ve Ay, 12.000 km uydu
  yörüngesi, `default_frame = "barycenter"`, `visual_style` alanları.
- `data/scenarios/gravity_lab.json` — `default_frame = "earth"`,
  `visual_style = "earth"` eklendi; Aşama 1 davranışı korunuyor.
- `scenario_loader.gd` / `scenario_data.gd`:
  - `is_fixed = false` artık kabul ediliyor (boolean türü doğrulanıyor).
  - `visual_style`: `earth` / `moon` / `generic`; varsayılan `generic`.
  - `default_frame`: `barycenter` veya bir gövde kimliği; varsayılan `barycenter`.
  - `frame_options()`, `visual_style_for_body()`, `default_frame`.
  - `fit_radius_m` artık gövde kütle merkezi etrafında hesaplanıyor.
  - `ScenarioData.build_simulation()` gemiye `primary_body_id` atıyor.
- `gravity_lab.gd` — dışa aktarılan `scenario_path` ile iki sahneyi de sürüyor;
  `T` eylemi `cycle_view_frame()` çağırıyor; HUD telemetrisi birincil gövdeye
  göre, sistem teşhisleri tüm simülasyondan besleniyor.
- `boot.gd` — ana giriş artık `scenes/nbody_lab.tscn`'e gidiyor. Aşama 1
  laboratuvarı `scenes/gravity_lab.tscn` olarak duruyor.

### 2.3 Görünüm ve Arayüz (`src/view/`, `src/ui/`)

- `world_canvas.gd`:
  - Çoklu gövde ve gemi çizimi; `earth`, `moon`, `generic` stilleri.
  - Görünüm çerçevesine göre göreli projeksiyon; `barycenter` / gövde kimliği.
  - Çerçeveye özel sığdırma yarıçapı; `cycle_frame()`, `set_frame()`,
    `current_frame()`, `frame_label()`.
  - Dinamik gövdeler ve gemi için, seçili çerçevede saklanan izler
    (`body_trail_point_count()` test yardımcısı).
  - Sistem ölçeğinde okunabilirlik için görsel taban yarıçapları; küçük
    ölçekte sadeleştirilmiş gezegen çizimi; gemi işareti/izi için okunabilirlik
    kuralları.
- `gravity_lab_hud.gd`:
  - Dinamik efsane (senaryodaki gövde ve gemiler + yörünge izi).
  - **Sistem** teşhis bloğu (`system_labels`: `com_drift`, `momentum_drift`,
    `energy_drift`).
  - `frame_info_label` ve `set_frame_label()`.
  - `T` tuşu ipucu; senaryoya özgü alt not ve üst bilgi.
- `ui_tokens.gd` — Ay ve jenerik gövde renkleri.
- `telemetry_format.gd` — `format_scientific`, `format_signed_percent`,
  `format_compact_distance`.
- `project.godot` — `sim_cycle_frame` girdi eylemi (`T`).
- `scenes/nbody_lab.tscn` — `gravity_lab.gd` betiğini Dünya–Ay senaryosuyla
  kullanan yeni ana sahne.
- `tools/capture_screenshot.gd` / `scripts/capture.ps1` — sahne, adım sayısı,
  ikinci çerçeve ve ikinci ekran görüntüsü seçenekleriyle genelleştirildi.

## 3. Doğrulama Kanıtı

### 3.1 Otomatik testler

Komut: `.\scripts\test.ps1` (Godot 4.8 headless + GUT 9.7.1)

- Test dosyası: **17**
- Test: **109**
- Geçen: **109**, kalan: **0**
- Doğrulama (assert): **466**
- Çıkış kodu: **0**; atlanmış test dosyası / GUT uyarısı yok.

Aşama 2'de eklenen test dosyaları:

| Dosya | Kapsam |
|---|---|
| `tests/unit/test_reference_frames.gd` | Gövde merkezli ve barycentric dönüşümler, gidiş-dönüş, Dünya–Ay kütle merkezinin Dünya içinde olması, boş liste güvenliği |
| `tests/unit/test_nbody_gravity.gd` | Eşit-zıt kuvvet, kütle oranı, sabit gövde, üç cisim süperpozisyonu, Newton'un üçüncü yasası, çakışık çift, çift potansiyeli |
| `tests/unit/test_nbody_simulation.gd` | Dinamik gövde hareketi, sabit gövde, 10.000 adım momentum hatası, düzgün kütle merkezi hareketi, analitik çift enerjisi, teşhis fonksiyonları |
| `tests/integration/test_binary_orbit.gd` | Sentetik ikili, 100 tur; periyot, azami enerji sapması, yarıçap, momentum, kütle merkezi |
| `tests/integration/test_earth_moon_orbit.gd` | Gerçek Dünya–Ay senaryosu, `dt = 3600 s` ile 3 tur; periyot ve korunumlar |
| `tests/integration/test_nbody_lab_scene.gd` | Dünya–Ay sahnesi; ilk HUD/teşhis değerleri, `T` ile üç çerçeve, kamera ölçekleri, izler, sıfırlama, `F` sığdırma |

Güncellenen mevcut testler: senaryo yükleyici (dinamik gövdeler, `visual_style`,
`default_frame`, Dünya–Ay verisi ve çerçeve dönüşümü), telemetri biçimleyicileri
(yeni yardımcılar). Aşama 1'in diğer tüm testleri değişmeden geçiyor.

### 3.2 Ölçülen sayısal sonuçlar

| Senaryo | Ölçüm | Sonuç | Test eşiği |
|---|---|---|---|
| Sentetik ikili (m₁=1×10²⁰, m₂=2×10²⁰ kg, d=50 km), 100 tur, dt=1,1 s | Periyot bağıl hatası | `6,46×10⁻⁵` | `< 1×10⁻⁴` |
| Aynı | Azami bağıl enerji sapması | `9,39×10⁻⁹` | `< 5×10⁻⁴` |
| Aynı | Azami bağıl yarıçap hatası | `9,69×10⁻⁵` | `< 1×10⁻³` |
| Aynı | Bağıl momentum hatası | `≈ 0` | `< 1×10⁻¹⁰` |
| Aynı | Kütle merkezi sapması | `≈ 0 m` | `< 1×10⁻³ m` |
| Aynı, 45.135 adım | Analitik periyot | 496,445 s | — |
| Dünya–Ay, 3 tur, dt=3600 s | Periyot bağıl hatası | `3,07×10⁻⁵` | `< 1×10⁻⁴` |
| Aynı | Azami bağıl enerji sapması | `2,12×10⁻⁹` | `< 5×10⁻⁴` |
| Aynı | Azami bağıl yarıçap hatası | `4,60×10⁻⁵` | — |
| Aynı | Kütle merkezi sapması | `8,40×10⁻⁸ m` | `< 1 m` |
| 10.000 adımlık momentum testi | Bağıl momentum hatası | `< 1×10⁻¹⁰` (test geçti) | `< 1×10⁻¹⁰` |

Not: Sentetik ikilinin periyot hatası ilk denenen `dt = 1,5 s` ayarında
`1,20×10⁻⁴` çıkmıştı; `dt = 1,1 s` seçilerek zaman adımı yörüngeye göre daha
iyi çözünürlüğe getirildi (bkz. Bölüm 4, sorun 2).

### 3.3 Çalıştırma ve görsel doğrulama

- `.\scripts\run.ps1 --resolution 1280x720 --quit-after 120` → ana sahne
  (`boot.tscn` → `nbody_lab.tscn`) hatasız açıldı, çıkış kodu 0.
- `.\scripts\run.ps1 --resolution 1280x720 --quit-after 30 res://scenes/gravity_lab.tscn`
  → Aşama 1 sahnesi hâlâ hatasız çalışıyor, çıkış kodu 0.
- `.\scripts\capture.ps1 -Calls 360 -Steps 2000` → 46,7 saniyede iki ekran
  görüntüsü üretti:
  - **Kütle merkezi görünümü:** `T+ 200:00:00` (720.000 s ≈ 8,33 gün).
    Ay'ın kütle merkezi çevresindeki yörüngesinin yaklaşık 110°'lik yayı,
    Dünya'nın merkezdeki küçük konumu ve uydu işaretçisi görünüyor. HUD'da
    bağıl momentum hatası `~10⁻¹² %`, enerji sapması `0,0000 %`, kütle merkezi
    sapması `0,000 m`.
  - **Dünya merkezli görünüm:** `T` ile Dünya çerçevesine geçildikten sonra
    60.000 s daha ilerletildi; 12.000 km irtifadaki uydunun 2,4 turluk yörünge
    izi, Dünya'nın tam çizimi ve `Görünüm: Dünya merkezli` etiketi görünüyor.
    HUD telemetrisi Dünya'ya göre `12.000 km`, `18.371 km`, `4.658 m/s`,
    `1,18 m/s²`, `-10,85 MJ/kg` değerlerini koruyor.
- Sağ telemetri rayı, yeni Sistem bloğu ve dört satırlı efsaneyle 1280×720'de
  taşmadan sığıyor; ekran görüntüleriyle doğrulandı.

## 4. Karşılaşılan Sorunlar ve Çözümler

1. **GUT, parse hatası olan test dosyasını atlayıp yine de "All tests passed"
   diyebiliyor.** `test_nbody_gravity.gd` içindeki çok satırlı bir bölme işlemi
   parse hatası verdi; GUT bu dosyayı "Ignoring script" uyarısıyla atladı ve
   0 koduyla çıktı. `scripts/test.ps1` yalnızca "All tests passed!" ve test
   sayısına baktığı için bunu ilk anda kaçırdı. Çözüm: betik artık
   `Ignoring script`, `[GUT WARNING]` ve `Warnings > 0` durumlarını da hata
   sayıyor. Bu, test altyapısının kendisini de test etmenin önemini gösterdi.
2. **Zaman adımı ve periyot testi.** Sentetik ikili `dt = 1,5 s` ile 100 turda
   `1,20×10⁻⁴` periyot hatası verdi ve `< 1×10⁻⁴` eşiğini aştı. Hata zaman
   adımının karesiyle (`O(Δt²)`) ölçeklendiğinden eşiği gevşetmek yerine
   `dt = 1,1 s` seçildi; hata `6,46×10⁻⁵`'e düştü. Ders: sayısal test
   fikstürü, test edilen yöntem için yeterince çözünür olmalı; eşik, fiziğin
   doğruluğunu değil, istenen doğruluk hedefini temsil etmeli.
3. **Newton'un üçüncü yasası testinde mutlak eşik yanılgısı.** Üç cisimde
   `Σ m_i a_i` vektörü `4579 N` çıktı; tek tek kuvvetler `~10¹⁹ N`
   mertebesindeydi. Bu, `~3×10⁻¹⁶` bağıl yuvarlama artığıydı; `1 N`'den küçük
   olmasını beklemek fiziksel değil sayısal bir hataydı. Test, artığı kuvvet
   ölçeğinin `1×10⁻¹²`'siyle karşılaştıracak şekilde düzeltildi.
4. **Dünya–Ay başlangıç momentumu neden tam sıfır değil?** JSON'daki ondalık
   sayılar çift duyarlığa yuvarlandığında `M_D·v_D + M_Ay·v_Ay` yaklaşık
   `8,59×10⁹ N·s` kalıyor. Bu, `~1,49×10²⁶ N·s`'lik momentum ölçeğine göre
   `~5,8×10⁻¹⁷` bağıl artıktır; kütle merkezi hızı `~10⁻¹⁵ m/s`'dir. Mutlak
   `1×10⁻³ N·s` eşiği yerine bağıl tolerans kullanıldı.
5. **HUD'da kocaman görünen ama önemsiz momentum sapması.** İlk canlı önizlemede
   `Σp sapması 2,23×10¹¹ N·s` yazıyordu. Mutlak olarak büyük görünse de bağıl
   hata `~10⁻¹⁵` düzeyindeydi. HUD, kullanıcıyı yanıltmamak için mutlak
   `N·s` yerine **bağıl momentum hatasını yüzde olarak** gösterecek şekilde
   değiştirildi: `~10⁻¹² %`. Ders: büyüklükleri bağlamsız sunmak yanlış alarm
   üretebilir.
6. **Sistem görünümünde küçük amber halka.** Uydu izi sistem ölçeğinde
   Dünya'nın çevresinde 11 px yarıçaplı, okunaksız bir halka gibi görünüyordu.
   Gemi-birincil ekran ayrımı 18 px'den küçükken gemi izi çizilmemesi kuralı
   eklendi; uydu küçük bir işaretçi olarak kalıyor. Dünya merkezli görünümde
   tam iz görünmeye devam ediyor. Görsel QA'in somut bir tasarım kararına
   dönüştüğü güzel bir örnek oldu.
7. **Uzun Ay yayı için yakalama süresi.** İlk ekran görüntüsü 216.000 s'de
   (2,5 gün, ~33°) Ay yayı kısa kaldı. Yakalama aracı 360 çağrı × 2000 adımla
   720.000 s'ye (8,33 gün, ~110°) çıkarıldı; 46,7 s sürdü. Bu yalnızca QA
   yakalaması; oyun içinde `5` tuşuyla `10.000×` hıza geçilerek benzer ilerleme
   daha hızlı izlenebilir (tam Ay turu ≈ 236 sn).
8. **HUD'a yeni blok ve dört satırlı efsane eklemek.** Ray yüksekliği 720 px'i
   aşma riski taşıyordu. Telemetri satırlarının dikey boşlukları 8 px'ten 7 px'e
   indirildi, Sistem bloğu kompakt (11 px etiket/değer) kuruldu; ekran
   görüntüsünde rayın 720 px'e oturduğu doğrulandı.

## 5. Bu Aşamada Kullanılan Programlama ve Fizik Kavramları

- **N-cisim problemi ve çift bazlı kuvvet:** Her gövde çifti için tek bir
  ayrım vektörü ve `G/r³` çarpanı hesaplanır; ivmeler zıt işaretle eklenir.
  Bu, Newton'un üçüncü yasasını çift düzeyinde korur ve işi yarıya indirir.
- **Kütle merkezi (barycenter):** `r_cm = Σm_i r_i / Σm_i`,
  `v_cm = Σm_i v_i / Σm_i`. Dış kuvvet yoksa kütle merkezi sabit hızla hareket
  eder; sistem içi kuvvetler birbirini götürür.
- **Dünya–Ay kütle merkezi:** Ay'ın kütlesi Dünya'nın %1,23'ü olduğundan ortak
  kütle merkezi Dünya'nın merkezinden yaklaşık 4.668 km uzakta, yani Dünya'nın
  içindedir. "Ay Dünya'nın etrafında döner" ifadesi bu yüzden yaklaşık bir
  anlatımdır; aslında ikisi de ortak kütle merkezi etrafında döner.
- **Momentum korunumu ve bağıl hata:** Toplam momentum `p = Σm_i v_i`.
  Başlangıç momentumu sıfır olabileceği için bağıl hata, başlangıç momentum
  ölçeği `Σm_i|v_i(0)|`'ye göre tanımlandı. Büyük sayılarda mutlak hata
  anlamsızdır; ölçekli/bağıl hata gerekir.
- **Toplam mekanik enerji ve çift sayımı:** `E = Σ½m_i v_i² − Σ_{i<j} G m_i m_j/r_ij`.
  Potansiyel, her sırasız çifti tam bir kez saymalıdır; çift sayılırsa enerji
  yanlış çıkar. Dairesel iki cisimde analitik toplam enerji
  `−G m₁ m₂ / (2d)`'dir; test bunu doğrular.
- **Simplektik çoklu gövde adımı:** `step_system` önce tüm konumları eski
  ivmelerle ilerletir, sonra yeni konumlarda tüm yeni ivmeleri hesaplar, en
  sonunda hızları eski ve yeni ivmelerin ortalamasıyla günceller. Gövde ve
  gemilerin aynı adımda tutarlı olması için sıra önemlidir.
- **Referans çerçeveleri:** Bir çerçeve, orijin ve eksenlerle tanımlanır.
  Aşama 2'deki gövde merkezli ve kütle merkezli çerçeveler **dönmeyen
  inertial** çerçevelerdir: yalnızca orijin ötelemesi vardır,
  `r' = r − r_orijin`, `v' = v − v_orijin`. Dönen yüzey çerçevesi (ek bir
  dönme dönüşümü) farklı bir kavramdır ve Aşama 19–20'de gelecektir.
  Hız ve enerji çerçeveye bağlıdır; ivme (inertial çerçeveler arasında)
  değişmez.
- **Görünüm çerçevesi ile fizik çerçevesi ayrımı:** Kamera çerçevesi bir
  sunum tercihidir; `Simulation` üzerinde saklanmaz. `WorldCanvas` çizimden
  önce konumları seçili çerçeveye dönüştürür. Yörünge izleri, hareketli
  orijinde doğru görsel geçmiş için o çerçevenin koordinatlarında saklanır ve
  çerçeve değişince sıfırlanır.
- **Türetilmiş teşhisler:** Başlangıç referansları bir kez yakalanır; sapmalar
  her sorguda güncel durumdan hesaplanır. Böylece ek durum kopyası tutmadan
  enerji/momentum/kütle merkezi korunumu izlenebilir.
- **Sayısal yuvarlama ve tolerans seçimi:** `10²⁰ kg` ve `10²⁶ N·s`
  mertebesindeki niceliklerde çift duyarlıkta bile `10⁻¹⁶` bağıl yuvarlama
  vardır. Test eşikleri ve HUD gösterimi buna göre ölçeklenmelidir.
- **Zaman adımı çözünürlüğü:** Ayrık yörünge periyodu, `O(Δt²)` faz hatası
  taşır; test fikstüründe `T/Δt` oranı yeterince büyük seçilmelidir.
- **Genelleştirme ve geriye dönük uyumluluk:** `GravityLab`, `WorldCanvas` ve
  `GravityLabHud` tek gövdeli Aşama 1 sahnesini bozmadan çoklu gövde, dinamik
  stiller, dinamik efsane ve teşhis bloklarını destekleyecek şekilde
  genişletildi; eski sahne aynı betikle yeni bir `scenario_path` ile de
  çalışabiliyor.
- **Test altyapısını test etmek:** GUT'un sessizce atladığı test dosyalarını
  yakalamak için test betiğine çıktı denetimi eklendi. "Testler geçti" demek,
  önce tüm test dosyalarının gerçekten çalıştığından emin olmayı gerektirir.
- **Veri odaklı sunum:** `visual_style` ve `default_frame` senaryo dosyasından
  geliyor; yeni gök cismi eklemek için çizim kodu değiştirmek gerekmiyor.

## 6. Kendini Kontrol Et

1. Dünya–Ay kütle merkezi neden Dünya'nın içindedir? Hangi kütle oranı bunu
   belirler?
2. Kütle merkezi sabit hızla hareket ederken neden `p = 0` olabilir?
3. Neden mutlak momentum sapması yerine `Σm_i|v_i|` ölçeğine göre bağıl hata
   kullanıyoruz?
4. `accelerations_for_bodies` iki gövde için neden zıt işaretli ivme üretir?
   Sabit bir gövde bu hesabı nasıl değiştirir?
5. Dünya merkezli inertial çerçeve ile Dünya yüzeyine sabitlenmiş dönen çerçeve
   arasındaki fark nedir? Hangisi Aşama 2'de var?
6. `T` ile çerçeve değiştirince yörünge izleri neden sıfırlanıyor? Eski izleri
   saklayıp dönüştürmek mümkün mü, bunun bedeli ne olurdu?
7. HUD'daki uydu hızı ile simülasyonun inertial çerçevesindeki uydu hızı neden
   farklı olabilir? Hangisi "gerçek"?
8. 100 turluk testte `dt`'yi büyütürsek enerji ve periyot hatası hangi oranda
   büyür? Hangi hatayı sınırlamak için hangi yöntemi seçmek gerekir?

## 7. Sonraki Aşama İçin Açık Kapılar

Aşama 3'te durum vektöründen yörünge elemanları (`a, e, ω, ν, Ap/Pe, periyot`)
hesaplanacak, konik kesit tahmini çizilecek ve HUD'a yörünge paneli eklenecek.
`Simulation` ve `ReferenceFrames` bu hesap için hazır; birincil gövdeye göre
göreli durum vektörü `ReferenceFrames.to_body_centered` ile elde edilebilir.
Bu aşamaya **kullanıcı onayı olmadan başlanmaz**.

- Sonraki aşama: **Aşama 3 — Yörünge Elemanları ve Konik Kesit Tahmini**
- İlgili yol haritası maddesi: [`ROADMAP.md`](../../ROADMAP.md), Aşama 3.
