# Zorluk ve Erişilebilirlik Araştırması — Spaceflight Simulator Seviyesi

**Hedef (kullanıcı kararı, 26 Aralık 2026):** Kepler Atölyesi'nin zorluğu
Spaceflight Simulator'a (SFS) yakın olacak. Oyun "öğrenmesi kolay, ustalaşması
zor" bir deneyim sunacak; oyuncudan roket denklemi çözmesi veya araç
kullanmadan önce saatlerce eğitim alması beklenmeyecek.

## SFS Nasıl Bir Zorluk Sunuyor?

Araştırma notları (Aralık 2026'da erişilen halka açık kaynaklar):

- **Konumlandırma:** Steam sayfası oyunu "EASY TO PICK UP, HARD TO MASTER"
  olarak tanımlıyor: ilk roket dakikalar içinde fırlatılabilir; gezegenlere
  iniş ve ileri görevler ustalık ister.
- **Görsel öğrenme:** Haritada yörünge çizgisi ve hedefe kilitlenen transfer
  göstergesi var. Oyuncu matematik yapmadan çizgiyi izleyerek yörüngeye girer,
  motoru açıp kapatarak çizgiyi değiştirir. "Hohmann transferi" gibi kavramlar
  formülle değil, deneyerek öğrenilir.
- **Varsayılan Normal zorluk kompakt ölçek kullanır:** SFS Normal'de gezegen
  sistemi 1:20 ölçeklidir (gezegenler gerçek boyutun 20 katı küçüğü). Zor
  zorlukta 1:10, Gerçekçi zorlukta 1:1 gerçek ölçek kullanılır. Yani
  erişilebilir varsayılan, gerçek evrensel ölçekten daha küçük ve daha
  bağışlayıcıdır.
- **Az öğretici, çok deneme:** Oyun içi anlatım sınırlıdır; dört örnek roket,
  yaklaşık 20 görev/başarım ve fırlatma öncesi eksik parça uyarıları (paraşüt,
  ısı kalkanı vb.) oyuncuyu yönlendirir. Kontrollerin öğrenilmesi biraz zaman
  alabilir.
- **Geri bildirim döngüsü:** Başarısız fırlatmalar hızlıdır ve neyin yanlış
  olduğunu (kütle merkezi, itki/ağırlık oranı, yakıt) görsel olarak gösterir.

Kaynaklar:

- <https://store.steampowered.com/app/1718870/Spaceflight_Simulator/>
- <https://spaceflight-simulator.fandom.com/wiki/Difficulty>
- <https://m-s-y.com/en/app/review/spaceflight-simulator>
- <https://infinigeek.com/spaceflight-simulator-on-windows-rocket-building-with-a-mouse-and-a-full-screen>
- <https://spaceflight-simulator.fandom.com/wiki/Tutorials>

## Kepler Atölyesi İçin Tasarım Sonuçları

1. **Normal varsayılan erişilebilir olacak.** Yörünge çizgisi, tahmini konik,
   olay sayacı, otomatik yavaşlama, fırlatma öncesi uyarılar, örnek roketler ve
   adım adım eğitimler hazır sunulacak.
2. **Matematik zorunlu değil.** Panel ve harita; Ap/Pe, periyot, dış merkezlik
   gibi değerleri gösterir ama oyuncu bunları hesaplamak zorunda kalmadan
   "çizgiyi izleyerek" oynayabilir.
3. **İlk başarı hızlı gelecek.** Basit bir kapsül + tank + motor + ayrıştırıcı
   yığınıyla yörüngeye çıkmak mümkün olacak; karmaşık parçalar zorunlu değil.
4. **Zorluk isteğe bağlı derinleşecek.** Faz 40'ta SFS benzeri
   **Normal / Zor / Gerçekçi** ön ayarları gelecek. Normal'de iletişim ağı, yaşam
   desteği, arıza ve ısı kalkanı gibi sistemler bağışlayıcı; Zor ve Gerçekçi'de
   daha sert olacak.
5. **Evren ölçeği kararı:** Laboratuvarlar gerçek fiziksel sabitlerle kalır.
   Kariyer/oyun evreni için Normal'de SFS benzeri kompakt ölçek (ör. 1:20) ve
   üst zorluklarda daha gerçekçi ölçek seçeneği Faz 28/40'ta değerlendirilecek;
   bu, oyuncunun tercihine en çok ihtiyaç duyulan karar olduğunda kullanıcıya
   sorulacaktır.
6. **Arayüz sadeliği:** HUD kalabalık olmayacak; yeni bilgi katmanları mevcut
   satırları sıkıştırarak veya ikincil bir konuma taşınarak eklenir. Nitekim
   Faz 4'te yeni mod/olay bilgisi için warp satırı yeniden düzenlendi.

## Aşamalara Yansıma

- **Faz 22 (Uçuş HUD'u):** SFS'deki gibi okunaklı, görsel yörünge ve hız
  göstergeleri; oyuncuyu sayı yağmuruna boğmayan hiyerarşi.
- **Faz 24 (Yükseliş otopilotu):** İsteğe bağlı yardım; oyuncu isterse devralır.
- **Faz 25 (Manevra planlama):** SFS'deki gibi harita üzerinde çizgiyi
  sürükleyerek Δv planlama; düğümler sayısal olarak da düzenlenebilir.
- **Faz 40 (Zorluk sistemleri):** Normal / Zor / Gerçekçi ön ayarları.
- **Faz 43 (Eğitimler):** İlk roket, yörünge, transfer ve iniş görevleriyle
  adım adım öğrenme; sözlük/ansiklopedi.
- **Faz 50 (Denge):** Kariyer ekonomisi ve görev zorluğu SFS benzeri erişilebilir
  tempoda ayarlanır.
