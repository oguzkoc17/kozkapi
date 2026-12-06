# Kozkapi - Godot 4 prototipi

## Calistirma
1. Godot 4.3 veya ustunu acin, "Import" ile project.godot dosyasini secin.
2. F5 ile oynatin.

NOT: APK, GitHub Actions ile derlenir (.github/workflows/android.yml).

## Kontroller
| Mobil | Klavye |
| --- | --- |
| Sol joystick | WASD |
| SALDIR (basili tut) | J |
| Koz Oku / Halka / Cagri (surukle-birak = nisan) | K / L / U |
| DASH | Bosluk |
| BINEK | M |
| Can / Mana iksiri | 1 / 2 |
Test dugmeleri: Boss (cagir), Hava (degistir), +3 saat.

## Yapi
- scripts/core: veri tablolari, ilerleme, ses, vurus hissi
- scripts/art: gecici piksel sanat, otomatik normal map, paper-doll
- scripts/actors: ortak aktor, oyuncu, bot, yaratik, boss
- scripts/combat: hasar cozumu, mermi, yer isareti
- scripts/world: harita, kirilabilirler, gece-gunduz ve hava
- scripts/ui: HUD, joystick, dokunmatik butonlar, minimap, canta

## Prototipte olmayanlar
Zindan (kapisi haritada, kapali), gercek ag, kalici kayit, muzik, cizilmis sanat,
parti/klan yonetim ekranlari, fisilti hedefleme, kilitleme (esya).
Animasyonlar GDD kare tablosunun sadelestirilmis halidir: 4 bacak/pelerin karesi + parca bazli hareket.
Oyun ici metinler simdilik Turkce karaktersizdir.

## Gercek sanata gecis
art.gd icindeki layer() fonksiyonu yerine PNG + normal map yukleyip CanvasTexture dondurun.
Her katman ayni kare duzenini kullanmali (64x64).

## Android
Project > Export > Android ekleyin; titresim icin VIBRATE iznini acin.
