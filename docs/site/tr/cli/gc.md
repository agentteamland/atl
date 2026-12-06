# `atl gc`

Sahipsiz varlıkları geri kazan — **kurulumun geri-alınabilir tersi**. Kurulu varlık dizinleri (`.claude/agents|skills|rules|knowledge|backends|scripts|packs`) altında hiçbir kurulum manifestinin sahiplenmediği dosyaları ve bayatlamış promote çakışma arşivlerini bulur; hiçbir şeyi geri-alınamaz biçimde yok etmeden temizler.

`atl install` / `update` / `promote`, varlıkları `~/.claude` ve `<proj>/.claude` içine yazar ve her birini bir kurulum manifestine kaydeder. Bu sözleşmenin dışına düşeni ise hiçbir şey budamaz — güncellemede upstream'den düşen bir dosya (tasarım gereği diskte bırakılır), bir takım kaldırıldıktan sonra geride kalan bir öğrenme kazancı, ya da elle oluşturduğun bir dizin. Zamanla bunlar birikir. `atl gc`, eksik olan temizlik yarısıdır.

**`doctor` iyileştirir; `gc` budar.** [`atl doctor`](/tr/cli/doctor) *eksik kalan* manifest-listeli dosyaları geri getirir; `atl gc` ise hiçbir manifestin *sahiplenmediği* dosyaları kaldırır. İkisi bilinçli olarak zıttır — ve gc asla geri-alınamaz biçimde silmez.

## Kullanım

```bash
atl gc                          # yalnızca raporla — hiçbir şeye dokunmayan kuru çalışma (varsayılan)
atl gc --apply                  # sahipsizleri ~/.atl/gc-trash içine yumuşak-sil (geri alınabilir)
atl gc --apply --include-gains  # kurulu birimlerin yanındaki kazançları da geri kazan (opt-in)
atl gc --undo                   # en son yumuşak-silme grubunu geri yükle
atl gc --purge                  # süresi dolmuş çöp gruplarını kalıcı sil — tek gerçek silme
```

**İki sınıf varsayılan olarak korunur** ve düz bir `atl gc --apply` ikisine de dokunmaz:

- **Kazançlar** — kurulu bir birimin yanında duran ama hiçbir manifestin listelemediği dosya: bir `/drain`'in büyüttüğü `children/` sayfası ya da elle bir düzenleme. Raporlanır ve tutulur; böylece otomatik farkındalık geçişi birikmiş öğrenmeyi asla silemez.
- **Projenin git'ine commit edilmiş her şey.** Hiçbir şey kazara commit'e ulaşmaz; dolayısıyla izlenen bir dosya, oraya ne koymuş olursa olsun, birinin tutmaya karar verdiği içeriktir.

İkinci sınıf, birincinin yakalayamadığı bir durum yüzünden var. Bir takım **kaldırıldığında** manifesti de gider, yani dizinindeki *her şey* tamamen sahipsiz hale gelir — öğrenme döngüsünün orada biriktirdiği bilgi dahil. Bu kontrol var olmadan önce ATL'nin kendi workspace'inde ölçüldü: `atl gc`, kendi commit geçmişleri olan 15 KB ve 10 KB'lık iki elle yazılmış beceriyi geri kazanılabilir diye listeledi — üstelik ayırt edemediği durumu bizzat adlandıran bir mesajla (*"kaldırılmış bir takım **ya da** elle yapılmış bir dizin"*).

İki sınıfın da geri kazanılmasını bilinçli olarak istediğinde `--include-gains` geç. [`atl pin`](/tr/cli/pin) ettiğin dosyalar sahipli sayılır ve hiç işaretlenmez.

## gc'nin hiç bakmadığı yerler

`.claude/` yalnızca ATL'nin değil. gc şunların içine inmez:

- Bir varlık dizini altındaki **nokta ile başlayan dizinler**, örneğin `skills/.trash/` — başka bir aracın durumu ya da çöp kutusu. Bir skill veya agent birimi asla noktayla başlayan bir adla adlandırılmaz. `.DS_Store` gibi başıboş bir nokta-*dosyası* yine de raporlanır.
- **Uygulamanın yönettiği depolar**, şimdilik `skills/synced/` — Claude masaüstü uygulamasının kendi eşitlenmiş beceri deposu; kendi `.bucket-*` işaretçileri ve kendi `manifest.json` dosyası vardır.

2026-12-06'da bir makinede ölçüldü: `atl gc`'nin yumuşak silmeyi önerdiği 1.132 öğenin 1.061'i bu ikisindendi (`skills/synced/` altında 708, `skills/.trash/` altında 353).

## Elle yapılmış bir birimi tutmak

Global katmanda `~/.claude` bir git deposu değildir; dolayısıyla elle yazdığın bir skill ya da kural yapısı gereği tamamen sahipsizdir — kaldırılmış bir takımın kalıntılarından ayırt edilemez. Onu bir **tutma listesine** yaz; gc onu sahipli sayar: asla listelenmez, asla süpürülmez ve oturum başı notunda asla sayılmaz.

```text
# ~/.atl/gc-keep   (proje katmanı <project>/.atl/gc-keep dosyasını okur)
# Her satıra bir yol, .claude'a göreli. Bir yol kendisini ve altındaki her şeyi tutar.
skills/site-health
rules/phone-lock.md
```

Boş satırlar ve `#` yorumları yok sayılır. `skills/site`, `skills/site/…` yolunu tutar; `skills/site-health/…` yolunu asla. Var olan ama okunamayan bir tutma dosyası boş sayılmaz; gc'yi bir hatayla durdurur.

Neden "hiçbir manifestin hiç listelemediği her şeyi tut" değil de bir liste: bir takımı kaldırmak manifestini de siler; bu yüzden *hiç listelenmemiş* ile *sonradan kaldırılmış bir takımca listelenmiş* diskte aynı görünür, ve ikincisi tam da gc'nin geri kazanmak için var olduğu şeydir. Tutma listesi, gc'nin tahmin etmeden okuyabildiği tek sinyaldir.

## Neyler sahipsiz sayılır

`atl gc` her iki katmanı da (`~/.claude` global ve `<proj>/.claude` proje) gezer, her varlık dosyasını o katmanın kurulum manifestlerine karşı sorgular ve **hiçbir manifestin sahiplenmediğini** işaretler. Her biri tahmini bir kaynakla etiketlenir — bir ipucu, asla kesinlik değil:

| Kaynak | Genellikle ne demek |
|---|---|
| *kurulu bir birimin yanında kazanç ya da düzenleme* | Kurulu bir agent/skill altında, manifestte olmayan bir dosya (ör. bir `children/` öğrenmesi) — çoğunlukla bir öğrenme kazancı, bazen elle düzenleme. **`--include-gains` geçmedikçe `--apply` tarafından korunur.** |
| *sahipsiz birim (kaldırılmış bir takım ya da elle yapılmış bir dizin)* | Hiçbir manifestin sahiplenmediği bütün bir `agents/x` veya `skills/x` dizini — geride dosya bırakarak kaldırılmış bir takım ya da senin kendi ATL-dışı Claude Code varlıkların. |
| *süresi dolmuş çakışma arşivi* | `~/.atl/history/` altında 30 günden eski bir promote çakışma arşivi (bunlar içerik-adresli ve başka türlü hiç budanmaz). |
| *bitmiş oturumun guard durumu* | `~/.atl/cache/guard/` altında 14 günden eski, oturum başına bir dizin. `atl guard` uyardığı her dosya için boş bir işaretçi yazar, yani buradaki hiçbir şey kendi oturumundan uzun yaşamaz — ama hiçbir şey de onları silmiyordu; ve her işaretçi **boş** olduğu için ağaç, boyuta bakan hiçbir kontrole görünmez (ölçüm: 69 dizin, 2.372 işaretçi). Maliyet bayt değil, inode. |

"Hiçbir manifest sahiplenmiyor" senin kendi ATL-dışı varlıklarına da uyduğu için, gc **varsayılan olarak kuru-çalışmadır** ve asla geri-alınamaz biçimde silmez — herhangi bir şey taşınmadan önce listeyi daima görürsün.

## Geri-alınabilir güvenlik modeli

Silme, ATL'nin sessizce otomatik olamayacağı tek yerdir; bu yüzden gc işlemi manuel yapmak yerine **geri-alınabilir** yapar:

1. **`atl gc`** (varsayılan) — sahipsizleri kapsam, kaynak ve boyuta göre raporlar. Hiçbir şeye dokunmaz.
2. **`atl gc --apply`** — **yumuşak-silme**: her *sahipsiz* öğeyi `~/.atl/gc-trash/` altında tarih damgalı bir gruba taşır ve bir geri-al manifesti yazar. Kurulu birimlerin yanındaki kazançlar korunur (yukarıya bak); hiçbir şey yok edilmez.
3. **`atl gc --apply --include-gains`** — bilinçli olarak istediğinde korunan kazançları da yumuşak-siler.
4. **`atl gc --undo`** — en son grubu orijinal yollarına geri yükler.
5. **`atl gc --purge`** — tek gerçek silme: 30 günden eski çöp gruplarını kalıcı kaldırır.

Yani hiçbir adımda geri-alınamaz veri kaybı yoktur. Eylem manuel kalır (sen `atl gc` çalıştırırsın), ama farkındalık otomatiktir: bir oturum-başı notu `--apply` komutunun gerçekten geri alacağı şeyi yüzeye çıkarır (`atl: N reclaimable item(s) — run atl gc to review (dry run; reversible)`), böylece kontrol etmeyi hatırlamak zorunda kalmazsın.

:::warning Eskiden gc'nin reddettiği kümeyi sayıyordu
2026-08-28'e kadar bu not **korunan kazançları** sayıyordu — yani her projede, her oturumda ateşliyordu ve adlandırdığı komutu çalıştırmak onu değiştiremiyordu: gc bakıyor, "bunları tutuyorum" diyor, bir sonraki oturum aynı şeyi söylüyordu. Onu temizleyebilecek tek bayrak, `--include-gains`, o dosyaları siler. Artık süpürülen kümeyi sayıyor; `--apply` o kümeyi boşalttığı için not, çıkılabilecek bir durumu adlandırıyor.

Kazançlar hâlâ raporlanıyor — `atl gc`'nin kendi çıktısında, sahipsiz değil kazanç olarak etiketlenmiş hâlde.
:::

## İlgili

- [`atl doctor`](/tr/cli/doctor) — iyileştirme yarısı: eksik kalan manifest-listeli dosyaları geri getirir (gc budama yarısıdır)
- [`atl remove`](/tr/cli/remove) — bir takımın manifest-listeli dosyalarını kaldırır; gc, remove'un geride bıraktığını yakalar
- [`atl promote`](/tr/cli/promote) — gc'nin 30 gün sonra süresini dolduracağı çakışma arşivlerini yazar
