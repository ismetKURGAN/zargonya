# Stat / Değişken Matrisi

## Görünür Statlar (oyuncuya gösterilir, 0-100)
| Stat | Anahtar (kod) | Açıklama |
|---|---|---|
| Zeka | `zeka` | Akademik başarı potansiyeli, sınav performansını etkiler |
| Sosyallik | `sosyallik` | Arkadaş/network gücü, sosyal olaylara erişim |
| Sağlık | `saglik` | Fiziksel + ruhsal durum, düşerse olumsuz rastgele olay riski artar |
| Finans | `finans` | Ailenin/karakterin maddi durumu, okul/kariyer seçeneklerini etkiler |

## Gizli Statlar (oyuncuya gösterilmez, 0-100, `siyasi_egilim` -100..100)
| Stat | Anahtar (kod) | Açıklama |
|---|---|---|
| Sicil | `sicil` | Temiz (100) / kirli (0). Kısayol kararları (ör. torpil) düşürür, yıllar sonra geri döner |
| Şans | `sans` | Rastgele olayların iyi/kötü yönde çıkma eğilimini hafifçe etkiler |
| Siyasi Eğilim | `siyasi_egilim` | -100 (tam muhalif) .. +100 (iktidar yanlısı). İktidar değişimlerinde risk/fırsat belirler |
| İtibar | `itibar` | Toplumsal statü, üst düzey fırsatlara (akademisyenlik, yüksek pozisyon) erişimi etkiler |

## Zargonya (Ülke) Değişkenleri — Yavaş Değişen Küresel Parametreler
| Değişken | Anahtar (kod) | Açıklama |
|---|---|---|
| Ekonomi | `ekonomi` | Genel ekonomik durum; düşükse iş bulma / finans olayları kötüleşir |
| Eğitim Kalitesi | `egitim_kalitesi` | Ülke genelinde okulların ortalama kalitesi |
| Siyasi İklim | `siyasi_iklim` | 0 (tam muhalefet güçlü) .. 100 (iktidar sağlam). Düşük/yüksek uçlarda iktidar değişim olayları tetiklenebilir |
| İşsizlik | `issizlik` | Kariyer başlangıcı olaylarını etkiler |

## Etki Kuralı
Her karar (`choices[].effects` içinde), yukarıdaki anahtarlardan birini `{ "stat_anahtari": delta }` şeklinde değiştirir.
`EventEngine.apply_choice()` hedef anahtarın `stats`, `hidden_stats` veya `zargonya` sözlüklerinden hangisine ait olduğunu otomatik tespit eder.

## Örnek: Akademisyenlik Kısayolu (Kullanıcının verdiği senaryo)
- **Seçenek A — Network ile torpil:** `finans +10`, `sosyallik +5`, `sicil -15`, 10 yıl (520 hafta) sonra tetiklenecek `academic_shortcut_consequence` olayı zamanlanır.
- **Seçenek B — Normal akademik yol:** `zeka +5`, daha yavaş ilerleme ama risk yok.
- 10 yıl sonra tetiklenen olay, mevcut `siyasi_iklim` değerine göre sonucun şiddetini belirleyebilir (düşük `siyasi_iklim` + düşük `sicil` = işten atılma + sicil daha da kirlenir).
