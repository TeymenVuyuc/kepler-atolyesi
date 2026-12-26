# Öğrenme Günlüğü

Her aşamanın sonunda "ne yaptık, hangi kavramları kullandık ve neden?" sorusunun
kısa cevabı buraya eklenir. Ayrıntılı anlatım ilgili `docs/phases/phase-NN.md`
dosyasındadır.

## Aşama 1 — Temel Kurulum ve Yerçekimi Laboratuvarı (25 Aralık 2026)

**Tek cümlelik özet:** Motor bağımsız, deterministik ve test edilebilir bir
yerçekimi simülasyon çekirdeği kurduk; bunu çalışan bir 2B "Yerçekimi
Laboratuvarı" arayüzüne bağladık.

### Öğrendiğimiz/kullandığımız kavramlar

| Kavram | Bu projedeki karşılığı | Neden önemli? |
|---|---|---|
| Katmanlı mimari | `core ← app ← view/ui` | Fizik motoru UI ve sahneden bağımsız test edilebilir |
| Bağımlılık yönü | `core` Godot düğümü tanımaz | Değişikliklerin etkisi sınırlı kalır |
| Değer benzeri vektör | `Vec2d` yeni nesne döndürür | İstenmeyen paylaşımlı değişiklikleri önler |
| Çift duyarlık | `Vec2d.x/y` GDScript `float` | `Vector2` 32-bit olduğu için yörünge ölçeğinde yetersiz |
| Newton çekimi | `GravityField.acceleration_at` | Süperpozisyonlu gerçek ivme hesabı |
| Özgül enerji | `Simulation.specific_energy_of` | Bağlı yörünge testi ve HUD göstergesi |
| Simplektik integratör | `VelocityVerletIntegrator` | Uzun yörüngelerde enerji kararlılığı |
| Sabit adım + accumulator | `FixedStepAccumulator` | Değişken FPS'ten bağımsız, deterministik fizik |
| Tamsayı zaman hızı | `SimulationHost.WARP_LEVELS` | Zaman hızı adım boyutunu değil, adım sayısını değiştirir |
| Determinizm | 3000 adım bit düzeyinde eşitlik testi | Kayıt, tekrar oynatma ve güvenilir test |
| Veri odaklı tasarım | `gravity_lab.json` + `ScenarioLoader` | İçerik kodu değiştirmeden eklenebilir |
| Şema doğrulama | `ScenarioLoadResult` hata listesi | Dış veri çökme yerine açık hata üretir |
| Üretici fonksiyonu | `ScenarioData.build_simulation()` | Her sıfırlama taze ve bağımsız durum verir |
| Gözlemci / sinyal | `SimulationHost` sinyalleri | Görünüm, çekirdeği değiştirmeden haberdar olur |
| Projeksiyon | `OrbitCamera.world_to_screen` | Dünya metreleri ile ekran pikselleri arası dönüşüm |
| Prosedürel çizim | `WorldCanvas._draw()` | Harici görsel dosyası olmadan özgün görsel dil |
| Tasarım belirteçleri | `UiTokens` | Renk, yazı tipi ve düzenin tek kaynağı |
| TDD | Kırmızı → yeşil → temizle | Testin gerçekten bir şeyi koruduğu kanıtlanır |
| Toleranslı test | `assert_almost_eq` | Kayan noktalı sonuçları doğru karşılaştırma |
| Görsel QA | Ekran görüntüsü + düğüm ölçümü | Yerleşim hataları birim testlerden kaçabilir |

### Kendini kontrol et

1. Zaman hızını `10.000×` yapınca adım süresi neden değişmez? Değişseydi
   yörünge doğruluğu nasıl etkilenirdi?
2. `Vector2` yerine neden `Vec2d` kullanıyoruz? 32-bit float 1 AU'da yaklaşık
   hangi çözünürlüğü verir?
3. Velocity Verlet ile açık Euler arasındaki fark enerji grafiğinde nasıl
   görünür?
4. `autowrap_mode` açık bir etiket neden konteynerin minimum yüksekliğini
   şişirebilir?
5. `ScenarioLoader` neden hata durumunda istisna fırlatmıyor? GDScript'te
   bunun yerine ne kullanıyoruz?
6. `SimulationHost` HUD'dan haberdar olmasaydı mimari nasıl değişirdi? Bu
   bağımlılığı sinyalle nasıl tersine çevirdik?

### Sonraki aşama için merak

- İki gök cismi birbirini çektiğinde kütle merkezi neden sabit hızla hareket
  eder? Bunu test edilebilir bir korunum yasasına nasıl çeviririz?

---

## Aşama 2 — N-Cisim Yerçekimi ve Referans Çerçeveleri (25 Aralık 2026)

**Tek cümlelik özet:** Sabit birincil gövde sınırlamasını kaldırıp karşılıklı
N-cisim çekimini, kütle merkezi/momentum/enerji teşhislerini ve gövde merkezli
referans çerçevelerini ekledik; Dünya–Ay laboratuvarında `T` ile çerçeve
değiştirebiliyoruz.

### Öğrendiğimiz/kullandığımız kavramlar

| Kavram | Bu projedeki karşılığı | Neden önemli? |
|---|---|---|
| N-cisim problemi | `GravityField.accelerations_for_bodies` | Her gövde diğer tüm gövdeleri çeker; çift bazlı hesap kuvveti simetrik tutar |
| Newton'un üçüncü yasası | Eşit-zıt çift ivmeleri, `test_nbody_gravity` | Sistem içi kuvvetler toplam momentumu korur |
| Kütle merkezi | `ReferenceFrames.barycenter`, `Simulation.center_of_mass` | Dış kuvvet yoksa sabit hızla hareket eder; Dünya–Ay'da Dünya'nın içindedir |
| Momentum ölçeği ve bağıl hata | `linear_momentum_relative_error` | Sıfır başlangıç momentumunda bile anlamlı, ölçekten bağımsız hata |
| Toplam mekanik enerji | `total_kinetic_energy_j`, `pairwise_potential_energy_j` | Çiftler bir kez sayılmalı; dairesel ikilide `E = −Gm₁m₂/(2d)` |
| Simplektik çoklu adım | `VelocityVerletIntegrator.step_system` | Gövde ve gemiler aynı adımda tutarlı ilerler; enerji sınırlı bantta kalır |
| Teşhis (diagnostics) | `relative_energy_drift`, `center_of_mass_drift_m` | Korunum yasalarının sayısal kalitesini canlı ölçer |
| Referans çerçevesi | `FrameState`, `ReferenceFrames` | Aynı hareket farklı orijinlerde farklı konum/hız verir |
| Gövde merkezli inertial çerçeve | `to_body_centered` / `from_body_centered` | Dünya'ya göre yörünge ve hız; eksenler dönmez |
| Barycentric çerçeve | `to_barycentric` / `from_barycentric` | Tüm sistemi kütle merkezi etrafında görme |
| Dönen çerçeve ayrımı | Henüz yok; Aşama 19–20 | Yüzey çerçevesi ek dönme dönüşümü ister |
| Görünüm çerçevesi | `WorldCanvas.frame_id`, `T` eylemi | Sunum tercihi; simülasyon durumunu kirletmez |
| Çerçeveye özel iz | `_body_trails`, `trail` | Hareketli orijinde görsel geçmiş doğru kalır |
| Mutlak vs bağıl tolerans | `test_nbody_gravity`, `test_scenario_loader` | Büyük sayılarda yuvarlama artığı mutlak eşiği aşabilir |
| Zaman adımı çözünürlüğü | Sentetik ikili `dt = 1,1 s` seçimi | Periyot hatası `O(Δt²)`; fikstür yeterince çözünür olmalı |
| Test altyapısının denetimi | `test.ps1` GUT uyarı/atlanmış dosya kontrolü | GUT parse hatası olan dosyayı atlayıp 0 dönebilir |
| Veri odaklı sunum | `visual_style`, `default_frame`, dinamik efsane | Yeni gövde için çizim kodunu değiştirmeden senaryo eklenir |
| Geriye dönük uyumluluk | `gravity_lab.tscn` hâlâ çalışıyor | Yeni genelleştirmeler eski aşamayı bozmamalı |

### Kendini kontrol et

1. Dünya–Ay kütle merkezi neden Dünya'nın içindedir?
2. `Σ m_i a_i` neden sıfır olmalıdır? Sabit gövdeler bu korunumu nasıl etkiler?
3. Toplam enerjide potansiyel terimini her sıralı çift için toplasaydık ne olurdu?
4. Gövde merkezli inertial çerçeve ile dönen yüzey çerçevesi arasındaki fark nedir?
5. HUD'daki uydu hızı hangi çerçeveye göre? Inertial çerçevedeki hızı neden farklı?
6. Neden mutlak momentum sapması yerine bağıl hata kullanıyoruz? HUD'da neden bu değiştirildi?
7. `T` ile çerçeve değişince izler neden sıfırlanıyor?

### Sonraki aşama için merak

- Bir yörüngenin şeklini (elips mi, hiperbol mü?) yalnızca konum ve hızdan
  nasıl çıkarırız? Enerji ve açısal momentum bu sınıflandırmada neden belirleyici?

---

## Aşama 3 — Yörünge Elemanları ve Konik Kesit Tahmini (26 Aralık 2026)

**Tek cümlelik özet:** Bağıl konum ve hızdan 2B Kepler elemanlarını çıkardık,
yörüngeleri konik kesit olarak sınıflandırıp örnekledik ve bunları HUD Yörünge
paneline ve haritadaki camgöbeği tahmini yörünge çizgisine bağladık.

### Öğrendiğimiz/kullandığımız kavramlar

| Kavram | Bu projedeki karşılığı | Neden önemli? |
|---|---|---|
| Özgül enerji ve açısal momentum | `ε = ½v² − μ/r`, `h = r_x v_y − r_y v_x` | Yörüngenin boyutunu ve açısal momentumunu belirleyen iki korunumlu nicelik |
| Dış merkezlik vektörü | `e_vec = (v_y·h/μ − r_x/r, −v_x·h/μ − r_y/r)` | `e` büyüklüğü ve periapsis yönünü tek vektörde taşır |
| Konik sınıflandırma | `CIRCULAR`, `ELLIPTIC`, `PARABOLIC`, `HYPERBOLIC` | Enerji işareti + `e` eşiği; parabolikte bağıl enerji toleransı |
| Kepler yörünge denklemi | `r(ν) = p/(1+e·cosν)` | Dört konik sınıfını da tanımlayan tek kutupsal denklem |
| Periapsis argümanı ve gerçek anomali | `ω`, `ν`; `ν = sign(h)·atan2(e×r, e·r)` | 2B'de yönelim; retrograde için işaret düzeltmesi |
| Durum ↔ eleman dönüşümü | `elements_from_state`, `state_from_elements` | Gidiş-dönüş testi iki gösterimin eşdeğerliğini kanıtlar |
| Kanonik dairesel elemanlar | `ω=0`, `e=0`, `a=p`, `ν=sign(h)·θ` | `e=0` tekilliğini giderir, dairesel yörüngede gidiş-dönüş sağlar |
| Vis-viva | `vis_viva_speed(μ, r, a)` | Enerji-hız bağıntısı; `a=∞` kaçış hızını verir |
| Odak-doğrultman özelliği | `r = p − e·(r·p̂_peri)` | Çizilen konik noktalarının doğruluğunu bağımsız doğrular |
| Açık sonuç ve hata kodları | `OrbitalElementsResult`: `OK`, `RADIAL`, `INVALID` | Radyal/dejenere durumlarda NaN'lı eleman yerine açık hata |
| Osculating elemanlar | HUD Yörünge paneli, camgöbeği konik | N-cisim pertürbasyonu elemanları hafifçe değiştirir; bu doğru fiziktir |
| Tahmin ile geçmişi ayırma | Camgöbeği ince konik / amber kalın iz | Görsel kodlama: ne olacağı ile ne olduğu ayrı okunur |
| Bağımsız test üreteci | `_solve_kepler_state` testte ayrı formüllerle | Üretim koduyla aynı hatayı paylaşıp yanlış yeşil vermeyi önler |
| Arayüz bütçesi | Ray 705 px ≤ 720 px; 2 sütunlu efsane, 21 px değerler | Yeni panel eklerken düzeni taşırmamak ve testle korumak |
| Görsel QA | Ekran görüntüsünde `Elips` + `e=0,000004` tutarlılığı | 5 ondalık gizliyordu; 6 ondalık pertürbasyonu görünür kıldı |

### Kendini kontrol et

1. Dairesel yörüngede neden `ε = −½v² = −μ/(2r)` olur?
2. `e_vec` neden periapsis yönünü gösterir ve kapalı yörüngede neden sabittir?
3. `ε = 0` tam olarak yakalanamıyorsa parabolik sınıflandırmayı nasıl yaparız?
4. Retrograde harekette `ν`'yi `sign(h)` ile düzeltmezsek durum kurulumu neden
   yanlış çıkar?
5. Odak-doğrultman denklemi ile kutupsal `r(ν)` denklemi arasındaki bağ nedir?
6. Uydu yörüngesi başlangıçta daireselken neden bir süre sonra `Elips`,
   `e = 0,000004` görünür? Bu bir hata mıdır?
7. Hiperbol örneklemesinde `ν_limit` seçimi hangi iki hatayı (sonsuz yarıçap ve
   eksik yay) birlikte önler?

### Sonraki aşama için merak

- Belirli bir süre sonra uydunun nerede olacağını, adım adım entegrasyon
  yapmadan yalnızca elemanlardan nasıl bulabiliriz? Kepler denklemini çözmek
  neden gerekiyor?

---

## Aşama 4 — Zaman Hızlandırma ve Analitik Yörünge Yayılımı (26 Aralık 2026)

**Tek cümlelik özet:** İtkisiz uzun yayları evrensel değişkenli Kepler
denklemiyle analitik olarak yaydık, zaman hızını `1.000.000×`'e çıkardık ve
olayları kaçırmayan otomatik yavaşlama/telafi mekanizması kurduk.

### Öğrendiğimiz/kullandığımız kavramlar

| Kavram | Bu projedeki karşılığı | Neden önemli? |
|---|---|---|
| Evrensel Kepler denklemi | `KeplerPropagator.propagate` | `e=1` ve `a→∞` tekillikleri olmadan dört konik sınıfını da yayar |
| Stumpff fonksiyonları | `stumpff_c2`, `stumpff_c3` | `z≈0`'da seri, dışında kapalı form; parabol/hiperbol geçişini pürüzsüzleştirir |
| Lagrange `f, g` fonksiyonları | Yeni konum/hız kurulumu | Durum vektörünü elemanlara dönüştürmeden yaymayı sağlar |
| Zaman tersinirliği | `Δt` ve `−Δt` testleri | Yöntemin simetrik ve tutarlı olduğunu bağımsız doğrular |
| Bağımsız referans çözücüler | Testte klasik/hiperbolik Kepler ve Barker | Üretim koduyla aynı hatayı paylaşıp yanlış yeşil vermeyi önler |
| Analitik kıyı yayılımı | `KeplerCoastPropagator` | ≤2 gövde ve gemilerde sabit adım harcamadan `1.000.000×` hız |
| On-rails yaklaşımı | Gemi `μ=G·M_birincil` ile sürüklenir | Kıyı modunda çok gövde pertürbasyonu ihmal edilir; Aşama 7'de SOI ile genelleşir |
| Atomik yayılım | `advance()` başarısızsa hiçbir şey değişmez | Kısmi güncellenmiş durumdan kaçınır |
| İvme önbelleği tazeleme | `Simulation.refresh_accelerations()` | Analitik sıçramadan canlı Velocity Verlet'e dönüşte ilk adım doğru olsun |
| Analitik olay zamanı | `CoastEventScheduler` | Apsis/yarıçap geçişleri Kepler denkleminden tam hesaplanır; warp'tan bağımsız |
| Olay güdümlü zaman denetimi | `SimulationHost` | Olay öncesi yavaşlama, olaya tam ulaşma, artığı sonraki karede telafi |
| Efektif vs istenen warp | `warp_multiplier` / `effective_warp_multiplier()` | Kullanıcı tercihi korunur, olay yakınında güvenli hız uygulanır |
| Performans bütçesi | 20 gemi 1.000.000× ölçüm testi | Analitik yayılımın kare bütçesine sığdığını kanıtlar |
| Arayüz genişlik bütçesi | Warp 32 px + ayrı mod satırı | `1.000.000×` yazısı dar rayı taşırmasın; sağ değerler görünür kalsın |
| Zorluk hedefi | `docs/difficulty.md`, ROADMAP | Spaceflight Simulator seviyesinde erişilebilirlik; ileride Normal/Zor/Gerçekçi |

### Kendini kontrol et

1. Evrensel Kepler denkleminde `z = αχ²` nasıl tanımlanır ve `α=0` parabolde
   denklem neden tekillik taşımaz?
2. Hiperbolik yörüngede ileri `Δt` sonra geri `−Δt` yapıldığında neden aynı
   duruma dönülür?
3. Kıyı modunda Dünya–Ay uydusu neden Ay'ın pertürbasyonunu hissetmez? Bu
   yaklaşım hangi aşamada ve nasıl düzeltilecek?
4. Otomatik yavaşlama olmasaydı 1.000.000× hızda bir karede kaç saniye
   ilerlenirdi ve 206.850 s'deki apoapsis neden atlanabilirdi?
5. `pending_coast_time_s` neden aynı karede tüketilmiyor? Hemen tüketmek hangi
   garantiye zarar verir?
6. 20 gemiyi 1.000.000× hızda sabit adımla ilerletmek saniyede kaç adım
   gerektirirdi? Bu yüzden neden Kepler yayılımı kullanıyoruz?
7. Kullanıcı `1.000.000×` isterken HUD'un büyük göstergesi neden `1.000×`
   gösterebilir? Bunu kullanıcıya açıklayan ikinci satır nedir?

### Sonraki aşama için merak

- Deterministik bir simülasyonu kaydedip aynı komutlarla yeniden oynatmak için
  hangi durumların saklanması gerekir? Rastgelelik tohumları ve kayan noktalı
  değerler kayıtta nasıl güvenle korunur?

---

## Şablon (sonraki aşamalar için)

```markdown
## Aşama N — Başlık (Tarih)

**Tek cümlelik özet:**

### Öğrendiğimiz/kullandığımız kavramlar
| Kavram | Projedeki karşılığı | Neden önemli? |
|---|---|---|

### Kendini kontrol et
1.

### Sonraki aşama için merak
-
```
