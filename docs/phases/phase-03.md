# Aşama 3 Raporu — Yörünge Elemanları ve Konik Kesit Tahmini

**Durum:** Tamamlandı  
**Tarih:** 26 Aralık 2026  
**Çalışma adı:** Kepler Atölyesi  
**Önceki aşama:** [Aşama 2 — N-Cisim Yerçekimi ve Referans Çerçeveleri](phase-02.md)

![Dünya merkezli görünüm: camgöbeği tahmini yörünge, amber geçmiş iz ve Yörünge paneli](../screenshots/phase-03-orbit-earth.png)

![Kütle merkezi görünümü ve Yörünge paneli](../screenshots/phase-03-system.png)

## 1. Amaç ve Sonuç

Aşama 3'ün amacı, bir gemi için bağıl konum ve hızdan 2B Kepler yörünge
elemanlarını çıkarmak, yörüngeyi konik kesit olarak sınıflandırıp çizmek ve
HUD'da bir Yörünge bilgi paneli sunmaktı.

Sonuçta:

- `OrbitalMechanics`, `OrbitalElements` ve `OrbitalElementsResult` saf çekirdek
  modülleri eklendi.
- Dairesel, elips, parabol ve hiperbol yörüngeler sınıflandırılıyor; elips,
  hiperbol ve parabol için durum → eleman → durum gidiş-dönüşü çalışıyor.
  Ters yönlü (retrograde) yörüngeler işaretli açısal momentumla doğru işleniyor.
- Radyal yörünge ve dejenere girdiler NaN üretmeden açık hata kodları döndürüyor.
- Haritada uydunun **osculating** yörüngesi camgöbeği ince bir konik olarak
  çiziliyor; gerçek geçmiş iz amber kalıyor.
- HUD'a **Yörünge** paneli eklendi: Sınıf, Apoapsis, Periapsis, Periyot, Dış
  merkezlik ve Yarı-büyük eksen.
- 18 test dosyasında **123 test / 2596 doğrulama** yeşil.

## 2. Teslimatlar

### 2.1 Çekirdek (`src/core/orbital/`)

- **`orbital_elements.gd` — `OrbitalElements`:**
  - `Classification { CIRCULAR, ELLIPTIC, PARABOLIC, HYPERBOLIC }`
  - `mu_m3_s2`, `specific_energy_j_per_kg`, `specific_angular_momentum_m2_s`
    (işaretli), `semi_major_axis_m`, `eccentricity`, `semi_latus_rectum_m`,
    `argument_of_periapsis_rad`, `true_anomaly_rad`, `radius_m`,
    `periapsis_radius_m`, `apoapsis_radius_m`, `orbital_period_s`
  - `is_bound()`, `is_prograde()`
- **`orbital_elements_result.gd` — `OrbitalElementsResult`:**
  - `Status { OK, RADIAL, INVALID }`, `elements`, `error_code`, `message`
  - `is_ok()`; başarısızlıkta `elements == null`
  - Hata kodları: `radial_orbit`, `invalid_radius`, `invalid_mu`,
    `non_finite_state`
- **`orbital_mechanics.gd` — `OrbitalMechanics`:**
  - `elements_from_state(relative_position, relative_velocity, mu_m3_s2)`
  - `state_from_elements(elements) -> FrameState`
  - `vis_viva_speed(mu_m3_s2, radius_m, semi_major_axis_m)`
  - `sample_conic(elements, max_radius_m, segments = 160) -> Array[Vec2d]`
  - `point_at_true_anomaly(elements, true_anomaly_rad)`

Temel bağıntılar ve işaret kuralları `docs/architecture.md`, Bölüm 4.9'da
ayrıntılıdır. Özet:

```text
ε = ½v² − μ/r
h = r_x v_y − r_y v_x
e_vec = (v_y·h/μ − r_x/r, −v_x·h/μ − r_y/r)
p = h²/μ,  a = −μ/(2ε)
r_p = p/(1+e),  r_a = a(1+e),  T = 2π√(a³/μ)
ν, periapsisten hareket yönünde: ν = sign(h)·atan2(e × r, e · r)
```

### 2.2 Uygulama, Görünüm ve Arayüz

- **`gravity_lab.gd`:** `_refresh_telemetry()` artık birincil gövdeye göre bağıl
  durumdan `OrbitalMechanics.elements_from_state(...)` çağırıp sonucu
  `hud.update_orbit_summary(result)` ile panele veriyor.
- **`gravity_lab_hud.gd`:**
  - `orbit_labels` ve `update_orbit_summary(result)`.
  - `_build_orbit_panel`: Sınıf, Apoapsis, Periapsis, Periyot, Dış merkezlik,
    Yarı-büyük eksen satırları (11 px kompakt satırlar; Sınıf değeri ivory).
  - Sınıf adları Türkçe: `Dairesel`, `Elips`, `Parabol`, `Hiperbol`, `Radyal`,
    `Geçersiz`. (Radyal/geçersizde diğer değerler `—` olur.)
  - Dış merkezlik 6 ondalıkla gösterilir.
  - Yer açmak için: telemetri değerleri 23 → 21 px, satır dikey boşlukları
    7 → 5 px, warp göstergesi 44 → 40 px, efsane tek sütundan 2 sütunlu
    `GridContainer`'a dönüştürüldü; Sistem bloğu üst boşluğu 7 → 6 px.
- **`world_canvas.gd`:**
  - `predicted_orbit_points()`: ilk geminin birincil gövdeye göre elemanlarını
    hesaplar, `sample_conic` ile tam/limitli koniği örnekler ve noktaları
    birincil gövdenin seçili görünüm çerçevesindeki konumuna ekler.
  - `_draw_predicted_orbit()`: odak görünüm alanına 120 px'den yakınsa ve
    koniğin ekrandaki en büyük yarıçapı 18 px'den büyükse camgöbeği ince çizgi
    çizer. Çizim sırası: gövde izleri → tahmini konik → gemi izi (amber) →
    gövde ve gemi simgeleri.
  - `_fit_radius_m`, `_primary_for_vessel()` yardımcıları eklendi.
- **`telemetry_format.gd`:**
  - `format_orbit_distance(m)` — işaretli km, Sonsuz/—, büyük değerlerde
    bilimsel gösterim.
  - `format_period(seconds)` — sn / dk / sa dk / gün seçimi; ∞ ve NaN için `—`.
- **`scripts/capture.ps1`:** Varsayılanlar Aşama 3 ekran görüntülerine güncellendi.

### 2.3 Testler

- Yeni `tests/unit/test_orbital_mechanics.gd` — 9 test:
  dairesel prograde, genel elips, retrograde elips, hiperbol, parabol, radyal
  hata, dejenere/NaN hata kodları, vis-viva, dört konik sınıfında odak-
  doğrultman denklemi.
- `tests/unit/test_telemetry_format.gd` — yörünge uzaklığı ve periyot biçimleme
  testleri eklendi.
- `tests/integration/test_gravity_lab_scene.gd` — Yörünge paneli ilk değerleri
  ve tam dairesel tahmini konik testi eklendi.
- `tests/integration/test_nbody_lab_scene.gd` — Yörünge paneli ilk değerleri,
  çerçeveye göre birincil merkezli tahmini konik, 720p ray yükseklik koruması,
  radyal/geçersiz sonuçta panelin temizlenmesi testleri eklendi.

## 3. Doğrulama Kanıtı

### 3.1 Otomatik testler

Komut: `.\scripts\test.ps1` (Godot 4.8 headless + GUT 9.7.1)

- Test dosyası: **18**
- Test: **123**
- Geçen: **123**, kalan: **0**
- Doğrulama (assert): **2596**
- Çıkış kodu: **0**; atlanmış test dosyası / GUT uyarısı yok.

| Ölçüt | Test eşiği | Sonuç |
|---|---|---|
| Dairesel, elips, retrograde elips, hiperbol, parabol: durum → eleman → durum konum hatası | `< 1×10⁻⁹` bağıl | Geçti (ölçüm aracı çift duyarlık yazdırma çözünürlüğünde `0,0`) |
| Aynı sınıflar: hız gidiş-dönüş hatası | `< 1×10⁻⁹` bağıl | Geçti |
| Elips: `a`, `r_a = a(1+e)`, `r_p = a(1−e)`, `T = 2π√(a³/μ)` | `< 1×10⁻⁹` bağıl (periyot testte `1×10⁻¹²`) | Geçti |
| Elips: `ω = 0,6 rad`, `ν = 1,1 rad` geri kazanımı | `1×10⁻¹²` | Geçti |
| Retrograde elips: `h < 0`, `ω`, `ν` ve gidiş-dönüş | `1×10⁻¹²` / `< 1×10⁻⁹` | Geçti |
| Hiperbol: `ε > 0`, negatif `a`, `r_a = T = ∞`, `r_p` | `1×10⁻¹²` bağıl | Geçti |
| Parabol: `\|ε\| ≈ 0`, `\|e−1\| < 10⁻⁹`, `a = r_a = T = ∞`, `r_p` | `1×10⁻⁹` bağıl | Geçti |
| Vis-viva hızı, dört konik sınıfında durum hızıyla | `1×10⁻¹²` bağıl | Geçti |
| Dört konik sınıfı: odak-doğrultman artığı (her örnek noktası) | `< 1×10⁻⁶ × uzunluk ölçeği` | Geçti |
| Radyal yörünge | `Status.RADIAL`, `error_code = "radial_orbit"`, `elements = null` | Geçti |
| Sıfır yarıçap / sıfır-negatif μ / NaN-sonsuz durum | `invalid_radius` / `invalid_mu` / `non_finite_state` | Geçti |
| HUD rayı asgari yüksekliği | `≤ 720 px` | Geçti (ölçülen `705 px`, 15 px boşluk) |

### 3.2 Görsel doğrulama

`.\scripts\capture.ps1` (yaklaşık 10,4 sn) iki ekran görüntüsü üretti:

- **`phase-03-system.png`** — Kütle merkezi görünümü, `T+ 33:20:00`
  (120.000 s). Ay'ın kütle merkezi çevresindeki yörünge yayı ve sağ panelde
  Yörünge + Sistem blokları görünüyor.
- **`phase-03-orbit-earth.png`** — `T` ile Dünya merkezli görünüme geçildikten
  sonra 22.500 s daha ilerletilmiş görünüm, `T+ 39:35:00`. Uydunun camgöbeği
  tahmini yörüngesi tam elips olarak çiziliyor; amber geçmiş iz yörüngenin
  yaklaşık %85'ini kaplıyor. Yörünge paneli:
  Sınıf `Elips`, Apoapsis `18.371 km`, Periapsis `18.371 km`,
  Periyot `6 sa 53 dk`, Dış merkezlik `0,000004`, Yarı-büyük eksen `18.371 km`.

`0,000004` değeri, Ay'ın uydu üzerindeki küçük gelgit pertürbasyonunun
osculating yörüngeyi çok hafif eliptikleştirdiğini gösterir. Başlangıçta
(eğitim yokken) sınıflandırma tam `Dairesel` ve dış merkezlik `0,000000`'dır;
entegrasyon testleri bu başlangıç değerlerini doğrular.

### 3.3 Çalıştırma duman testleri

- `.\scripts\run.ps1 --resolution 1280x720 --quit-after 120` (ana sahne:
  `boot.tscn` → `nbody_lab.tscn`) → çıkış kodu 0, konsolda hata yok.
- `.\scripts\run.ps1 --resolution 1280x720 --quit-after 30 res://scenes/gravity_lab.tscn`
  (Aşama 1 sahnesi) → çıkış kodu 0.

## 4. Karşılaşılan Sorunlar ve Çözümler

1. **HUD rayına yeni panel sığdırmak.** Aşama 2 sonunda rayın asgari yüksekliği
   665 px'ti (720 px pencerede 15 px boşluk). Altı satırlık bir Yörünge paneli
   (≈ 124 px) doğrudan eklenirse ray 789 px'e taşacaktı. Çözüm: telemetri
   değerleri 23 → 21 px, satır dikey boşlukları 7 → 5 px, warp 44 → 40 px,
   efsane tek sütundan iki sütunlu ızgaraya (72 → 34 px) alındı; Yörünge ve
   Sistem blokları 11 px kompakt satırlarla kuruldu. Probe ile asgari yükseklik
   705 px ölçüldü ve `hud._rail.get_combined_minimum_size().y <= 720.0` testi
   eklendi. Ders: arayüz bütçesi de ölçülmeli ve testle korunmalı.
2. **"Elips" ama dış merkezlik "0,00000".** 5 ondalıkla gösterim, ≈ `4×10⁻⁶`
   dış merkezliği sıfır gösteriyordu; sınıflandırma ise `1×10⁻⁹` eşiği yüzünden
   `Elips` diyordu. Çözüm: dış merkezlik 6 ondalıkla gösterildi
   (`0,000004`). Bu aynı zamanda osculating elemanların N-cisim
   pertürbasyonuyla değiştiğini görünür kılan iyi bir öğretim aracı oldu.
3. **Hiperbol/parabol örneklemede asimptot.** Sabit bir `ν` aralığı seçmek,
   hiperbolde `1 + e·cosν → 0` olduğu için devasa veya sonsuz yarıçaplara yol
   açabilirdi. Çözüm: `r(ν) ≤ max_radius` koşulundan
   `ν_limit = acos((p/max_radius − 1)/e)` türetildi; eğri
   `[−ν_limit, +ν_limit]` aralığında simetrik örneklendi. Testte her noktanın
   yarıçapı sınırın altında ve odak-doğrultman artığı `< 10⁻⁶ × ölçek`.
4. **Retrograde yörüngelerde açı işareti.** Standart prograde formülleri
   `h < 0` iken periapsis argümanını ve gerçek anomaliyi ters işaretli verir.
   Çözüm: `ν = sign(h)·atan2(e × r, e · r)` ve durum kurulumunda
   `θ = ω + sign(h)·ν` kullanıldı; ayrıca retrograde elips gidiş-dönüş testi
   eklendi. `h` işaretli saklandığı için `true_anomaly` her iki yönde de
   hareket boyunca artar.
5. **Dairesel yörüngede `ω` tanımsızlığı.** `e ≈ 0` iken periapsis yönü
   tanımsızdır; `e_vec` gürültüsünden rasgele bir `ω` çıkar. Çözüm: dairesel
   sınıfta `e = 0`, `ω = 0`, `a = p`, `ν = sign(h)·atan2(y, x)` kanonik olarak
   seçildi. Böylece dairesel yörünge de gidiş-dönüş testini geçer.
6. **Parabolik sınır.** Tam `ε = 0` sayısal olarak nadiren elde edilir; enerjiyi
   mutlak bir eşikle sıfırla karşılaştırmak ölçekten bağımsız olmazdı. Çözüm:
   `|ε| ≤ 1×10⁻¹⁰·(μ/r)` bağıl eşiği kullanıldı. Parabolik sınıfta `a = r_a = T = ∞`
   olur, fakat gerçek `e`, `p`, `ω`, `ν` korunduğu için durum kurulumu yine
   çalışır.
7. **Sistem görünümünde küçük konik kalabalığı.** Dünya–Ay sistem görünümünde
   uydunun 12.000 km yörüngesi ekranda ≈ 12 px yarıçaplıdır; ne izi ne de
   tahmini koniği okunaklıdır. Çözüm: konik, ekrandaki en büyük yarıçapı
   18 px'den küçükse veya odak görünüm dışındaysa çizilmez. Dünya merkezli
   görünümde tam boyutla görünür. `predicted_orbit_points()` yine de her
   çerçevede doğru noktaları döndürür; testler bunu doğrular.

## 5. Bu Aşamada Kullanılan Programlama ve Fizik Kavramları

- **Özgül enerji ve açısal momentum:** İki cisimli harekette `ε` ve `h`
  hareketin iki korunumlu niceliğidir; yörüngenin boyutunu (`a = −μ/2ε`) ve
  açısal momentumunu (`h = r × v`) belirler. Bunlar olmadan sınıflandırma ve
  periyot çıkarılamaz.
- **Dış merkezlik vektörü (Laplace–Runge–Lenz vektörü):** `e_vec` hem
  dış merkezliğin büyüklüğünü hem de periapsisin yönünü tek vektörde taşır.
  Kapalı yörüngede sabit kalır; yönü periapsise, büyüklüğü `e`'ye eşittir.
- **Enerji ile konik sınıflandırması:** `ε < 0` bağlı (dairesel/elips),
  `ε = 0` parabol, `ε > 0` hiperbol. Pratikte `ε = 0` yerine `μ/r` ölçeğine
  göre bağıl tolerans kullanılır. Dairesel ayrımı `e` üzerinden yapılır.
- **Kepler yörünge denklemi:** `r(ν) = p/(1 + e·cosν)`. Bu tek denklem dört
  konik sınıfını da kapsar; odak orijindedir. `p = a(1−e²)` bağlı yörüngede
  yarı-boyuttur; hiperbolde de `p = h²/μ` pozitif kalır.
- **Periapsis argümanı ve gerçek anomali:** 2B'de yörünge düzlemi tek olduğu
  için eğim ve düğüm yoktur; konum iki açıyla (`ω`, `ν`) belirlenir.
  Retrograde harekette `ν`'nin hareket yönünde artması için `sign(h)`
  çarpanı gerekir. Bu, "formülü kopyalamak" yerine koordinat geometrisini
  düşünmeyi gerektiren güzel bir örnekti.
- **Durum vektöründen elemanlara ve geri:** Bir yörüngeyi iki farklı temsille
  (konum+hız ve elemanlar) ifade etmek ve aralarında dönüşüm yapmak, kayıt,
  manevra planlama, yayılım ve görselleştirme için temel araçtır. Gidiş-dönüş
  testi, iki gösterimin aynı bilgiyi taşıdığını kanıtlar.
- **Vis-viva:** `v² = μ(2/r − 1/a)`; enerjinin hıza dönüşmüş hâlidir. `a = ∞`
  için `v_kaçış = √(2μ/r)` elde edilir.
- **Odak-doğrultman özelliği:** Konik üzerindeki her noktanın odak uzaklığı,
  doğrultuya olan uzaklığın `e` katıdır: `r = p − e·(r·p̂_peri)`. Çizilen
  noktaların gerçekten doğru konik üzerinde olduğunu bağımsız bir denklemle
  doğrulamak için bu özelliği kullandık.
- **Osculating elemanlar ve pertürbasyon:** N-cisim hareketinde yörünge tam bir
  Kepler koniği değildir. Her an, o andaki duruma karşılık gelen iki-cisim
  elipsi "osculating" yörüngedir. Ay'ın küçük çekimi bu elipsin dış merkezliğini
  `10⁻⁶` mertebesinde değiştirir; HUD'da `Elips` + `0,000004` görmek doğru
  fiziğin işaretidir.
- **Açık sonuç tipleri ve hata kodları:** GDScript'te istisna olmadığı için
  `OrbitalElementsResult` kullanıldı. Hata durumunda `elements == null` olması,
  çağıranın yarım/NaN'lı bir eleman nesnesiyle çalışmasını engeller; UI eski
  değerleri `—` ile temizler.
- **Saf fonksiyonlarla test edilebilirlik:** Orbital modül Godot düğümü
  kullanmaz; testler onu doğrudan çağırır. Test üreteci (`_solve_kepler_state`)
  üretim kodundan bağımsız yazıldı; böylece aynı hata hem üreticide hem
  çözücüde tekrarlanıp testi yanlışlıkla geçiremez.
- **Görsel kodlama:** Tahmin (camgöbeği ince konik) ile geçmiş (amber kalın iz)
  aynı haritada ayrı renk ve kalınlıkla kodlandı; çizim sırası geçmişin tahmin
  üzerine binmesini sağlıyor. Okunaksız küçük ölçekte çizim gizlenerek görsel
  gürültü önlendi.
- **Arayüz bütçesi ve düzen:** Sabit yükseklikli bir panelde yeni bilgi eklemek
  için tipografi, boşluk ve efsane düzeni yeniden dengelendi; asgari yükseklik
  ölçülüp regresyon testiyle korundu.

## 6. Kendini Kontrol Et

1. Dairesel yörüngede `a = −μ/(2ε) = p` neden doğrudur? `ε = −½v²` bunu nasıl
   açıklar?
2. Dış merkezlik vektörünün yönü ve büyüklüğü neyi temsil eder? Neden sabittir?
3. `ε < 0`, `ε = 0`, `ε > 0` hangi konik sınıflarına karşılık gelir? Pratikte
   neden bağıl tolerans gerekir?
4. Retrograde bir yörüngede `ω` ve `ν` tanımlarını değiştirmeseydik durum
   kurulumunda hangi hata oluşurdu?
5. `e = 0` iken `ω` neden tanımsızdır? Dairesel yörüngede hangi kanonik seçimi
   yaptık?
6. Odak-doğrultman denklemi `r = p − e·(r·p̂_peri)` neden her konik için
   geçerlidir?
7. HUD'da uydu yörüngesi başlangıçta `Dairesel` iken bir süre sonra `Elips`,
   `e = 0,000004` görünüyor. Bu bir hata mıdır? Osculating eleman kavramıyla
   açıklayın.
8. Hiperbol örneklemesinde `ν_limit`'i `max_radius`'tan türetmek yerine sabit
   bir aralık seçseydik hangi sayısal/görsel sorunlar çıkardı?

## 7. Sonraki Aşama İçin Açık Kapılar

Aşama 4'te itkisiz uçuş Kepler denklemiyle analitik olarak yayılacak, zaman
hızı `1.000.000×` seviyesine çıkarılacak ve olay yakınında otomatik yavaşlama
gelecek. `OrbitalMechanics` bu yayılım için gerekli eleman dönüşümlerini ve
konik örneklemeyi zaten sağlıyor; sıradaki adım Kepler denkleminin çözümü
(universal değişkenler veya eliptik/hiperbolik durumlar için ayrı çözücüler)
ve zaman hızı programlayıcısıdır.

Bu aşamaya **kullanıcı onayı olmadan başlanmaz**.

- Sonraki aşama: **Aşama 4 — Zaman Hızlandırma ve Analitik Yörünge Yayılımı**
- İlgili yol haritası maddesi: [`ROADMAP.md`](../../ROADMAP.md), Aşama 4.
