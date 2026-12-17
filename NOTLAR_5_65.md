# Ateş Hattı 5.65 • Godot 4.8

## Askerin sıçraması

11 kostümün her biri kalkış, yükselme, tepe, alçalma ve iniş için beş özel poz kullanır. Askerin başı, göğsü ve silahı aynı kalır. Kemer, bacaklar, diz zırhı ve botlar `oyun/dusman/asker_sicrama.gd` içinde piksel olarak çizilir. Pozlar yükleme sırasında bir kez hazırlanır ve askerler arasında paylaşılır. Orijinal PNG dosyaları değişmedi.

Kısa sekme ile yüksek atlayış arasındaki farkı korumak için dikey hız ilk sıçrama hızına bölünür. Yere temas pozu dört fizik karesi sürer. Çizimler hasar kutusunu veya sıçrama fiziğini değiştirmez.

## Zor mod

- Önceki sürümün 33 uyarısı 32 ölüm kümesi ile 4. bölümdeki dar sıçramadan oluşuyordu. 4. bölümde kalkış zemini üç karo, 8. bölümde tekne sonrasındaki iskele beş karo uzatıldı.
- Başlangıçta her can iki vuruşa dayanır. Zorda mermi hızı normalin 1,12 katı, atış aralığı katsayısı 0,96, patron dayanıklılığı katsayısı 0,80 ve standart düşman katsayısı 0,68 oldu. Üç can ve bir devam hakkı korunur.
- Normalde olduğu gibi zorda da patron arenasında yeni canla doğuşta bir ek kalp ve 1,25 saniye ek koruma var. Özel Tek Vuruş seçeneği ek kalbi kapatır.
- Hava saldırılarında dalış öncesi süre uzatıldı. Demir Zihin ve Kraken'in ikinci evresindeki takviyeler azaltıldı. Yörünge Asansörü'nün son kapısında dron takviyesi kaldırıldı. Zor modda taretlerin atışları arasındaki süre 8 kareden 11 kareye çıktı, seri 5 mermiden 4 mermiye indi. Yelpaze saldırısı aynı anda iki kez tekrarlanmıyor.
- Uyarı koşulları ve test botu değişmedi. Tohum bütün fizik ve yapay zekâ sıralamasını sabitlemez. Test botu ölümsüz çalışır.

## Kontrol

Godot 4.8 ile proje kökünde önce `godot --headless --import` çalıştır. PowerShell örneği aşağıda.

```powershell
godot --headless res://testler/dusman_kareleri.tscn -- --sessiz
godot --windowed --resolution 832x605 res://testler/dusman_kareleri.tscn -- --sessiz --pencere-resmi "$env:TEMP/sicrama565.png"
foreach ($tohum in 84,137) {
    godot --headless --fixed-fps 60 -- --test-botu --bolumler (1..21 -join ',') --hiz 16 --tohum $tohum --sessiz --zorluk zor --acma --rapor "$env:TEMP/ates565-$tohum"
}
```

Diğer modların ve dokunmatik kontrollerin test komutları [5.64 notlarında](NOTLAR_5_64.md). Android ve iOS önizleme sürümleri 5.65, yapı numarası 33. Android Test geliştirme imzalıdır. iOS Test için gerçek Apple takımı, Mac ve Xcode gerekir.
