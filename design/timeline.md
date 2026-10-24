# Yaşam Dönemi Zaman Çizelgesi (MVP: 7-30 yaş)

| Yaş | Aşama (`life_stage`) | Olay Tipi | Açıklama |
|---|---|---|---|
| 7 | `ilkokul` | milestone | Okula başlama. Varsayılan kadın/erkek karakter, stat başlangıç değerleri atanır. |
| 10-11 | `ortaokul` | milestone | Ortaokula geçiş. |
| 13-14 (8. sınıf) | `ortaokul` | milestone | **Sınav sistemi değişir** (`exam_system`: eski → yeni). Yeni sistemde sosyallik/network artışı sınav puanını daha çok düşürür, ama okul çeşitliliği/esneklik artar. |
| 14 | `sinav_lgs` | decision/exam | Lise yerleştirme sınavı. Sonuç = `zeka` + `sans` + rastgele olaylar (ör. "okul karşısında tadilat -10 puan"). Sonuca göre `egitim_kalitesi_seviye`: kötü / orta / iyi lise ataması. |
| 14-18 | `lise` | random pool | Lise yılları boyunca periyodik "Ders çalış mı, sosyalleş mi?" kararları: `zeka` artışı ile `sosyallik` artışı ters orantılı. Rastgele olaylar: sağlık sorunları, aile olayları, ekonomik dalgalanmalar. |
| 18 | `sinav_universite` | decision/exam | Üniversite sınavı. Sonuç = `zeka` + `sans` + okul kalitesi geçmişi. Kazanılan bölüme göre **yığılma riski**: iyi puanla bile doldurulmuş bölüme denk gelirse `mezuniyet_sonrasi_issizlik` olasılığı artar. |
| 18-22 | `universite` | random pool | Üniversite hayatı: network kurma, staj, ek rastgele olaylar. |
| 22 | `kariyer_baslangici` | decision | **Kariyer kararı**: Normal iş arama / Akademisyen olma (network kısayolu dahil, bkz. `stats_matrix.md`). |
| 22-30 | `kariyer` | random + scheduled | Kariyer gelişimi, zamanlanmış gecikmeli sonuçlar (ör. 10 yıl sonra tetiklenen "hükümet değişti" olayı), ekonomi/siyasi iklim etkileşimleri. |

## Not
- Zaman birimi: 1 hafta (`GameState.current_week`), yaş = `current_week / 52`.
- Milestone/decision olaylar `trigger_age` ile bir kez tetiklenir (`triggered_event_ids` listesine eklenir).
- Random olaylar ilgili `life_stage`/yaş aralığında her hafta düşük olasılıkla (`probability`) tetiklenmeyi dener.
- Scheduled (gecikmeli) olaylar `GameState.scheduled_events` kuyruğunda `trigger_week` beklenerek saklanır — save dosyasına dahil edilmelidir.
