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
