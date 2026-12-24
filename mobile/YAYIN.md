# Prismo'yu yayınlamak

Kod ve mağaza görselleri hazır. Aşağıdakiler hesap, imza veya karar istediği için sana kalıyor.

## Önce karar ver

1. **Ad.** App Store'da "Prismo", "Prismo: Light Puzzles" ve "Prismo: Neon Line Puzzle" zaten var. App Store aynı adı ikinci kez kabul etmez. Ayırt edici bir ad seç, sonra `app.json` içindeki `name` alanını ve aşağıdaki metinleri değiştir.
2. **Uygulama kimliği.** Şu an `com.oyunstudyosu.prismo` (`app.json`, iki yerde). Google Play'e ilk yüklemeden sonra **bir daha değişmez**.
3. **İletişim e-postası.** `store/privacy-policy.html` içindeki iki köşeli parantezi doldur. Bu adres herkese görünür.

## Google Play

1. Play Console'da geliştirici hesabı aç (tek seferlik ücretli). Yeni **kişisel** hesaplarda, üretime çıkmadan önce belirli sayıda kişiyle kapalı test istenir. Güncel koşul Play Console'da yazar.
2. Gizlilik sayfasını internete koy (örneğin GitHub Pages) ve adresini not et.
3. Expo hesabı aç, bu klasörde sırayla çalıştır:
   - `npx eas-cli login`
   - `npx eas-cli init`
   - `npx eas-cli build -p android --profile production`

   İmza anahtarını EAS üretir ve saklar. Çıktı `.aab` dosyasıdır.
4. İlk `.aab` dosyasını Play Console'a **elle** yükle (dahili test). Sonrakiler `npx eas-cli submit -p android` ile gidebilir.
5. Mağaza sayfasını aşağıdaki metinlerle ve `store/` içindeki görsellerle doldur:
   - Simge: `store/play-icon-512.png`
   - Öne çıkan görsel: `store/play-feature-1024x500.png`
   - Ekran görüntüleri: `store/screenshots/`

### Formlara verilecek yanıtlar

| Form | Yanıt |
|---|---|
| Veri güvenliği | Veri toplanmıyor, paylaşılmıyor |
| Reklamlar | Yok |
| Uygulama erişimi | Her şey hesapsız açık |
| İçerik derecelendirmesi | Oyun; şiddet, kumar, kullanıcı içeriği yok |
| Hedef kitle | 13 ve üzeri önerilir. Çocukları seçersen Aile politikası kuralları eklenir |
| Kategori | Oyun > Bulmaca |

Bu yanıtlar oyunun şu anki hâli için doğru. Reklam, satın alma veya analiz eklersen yeniden doldur.

## App Store

`npx eas-cli build -p ios --profile production`, ardından `npx eas-cli submit -p ios`. Ücretli Apple Developer üyeliği gerekir. Uygulama gizliliği yanıtı: "Data Not Collected".

## Mağaza metinleri

**Türkçe**
- Ad: Prismo
- Kısa açıklama: Işığı diz, renkleri eşleştir. Sakin ama derin bir blok bulmacası.
- Uzun açıklama:

> Parçaları 8×8 tahtaya yerleştir, satır ve sütunları temizle. Bir çizgide aynı renkten 6 taş toplarsan Uyum olur: üç kat puan ve büyük bir enerji.
>
> • Prizma dolunca bir güç seç: parçayı döndür, tepsiyi yenile ya da 3×3 alanı temizle.
> • Zor parçayı Sakla alanına koy, zamanı gelince kullan.
> • Günün Prizması: her gün herkese aynı tahta ve aynı parçalar.
> • Kırık Prizma Kulesi: 12 kat, 3 Bekçi ve kuralları değiştiren 16 mercek.
>
> Reklam yok, hesap yok, internet gerekmez. Taşlardaki semboller sayesinde renkleri ayırt etmekte zorlananlar da rahatça oynar.

**English**
- Name: Prismo
- Short description: Line up light, match the colors. A calm block puzzle with depth.
- Full description:

> Place pieces on the 8×8 board and clear rows and columns. Get 6 gems of one color in a line for a Harmony: triple points and a big charge.
>
> • Fill the Prism and pick a power: turn a piece, recast the tray or clear a 3×3 area.
> • Put a tricky piece in Keep and use it when the time is right.
> • Daily Prism: the same board and pieces for everyone, every day.
> • Broken Prism Tower: 12 floors, 3 Wardens and 16 lenses that bend the rules.
>
> No ads, no account, no internet needed. Symbols on the gems help players who find colors hard to tell apart.

## Her yeni sürümde

`npm run typecheck`, `npm test`, `npm run doctor`. Ardından `app.json` içindeki `version` alanını artır (derleme numarasını EAS artırır).
