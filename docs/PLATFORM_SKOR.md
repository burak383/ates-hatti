# Game Center ve Play Games

game/platform_skor.gd eklenti varsa başarımları (Skor._ac) ve günün koşusu puanını (siralama.gd) gönderir; yoksa hiçbir şey yapmaz. Eklentiler pakette yoktur, gerçek cihazda denenmedi.

- iOS: [godot-ios-plugins](https://github.com/godot-sdk-integrations/godot-ios-plugins) `gamecenter` (InAppStore ile aynı depo; codemagic.yaml'daki adıma eklenir). App Store Connect > Game Center: her başarım için `ates_hatti.<kimlik>` (Basarimlar.TANIM anahtarları), sıralama `ates_hatti.gunun_kosusu` (tam sayı, büyük olan iyi). Uygulama kimliğinde Game Center yeteneği açılır.
- Android: [godot-play-game-services](https://github.com/godot-sdk-integrations/godot-play-game-services). Play Console > Play Games Services'te proje, OAuth istemcisi (imza SHA-1'i), başarımlar ve sıralama oluşturulur. Verilen `CgkI…` kimlikleri `PlatformSkor.ANDROID` tablosuna, oyun kimliği eklentinin ayarına yazılır. Bunlar gizli değildir.
