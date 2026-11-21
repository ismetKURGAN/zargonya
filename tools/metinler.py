#!/usr/bin/env python3
"""Oyun metinlerini Excel'e döker ve düzenlenmiş Excel'i oyuna geri aktarır.

  python3 tools/metinler.py disa  zargonya_metinler.xlsx   # olaylar -> Excel
  python3 tools/metinler.py ice   duzenlenmis.xlsx          # Excel -> olaylar (yalnızca değişen metinler)

Excel'de her satır tek bir metin parçasıdır. "Metin" sütunu düzenlenir; gizli "Orijinal" ve "Anahtar"
sütunları geri aktarım içindir. İçe aktarım yalnızca Metin != Orijinal olan satırları uygular; bu yüzden
dosya döküldükten sonra oyunda başka metinler değişmiş olsa bile onları ezmez.

Olay JSON'larında metin, olayın id'si ve JSON yolu ile bulunur ve dosya yeniden biçimlenmeden,
yalnızca o dize değiştirilir. Koddaki (Politics.gd) metinler birebir dize değiştirmeyle güncellenir.
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
EVENTS = ROOT / "data" / "events"
POLITICS = ROOT / "scripts" / "autoload" / "Politics.gd"

SHEET_NAMES = {
    "cocukluk": "Çocukluk", "lise": "Lise", "universite": "Üniversite", "kariyer": "Kariyer",
    "meslek": "Meslek ve sınavlar", "iliskiler": "İlişkiler", "aile": "Aile", "ekonomi": "Ekonomi",
    "yasam": "Yaşam", "varlik": "Ev ve araba", "ruh": "Ruh sağlığı", "zincirler": "Zincirler",
    "yozlasma": "Yozlaşma", "ters_torpil": "Ters torpil", "yaslilik": "Yaşlılık", "genel": "Genel",
    "oyunlar": "Mini oyunlar ve hayal", "ebeveynlik": "Ebeveynlik", "gundelik": "Gündelik hayat", "orta_yas_yaslilik": "Orta yaş ve yaşlılık",
}
SHEET_ORDER = ["cocukluk", "lise", "universite", "meslek", "kariyer", "iliskiler", "aile", "ekonomi",
               "yasam", "varlik", "ruh", "yozlasma", "ters_torpil", "zincirler", "yaslilik", "oyunlar", "ebeveynlik", "gundelik", "orta_yas_yaslilik", "genel"]

STAT = {
    "zeka": "Zeka", "sosyallik": "Sosyallik", "saglik": "Sağlık", "ruh": "Ruh", "finans": "Aile serveti",
    "sicil": "Sicil", "sans": "Şans", "itibar": "İtibar", "baglanti": "Bağlantı", "yozlasma": "Yozlaşma",
    "siyasi_egilim": "Siyasi eğilim", "ekonomi": "Ülke ekonomisi", "egitim_kalitesi": "Eğitim kalitesi",
    "siyasi_iklim": "Siyasi iklim", "issizlik": "İşsizlik", "para": "Para", "ev": "Ev", "araba": "Araba",
    "kayirma": "Kayırma sayısı", "reddetme": "Ret sayısı", "ozsaygi": "Özsaygı",
}
REL = {"anne": "Anne", "baba": "Baba", "kardes": "Kardeş", "arkadas": "Arkadaş", "partner": "Sevgili",
       "es": "Eş", "cocuk": "Çocuk", "isteyen": "Torpil isteyen"}
TYPES = {"random": "Rastgele", "scheduled": "Sonradan gelen", "decision": "Karar", "milestone": "Dönüm noktası",
         "manual": "Düğmeyle açılır"}
PLACES = {"ev": "Ev", "okul": "Okul", "kutuphane": "Kütüphane", "konak": "Hükümet Konağı", "kahve": "Kahvehane",
          "carsi": "Çarşı", "park": "Park", "hastane": "Hastane", "meydan": "Meydan", "sahil": "Sahil"}


def stat_name(k):
    if k.startswith("rel:"):
        return "%s ile bağ" % REL.get(k[4:], k[4:])
    return STAT.get(k, k)


def signed(v):
    return ("+%s" % v) if isinstance(v, (int, float)) and v > 0 else str(v)


# --- Satırın yanında görünen "ne yapar" özeti ---------------------------------------------

def requires_text(r):
    out = []
    if "min_age" in r:
        out.append("%s+ yaş" % r["min_age"])
    if "max_age" in r:
        out.append("en çok %s yaş" % r["max_age"])
    for k, v in r.get("min", {}).items():
        out.append("%s ≥ %s" % (stat_name(k), v))
    for k, v in r.get("max", {}).items():
        out.append("%s ≤ %s" % (stat_name(k), v))
    for k in r.get("has_rel", []):
        out.append("%s var" % REL.get(k, k))
    for k in r.get("no_rel", []):
        out.append("%s yok" % REL.get(k, k))
    if r.get("has_job"):
        out.append("işi var")
    if r.get("can_torpil"):
        out.append("torpil hakkı var")
    for f in r.get("flags_all", []):
        out.append("geçmiş: %s" % f)
    if "living" in r:
        out.append("yaşam: %s" % r["living"])
    if "has_asset" in r:
        out.append("varlık: %s" % r["has_asset"])
    return ", ".join(out)


def outcome_text(o, events):
    out = []
    if o.get("requires"):
        out.append("Şart: " + requires_text(o["requires"]))
    if "cost" in o:
        out.append("Bedel %s ZL" % o["cost"])
    if "enerji" in o:
        out.append("Enerji %s" % o["enerji"])
    if "yer" in o:
        out.append("Yer: %s" % PLACES.get(o["yer"], o["yer"]))
    if "check" in o:
        c = o["check"]
        out.append("Zar: %s (zorluk %s)" % (stat_name(c.get("stat", "")), c.get("difficulty", "?")))
    eff = ["%s %s" % (stat_name(k), signed(v)) for k, v in o.get("effects", {}).items()]
    if eff:
        out.append(", ".join(eff))
    for key, label in (("yozlas", "Yozlaşma"), ("torpil", "Torpil/yozlaşma"), ("rusvet", "Rüşvet/yozlaşma"),
                       ("baglanti", "Bağlantı"), ("salary_raise", "Maaş %")):
        if key in o:
            out.append("%s %s" % (label, signed(o[key])))
    if o.get("kayir"):
        out.append("Kayırır")
    if o.get("reddet"):
        out.append("Geri çevirir")
    if "set_job" in o:
        out.append("İş: %s" % o["set_job"].get("title", ""))
    if o.get("quit_job"):
        out.append("İşten ayrılır")
    if "set_living" in o:
        out.append("Taşınır: %s" % o["set_living"])
    if "add_rel" in o:
        out.append("Hayatına biri girer")
    if "remove_rel" in o:
        out.append("Biri hayatından çıkar")
    if "invest" in o:
        out.append("Yatırım")
    if "add_loan" in o:
        out.append("Kredi")
    if "exam" in o:
        out.append("Sınav")
    if "rastgele" in o:
        out.append("Rastgele %d sonuçtan biri" % len(o["rastgele"]))
    if "cesaret" in o:
        out.append("Mini oyun: cesaret")
    if "kader" in o:
        out.append("Mini oyun: kader kartları (%d kart)" % len(o["kader"]))
    if "bulmaca" in o:
        out.append("Mini oyun: kat bulmacası (%s)" % o["bulmaca"].get("zorluk", ""))
    if "ucak" in o:
        out.append("Mini oyun: kağıt uçak")
    if "set_life_stage" in o:
        out.append("Hayat evresi: %s" % o["set_life_stage"])
    if "schedule" in o:
        sch = o["schedule"]
        target = events.get(sch.get("event_id", ""), {}).get("title", sch.get("event_id", ""))
        out.append("%s hafta sonra: %s" % (sch.get("weeks", "?"), target))
    return " · ".join(out)


def when_text(ev):
    c = ev.get("conditions", {})
    parts = [TYPES.get(ev.get("type", ""), ev.get("type", ""))]
    if "trigger_age" in ev:
        parts.append("%s yaşında" % ev["trigger_age"])
    elif "min_age" in c or "max_age" in c:
        lo, hi = c.get("min_age"), c.get("max_age")
        parts.append("%s yaş" % lo if lo == hi else "%s–%s yaş" % (lo if lo is not None else "?", hi if hi is not None else "…"))
    req = requires_text({k: v for k, v in c.items() if k not in ("min_age", "max_age")})
    if req:
        parts.append(req)
    if ev.get("once"):
        parts.append("bir kez")
    return " · ".join(parts)


# --- Döküm ----------------------------------------------------------------------------------

def event_rows(fname, ev, events):
    """(alan, metin, ne yapar, anahtar yolu, satır türü) listesi."""
    rows = []
    eid = ev["id"]

    def add(label, text, info, path, kind="metin"):
        rows.append((label, text, info, "%s|%s|%s" % (fname, eid, "/".join(str(p) for p in path)), kind))

    def choices(prefix, path, chs):
        for i, ch in enumerate(chs):
            add("%sSeçenek %d" % (prefix, i + 1), ch.get("text", ""), outcome_text(ch, events), path + [i, "text"], "secenek")
            if "check" in ch:
                for branch, label in (("success", "Başarılı olursa"), ("fail", "Başarısız olursa")):
                    b = ch["check"].get(branch)
                    if b is not None and "text" in b:
                        add("   ↳ %s" % label, b["text"], outcome_text(b, events), path + [i, "check", branch, "text"], "sonuc")
            for key, label in (("cesaret", "Cesaret"), ("bulmaca", "Bulmaca")):
                for branch, bl in (("success", "başarılı"), ("fail", "başarısız")):
                    b = ch.get(key, {}).get(branch)
                    if b is not None and "text" in b:
                        add("   ↳ %s %s" % (label, bl), b["text"], outcome_text(b, events), path + [i, key, branch, "text"], "sonuc")
            for j, r in enumerate(ch.get("rastgele", [])):
                if "text" in r:
                    add("   ↳ Rastgele %d" % (j + 1), r["text"], outcome_text(r, events), path + [i, "rastgele", j, "text"], "sonuc")
            for j, c in enumerate(ch.get("kader", [])):
                add("   ↳ Kart %d başlığı" % (j + 1), c.get("baslik", ""), outcome_text(c, events), path + [i, "kader", j, "baslik"], "sonuc")
                if "text" in c:
                    add("   ↳ Kart %d" % (j + 1), c["text"], "", path + [i, "kader", j, "text"], "sonuc")
            for place, b in sorted(ch.get("ucak_sonuc", {}).items()):
                if "text" in b:
                    add("   ↳ Uçak %s. olursan" % place, b["text"], outcome_text(b, events), path + [i, "ucak_sonuc", place, "text"], "sonuc")
            if "result_text" in ch:
                add("   ↳ Sonuç", ch["result_text"], "", path + [i, "result_text"], "sonuc")

    add("Başlık", ev.get("title", ""), when_text(ev), ["title"], "baslik")
    add("Açıklama", ev.get("description", ""), "", ["description"])
    for i, v in enumerate(ev.get("voices", [])):
        cond = ("geçmiş: %s" % v["if_flag"]) if "if_flag" in v else requires_text(v.get("if", {}))
        add("İç ses %d" % (i + 1), v.get("text", ""), "Ne zaman: " + cond if cond else "", ["voices", i, "text"])
    choices("", ["choices"], ev.get("choices", []))
    cd = ev.get("critical_day")
    if cd:
        if "title" in cd:
            add("Kritik gün başlığı", cd["title"], "Enerji %s" % cd.get("energy", "?"), ["critical_day", "title"])
        for phase, label in (("sabah", "Sabah"), ("aksam", "Akşam")):
            p = cd.get(phase)
            if not p:
                continue
            add("%s · açıklama" % label, p.get("description", ""), "", ["critical_day", phase, "description"])
            choices("%s · " % label, ["critical_day", phase, "choices"], p.get("choices", []))
    return rows


# Politics.gd: seçim olayı, seçim günü ve gazete manşetleri. (etiket, regex ile bulunacak satır aralığı)
def politics_rows():
    src = POLITICS.read_text(encoding="utf-8")
    rows = []
    lit = re.compile(r'"((?:[^"\\]|\\.)*)"')

    def block(start_pat, end_pat):
        i = src.index(start_pat)
        j = src.index(end_pat, i)
        return src[i:j]

    heads = block("const FLAVOR_HEADLINES", "]\n")
    for n, m in enumerate(lit.finditer(heads.split("[", 1)[1])):
        rows.append(("Gazete manşeti %d" % (n + 1), m.group(1), "Yılbaşı gazetesinde rastgele çıkar", "Politics.gd|gazete|%d" % n, "metin"))

    ev = block("func build_election_event", "func run_election")
    for key, label in (("title", "Başlık"), ("description", "Açıklama")):
        m = re.search(r'"%s": "((?:[^"\\]|\\.)*)"' % key, ev)
        info = "Seçim olayı · 5 yılda bir" if key == "title" else "%d → iktidar yılı, %s → anket durumu; bunları silmeyin"
        rows.append((label, m.group(1), info, "Politics.gd|secim|%s" % key, "baslik" if key == "title" else "metin"))
    for n, m in enumerate(re.finditer(r'\{ "text": "((?:[^"\\]|\\.)*)"', ev)):
        rows.append(("Seçenek %d" % (n + 1), m.group(1), "", "Politics.gd|secim|secenek%d" % n, "secenek"))

    day = block("const ELECTION_DAY", "## Sandık sayımında")
    m = re.search(r'"title": "((?:[^"\\]|\\.)*)"', day)
    rows.append(("Kritik gün başlığı", m.group(1), "Seçim günü · 16 yaşından sonra · Enerji 3", "Politics.gd|gun|title", "baslik"))
    phase = "Sabah"
    sn = 0
    for line in day.splitlines():
        if '"aksam"' in line:
            phase, sn = "Akşam", 0
        for key in ("description", "text"):
            for m in re.finditer(r'"%s": "((?:[^"\\]|\\.)*)"' % key, line):
                t = m.group(1)
                if key == "description":
                    rows.append(("%s · açıklama" % phase, t, "", "Politics.gd|gun|%s-aciklama" % phase, "metin"))
                elif line.strip().startswith("{ \"text\""):
                    sn += 1
                    rows.append(("%s · Seçenek %d" % (phase, sn), t, "", "Politics.gd|gun|%s-%d" % (phase, sn), "secenek"))
                else:
                    which = "Başarılı olursa" if '"success"' in line else "Başarısız olursa"
                    rows.append(("   ↳ %s" % which, t, "", "Politics.gd|gun|%s-%d-%s" % (phase, sn, which[:5]), "sonuc"))
    return [(a, json.loads('"%s"' % b), c, d, e) for a, b, c, d, e in rows]


def load_events():
    files = {}
    for f in sorted(EVENTS.glob("*.json")):
        files[f.stem] = json.loads(f.read_text(encoding="utf-8"))
    by_id = {e["id"]: e for evs in files.values() for e in evs}
    return files, by_id


def export(out_path):
    from openpyxl import Workbook
    from openpyxl.styles import Alignment, Border, Font, PatternFill, Side
    from openpyxl.worksheet.datavalidation import DataValidation  # noqa: F401  (Excel uyumluluğu için yüklü)

    files, by_id = load_events()
    wb = Workbook()
    F = "Arial"
    ink = "2B2622"
    head_fill = PatternFill("solid", fgColor="2E3B55")
    title_fill = PatternFill("solid", fgColor="F3E7CC")
    edit_fill = PatternFill("solid", fgColor="FFFBEA")
    thin = Side(style="thin", color="D9CFB8")
    top_border = Border(top=Side(style="medium", color="8E3B3B"))

    # Kılavuz
    ws = wb.active
    ws.title = "Nasıl kullanılır"
    guide = [
        ("Zargonya: oyun metinleri", True, 16),
        ("Bu dosyada oyundaki bütün olayların metinleri var: başlık, açıklama, seçenekler, zar sonuçları ve iç sesler.", False, 11),
        ("", False, 11),
        ("Ne yapacaksın", True, 12),
        ("1. Yalnızca sarımsı zeminli \"Metin\" sütununu değiştir. Değiştirmediğin satırlar oyunda aynen kalır.", False, 11),
        ("2. \"Ne yapar / ne zaman\" sütunu bilgi içindir: seçeneğin etkisini, şartını, zarını gösterir. Değiştirmen gerekmez.", False, 11),
        ("3. Seçenek eklemek, silmek ya da etkisini değiştirmek istersen \"Notun\" sütununa yaz (ör. \"bu seçenek ruh +5 versin\"); ben uygularım.", False, 11),
        ("4. Satır ekleme, silme ya da sıralama yapma; gizli sütunlara dokunma. Dosyayı kaydedip bana geri gönder.", False, 11),
        ("", False, 11),
        ("Dikkat edilecekler", True, 12),
        ("• Süslü parantezli kelimeler oyunda isimle değişir, olduğu gibi bırak: {arkadas} → arkadaşının adı, {partner} → sevgilinin adı,", False, 11),
        ("   {kardes}, {anne}, {baba}, {es}, {cocuk} benzer şekilde; {isteyen} → senden torpil isteyen yakın; {makam} → \"devlet dairesinde\" gibi; {patron} → torpil yapan yakın.", False, 11),
        ("• Seçim olayının açıklamasındaki %d ve %s işaretleri sayı ve yazıyla dolar; silme.", False, 11),
        ("• Seçenekler ekranda kısa görünür; tek satıra sığan, emir kipinde metinler en iyisi (\"Karşılık ver\", \"Öğretmene söyle\").", False, 11),
        ("• Zar sonuçları (↳ Başarılı / Başarısız) seçenekten sonra ekranda çıkan kısa sonuç cümleleridir.", False, 11),
        ("", False, 11),
        ("Örnek", True, 12),
        ("Başlık: Teneffüste Kavga  →  Açıklama: Teneffüste biri seni herkesin önünde itti, etraftakiler gülmeye başladı.", False, 11),
        ("Seçenek 1: Karşılık ver  ·  Seçenek 2: Öğretmene söyle  ·  Seçenek 3: Espriyle durumu kurtar", False, 11),
    ]
    for r, (text, bold, size) in enumerate(guide, start=1):
        c = ws.cell(row=r, column=1, value=text)
        c.font = Font(name=F, bold=bold, size=size, color="8E3B3B" if bold and size > 11 else ink)
    ws.column_dimensions["A"].width = 150

    counts = []
    headers = ["Olay", "Alan", "Metin (düzenle)", "Ne yapar / ne zaman", "Notun", "Anahtar", "Orijinal"]
    widths = [26, 24, 70, 46, 30, 10, 10]

    def write_sheet(title, groups):
        ws = wb.create_sheet(title)
        for i, (h, w) in enumerate(zip(headers, widths), start=1):
            c = ws.cell(row=1, column=i, value=h)
            c.font = Font(name=F, bold=True, color="FBF3E1")
            c.fill = head_fill
            c.alignment = Alignment(vertical="center")
            ws.column_dimensions[c.column_letter].width = w
        ws.row_dimensions[1].height = 22
        ws.freeze_panes = "C2"
        r = 2
        n_text = 0
        for event_title, rows in groups:
            first = True
            for label, text, info, key, kind in rows:
                vals = [event_title if first else None, label, text, info or None, None, key, text]
                for ci, v in enumerate(vals, start=1):
                    c = ws.cell(row=r, column=ci, value=v)
                    c.font = Font(name=F, size=10, color=ink)
                    c.alignment = Alignment(wrap_text=ci in (1, 3, 4, 5), vertical="top")
                    c.border = Border(bottom=thin)
                ws.cell(row=r, column=3).fill = edit_fill
                ws.cell(row=r, column=5).fill = edit_fill
                if kind == "baslik":
                    for ci in range(1, 8):
                        ws.cell(row=r, column=ci).border = top_border
                    for ci in (1, 2, 3):
                        ws.cell(row=r, column=ci).font = Font(name=F, size=11, bold=True, color="8E3B3B")
                    ws.cell(row=r, column=1).fill = title_fill
                    ws.cell(row=r, column=2).fill = title_fill
                elif kind == "secenek":
                    ws.cell(row=r, column=2).font = Font(name=F, size=10, bold=True, color="2E3B55")
                elif kind == "sonuc":
                    ws.cell(row=r, column=2).font = Font(name=F, size=10, italic=True, color="6B5B45")
                    ws.cell(row=r, column=3).font = Font(name=F, size=10, italic=True, color=ink)
                ws.cell(row=r, column=4).font = Font(name=F, size=9, color="6B5B45")
                for ci in (6, 7):
                    ws.cell(row=r, column=ci).font = Font(name=F, size=8, color="A9A398")
                first = False
                r += 1
                n_text += 1
        ws.column_dimensions["F"].hidden = True
        ws.column_dimensions["G"].hidden = True
        ws.auto_filter.ref = "A1:E%d" % (r - 1)
        counts.append((title, len(groups), n_text))

    for stem in SHEET_ORDER + [s for s in files if s not in SHEET_ORDER]:
        if stem not in files:
            continue
        groups = [(ev.get("title", ev["id"]), event_rows(stem + ".json", ev, by_id)) for ev in files[stem]]
        write_sheet(SHEET_NAMES.get(stem, stem), groups)

    prows = politics_rows()
    write_sheet("Seçim ve gazete", [
        ("Genel Seçim", [x for x in prows if x[3].startswith("Politics.gd|secim")]),
        ("Seçim Günü", [x for x in prows if x[3].startswith("Politics.gd|gun")]),
        ("Zargonya Gazetesi", [x for x in prows if x[3].startswith("Politics.gd|gazete")]),
    ])

    # Özet
    ws = wb["Nasıl kullanılır"]
    r = len(guide) + 2
    ws.cell(row=r, column=1, value="Sayfalar").font = Font(name=F, bold=True, size=12, color="8E3B3B")
    for title, n_ev, n_text in counts:
        r += 1
        ws.cell(row=r, column=1, value="%s: %d olay, %d metin" % (title, n_ev, n_text)).font = Font(name=F, size=11, color=ink)
    r += 1
    total = sum(c[2] for c in counts)
    ws.cell(row=r, column=1, value="Toplam: %d olay, %d metin" % (sum(c[1] for c in counts), total)).font = Font(name=F, size=11, bold=True, color=ink)
    wb.save(out_path)
    print("Yazıldı: %s (%d metin)" % (out_path, total))


# --- Geri aktarım ---------------------------------------------------------------------------

def _get(obj, path):
    for p in path:
        obj = obj[int(p)] if isinstance(obj, list) else obj[p]
    return obj


def _set(obj, path, value):
    for p in path[:-1]:
        obj = obj[int(p)] if isinstance(obj, list) else obj[p]
    last = path[-1]
    if isinstance(obj, list):
        obj[int(last)] = value
    else:
        obj[last] = value


def _enc(s):
    return json.dumps(s, ensure_ascii=False)


def import_(xlsx_path):
    from openpyxl import load_workbook
    wb = load_workbook(xlsx_path)
    changes, notes, problems = [], [], []
    for ws in wb.worksheets[1:]:
        last_title = ""
        for row in ws.iter_rows(min_row=2, values_only=True):
            if not row or row[5] is None:
                continue
            event_title, label, text, _, note, key, orig = (list(row) + [None] * 7)[:7]
            last_title = event_title or last_title
            event_title = last_title
            text = "" if text is None else str(text).replace("\r\n", "\n").strip()
            orig = "" if orig is None else str(orig)
            if note and str(note).strip():
                notes.append((ws.title, event_title or "", label, str(note).strip(), key))
            if text != orig.strip():
                if text == "":
                    problems.append("%s / %s: metin boş bırakılmış, atlandı (%s)" % (ws.title, label, key))
                    continue
                changes.append((key, orig, text))

    files, _ = load_events()
    raw = {stem: (EVENTS / (stem + ".json")).read_text(encoding="utf-8") for stem in files}
    pol = POLITICS.read_text(encoding="utf-8")
    applied = 0
    for key, orig, text in changes:
        src, a, b = key.split("|", 2)
        if src == "Politics.gd":
            old = '"%s"' % orig.replace("\\", "\\\\").replace('"', '\\"')
            new = '"%s"' % text.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")
            if pol.count(old) != 1:
                problems.append("Politics.gd: '%s' metni %d kez bulundu, elle bakılmalı" % (orig[:40], pol.count(old)))
                continue
            pol = pol.replace(old, new)
            applied += 1
            continue
        stem = src[:-5]
        ev = next((e for e in files[stem] if e["id"] == a), None)
        path = b.split("/")
        try:
            current = _get(ev, path)
        except (KeyError, IndexError, TypeError, ValueError):
            problems.append("%s: olay ya da alan artık yok (%s)" % (key, orig[:40]))
            continue
        if current != orig:
            problems.append("%s: oyundaki metin dosya döküldükten sonra değişmiş, atlandı" % key)
            continue
        occ = _occurrences(ev, orig, [])
        _set(ev, path, text)
        # Dosyayı yeniden biçimlemeden yalnızca bu dizeyi değiştir: olayın kendi metin bloğu içinde ara.
        body = raw[stem]
        start = body.find('"id": %s' % _enc(a))
        ids = [e["id"] for e in files[stem]]
        pos = ids.index(a)
        end = body.find('"id": %s' % _enc(ids[pos + 1]), start) if pos + 1 < len(ids) else len(body)
        seg = body[start:end]
        old = _enc(orig)
        hits = seg.count(old)
        if hits == 1:
            raw[stem] = body[:start] + seg.replace(old, _enc(text)) + body[end:]
        else:
            # Aynı metin olayda birden çok kez geçiyorsa (ör. iki "Vazgeç") yolu izleyerek doğru olanı bul.
            idx = occ.index(tuple(path)) if tuple(path) in occ else -1
            positions = [m.start() for m in re.finditer(re.escape(old), seg)]
            if idx < 0 or len(positions) != len(occ):
                problems.append("%s: metin dosyada bulunamadı" % key)
                continue
            p = positions[idx]
            seg = seg[:p] + _enc(text) + seg[p + len(old):]
            raw[stem] = body[:start] + seg + body[end:]
        applied += 1

    for stem, body in raw.items():
        json.loads(body)  # bozuk JSON yazmayalım
        (EVENTS / (stem + ".json")).write_text(body, encoding="utf-8")
    POLITICS.write_text(pol, encoding="utf-8")
    print("Değişen metin: %d, uygulanan: %d" % (len(changes), applied))
    for p in problems:
        print("SORUN: " + p)
    for sheet, ev, label, note, key in notes:
        print("NOT [%s / %s / %s]: %s   (%s)" % (sheet, ev, label, note, key))


def _occurrences(obj, text, path):
    """Olay içinde bir metnin geçtiği tüm JSON yolları, dosyadaki sırayla."""
    out = []
    if isinstance(obj, dict):
        for k, v in obj.items():
            out += _occurrences(v, text, path + [k])
    elif isinstance(obj, list):
        for i, v in enumerate(obj):
            out += _occurrences(v, text, path + [str(i)])
    elif obj == text:
        out.append(tuple(path))
    return out


if __name__ == "__main__":
    if len(sys.argv) != 3 or sys.argv[1] not in ("disa", "ice"):
        print(__doc__)
        sys.exit(2)
    export(sys.argv[2]) if sys.argv[1] == "disa" else import_(sys.argv[2])
