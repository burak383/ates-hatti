# Ateş Hattı — çevrimiçi sıralama protokolü (v5.5)

Oyun bugün sıralamayı ve başarımları kendi bilgisayarında tutar
(`user://skorlar.json`, `user://basarimlar.json`). Bir sunucu kurulduğunda
oyunun yanındaki `kontroller.cfg` dosyasına şunu yazmak yeter:

```
[online]
skor_sunucu = "https://ornek.com/ateshatti"
anahtar = "sunucuyla-ayni-gizli-anahtar"
```

Oyun kodunda başka bir değişiklik gerekmez: `oyun/skor/skor_sunucusu.gd`
aşağıdaki üç ucu kullanır. İnternet yokken gönderilemeyen kayıtlar
`user://bekleyen.json`'da bekler ve sonra gönderilir.

## POST /skorlar

```json
{"ad": "VOLKAN", "puan": 128400, "bolum": 9, "mod": "1P", "zorluk": "NORMAL",
 "surum": "5.5", "tarih": 1762700000, "oyuncu": "<32 hex: kurulumun kimliği>",
 "kimlik": "<32 hex: kaydın kimliği>", "imza": "<HMAC-SHA256 hex>"}
```

`imza` = HMAC-SHA256(anahtar, "ad|puan|bolum|mod|zorluk|surum|tarih|oyuncu|kimlik").
Cevap: 2xx kabul edildi; 4xx reddedildi (oyun bir daha göndermez); diğer
durumlarda oyun sonra yeniden dener. Aynı `kimlik` iki kez gelirse sunucu
ikincisini yok saymalı.

## GET /skorlar?mod=1P&limit=10

Cevap: en iyiden başlayarak kayıtlar (yukarıdaki alanlar, `imza` olmadan):

```json
[{"ad": "VOLKAN", "puan": 128400, "bolum": 9, "mod": "1P", "zorluk": "NORMAL", "tarih": 1762700000}]
```

## POST /basarimlar

```json
{"oyuncu": "<kurulumun kimliği>", "basarim": "ilk_s", "tarih": 1762700000}
```

## Notlar

* İmza yalnızca bozuk ya da elle yazılmış kayıtları ayıklar; anahtar oyunun
  içinde olduğu için kararlı bir hileci onu bulabilir. Gerçek koruma için
  Steam (GodotSteam ile Steam Leaderboards / Achievements) ya da sunucuda
  oynanışın doğrulanması gerekir. Steam'e geçilirse yalnızca
  `skor_sunucusu.gd` Steam çağrılarıyla değiştirilir.
* Çevrimiçi oyun (ileride) aynı `oyuncu` kimliğini kullanabilir.
* Basit bir sunucu için: Cloudflare Workers + D1, Supabase ya da küçük bir
  Python/Node sunucusu yeterli; tek tablo (skorlar) ve tek tablo
  (basarimlar).
