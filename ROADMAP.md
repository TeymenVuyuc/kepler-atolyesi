# Kepler Atölyesi — 50 Aşamalık Yol Haritası

> Gerçekçi fizik tabanlı, 2B uzay ve roket mühendisliği simülasyonu.
> Bu belge yaşayan bir plandır: her aşama tamamlandıkça durum, test sonuçları ve
> öğrenme notları burada ve `docs/phases/` altında güncellenir.

## Nasıl Çalışıyoruz?

1. **Sıra korunur, onay beklenmez.** Kullanıcı (26 Aralık 2026) aksini
   söyleyene kadar, mevcut aşamanın kapanış kapısı tamamlandıktan sonra sonraki
   aşamaya onay beklenmeden geçilir. Yalnızca kullanıcının tercihini gerektiren
   kapsam/isim/görsel yön gibi kararlarda danışılır.
2. **Her aşama bir dikey dilimdir.** Aşama; hedef, çalışan yazılım, testler,
   belge ve öğretici özetle kapanır. Sadece "kod yazıldı" demek yeterli değildir.
3. **Test önce yazılır.** Yeni davranış için önce başarısız olan test yazılır,
   testin doğru sebepten kırmızı olduğu görülür, sonra minimum kod yazılır.
4. **Çekirdek motordan bağımsızdır.** `src/core/` içindeki fizik ve simülasyon
   kodu sahne ağacına, ekrana veya ses sistemine bağımlı olmaz.
5. **SI birimleri kullanılır.** Metre, kilogram, saniye, Newton, Joule. Biçimleme
   yalnızca arayüz katmanında yapılır (`src/ui/telemetry_format.gd`).
6. **Çıktı kanıtlanır.** Her aşama sonunda `scripts/test.ps1` yeşil olmalı,
   oynanış kabul senaryosu çalıştırılmalı ve ekran görüntüsü/rapor alınmalıdır.
7. **Özgünlük.** Görsel ve işitsel varlıklar prosedürel veya lisansı belgelenmiş
   özgün içeriklerden oluşur; üçüncü taraf oyun varlıkları kullanılmaz.

### Aşama Kapanış Kapısı

Her aşama şu kapıdan geçmeden kapanmaz:

- [ ] Aşamanın tüm otomatik testleri yeşil; `scripts/test.ps1` sıfır çıkış kodlu.
- [ ] Yeni davranışlar için birim + entegrasyon testleri mevcut.
- [ ] Oynanış/kabul senaryosu çalıştırıldı; ekran görüntüsü veya ölçüm raporu var.
- [ ] Konsol hatasız; belgelenmiş uyarılar dışında uyarı yok.
- [ ] `README.md`, `docs/architecture.md`, `docs/phases/phase-NN.md` güncel.
- [ ] Kullanıcıya "ne yapıldı + hangi kavramlar kullanıldı" özeti anlatıldı.
- [x] Kullanıcıya öğretici özet verildi; sonraki aşamaya geçiş için ayrıca onay
  gerekmez (kullanıcı tercihi gereken kararlar hariç).

### Durum Göstergeleri

- `[x]` Tamamlandı ve doğrulandı
- `[~]` Üzerinde çalışılıyor
- `[ ]` Planlandı

## Zorluk ve Erişilebilirlik Hedefi (Spaceflight Simulator Seviyesi)

Oyunun hedef zorluğu **Spaceflight Simulator (SFS)** ile aynı sınıftır:
"öğrenmesi kolay, ustalaşması zor." Temel hedef, oyuncunun ilk roketini dakikalar
içinde fırlatabilmesi; yörünge, transfer ve iniş gibi ileri görevlerde ise
zamanla ustalaşmasıdır. Zorluk, gerçekçi fiziği sulandırarak değil; görsel geri
bildirim, açık varsayılanlar ve isteğe bağlı zorluk seviyeleriyle yönetilir.

Araştırma notları (Aralık 2026):

- SFS, Steam'de "Easy to pick up, hard to master" olarak konumlanır; ilk roket
  dakikalar içinde fırlatılabilir, farklı gezegenlere iniş ustalık ister.
- Haritadaki **yörünge çizgisi** ve hedefe kilitlenen transfer göstergesi
  sayesinde oyuncu karmaşık hesaplar yapmadan "çizgiyi izleyerek" öğrenir.
- Varsayılan Normal zorlukta gezegen sistemi 1:20 ölçeklidir; Zor 1:10,
  Gerçekçi 1:1 ölçek kullanır. Yani erişilebilir varsayılan, gerçek ölçekten
  daha küçük ve daha bağışlayıcı bir evrendir.
- Oyun içi ipuçları sınırlıdır; oyuncular örnek roketler, 20 görev/başarım ve
  deneme-yanılma ile öğrenir. Kontrollerin öğrenilmesi bir miktar zaman alır.

Tasarım sonuçları (tüm aşamalarda geçerli):

- **Varsayılan Normal zorluk erişilebilir olacak.** Yörünge çizgisi, tahmini
  konik, olay sayacı, otomatik yavaşlama, fırlatma öncesi eksik parça uyarıları
  ve örnek roketler oyuncuya hazır verilecek; matematik yapmak zorunlu olmayacak.
- **Roket kurulumu ve uçuş kontrolü sezgisel olacak.** Basit bir kapsül + tank +
  motor + ayrıştırıcı yığını ile yörüngeye çıkmak mümkün olmalı; karmaşık
  parçalar ilk uçuşlar için zorunlu tutulmayacak.
- **Zorluk isteğe bağlı derinleşecek.** Faz 40'ta SFS benzeri Normal / Zor /
  Gerçekçi ön ayarları planlanır; iletişim ağı, yaşam desteği, arıza, ısı
  kalkanı gibi sistemler Normal'de bağışlayıcı, üst zorluklarda sert olur.
- **Gerçek ölçek kararı Faz 28/40'ta netleşecek.** Laboratuvarlar gerçek
  fiziksel sabitlerle kalır; kariyer/oyun evreni için Normal'de SFS benzeri
  kompakt ölçek seçeneği değerlendirilecek (bu, oyuncunun tercihine en çok
  ihtiyaç duyulan karar olduğunda ayrıca danışılacaktır).
- **Öğrenme eğrisi yumuşatılacak.** Faz 43 etkileşimli eğitimler ve sözlük,
  Faz 22 uçuş HUD'u ve Faz 25 manevra arayüzü SFS'deki gibi görsel ve adım adım
  olacak; oyuncuya ham formül ezberletilmeyecek.

## Mimari Özet

```text
src/core/    Saf GDScript alan katmanı: matematik, fizik, model, simülasyon
src/app/     Godot'a bağlanan uygulama katmanı: senaryo yükleyici, SimulationHost
src/view/    iki boyutlu görselleştirme: kamera, harita çizimi, yörünge izi
src/ui/      HUD, biçimlendirme, tasarım belirteçleri
data/        JSON senaryolar, gök cisimleri, parçalar, sözleşmeler
scenes/      Godot sahneleri (boot, gravity_lab, ileride editör ve uçuş)
tests/       GUT birim ve entegrasyon testleri
docs/        mimari, aşama raporları, öğrenme günlüğü, ekran görüntüleri
```

Bağımlılık kuralı: `core ← app ← view/ui`. `core` hiçbir üst katmanı tanımaz.
Fiziksel büyüklükler `Vec2d` (çift duyarlıklı) ile taşınır; çizim sınırında
`Vector2`'ye dönüştürülür.

---

# Bölüm I — Çekirdek Fizik ve Yörünge Mekaniği (1–8)

## Aşama 1 — [x] Temel Kurulum ve Yerçekimi Laboratuvarı

**Hedef:** Sağlam bir proje iskeleti ve Newton çekimiyle çalışan ilk oynanabilir
fizik prototipini kurmak.

**Teslimatlar:**
- Godot 4.8, Git ve GUT 9.7.1 kurulumu; git deposu ve test komutu.
- `Vec2d`, fiziksel sabitler, gök cismi/gemi durumları, `GravityField`,
  `VelocityVerletIntegrator`, `Simulation`, sabit adımlı zaman biriktirici.
- Veri odaklı `gravity_lab.json` senaryosu ve doğrulamalı `ScenarioLoader`.
- `SimulationHost`, `WorldCanvas`, `OrbitCamera`, `GravityLabHud`.
- Türkçe HUD; duraklatma, 5 zaman hızı kademesi, yakınlaştırma, kaydırma,
  sığdırma ve sıfırlama; yörünge izi ve ekran görüntüsü.

**Test kriterleri:**
- Godot `4.8.stable`; `scripts/test.ps1` sıfır çıkış kodu; tüm GUT testleri yeşil.
- Dünya yüzeyinde yerçekimi `9,82 ± 0,01 m/s²`; iki kat uzaklıkta ivme `1/4`.
- İki cisimde süperpozisyon; sıfır mesafede NaN yok.
- Dünya çevresinde 12.000 km irtifada, 1 s adımla 10 tur sonunda bağıl özgül
  enerji sapması `< 1e-4`, bağıl konum hatası `< 1e-3`.
- Aynı senaryo iki kez çalıştırıldığında 3000 adım sonunda durum birebir aynı.
- Duraklatma 0 adım; `1×, 10×, 100×, 1.000×, 10.000×` doğru adım sayısı;
  kare başına adım tavanı geri birikmeyi (spiral of death) engelliyor.
- Geçersiz senaryo alanları alan adını içeren açık hata veriyor.
- Sahne hatasız açılıyor; HUD, tüm kontroller ve kamera çalışıyor; ekran
  görüntüsü `docs/screenshots/phase-01-gravity-lab.png` içinde.

**Öğrenme odağı:** Katmanlı mimari, çift duyarlıklı vektör, sabit adım ve
accumulator, simplektik integratör, veri odaklı tasarım, determinizm, TDD.

## Aşama 2 — [x] N-Cisim Yerçekimi ve Referans Çerçeveleri

**Hedef:** Sabit birincil gövde sınırlamasını kaldırıp karşılıklı N-cisim
yerçekimi, kütle merkezi ve gövde merkezli referans çerçevelerini kurmak.

**Teslimatlar:**
- Dinamik gök cismi durumları; Dünya–Ay içeren yeni senaryo.
- Toplam itki/momentum ve enerji teşhis araçları.
- İnertial çerçeve ile gövde merkezli çerçeve arasında dönüşüm servisi.

**Test kriterleri:**
- İki cisimli sistemde kütle merkezi sabit hızla hareket ediyor; 10.000 adım
  sonunda toplam momentumun bağıl hatası `< 1e-10`.
- İki cisimli bağıl yörünge, analitik Kepler periyoduyla `< 1e-4` bağıl hatada.
- Simplektik toplam enerji sapması 100 tur boyunca sınırlı ve belgelenen eşiğin
  altında.
- Çerçeve dönüşümü gidiş-dönüş hatası `< 1e-6 m`; Dünya–Ay senaryosunda uydu
  gövde merkezli çerçevede doğru hız ve konumda.

**Öğrenme odağı:** Etki-tepki, kütle merkezi, referans çerçeveleri, enerji ve
momentum korunumu.

**Tamamlanma notu (25 Aralık 2026):** Karşılıklı N-cisim çekirdeği, kütle
merkezi/momentum/enerji teşhisleri, `ReferenceFrames` dönüşümleri, Dünya–Ay
senaryosu ve `T` ile değiştirilebilen Kütle merkezi / Dünya / Ay görünüm
çerçeveleri tamamlandı. Sentetik ikili sistemde 100 tur sonunda periyot hatası
`6,46×10⁻⁵`, azami bağıl enerji sapması `9,39×10⁻⁹`, bağıl momentum hatası
`0`; Dünya–Ay senaryosunda 3 tur sonunda periyot hatası `3,07×10⁻⁵`. Ayrıntı:
`docs/phases/phase-02.md`.

## Aşama 3 — [x] Yörünge Elemanları ve Konik Kesit Tahmini

**Hedef:** Durum vektöründen yörünge elemanlarını hesaplamak, yörüngeyi konik
kesit olarak çizmek ve HUD'da Ap/Pe/periyot göstermek.

**Teslimatlar:**
- 2B Kepler elemanları: yarı-büyük eksen, dış merkezlik, periapsis argümanı,
  gerçek anomali, apoapsis/periapsis uzaklıkları, periyot.
- Elips/parabol/hiperbol/radyal yörünge sınıflandırması; vis-viva hesabı.
- Yörünge çizgisi ve "Yörünge" bilgi paneli.

**Test kriterleri:**
- Dairesel, eliptik, hiperbolik ve radyal durumlarda `durum → eleman → durum`
  gidiş-dönüşü `< 1e-9` bağıl hata.
- Eliptik yörüngede apoapsis/periapsis mesafeleri `a(1±e)` ile `< 1e-9` uyumlu;
  periyot `2π√(a³/μ)` ile `< 1e-9` bağıl hata.
- Çizilen konik kesit örnekleri odak denklemini `< 1e-6 a` hatayla sağlıyor.
- Sıfır açısal momentum ve dejenere durumlarda NaN yok; açık hata kodu dönüyor.

**Öğrenme odağı:** Kepler yasaları, enerji/açısal momentum, konik kesitler,
koordinat dönüşümleri.

**Tamamlanma notu (26 Aralık 2026):** `OrbitalMechanics`, `OrbitalElements`,
`OrbitalElementsResult`; dairesel/elips/parabol/hiperbol sınıflandırması, ters
yönlü yörüngeler, vis-viva, konik örnekleme, HUD Yörünge paneli ve haritada
tahmini yörünge çizgisi tamamlandı. Durum → eleman → durum gidiş-dönüşü ve odak
denklemi testleri geçti; radyal/dejenere girdiler NaN üretmeden açık hata kodu
döndürüyor. Ayrıntı: `docs/phases/phase-03.md`.

## Aşama 4 — [x] Zaman Hızlandırma ve Analitik Yörünge Yayılımı

**Hedef:** İtki olmayan uzun yörünge parçalarını Kepler denklemleriyle analitik
olarak yaymak; zaman hızını `1×–1.000.000×` aralığına çıkarmak.

**Teslimatlar:**
- Evrensel değişkenli Kepler yayılımı; sabit adımın yalnızca itki/aktif kuvvet
  sırasında kullanılması.
- Olay yakınında otomatik yavaşlama (SOI girişi, atmosfer, manevra, çarpışma).
- Zaman hızı programlayıcısı ve performans bütçesi.

**Test kriterleri:**
- Analitik yayılımla 100 tur sonunda konum hatası `< 1e-6 r`; zaman tersinirliği
  testi aynı toleransı sağlıyor.
- Olay anını aşan adımlar bir sonraki karede telafi ediliyor; hiçbir olay
  atlanmıyor; yavaşlama eşiği olaydan önce tetikleniyor.
- 20 gemi için `1.000.000×` hızda hedef donanımda kare süresi `< 16 ms`.
- Farklı zaman hızlarında aynı olay zamanına ulaşan durumlar `< 1e-6` bağıl
  farkla aynı.

**Öğrenme odağı:** Kepler denklemi, analitik yayılım, olay güdümlü simülasyon,
performans bütçesi.

**Tamamlanma notu (26 Aralık 2026):** Evrensel değişkenli `KeplerPropagator`
(dairesel/elips/parabol/hiperbol, ileri/geri zaman), `KeplerCoastPropagator`
(≤2 gövde, atomik yayılım), `CoastEventScheduler` (apsis, yüzey teması ve veri
odaklı yarıçap geçişi olayları), `SimulationHost` üzerinde 7 zaman hızı kademesi
(`1×`–`1.000.000×`), yüksek hızda Kepler kıyısı modu, olay öncesi otomatik
yavaşlama, olay anında durma ve artık zamanın sonraki karede telafi edilmesi,
Kepler Kıyı Laboratuvarı ve HUD olay/mode satırları tamamlandı. 20 gemi
`1.000.000×` hızda ortalama `~1,3 ms`, azami `~2–4 ms` kare süresiyle ilerledi.
Ayrıntı: `docs/phases/phase-04.md`.

## Aşama 5 — [~] Deterministik Çekirdek, Kayıt ve Yükleme

**Hedef:** Simülasyon durumunu sürümlü biçimde kaydetmek, yüklemek ve komut
günlüğüyle deterministik yeniden oynatmak.

**Teslimatlar:**
- Sürümlü anlık görüntü (snapshot) biçimi ve sağlama toplamı.
- Tohumlanmış RNG akışları; komut günlüğü; kaydet/yükle API'si.
- Bozuk ve uyumsuz kayıtlar için açık hata sonuçları.

**Test kriterleri:**
- Kaydetme/yükleme gidiş-dönüşü tüm alanlarda bit düzeyinde eşit.
- Anlık görüntü + 10.000 komutluk yeniden oynatma, kesintisiz çalıştırmayla
  birebir aynı durumu üretiyor.
- Sağlama toplamı bozuk kayıt ve bilinmeyen sürüm açık hatayla reddediliyor.
- Aynı tohumdan türetilen farklı RNG akışları birbirini etkilemiyor.

**Öğrenme odağı:** Serileştirme, sürümleme, deterministik RNG, komut deseni,
yeniden oynatma.

**Kısmi ilerleme notu (26 Aralık 2026):** Aşama 5'in çekirdek katmanı büyük
ölçüde yazıldı ve test edildi; aşama henüz kapanış kapısından geçmedi.
Tamamlananlar: `BitCodec` (IEEE-754 / int64 kayıpsız hex kodlama),
`SimulationSnapshot` (sürümlü, bit düzeyinde geri yüklenebilir çekirdek
durumu), `SimulationStore` (SHA-256 sağlama toplamlı zarf, JSON dosya
kaydet/yükle, açık hata kodları), `RngStreams` (tohumdan türetilen bağımsız
akışlar ve anlık görüntü), `SimulationCommand` / `CommandLog` (adım ve kıyı
komutları, JSON gidiş-dönüşü, 10.000 komutluk yeniden oynatma). Bu sırada
26 test dosyasında 177 test / 3175 doğrulama yeşil. Kalanlar: `SimulationHost`
durumunun (warp, duraklatma, olay bekleme penceresi, bekleyen kıyı süresi,
accumulator artığı, son olay) anlık görüntüye ve kaydet/yükle API'sine
bağlanması; komut günlüğünün host/oynanış akışına bağlanması; isteğe bağlı
kayıt/yükleme arayüzü; `docs/phases/phase-05.md` raporunun tamamlanması,
`README.md` / `docs/architecture.md` / öğrenme günlüğünün güncellenmesi ve
temiz klon doğrulaması. Ayrıntılı devir notu: [`HANDOFF.md`](HANDOFF.md).
Durum satırı: `[~]` (üzerinde çalışılıyor).

## Aşama 6 — [ ] 2B Harita, Kamera ve Uzaklık Ölçeği

**Hedef:** Metre ölçeğinden astronomik birim ölçeğine kesintisiz yakınlaşan,
odaklanabilen ve seçim yapılabilen 2B harita.

**Teslimatlar:**
- 1 m'den 100 AU'ya kadar gezinen yumuşak kamera; odak ve ön ayarlar.
- Gök cismi/gemi seçme (picking), bilgi kartı ve ölçek çubuğu.
- Kare hızından bağımsız yumuşatma; girdi eylemleriyle uyum.

**Test kriterleri:**
- 1 m ve 1 AU ölçeklerinde ekran↔dünya dönüşümü gidiş-dönüşü piksel
  hassasiyetinde.
- İmleç altındaki nokta yakınlaştırma sırasında `< 0,5 px` kayıyor.
- 12 px seçim yarıçapıyla tıklama doğru cismi seçiyor; ölçek çubuğu 1-2-5
  adımlarını kullanıyor.
- Farklı kare hızlarında (30/60/144 fps) aynı sürede aynı kamera konumu;
  harita çizimi 60 fps bütçesinde.

**Öğrenme odağı:** Projeksiyon, koordinat dönüşümü, enterpolasyon, kullanıcı
girdisi ve geri bildirim.

## Aşama 7 — [ ] Etki Alanları (SOI) ve Yama Konikler

**Hedef:** Gök cisimlerinin etki alanlarını, baskın gövde seçimini ve yama
konik yörünge parçalarını yönetmek.

**Teslimatlar:**
- SOI yarıçapları ve baskın gövde geçişleri.
- Yama konik segmentleri, çerçeve devri ve harita etiketleri.
- Dünya–Ay uçuşu için sınama senaryosu.

**Test kriterleri:**
- SOI sınırı geçişi tam olarak bir kez algılanıyor; hızlandırmada atlama yok.
- Çerçeve devrinde konum ve hız süreksizliği `< 1e-6` bağıl.
- Referans Dünya–Ay yörüngesinde periapsis ve varış zamanı belgelenen
  tolerans içinde; yörünge çizgisi segmentleri kesintisiz.

**Öğrenme odağı:** Etki küresi, baskın kuvvet yaklaşımı, parçalı analitik
modeller, olay tabanlı geçişler.

## Aşama 8 — [ ] Manevra Düğümleri ve Yörünge Planlayıcı

**Hedef:** Gelecekteki yörünge noktalarına Δv vektörleri ekleyip çok düğümlü
yörünge planları yapmak ve karşılaşmaları önizlemek.

**Teslimatlar:**
- Prograde/retrograde/radyal itki bileşenleri; çoklu düğüm; düğüm silme.
- Canlı durumu değiştirmeyen önizleme yörüngesi; yanma süresi hesabı.
- Kaydet/yükle ve harita üzerinde düğüm tutamaçları.

**Test kriterleri:**
- Dairesel yörüngeyi daireselleştiren düğüm sonrası dış merkezlik `< 1e-4`.
- Hohmann transferinde birinci ve ikinci Δv, analitik değerle `< %0,5` farkta.
- Önizleme canlı simülasyon durumunu değiştirmiyor; plan kaydı deterministik.
- Geçersiz zaman/Δv girdileri açık hata veriyor; arayüz kabul senaryosu geçiyor.

**Öğrenme odağı:** Δv vektörleri, Hohmann transferi, yörünge tahmini, önizleme
ve canlı durum ayrımı.

---

# Bölüm II — Roket Mühendisliği ve Araç Sistemleri (9–18)

## Aşama 9 — [ ] Parça Kataloğu ve Veri Modeli

**Hedef:** Roket parçalarını JSON veri dosyalarından yükleyen, doğrulayan ve
genişletilebilir bir katalog kurmak.

**Teslimatlar:**
- Kapsül, yakıt tankı, sıvı/katı motor, ayrıştırıcı, paraşüt, iniş ayağı, kanatçık,
  batarya, reaksiyon çemberi, RCS, ısı kalkanı gibi başlangıç parçaları.
- Kuru kütle, maliyet, teknoloji seviyesi, bağlantı noktaları, kaynak kapasitesi,
  motor eğrileri şeması; şema doğrulama aracı.

**Test kriterleri:**
- Geçerli katalog yükleniyor; eksik alan, geçersiz aralık, yinelenen kimlik ve
  bilinmeyen şema sürümü alan adıyla birlikte reddediliyor.
- Kütle ve maliyet toplamları test veri setiyle birebir uyuşuyor.
- Mod klasöründen gelen geçerli bir parça yüklemesi temel kataloğu bozmuyor.

**Öğrenme odağı:** Şema doğrulama, veri odaklı içerik, bileşim (composition),
genişletilebilir kimlik isimlendirmesi.

## Aşama 10 — [ ] Montaj Editörü: Yığın ve Radyal Bağlantı

**Hedef:** Parçaları düğüm noktalarına yığın veya radyal simetriyle bağlayan
2B roket montaj editörünü kurmak.

**Teslimatlar:**
- Parça paleti, ızgaraya yakalama, radyal simetri (1/2/4/8), alt ağaç taşıma,
  silme ve geçerli bağlantı grafiği.
- Editör kamerası, yakınlaştırma, kaydırma ve seçim.

**Test kriterleri:**
- Döngü ve sahipsiz parça oluşturan bağlantılar reddediliyor.
- Yakalama toleransı sınırında doğru düğüme bağlanıyor; simetri kopyaları
  doğru açı ve ebeveynle üretiliyor.
- Alt ağaç silindiğinde kütle/maliyet muhasebesi tutarlı; editör durumu kaydedilip
  yüklenebiliyor.
- 20 adımlık örnek montaj için otomatik komut testleri ve arayüz kontrol listesi
  geçiyor.

**Öğrenme odağı:** Ağaç/graf veri yapıları, dönüşümler, simetri, komut deseni.

## Aşama 11 — [ ] Araç Grafiği, Kütle Merkezi ve Eylemsizlik

**Hedef:** Tasarımı çalıştırılabilir araç grafiğine derlemek; kütle merkezi,
eylemsizlik momenti ve kaynak akış ağını hesaplamak.

**Teslimatlar:**
- `VehicleBlueprint → Vehicle` derleyicisi; kütle, COM, atalet momenti, itki
  ekseni ve kaynak kapları.
- Kaynak akış grafiği; teşhis paneli; geçersiz grafik hata raporu.

**Test kriterleri:**
- Üç bilinen konfigürasyonda kütle, COM ve eylemsizlik momenti analitik
  formüllerle `< 1e-9` bağıl hatada.
- Paralel eksen teoremi testi; simetrik yerleşimde yanal COM kayması sıfır.
- Toplam kütle korunumu ve blueprint gidiş-dönüşü; kopuk grafik reddi.

**Öğrenme odağı:** Kütle merkezi, eylemsizlik momenti, paralel eksen teoremi,
kaynak akış grafikleri.

## Aşama 12 — [ ] Editör Deneyimi, Görselleştirme ve Geri Al

**Hedef:** Montaj editörünü anlaşılır, özgün görselli ve hatasız kullanılabilir
bir araca dönüştürmek.

**Teslimatlar:**
- Prosedürel vektör parça çizimi, seçim vurgusu, istatistik ipuçları.
- Geri al/yinele komut geçmişi, blueprint kaydet/yükle, aşama özeti.
- Maliyet, kütle, Δv ve uyarı özeti; tutarlı tasarım dili.

**Test kriterleri:**
- 50 rastgele düzenleme komutunda geri al/yinele tam önceki durumu üretiyor.
- Blueprint kaydet/yükle gidiş-dönüşü eşit; özet değerleri çekirdek hesaplarla
  birebir aynı.
- Klavye kısayolları ve fare etkileşimleri test ediliyor; 1280×720 ve 1920×1080
  ekran görüntüleri kabul ediliyor.

**Öğrenme odağı:** Komut geçmişi (undo/redo), kullanıcı deneyimi, prosedürel
çizim, tasarım sistemi.

## Aşama 13 — [ ] Kademeler ve İtki Akış Modeli

**Hedef:** Kademeli roketleri, ayrıştırıcıları, yakıt akışını ve kademe başına
Δv hesabını modellemek.

**Teslimatlar:**
- Kademe sırası, ayrıştırma, yakıt besleme/crossfeed kuralları, tank boşalma
  sırası, kütle azalması.
- Tsiolkovsky tabanlı kademe Δv hesaplayıcısı ve kademe arayüzü.

**Test kriterleri:**
- Kademe Δv'si analitik Tsiolkovsky sonucuyla `< %0,1` farkta.
- Yakıt tüketimi ve toplam kütle korunuyor; ayrıştırma kuru kütle + kalan yakıtı
  doğru çıkarıyor.
- Crossfeed yasakları ve sıcak ayrıştırma kuralları test ediliyor; kademe
  durumu kaydet/yükle sonrası korunuyor.

**Öğrenme odağı:** Tsiolkovsky denklemi, kütle muhasebesi, akış ağları, durum
makineleri.

## Aşama 14 — [ ] Sıvı Yakıtlı Motorlar ve İtki Modeli

**Hedef:** Gaz kelebeği, özgül itki, kütle debisi ve irtifaya bağlı itki eğrisi
olan sıvı yakıtlı motorları simüle etmek.

**Teslimatlar:**
- İtki, kütle debisi, vakum/deniz seviyesi eğrileri, gaz kelebeği, gimbal,
  motor başlatma süresi ve yakıtsız kalınca sönme.
- Motor kümeleri ve varyantlar; motor paneli.

**Test kriterleri:**
- `F = ṁ · g₀ · Isp` özdeşliği `< 1e-9` bağıl hatada; yakılan yakıt
  `∫ṁ dt` ile birebir aynı.
- Gaz kelebeği 0 ve 1 uçları; yakıt bitince itki sıfır; gimbal torku doğru yönde.
- Basınç/irtifa itki eğrisi sürekli; deniz seviyesi ve vakum değerleri test
  verileriyle uyumlu.

**Öğrenme odağı:** İtki-momentum, kütle debisi, özgül itki, eğri enterpolasyonu.

## Aşama 15 — [ ] Katı Yakıtlı Motorlar ve İtki Profilleri

**Hedef:** Katı yakıtlı motorların yakıt çekirdeği, itki profili ve
ayrıştırma davranışını modellemek.

**Teslimatlar:**
- Katı yakıt miktarı, zamanla değişen itki eğrisi, tek seferlik ateşleme.
- Gaz kelebeği ve kapatma yok; ayrıştırılan hızlandırıcı balistik gemi olur.

**Test kriterleri:**
- Toplam itki `∫F dt` yüklenen eğriyle `< %0,1` uyumlu; yanma süresi tam.
- Gaz kelebeği/kapatma/yeniden ateşleme girişimleri etkisiz ve açık uyarılı.
- Ayrıştırma sonrası hızlandırıcı itki üretmiyor, balistik yörüngede ilerliyor;
  kütle düşüşü yakıt çekirdeğiyle orantılı.

**Öğrenme odağı:** İmpuls integrali, parçalı fonksiyonlar, ayrıştırma
dinamiği, durum geçişleri.

## Aşama 16 — [ ] Yönelim Dinamiği, Reaksiyon Çemberi, RCS ve SAS

**Hedef:** 2B katı cisim dönme dinamiğini, reaksiyon çemberlerini, RCS
iticilerini ve yönelim yardımcılarını (SAS) kurmak.

**Teslimatlar:**
- Açı, açısal hız, tork, eylemsizlik momenti; reaksiyon çemberi doygunluğu.
- RCS iticileri (yakıt tüketimi, tork yönü), motor gimbal yönlendirmesi.
- SAS modları: kararlılık, prograde, retrograde, radyal, hedef, manevra.

**Test kriterleri:**
- `τ = I·α` testi `< 1e-9` bağıl hata; reaksiyon çemberi doyup boşaltılabiliyor.
- RCS yakıt tüketimi ve tork işareti doğru; toplam açısal momentum korunuyor.
- SAS, ±30° başlangıç hatasından belgelenen süre içinde `< 0,1°` hataya geliyor
  ve tutuyor; referans yönleri doğru; sıfır atalet NaN üretmiyor.

**Öğrenme odağı:** Dönme kinematiği, tork, eylemsizlik, kapalı çevrim kontrol,
açısal momentum.

## Aşama 17 — [ ] Aerodinamik: Sürükleme, Kaldırma ve Kararlılık

**Hedef:** Atmosfer içi uçuş için yoğunluk, sürükleme, kaldırma, basınç merkezi
ve aerodinamik tork modellerini kurmak.

**Teslimatlar:**
- Atmosfer katmanları: yoğunluk, basınç, sıcaklık, ses hızı, Mach, dinamik basınç.
- Sürükleme katsayısı/hücum açısı, kanatçık kaldırması, basınç merkezi ve
  kararlılık marjı; maksimum Q teşhisi.

**Test kriterleri:**
- Deniz seviyesi yoğunluk ve basıncı referans değerlerle `< %1` uyumlu.
- Sürükleme denklemi özdeşliği; terminal hız analitik sonucuyla `< %0,5` farkta.
- Süpersonik Cd eğrisi sürekli; basınç merkezi kütle merkezinin arkasındayken
  tork geri getirici; hücum açısı işareti doğru.

**Öğrenme odağı:** Akışkanlar mekaniği temelleri, sürükleme/kaldırma, dinamik
basınç, aerodinamik kararlılık.

## Aşama 18 — [ ] Yeniden Giriş Isınması ve Isı Kalkanı

**Hedef:** Atmosfere girişte ısı akısını, parça sıcaklıklarını, ısı kalkanı
aşınmasını ve termal hasarı modellemek.

**Teslimatlar:**
- Hıza ve yoğunluğa bağlı ısı akısı; parça sıcaklığı ve enerji dengesi.
- Isı kalkanı ablasyonu, termal arıza, yeniden giriş koridoru göstergesi.
- Plazma görsel efekti için olay kancası.

**Test kriterleri:**
- Isı akısı hız ve yoğunlukla monoton artıyor; vakumda sıfır.
- Kalkanlı kapsül Dünya yeniden giriş profilinden sağ çıkıyor; kalkansız
  kapsül belgelenen eşikte termal arıza veriyor.
- Kalkan kütle kaybı enerji dengesiyle tutarlı; efekt yalnızca eşik aşılınca
  tetikleniyor.

**Öğrenme odağı:** Isı akısı, enerji dengesi, ablasyon, eşik tabanlı olaylar.

---

# Bölüm III — Yüzey Operasyonları ve Uçuş (19–27)

## Aşama 19 — [ ] Gök Cisimleri, Yüzey, Dönme ve Atmosfer Verisi

**Hedef:** Gök cisimlerini yüzey profili, dönme, biyom ve atmosfer verileriyle
eksiksiz veri odaklı hale getirmek.

**Teslimatlar:**
- Genişletilmiş gövde şeması; Dünya, Ay, Mars ve jenerik şablonlar.
- Yüzey çerçevesi, dönme dönüşümleri, yükseklik profili, biyomlar, atmosfer
  katmanları; prosedürel 2B yüzey silueti; veri kaynakları belgesi.

**Test kriterleri:**
- Dönme/yüzey çerçevesi dönüşümleri gidiş-dönüş `< 1e-9`; yerden yükseklik
  (AGL) ile ortalama yarıçap üstü yükseklik (ASL) tutarlı.
- Atmosfer sorguları katman sınırlarında sürekli ve monoton.
- Tüm gövde dosyaları şemadan geçiyor; aynı tohum aynı araziyi üretiyor.

**Öğrenme odağı:** Dönen referans çerçeveleri, prosedürel üretim, veri
modelleme, şema doğrulama.

## Aşama 20 — [ ] Fırlatma Alanları ve Yerel Başlangıç Koşulları

**Hedef:** Dönen bir gövde üzerindeki fırlatma alanından, doğru başlangıç
koşullarıyla fırlatma yapmak.

**Teslimatlar:**
- Fırlatma alanları, dönmeye bağlı başlangıç hızı, prograde/retrograde yön.
- Ped kıskaçları, geri sayım durum makinesi, fırlatma onayı ve ilk koşullar.

**Test kriterleri:**
- İnertial başlangıç hızı = gövde dönme hızı + bağıl hız; zamanla alan doğru
  dönüyor.
- Kıskaçlar bırakılana kadar roket yüzeye sabit; ilk anda yüzeye gömülme yok.
- Geri sayım sırası ve iptal durumu testleri; alan seçimi kaydet/yükle korunuyor.

**Öğrenme odağı:** Dönen çerçeve hızı, başlangıç koşulları, sonlu durum
makineleri.

## Aşama 21 — [ ] İniş, Temas ve Çarpışma Fiziği

**Hedef:** Yüzeyle temas, iniş ayakları, güvenli iniş ve çarpışma hasarını
modellemek.

**Teslimatlar:**
- Yay-sönümleyici iniş ayakları; normal/sürtünme teması; çarpışma eşiği.
- İniş sonrası gövdeyle birlikte dönen "inişli" durum; yeniden fırlatma.

**Test kriterleri:**
- Güvenli hızla temas eden gemi `< 0,05 m/s` hızla duruyor ve yüzeyde kalıyor.
- Tolerans üstü çarpışma doğru gerekçeyle çarpışma olayı üretiyor.
- İnişli gemi gövde çerçevesinde sabit kalıyor; yüksek hızda tünelleme yok,
  temas öncesi zaman hızı otomatik düşüyor.

**Öğrenme odağı:** Temas mekaniği, sönümleme, enerji kaybı, olay tabanlı
yüzey etkileşimi.

## Aşama 22 — [ ] Uçuş HUD'u ve Telemetri

**Hedef:** Uçuş sırasında gerekli tüm telemetriyi okunaklı ve güvenilir biçimde
sunmak.

**Teslimatlar:**
- Yönelim göstergesi, ASL/AGL irtifa, dikey/yatay hız, Mach, Q, gaz kelebeği,
  kademe, kalan Δv, yanma süresi, TWR, yörünge elemanları, alarmlar.
- Yerelleştirme anahtarları ve ölçeklenebilir düzen.

**Test kriterleri:**
- HUD değerleri çekirdek telemetriyle birebir; TWR ve Δv formülleri analitik
  testlerle doğrulanıyor.
- Alarm eşikleri doğru tetikleniyor; 16:9 ve 21:9'da taşma yok; sabit metin
  taraması temiz.
- 60 fps bütçesinde güncelleme; ekran görüntüsü kabulü.

**Öğrenme odağı:** Telemetri tasarımı, bilgi hiyerarşisi, yerelleştirme,
gözlemlenebilirlik.

## Aşama 23 — [ ] Görsel ve İşitsel Uçuş Geri Bildirimi

**Hedef:** Motor, ayrıştırma ve yeniden giriş olaylarını görsel ve işitsel
olarak hissettirmek.

**Teslimatlar:**
- Gaz kelebeği ve irtifaya bağlı motor alevi, parçacıklar, ayrıştırma efekti,
  plazma, kontrollü kamera sarsıntısı.
- Katmanlı motor/rüzgâr/alarm sesleri; ses veri yolları ve ayar kalıcılığı.

**Test kriterleri:**
- Efekt ve sesler yalnızca simülasyon olaylarından tetikleniyor; çekirdek
  determinizmini değiştirmiyor (VFX kapalıyken aynı sonuç).
- 100 ayrıştırma olayı sonrası yetim düğüm yok; ses veri yolları doğru.
- 60 fps bütçesi korunuyor; görsel/işitsel demo kontrol listesi geçiyor.

**Öğrenme odağı:** Olay tabanlı geri bildirim, parçacık sistemleri, ses
miksleme, gözlemci deseni.

## Aşama 24 — [ ] Yükseliş Otomatik Pilottu ve Yerçekimi Dönüşü

**Hedef:** Gerçek kontrol girdileriyle çalışan, oyuncunun devralabildiği bir
yükseliş otopilotu geliştirmek.

**Teslimatlar:**
- Dikey tırmanış, pitch programı, yerçekimi dönüşü, Q/G kısıtları, MECO,
  daireselleştirme, iptal ve kontrol devri.
- Gövde/atmosfer parametrelerine göre ayarlanabilir profil.

**Test kriterleri:**
- Dünya benzeri gezegenden 100 km dairesel yörüngeye çıkışta dış merkezlik
  `< 0,01`, irtifa hedefi `±5 km`.
- Maksimum Q ve G sınırları aşılmıyor; hile yok, yalnızca gaz kelebeği/yönelim
  girdileri kullanılıyor.
- Deterministik; iptal güvenli; yakıt tüketimi monoton.

**Öğrenme odağı:** Kapalı çevrim rehberlik, geri besleme, kısıtlı optimizasyon,
kontrol teorisi temelleri.

## Aşama 25 — [ ] Manevra Planlama Arayüzü ve Yakma Yürütme

**Hedef:** Aşama 8'deki planlayıcıyı canlı uçuşa bağlamak; yakma geri sayımı,
yönelim tutma ve otomatik kesmeyi eklemek.

**Teslimatlar:**
- Harita üzerinde düğüm oluşturma/düzenleme/silme, yakma geri sayımı, kalan Δv.
- Manevra yönelimi tutma, otomatik yakma yardımcısı (isteğe bağlı), düğüme zaman
  hızlandırma; kayıt desteği.

**Test kriterleri:**
- 200 km dairesel yörüngeden hedef apoapsise yakma sonrası apoapsis hatası
  `< 1 km`; artık hız düzeltmesi belgelenen tolerans içinde.
- Geri sayım hatası `< 1 s` simülasyon zamanı; otomatik yakma kapalıyken gaz
  kelebeği değişmiyor.
- Düğümler kayıt/yükleme sonrası korunuyor; arayüz kabul senaryosu geçiyor.

**Öğrenme odağı:** Olay zamanlama, geri sayım, yönelim kontrolü, kullanıcı
onaylı otomasyon.

## Aşama 26 — [ ] Kenetlenme, Limanlar ve Çoklu Araç Kontrolü

**Hedef:** Kenetlenme limanları, yumuşak/sert kenetlenme ve çoklu araç yönetimi
kurmak.

**Teslimatlar:**
- Liman hizalanması, bağıl hız/açı eşikleri, yumuşak yakalama ve sert kenetlenme.
- Ayrılma, araç değiştirme, hedefe göre çerçeve, kaynak paylaşımı, istasyon
  montajı.

**Test kriterleri:**
- Eşik içindeki kenetlenme kabul, hızlı veya açısı bozuk yaklaşım reddediliyor.
- Kenetlenen araçların kütle/COM/atalet momenti bileşik gövdeyle uyumlu; kaynak
  paylaşımı korunuyor.
- Ayrılma sonrası bağıl hız güvenli; araç değiştirme durumu koruyor; kayıt/yükle
  kenetli yapıyı geri getiriyor.

**Öğrenme odağı:** Bağıl hareket, çoklu gövde birleştirme, durum yönetimi,
kenetlenme koşulları.

## Aşama 27 — [ ] Mürettebat, Yaşam Desteği ve Görev Sıhhati

**Hedef:** Mürettebat kapasitesi, yaşam desteği tüketimi ve görev risklerini
temel düzeyde modellemek.

**Teslimatlar:**
- Mürettebat yuvaları, O₂/su/gıda tüketimi, geri dönüşüm, habitasyon hacmi.
- G kuvveti ve radyasyon için basit eşikler; uyarılar, kurtarma/başarısızlık
  durumları.

**Test kriterleri:**
- Tüketim ve geri dönüşüm denklemleri analitik kontrolleri geçiyor; 30 günlük
  görev zaman çizelgesi beklenen kaynaklarla uyumlu.
- Kaynak tükenmesi, G ve radyasyon eşikleri doğru olay üretiyor; kütle dengesi
  korunuyor; HUD uyarıları çalışıyor.

**Öğrenme odağı:** Kaynak dengesi, oran denklemleri, zaman ufku, risk
modellemesi.

---

# Bölüm IV — Güneş Sistemi ve Gezegenler Arası Yolculuk (28–35)

## Aşama 28 — [ ] Güneş Sistemi Veri Seti ve 2B Efemeris

**Hedef:** Gerçek fiziksel verilere dayanan Güneş Sistemi'ni 2B efemerisle
simülasyona eklemek.

**Teslimatlar:**
- Güneş, sekiz gezegen, başlıca uydular, cüce gezegenler ve asteroit kuşağı
  temsilcileri; gerçek kütle/yarıçap/yörünge verileri.
- J2000 referanslı sadeleştirilmiş 2B eliptik efemeris; yörünge çizgileri,
  etiketler, çok büyük zaman ölçeklerinde harita.

**Test kriterleri:**
- Tüm veri dosyaları şema doğrulamasından geçiyor; kaynaklar belgelenmiş.
- J2000 ve test tarihlerindeki konumlar referans efemerisle belgelenen tolerans
  içinde; periyot ve yarı-büyük eksenler doğru.
- Efemeris zamanla tersinir; 0,1–50 AU aralığında harita 60 fps'de akıcı.

**Öğrenme odağı:** Efemeris, Kepler yörüngeleri, jeodezik veri, ölçek ve
birim yönetimi.

## Aşama 29 — [ ] Yerçekimi Yardımı ve Çoklu Karşılaşma Planlama

**Hedef:** Karşılaşmaları algılamak, yerçekimi yardımı etkisini hesaplamak ve
çoklu uçuş planlarını aramak.

**Teslimatlar:**
- SOI giriş/çıkış olayları, uçuş periapsisi, heliosentrik enerji değişimi.
- Yerçekimi yardımı arama ipuçları, yörünge iyileştirme, çoklu karşılaşma
  zinciri; Ay serbest dönüş ve Voyager benzeri sınama senaryosu.

**Test kriterleri:**
- Yama konik yardımında heliosentrik hız/enerji değişimi analitik beklenen
  değerle `< %1` farkta.
- Sınama senaryosunda karşılaşma zaman damgaları ve periapsis tolerans içinde;
  segment birleşimlerinde konum/hız süreksizliği yok.
- Arama algoritması test fikstüründe uygulanabilir bir yardım buluyor.

**Öğrenme odağı:** Yerçekimi yardımı, enerji değişimi, kök bulma, çoklu
segment planlama.

## Aşama 30 — [ ] Transfer Pencereleri ve Porkchop Grafikleri

**Hedef:** Lambert çözücüsüyle gezegenler arası transfer pencerelerini bulmak
ve porkchop grafiğiyle görselleştirmek.

**Teslimatlar:**
- 2B Lambert çözücüsü (evrensel değişkenler); sinodik periyot ve transfer
  açısı yardımcıları.
- Kalkış/varış tarihine göre Δv/C3 ısı haritası; seçimle manevra planı oluşturma.

**Test kriterleri:**
- Bilinen Hohmann geometrisinde Lambert çözümü varış konumunu `< %0,1` hatayla
  sağlıyor; Δv analitik değerle `< %1` farkta.
- Dünya–Mars için 60×60 ızgara hedef donanımda `< 2 s`; minimum bölge bilinen
  transfer penceresi civarında.
- Geçersiz geometri/süre girdileri açık hata veriyor; seçim planı kaydedilebiliyor.

**Öğrenme odağı:** Lambert problemi, kök bulma, ısı haritası, arama uzayı ve
hesaplama maliyeti.

## Aşama 31 — [ ] Derin Uzay İtki ve Güç Sistemleri

**Hedef:** İyon motorları, nükleer termal motorlar, güneş panelleri, RTG,
bataryalar ve düşük itkili yörünge yayılımını eklemek.

**Teslimatlar:**
- Güce bağlı iyon itkisi, yüksek Isp; nükleer termal motor; güneş paneli
  (ters kare), RTG bozunması, batarya, yakıt hücresi, tutulma.
- Sürekli düşük itki yayılımı ve güç bütçesi paneli.

**Test kriterleri:**
- Güneş paneli gücü uzaklığın karesiyle azalıyor; itki-güç-kütle debisi
  özdeşlikleri korunuyor.
- Batarya şarj/deşarj dengesi; tutulma davranışı; düşük itkili spiral testi
  hedef yörüngeye tolerans içinde ulaşıyor.
- Güç tükenince itki sıfır; kaydet/yükle tüm güç durumunu koruyor.

**Öğrenme odağı:** Güç bütçesi, ters kare yasası, düşük itkili yörünge
mekaniği, sürekli sistem entegrasyonu.

## Aşama 32 — [ ] İletişim, Işık Gecikmesi ve Uzaktan Kumanda

**Hedef:** Antenler, yer istasyonları, aktarma ağları, ışık gecikmesi ve
gecikmeli komut yürütmeyi modellemek.

**Teslimatlar:**
- Anten kazancı, menzil, ters kare sinyal gücü, gövde tıkanması, DSN benzeri
  istasyon seviyeleri ve aktarma düğümleri.
- Işık gecikmesi kuyruğu; bağlantı yoksa kontrol kısıtı; bilim indirme hızı.

**Test kriterleri:**
- Sinyal gücü ve menzil formülleri analitik kontrolleri geçiyor; tıkanma
  geometrisi doğru.
- Dünya–Ay ışık gecikmesi `≈ 1,28 s`; Dünya–Mars senaryoları beklenen aralıkta.
- Gecikmeli komut tam `T + gecikme` anında yürüyor; aktarma yolu ve bağlantısız
  durum bayrakları deterministik.

**Öğrenme odağı:** Işık hızı, sinyal yayılımı, kuyruk/zamanlayıcı, graf arama.

## Aşama 33 — [ ] Bilimsel Araçlar, Deneyler ve Veri

**Hedef:** Bilimsel araçlar, koşullara bağlı deneyler, veri toplama ve aktarma
sistemini kurmak.

**Teslimatlar:**
- Termometre, barometre, kamera, sismometre, manyetometre gibi araçlar ve
  biyom/koşul tabanlı deneyler.
- Veri hacmi, aktarma ve numune getirme farkı, bilim arşivi, azalan getiri.

**Test kriterleri:**
- Deney uygunluk koşulları doğru; aynı durumda üretilen veri deterministik.
- Aktarma hızı iletişim modeline uyuyor; arşivde çift sayım yok; numune getirme
  değeri doğru hesaplanıyor; arayüz listesi geçiyor.

**Öğrenme odağı:** Koşul değerlendirme, veri modelleme, azalan getiri, durum
kalıcılığı.

## Aşama 34 — [ ] Yerinde Kaynak Kullanımı (ISRU), Madencilik ve Depolar

**Hedef:** Gezegen yüzeyinde ve yörüngede kaynak çıkarma, dönüştürme, depolama
ve transfer sistemlerini kurmak.

**Teslimatlar:**
- Yataklar, matkaplar, dönüştürücüler, güç/ısı kısıtları, depolar ve yakıt
  istasyonları; kaynak transfer arayüzü.

**Test kriterleri:**
- Dönüşüm stokiyometrisi ve kütle dengesi; matkap hızı cevher oranı ve güçle
  orantılı; güç yokken üretim sıfır.
- Depo transferi kaynak koruyor; yatak tükenmesi ve kayıt/yükleme doğru.

**Öğrenme odağı:** Kütle korunumu, oran süreçleri, kaynak ağları, enerji
kısıtları.

## Aşama 35 — [ ] Uzay İstasyonları, Üsler ve Modüler Montaj

**Hedef:** Yörüngede ve yüzeyde çok parçalı istasyon/üs kurmayı ve işletmeyi
mümkün kılmak.

**Teslimatlar:**
- Kenetlenmeyle yörünge istasyonu büyütme; yüzey üssü temeli, habitasyon,
  güç/ISRU lojistiği; istasyon sözleşmeleri.

**Test kriterleri:**
- İstasyon bağlantı grafiği ve modül kaynak akışı doğru; yüzey üssü gövde
  çerçevesinde sabit kalıyor.
- İki fırlatmayla küçük istasyon kurma kabul senaryosu tamamlanıyor; mürettebat
  ve kaynak kapasitesi hesapları tutuyor; kayıt/yükleme yapıyı koruyor.

**Öğrenme odağı:** Modüler sistem kompozisyonu, kalıcı dünya durumu, lojistik
grafları.

---

# Bölüm V — Kariyer, Ekonomi ve İlerleme (36–43)

## Aşama 36 — [ ] Uzay Programı, Bütçe, İtibar ve Zaman Ekonomisi

**Hedef:** Fon, bilim, itibar, harcama defteri ve zaman tabanlı bütçe
mekaniklerini kurmak.

**Teslimatlar:**
- Fon/bilim/itibar; fırlatma ve geri kazanım maliyetleri; hibeler, maaşlar,
  itibar etkileri; zorluk çarpanları; defter (ledger) görünümü.

**Test kriterleri:**
- Her işlem defter toplamıyla uyuşuyor; kredi politikası olmadan fon negatif
  olamıyor; geri kazanım iadesi formülü doğru.
- Zaman hızında bütçe döngüsü bir kez işliyor; kayıt/yükleme ve determinizm.

**Öğrenme odağı:** Çift kayıtlı defter mantığı, durum kalıcılığı, zaman
tabanlı ekonomik döngüler.

## Aşama 37 — [ ] Sözleşmeler ve Görev Üretici

**Hedef:** Tohumlanmış, doğrulanabilir ve ödüllendirilebilir görev sözleşmeleri
üretmek.

**Teslimatlar:**
- Yörünge, irtifa, uçuş, iniş, mürettebat, istasyon ve bilim şablonları.
- Tohumlanmış üretici, hedef doğrulayıcıları, süre, avans/ceza, sözleşme arayüzü.

**Test kriterleri:**
- Aynı tohum aynı sözleşmeleri üretiyor; imkânsız sözleşmeler filtreleniyor.
- Yörünge/iniş/dönüş hedef değerlendiricileri test senaryolarını doğru
  sonuçlandırıyor; ödeme/ceza defteri tutuyor; süre dolumu işleniyor.

**Öğrenme odağı:** Prosedürel üretim, tohumlanmış RNG, kural/koşul
değerlendirme, olay doğrulama.

## Aşama 38 — [ ] Teknoloji Ağacı ve Araştırma-Geliştirme

**Hedef:** Bilim puanıyla açılan teknoloji düğümleri ve parça kilitlerini kurmak.

**Teslimatlar:**
- Teknoloji ağacı (DAG), ön koşullar, parça/yükseltme açılımı, araştırma puanı
  harcama; editörde kilitli parça gösterimi; ağaç arayüzü.

**Test kriterleri:**
- Döngüsüz DAG doğrulaması; ön koşulsuz açma reddediliyor; bilim harcaması
  defterle uyumlu.
- Açılan parçalar editörde görünüyor, kilitliler gizli/erişilemez; kayıt/yükleme
  ve çift açma koruması.

**Öğrenme odağı:** Yönlü çizge (DAG), topolojik doğrulama, ilerleme durumu,
kayıt göçü.

## Aşama 39 — [ ] Parça Güvenilirliği, Aşınma ve Arıza Modelleri

**Hedef:** İsteğe bağlı gerçekçilik ayarı olarak arıza, aşınma ve yedeklilik
modellerini eklemek.

**Teslimatlar:**
- MTBF, stres/sıcaklık kaynaklı arıza riski, aşınma; motor sönmesi, tank
  sızıntısı, reaksiyon çemberi arızası gibi olaylar.
- Yedeklilik, tamir kiti, tohumlanmış arıza RNG'si, olay bildirimleri.

**Test kriterleri:**
- Aynı tohum aynı arıza dizisini üretiyor; stres arttıkça tehlike artıyor.
- Güvenilirlik kapalıyken hiç arıza yok; tamir kaynağı tüketip sınır içinde
  onarıyor; yedekli parçalar maliyet/kütleyi doğru etkiliyor.

**Öğrenme odağı:** Olasılık, tohumlanmış rastgelelik, hayatta kalma/güvenilirlik
modelleri, olay güdümlü arızalar.

## Aşama 40 — [ ] Zorluk Sistemleri, Politikalar ve Sigorta

**Hedef:** Farklı oyuncu tercihlerine uygun zorluk ön ayarları, politikalar ve
finansal araçlar sunmak.

**Teslimatlar:**
- İletişim ağı, yaşam desteği, arıza, yeniden giriş ısınması gibi sistemleri
  açıp kapatan, Spaceflight Simulator'a benzer zorluk ön ayarları:
  **Normal (varsayılan, erişilebilir)** / **Zor** / **Gerçekçi**.
  Normal'de oyuncuya bol görsel yardım ve bağışlayıcı ekonomi; üst seviyelerde
  gerçek ölçek, sıkı kaynaklar ve sert sistemler.
- Program politikaları, kredi ve sigorta; açıklayıcı arayüz.

**Test kriterleri:**
- Ön ayarlar ilgili sistemleri tutarlı biçimde açıp kapatıyor; değiştiriciler
  tam bir kez uygulanıyor.
- Kapalı sistemlerin yan etkisi yok; kredi/sigorta defteri tutuyor; kayıt/yükleme
  ve arayüz kabulü geçiyor.

**Öğrenme odağı:** Yapılandırma yönetimi, değiştirici (modifier) deseni, özellik
bayrakları, geriye uyumluluk.

## Aşama 41 — [ ] Kilometre Taşları, Başarımlar ve Rekorlar

**Hedef:** Uzay programının tarihsel "ilk"lerini, başarımlarını ve rekorlarını
kalıcı olarak izlemek.

**Teslimatlar:**
- İlk yörünge, ilk mürettebatlı yörünge, ilk Ay inişi, ilk Mars inişi gibi
  kilometre taşları; ödüller, bildirimler, başarım arşivi ve rekor tabloları.

**Test kriterleri:**
- Her kilometre taşı yalnızca bir kez tetikleniyor; ön koşullar doğru.
- Ödüller deftere bir kez yazılıyor; kayıt/yükleme sonrası tekrar tetiklenme yok;
  rekor sıralaması doğru.

**Öğrenme odağı:** İdempotent olay işleme, kalıcı durum, kural motoru.

## Aşama 42 — [ ] Görev Arşivi, Uçuş Günlüğü ve Analitik

**Hedef:** Uçuşları anlamlı biçimde kaydetmek, özetlemek ve arşivde aramak.

**Teslimatlar:**
- Fırlatma, olaylar ve kritik telemetriden oluşan uçuş günlüğü.
- Görev özeti: maksimum Q/G, harcanan Δv, kazanılan bilim/fon; arşiv arama ve
  temel grafikler.

**Test kriterleri:**
- Günlük sırası ve zaman damgaları doğru; özet metrikler çekirdek değerlerle
  birebir.
- Uzun görevde bellek/performans bütçesi aşılmıyor; kayıt/yükleme günlüğü ve
  grafik verisini koruyor.

**Öğrenme odağı:** Olay günlüğü, özetleme, veri görselleştirme, bellek bütçesi.

## Aşama 43 — [ ] Etkileşimli Eğitimler ve İlk Kullanıcı Deneyimi

**Hedef:** Yeni oyuncuya roket kurmayı, yörüngeye çıkmayı, kenetlenmeyi ve
gezegenler arası transferi adım adım öğretmek.

**Teslimatlar:**
- İlk roket, yörünge, kenetlenme, Ay transferi ve iniş için etkileşimli eğitim
  görevleri; bağlamsal ipuçları, sözlük/ansiklopedi.
- Adım doğrulama, atlama, kaydetme ve devam etme.

**Test kriterleri:**
- Her eğitim adımının koşul değerlendiricisi doğru ilerliyor; ilerleme kaydedilip
  yükleniyor.
- Sözlük bağlantıları çalışıyor; hiçbir adım oyuncuyu kilitlemiyor; yeni profil
  baştan sona yürütülüyor.

**Öğrenme odağı:** Öğretim tasarımı, durum makinesi, koşul değerlendirme,
kullanılabilirlik testi.

---

# Bölüm VI — Dünya Simülasyonu, Kayıt ve Ölçek (44–47)

## Aşama 44 — [ ] Birleşik Zaman, Arka Plan Simülasyonu ve Uyarıcılar

**Hedef:** Tüm dünyayı tek bir zaman çizelgesinde yönetmek; arka planda ilerleyen
araçlar, sözleşmeler ve bütçe için olay zamanlayıcısı kurmak.

**Teslimatlar:**
- Birleşik dünya saati; ray üstünde (analitik) arka plan simülasyonu.
- Alarmlar: SOI girişi, manevra, apoapsis/periapsis, transfer penceresi; alarm
  anına kadar zaman hızlandırma; kaçırılmayan olay zamanlayıcısı.

**Test kriterleri:**
- Arka plan gemisi analitik yayılımla aynı durumda; alarm tam simülasyon
  zamanında bir kez tetikleniyor; zaman hızı alarmdan önce duruyor.
- Ekonomi/sözleşme tikleri bir kez işliyor; 1 yıllık hızlandırmada sapma
  tolerans içinde; zamanlayıcı kayıt/yüklemede korunuyor.

**Öğrenme odağı:** Olay zamanlayıcı, öncelik kuyruğu, analitik arka plan
simülasyonu, zaman bütçesi.

## Aşama 45 — [ ] Kayıt Sistemi 2.0, Göç ve Determinizm

**Hedef:** Çoklu yuva, otomatik kayıt, sıkıştırma, göç ve bütünlük denetimiyle
üretim kalitesinde kayıt sistemi kurmak.

**Teslimatlar:**
- Çoklu kayıt yuvası, otomatik kayıt, meta veri, sıkıştırma, atomik yazma
  (geçici dosya + yeniden adlandırma), yedek kurtarma.
- Şema sürümleme ve göç hattı; RNG durumunun serileştirilmesi; bütünlük özeti.

**Test kriterleri:**
- Eski sürüm fikstürleri güncel sürüme sorunsuz göç ediyor; bozuk kayıt
  algılanıp yedekten kurtarılıyor.
- Tam durum gidiş-dönüşü bit düzeyinde eşit; oturumlar arası deterministik
  yeniden oynatma aynı sonucu veriyor.

**Öğrenme odağı:** Dosya bütünlüğü, atomik yazma, şema göçü, geriye dönük
uyumluluk.

## Aşama 46 — [ ] Performans, Ölçekleme ve Bellek Yönetimi

**Hedef:** Büyük filolar ve uzun oturumlarda kare süresi, bellek ve determinizm
hedeflerini korumak.

**Teslimatlar:**
- Profil çalışması ve bütçeler; N-cisim için komşuluk/uzamsal bölümleme veya
  Barnes–Hut değerlendirmesi; analitik LOD.
- Efektler için nesne havuzu, çizim birleştirme, HUD güncelleme seyreltme;
  gerekirse saf hesaplamalar için iş parçacığı ve deterministik birleştirme.

**Test kriterleri:**
- Hedef donanımda 8 dinamik gök cismi + 200 arka plan gemisi içeren sahnede
  kare süresi 60 fps bütçesinde (`< 16,6 ms`).
- 10 dakikalık dayanıklılık testinde bellek sızıntısı/yetim düğüm yok; bellek
  tavanı belgelenen sınırın altında.
- Determinizm korunuyor; önce/sonra profiler raporu depoya ekleniyor.

**Öğrenme odağı:** Profiling, karmaşıklık analizi, nesne havuzu, bellek yönetimi,
paralel hesaplama ve determinizm.

## Aşama 47 — [ ] Modlama ve İçerik Ardışık Düzeni

**Hedef:** Oyuncuların ve içerik geliştiricilerinin oyunu veri paketleriyle
genişletebilmesini sağlamak.

**Teslimatlar:**
- `mods/` klasöründen içerik paketi yükleme; manifest, sürüm, yükleme sırası,
  bağımlılık çözümü, kimlik ad alanı.
- Şema doğrulama, ayar desteği, geliştirici belgeleri ve örnek mini mod.

**Test kriterleri:**
- Örnek mod yeni parça/gök cismi ekliyor; bozuk veya eksik bağımlılıklı paket
  oyunu çökertmeden açık hata veriyor.
- Yükleme sırası deterministik; modsuz temel oyun tam çalışıyor; kimlik
  çakışmaları raporlanıyor.

**Öğrenme odağı:** Eklenti mimarisi, manifest ve sürümleme, bağımlılık çözümü,
güvenilmeyen veri doğrulama.

---

# Bölüm VII — Sunum, Erişilebilirlik ve Yayın (48–50)

## Aşama 48 — [ ] Sanat Yönetimi, Arayüz Cilalaması ve Erişilebilirlik

**Hedef:** Tüm ekranlarda tutarlı, özgün ve erişilebilir bir görsel deneyim
oluşturmak.

**Teslimatlar:**
- Harita, editör ve uçuş arasında birleşik tasarım dili; tema belirteçleri.
- Türkçe/İngilizce yerelleştirme; tuş atamaları; renk körü paletleri; ölçeklenen
  HUD; kontrast; sarsıntı/animasyon azaltma; birim ayarları.

**Test kriterleri:**
- Sabit arayüz metni taraması temiz; tüm metinler yerelleştirme anahtarlarından
  geliyor.
- Tuş atamaları kalıcı; renk körü paletleri kontrast kontrolünden geçiyor;
  1280×720, 1920×1080 ve 21:9 düzenlerinde metin kırpılması yok.
- Yalnızca klavyeyle temel akış tamamlanabiliyor; erişilebilirlik ayarları
  kaydediliyor.

**Öğrenme odağı:** Tasarım sistemi, erişilebilirlik (a11y), yerelleştirme,
kapsayıcı arayüz.

## Aşama 49 — [ ] Ses Tasarımı ve Uyarlanabilir Müzik

**Hedef:** Özgün ve lisansı belgelenmiş ses efektleri ile bağlama duyarlı
müzik katmanları eklemek.

**Teslimatlar:**
- Motor, rüzgâr, alarm, arayüz ve patlama sesleri; sentezlenmiş veya lisansı
  belgelenmiş özgün varlıklar; lisans kaydı.
- Montaj, yörünge, derin uzay ve yeniden giriş için uyarlanabilir müzik
  katmanları; miks veri yolları ve limiter; önemli sesler için altyazı.

**Test kriterleri:**
- Veri yolu yönlendirmesi doğru; tepe limiter'ı kırpılma üretmiyor; ses
  ayarları kalıcı.
- Müzik katmanları oyun durumuna göre yumuşak geçiş yapıyor; motor sesi gaz
  kelebeğiyle eşleniyor; ses kapalıyken simülasyon temiz.
- Varlık lisans denetimi eksiksiz.

**Öğrenme odağı:** Dijital ses temelleri, miksleme, durum tabanlı geçişler,
lisans yönetimi.

## Aşama 50 — [ ] Sürüm Adayı, Denge, Dışa Aktarma ve v1.0

**Hedef:** Oyunu dengelenmiş, test edilmiş, paketlenmiş ve yayınlanabilir bir
v1.0 sürümüne taşımak.

**Teslimatlar:**
- Kariyer maliyet/ilerleme dengesi; kayıt göçü dondurması.
- Windows dışa aktarma ön ayarı (isteğe bağlı Linux), ikon, sürüm meta verisi,
  sürüm notları; CI test betiği; kurulum/taşınabilir paket; sürüm kontrol listesi.

**Test kriterleri:**
- Temiz makinede dışa aktarılan paket hatasız açılıyor; tüm GUT ve entegrasyon
  senaryoları (yörünge, kenetlenme, Ay inişi, Mars transferi, kariyer kaydı) yeşil.
- 4 saatlik dayanıklılık testinde sızıntı/çökme yok; göç fikstürleri geçiyor;
  konsolda hata yok.
- Paket sağlama toplamı, lisans/künye denetimi ve nihai aşama kapanış kapısı
  tamamlanmış; `v1.0` etiketi atılmış.

**Öğrenme odağı:** Sürüm yönetimi, dağıtım hattı, regresyon testi, denge ve
yayın kalitesi.

---

## İlerleme Özeti

| Bölüm | Aşamalar | Tamamlanan |
|---|---|---|
| I. Çekirdek Fizik ve Yörünge Mekaniği | 1–8 | 4 |
| II. Roket Mühendisliği ve Araç Sistemleri | 9–18 | 0 |
| III. Yüzey Operasyonları ve Uçuş | 19–27 | 0 |
| IV. Güneş Sistemi ve Gezegenler Arası | 28–35 | 0 |
| V. Kariyer, Ekonomi ve İlerleme | 36–43 | 0 |
| VI. Dünya Simülasyonu, Kayıt ve Ölçek | 44–47 | 0 |
| VII. Sunum, Erişilebilirlik ve Yayın | 48–50 | 0 |
| **Toplam** | **50** | **4** |

> Devam eden aşama: **Aşama 5 — Deterministik Çekirdek, Kayıt ve Yükleme**
> (`[~]` kısmi: çekirdek kayıt/RNG/komut günlüğü tamam; host entegrasyonu,
> rapor ve kapanış doğrulaması sürüyor). Sonraki aşama: **Aşama 6 — 2B Harita,
> Kamera ve Uzaklık Ölçeği.**
> Kullanıcı yeni aşamalara onay beklemeden geçilmesini yetkilendirdi (26 Aralık 2026).
> Devir teslim notu: [`HANDOFF.md`](HANDOFF.md).
