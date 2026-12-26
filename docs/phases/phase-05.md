# Aşama 5 Raporu (Kısmi) — Deterministik Çekirdek, Kayıt ve Yükleme

**Durum:** Kısmi / devam ediyor — aşama kapanış kapısından geçmedi  
**Tarih:** 26 Aralık 2026  
**Çalışma adı:** Kepler Atölyesi  
**Önceki aşama:** [Aşama 4 — Zaman Hızlandırma ve Analitik Yörünge Yayılımı](phase-04.md)  
**Devir teslim rehberi:** [`HANDOFF.md`](../../HANDOFF.md)

> Bu belge, Aşama 5'in o ana kadar tamamlanan çekirdek kısmını ve kalan işleri
> dürüstçe kayda geçirir. `ROADMAP.md`'de Aşama 5 hâlâ `[~]` işaretlidir;
> aşağıdaki "Kalan işler" tamamlanmadan `[x]` yapılmamalıdır.

## 1. Amaç ve Mevcut Sonuç

Amaç; simülasyon durumunu sürümlü ve bütünlük denetimli biçimde kaydetmek,
yüklemek, tohumlanmış bağımsız rastgelelik akışları kurmak ve komut günlüğüyle
deterministik yeniden oynatmayı mümkün kılmaktı.

Mevcut durumda:

- `Simulation` çekirdeği bit düzeyinde kaydedilip geri yüklenebiliyor.
- Kayıtlar SHA-256 sağlama toplamlı, sürümlü JSON zarflarla dosyaya yazılıyor;
  bozuk veya uyumsuz kayıtlar açık hata kodlarıyla reddediliyor.
- Ana tohumdan ad bazlı türetilen bağımsız RNG akışları ve JSON üzerinden
  durum gidiş-dönüşü çalışıyor.
- `advance_steps` ve `advance_coast` komutlarından oluşan 10.000 komutluk bir
  günlük, kesintisiz çalıştırmayla bit düzeyinde aynı durumu üretiyor; ara
  kayıttan devam da aynı sonucu veriyor.
- Yeni testlerle birlikte **26 test dosyasında 177 test / 3175 doğrulama**
  yeşil (`scripts/test.ps1`, çıkış kodu 0).

Henüz yok: `SimulationHost` durumunun kaydı, kayıt/yükleme API'sinin host ve
sahne akışına bağlanması, oynanış komutlarının günlüğe yazılması, kayıt/yükleme
arayüzü, tam kapanış doğrulaması (temiz klon) ve bu aşamanın kapanış raporu.

## 2. Yol Haritası Teslimatlarına Göre Durum

| Teslimat / kriter | Durum | Not |
|---|---|---|
| Sürümlü anlık görüntü biçimi | Tamam (çekirdek) | `SimulationSnapshot`, `schema_version = 1`; yalnızca `Simulation` durumu |
| Sağlama toplamı | Tamam (çekirdek) | `SimulationStore` zarfı, `payload_json` üzerinden SHA-256 |
| Tohumlanmış RNG akışları | Tamam (bağımsız sınıf) | `RngStreams`; henüz host/oynanışa bağlı değil |
| Komut günlüğü | Tamam (çekirdek) | `SimulationCommand` + `CommandLog`; iki komut türü |
| Kaydet/yükle API'si | Kısmi | `SimulationStore` dosya G/Ç'si var; host/sahne API'si yok |
| Bozuk/uyumsuz kayıt reddi | Tamam (çekirdek) | Açık `error_code` değerleri; RNG `from_snapshot` hariç |
| Gidiş-dönüş bit eşitliği | Tamam (çekirdek) | Tüm `Simulation` alanları + 500 adımlık gelecek |
| 10.000 komutluk yeniden oynatma | Tamam (çekirdek) | Kesintisiz ve ara kayıttan devam eşit |
| RNG akış bağımsızlığı | Tamam | Birim testleriyle doğrulandı |
| Host durumu (warp, olay, artık süre) | **Yapılmadı** | Tasarım önerisi `HANDOFF.md` içinde |
| Arayüz / kısayol | **Yapılmadı** | Roadmap'te zorunlu değil; kapsam kararı devralana ait |
| Kapanış dokümantasyonu ve temiz klon | **Yapılmadı** | Bu belge kısmi durum raporudur |

## 3. Yapılanlar

### 3.1 Kalıcılık (`src/core/persistence/`)

- **`bit_codec.gd` — `BitCodec`:**
  - `encode_float(value)` / `decode_float(text)`: IEEE-754 `double`'ın 8 ham
    baytını küçük-endian 16 haneli onaltılık metne çevirir ve geri okur.
  - `encode_int64(value)` / `decode_int64(text)`: işaretli 64-bit tamsayı için
    aynı biçim (iki'nin tümleyeni, küçük-endian).
  - `is_valid_float_text`, `is_valid_int64_text`: yalnızca tam 16 haneli
    onaltılık metni kabul eder; tip ve uzunluk denetler.
  - `sha256_hex(text)`: `HashingContext` ile UTF-8 metnin SHA-256 özetini
    küçük harfli hex döndürür.
  - `-0.0` ve `+0.0` farklı kodlanır; `INF`, `-INF`, `NAN` kodlanabilir.
    Kod çözme geçersiz metinde `NAN` / `0` döndürür; sonluluk doğrulaması
    yük katmanındadır.
- **`simulation_snapshot.gd` — `SimulationSnapshot`:**
  - Alanlar: `scenario_id`, `fixed_dt_s`, `time_s`, `step_count`, `bodies`,
    `vessels`, `initial_center_of_mass_m`, `initial_center_of_mass_velocity_mps`,
    `initial_total_momentum_ns`, `initial_momentum_scale_ns`,
    `initial_total_energy_j`.
  - `capture(simulation, scenario_id)` yan etkisizdir; gövde/gemi durumlarını ve
    ivme önbelleklerini kopyalar.
  - `restore()` yeni bir `Simulation` kurar, ardından ivme önbelleklerini,
    `time_s`, `step_count` ve başlangıç teşhislerini kayıttan geri yazar.
  - `to_payload()` tüm `float` alanlarını `BitCodec` ile hex'e çevirir;
    `step_count` JSON'da tam sayı olarak kalır.
  - `from_payload(payload)` doğrulamaları: `schema_version == 1`, zorunlu
    alanlar, 16 haneli hex float'lar, sonluluk, pozitif `fixed_dt_s` / kütle /
    yarıçap, boş olmayan gövde listesi, benzersiz gövde/gemi kimlikleri,
    `step_count` için negatif olmayan tam sayı (≤ 2⁵³−1), `is_fixed` için bool.
    Hata kodları: `unsupported_version`, `invalid_payload`.
  - `equals(other)` iki anlık görüntüyü kanonik payload JSON'u üzerinden
    karşılaştırır.
- **`simulation_store.gd` — `SimulationStore`:**
  - `encode(snapshot) -> String`: `{ format: "kepler_simulation_snapshot",
    schema_version: 1, checksum_sha256, payload_json }` zarfını üretir.
  - `decode(text) -> SnapshotLoadResult`: JSON, zarf biçimi, zarf sürümü,
    sağlama toplamı ve yükü doğrular.
  - `save_file(path, snapshot) -> bool`, `load_file(path) -> SnapshotLoadResult`.
  - Hata kodları: `invalid_json`, `invalid_envelope`, `unsupported_version`,
    `checksum_mismatch`, `invalid_payload`, `file_not_found`,
    `file_read_error`.
- **`snapshot_load_result.gd` — `SnapshotLoadResult`:**
  - `snapshot`, `simulation`, `error_code`, `error`, `is_ok()`.
  - Başarıda hem doğrulanmış `SimulationSnapshot` hem de ondan geri yüklenmiş
    taze `Simulation` taşınır.

### 3.2 Determinizm (`src/core/determinism/`)

- **`rng_streams.gd` — `RngStreams`:**
  - `RngStreams.new(master_seed)`; `stream(ad)` ilk çağrıda bir PCG32
    (`RandomNumberGenerator`) örneği kurar.
  - Akış tohumu: `SHA-256("<master_seed>:<ad>")` özetinin ilk 8 baytı (16 hex
    hane) `BitCodec.decode_int64` ile işaretli 64-bit değere çevrilir.
  - `snapshot()` her akışın `seed` ve `state` değerini hex int64 olarak
    döndürür; `from_snapshot(data)` bunları geri yükler.
  - Aynı tohum + ad aynı diziyi üretir; farklı adlar farklı diziler üretir;
    bir akışı çekmek veya yeni akış açmak diğerlerini etkilemez.
  - Not: `from_snapshot` şu an bozuk/eksik girdi için açık hata döndürmez,
    kısmen geri yükler veya varsayılana düşer. Host kaydına bağlanmadan önce
    doğrulama sonucu eklenmelidir.
- **`simulation_command.gd` — `SimulationCommand`:**
  - `Kind { ADVANCE_STEPS, ADVANCE_COAST }`.
  - `advance_steps(count)` (`count > 0`), `advance_coast(delta_time_s)`
    (sonlu ve `> 0`).
  - `apply(simulation, coast_propagator = null) -> bool`; adım komutu
    `Simulation.advance_steps`, kıyı komutu `KeplerCoastPropagator.advance`.
  - `to_dict()` / `from_dict()`; `equals()` kıyı süresini bit düzeyinde
    karşılaştırır.
- **`command_log.gd` — `CommandLog`:**
  - `record_steps`, `record_coast`, `append_command` (geçersiz komutları
    yok sayar), `size()`, `apply_range(simulation, coast_propagator,
    start_index, count)`.
  - `to_json_text()` / `from_json_text(text)`; biçim:
    `{ "format_version": 1, "commands": [...] }`.
  - Hata kodları: `invalid_json`, `invalid_format`, `unsupported_version`,
    `invalid_command`.
- **`command_log_load_result.gd` — `CommandLogLoadResult`:**
  - `log`, `error_code`, `error`, `is_ok()`.

### 3.3 Testler (`tests/`)

- `tests/unit/test_bit_codec_and_snapshot.gd` (5 test):
  - hex float/int64 gidiş-dönüşü (`PI`, `0.1`, `1e-300`, `1.797...e308`,
    `INF`, `-INF`, `NAN`, `-0.0`; 64-bit uç tamsayılar), geçersiz metin reddi;
  - karışık canlı adım + analitik kıyı sonrası anlık görüntü yakalama, geri
    yükleme, yeniden yakalamanın birebir eşitliği (tüm gövde/gemi/teşhis
    alanları, hex bitleri);
  - geri yüklenen simülasyonun sonraki 500 adımının orijinalle bit eşitliği;
  - zarf metni ve `user://` dosyası üzerinden gidiş-dönüş;
  - bozuk JSON, kurcalanmış yük/sağlama uyuşmazlığı, bilinmeyen zarf sürümü,
    yanlış format, bozuk yük, bilinmeyen yük sürümü ve eksik dosya için açık
    hata kodları.
- `tests/unit/test_rng_streams.gd` (4 test):
  - aynı tohum + ad tekrarlanabilirliği; farklı tohum farklı dizi;
  - aynı tohumdan farklı akışların bağımsızlığı;
  - yeni akış oluşturmanın mevcut akışı etkilememesi;
  - JSON üzerinden snapshot/restore sonrası hem mevcut hem hiç açılmamış
    akışların aynı devam dizisini üretmesi.
- `tests/integration/test_command_replay.gd` (4 test):
  - 10.000 komut (5000 adım komutu = toplam 10.000 adım + 5000 kıyı komutu):
    kesintisiz çalıştırma ile ilk anlık görüntüden yeniden oynatmanın bit
    eşitliği;
  - 5.000 komutta alınan ara anlık görüntüden kalan komutların uygulanmasının
    kesintisiz koşuyla eşitliği;
  - komut günlüğünün JSON gidiş-dönüşü ve okunan günlükle yeniden oynatma;
  - bozuk JSON, bilinmeyen sürüm, eksik komut listesi, bilinmeyen komut türü,
    sıfır adım, geçersiz hex, negatif/NaN kıyı süresi ve geçersiz komutların
    kaydedilmemesi.

## 4. Doğrulama Kanıtı

Komut: `.\scripts\test.ps1`

```text
Scripts              26
Tests               177
Passing Tests       177
Asserts            3175
---- All tests passed! ----
```

- Önceki aşama sonu: 23 test dosyası, 164 test, 2991 doğrulama.
- Bu aşamada eklenen: +3 test dosyası, +13 test, +184 doğrulama.
- Çıkış kodu 0; atlanmış test dosyası veya GUT uyarısı yok.
- Testler `scripts/test.ps1` ile koşuldu; bu betik Godot içe aktarmasını
  tazeler ve uyarı/atlanmış dosya/sıfır test durumlarını hata sayar.

> Temiz klon doğrulaması: Aşama 5 kısmi commit'leri sonrası proje geçici bir
> klasöre klonlanıp `scripts/test.ps1` orada koşuldu; sonuç yine **26 test
> dosyası / 177 test / 3175 doğrulama**, çıkış kodu 0. Klon silindi. Bu, kısmi
> aşamanın kapanış doğrulaması değil, devir anındaki çalışma ağacının temiz
> klonda da yeşil olduğunun kanıtıdır.

## 5. Karşılaşılan Sorunlar ve Çözümler

1. **Test dosyasında `def` yazım hatası.** `test_rng_streams.gd` içinde bir test
   `func` yerine `def` ile yazıldı; GUT dosyayı "does not extend GutTest"
   diyerek atladı. `scripts/test.ps1` uyarıyı hata saydığı için süreç kırmızı
   döndü; test sayısı düşüşü de yakalandı. Düzeltme: `func`.
2. **GDScript'te `-0.0` sabit katlaması.** `-1.0 * 0.0` ve `-0.0` ifadeleri
   testte `+0.0` olarak davrandı (`encode_float` her ikisini de
   `0000000000000000` üretti); üretim kodu doğruydu. Çözüm: negatif sıfırı
   `BitCodec.decode_float("0000000000000080")` ile ham bit deseninden üretmek
   ve bu desenin korunduğunu doğrulamak. Bu, "test her zaman doğru sebeple
   kırmızı olmalı" ilkesinin somut bir örneği oldu.
3. **GDScript `String` indeksleme.** Sağlama toplamı testinde yük metninin tek
   karakterini `tampered_payload[hex_start] = ...` ile değiştirmek çalışmaz;
   `substr` parçalarıyla yeni metin kuruldu.
4. **Plan dışı bırakılan host entegrasyonu.** Çekirdek kayıt/RNG/komut günlüğü
   yeşile geldikten sonra kullanıcı projeyi devretme ve GitHub'a yayınlama
   talimatı verdi; host anlık görüntüsü ve arayüz bağlantısı bilinçli olarak
   kapsam dışında bırakılıp bu rapora ve `HANDOFF.md`'ye kalan iş olarak
   yazıldı.

## 6. Kalan İşler (Aşama 5'i Kapatmak İçin)

Ayrıntılı sıra ve kabul kriterleri `HANDOFF.md` içindedir. Özet:

1. **Host anlık görüntüsü:** `SimulationSnapshot`'ı saran, `scenario_id` ve host
   durumunu (warp, paused, auto_step, toplam sayaçlar, `pending_coast_time_s`,
   `_hold_until_sim_s`, accumulator artığı, `_last_event`) tutan sürümlü bir
   `HostSnapshot` + zarf deposu; `SimulationHost.capture_snapshot`,
   `restore_snapshot`, `save_snapshot`, `load_snapshot`; senaryo kimliği ve
   `fixed_dt_s` uyuşmazlığında açık hata; yüklemede `simulation_reset`,
   `warp_changed`, `pause_changed` sinyalleriyle HUD/harita senkronu.
2. **Şema doğrulama boşlukları:** `primary_body_id` referans denetimi;
   `RngStreams.from_snapshot` için açık hata sonucu (veya host snapshot'ına
   güvenli biçimde eklenmesi); gerekirse `step_count` ve `total_steps_run`
   üst sınırının belgelenmesi.
3. **Komut günlüğü entegrasyonu:** Gerçek oynanış/frame akışında hangi
   eylemlerin komut olarak kaydedileceği (en azından `SimulationHost`'tan
   deterministik adım/kıyı ilerletmeleri); günlük için isteğe bağlı sağlama
   toplamı/sürüm göçü; yeniden oynatma API'si.
4. **Arayüz kararı:** Kaydet/yükle kısayolları veya menüsü, kayıt yuvası yolu,
   kullanıcıya hata gösterimi. Roadmap bunu Aşama 5'te zorunlu kılmıyor;
   kullanıcıya danışılmalı veya Aşama 45'e bırakıldığı açıkça belgelenmeli.
5. **Testler:** Host snapshot bit eşitliği (olay öncesi/sonrası, bekleyen kıyı
   süresi ve bekleme penceresiyle), yükleme sonrası aynı gerçek zamanlı kare
   dizisiyle birebir devam, senaryo uyuşmazlığı reddi, sinyal/HUD senkronu,
   `primary_body_id` doğrulaması.
6. **Kapanış:** `ROADMAP.md` Aşama 5 `[x]`, `docs/architecture.md` sınırlarının
   güncellenmesi, bu raporun "Tamamlandı" durumuna geçirilmesi, README ve
   `LEARNING_LOG.md` güncellemesi, temiz klon testi ve commit.

## 7. Öğrenme Özeti

Ayrıntılı kavram tablosu ve kendini kontrol soruları
[`docs/LEARNING_LOG.md`](../LEARNING_LOG.md) içindeki "Aşama 5 (kısmi)"
bölümündedir. Öne çıkanlar:

- **Serileştirme ve sürümleme:** İnsan-okunur JSON zarfı + ham bit kodlamalı
  yük; `schema_version` ile uyumsuz kaydı ayırt etme.
- **Bütünlük:** Ham `payload_json` üzerinden SHA-256; sağlama toplamının
  yakaladığı ve yakalamadığı hatalar.
- **Deterministik RNG:** Tohumdan ad bazlı türetme, akış bağımsızlığı, durum
  (`seed` + `state`) kaydı.
- **Komut deseni ve yeniden oynatma:** Kareleri değil komutları kaydetmek;
  aynı komut dizisinin aynı çekirdek durumunu üretmesi; ara kayıttan devam.
- **Bit düzeyinde test:** `-0.0`, NaN, büyük tamsayılar ve ham hex
  karşılaştırmaları; testin kendi hatalarını üretim hatasından ayırma.
