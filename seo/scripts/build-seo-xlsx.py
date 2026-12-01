import csv, io, os
from openpyxl import Workbook
from openpyxl.styles import Font, Alignment, PatternFill
from openpyxl.utils import get_column_letter

repo = r"C:\Users\NevakshonovDA\Documents\deepseek-harness\default-workspace\code\bobrovylog\seo"


def read_csv(path, delim=";"):
    with io.open(path, encoding="utf-8-sig") as f:
        return list(csv.DictReader(f, delimiter=delim))


inv = read_csv(os.path.join(repo, "url-inventory.csv"))
bad = read_csv(os.path.join(repo, "url-404.csv"))
stats = {}
with io.open(os.path.join(repo, "stats.txt"), encoding="utf-8") as f:
    for line in f:
        if "=" in line:
            k, v = line.strip().split("=", 1)
            stats[k] = v

wb = Workbook()
ws = wb.active
ws.title = "Сводка"
ws.column_dimensions["A"].width = 44
ws.column_dimensions["B"].width = 80
rows = [
    ("SEO-выгрузка старого сайта bobrovylog.ru", ""),
    ("Дата", "01.12.2026"),
    ("Всего URL в инвентаре", stats.get("total", "")),
    ("Из них 200 OK", stats.get("status_200", "")),
    ("404", stats.get("status_404", "")),
    ("Страниц с meta description", stats.get("desc", "")),
    ("Страниц с canonical", stats.get("canonical", "")),
    ("Страниц с OG-разметкой", stats.get("og", "")),
    ("Групп дублей title", stats.get("dup_groups", "")),
    ("URL в сгенерированном sitemap", stats.get("sitemap_urls", "")),
    ("", ""),
    ("Счётчики", "Яндекс.Метрика 54361693; Top.Mail.Ru 3788617; bitrix.info"),
    ("DNS TXT (верификации)", "Google ×2, Mail.ru, MS, unisender, SPF"),
    ("EN-версия", "только главная (?lng=en); остальные разделы RU"),
    ("Файлы", "url-inventory.csv, url-404.csv, sitemap-old.xml, redirects-template.csv, robots.txt, duplicate-titles.txt, counters.txt, dns-txt.txt"),
]
ws["A1"] = "SEO-выгрузка старого сайта bobrovylog.ru"
ws["A1"].font = Font(bold=True, size=14)
for i, (a, b) in enumerate(rows[1:], start=2):
    ws["A%d" % i] = a
    ws["B%d" % i] = b
    if a:
        ws["A%d" % i].font = Font(bold=True)

# URL-инвентарь
ws1 = wb.create_sheet("URL-инвентарь")
cols = ["URL", "Статус", "Редирект", "Title", "Description", "Keywords", "Robots", "Canonical", "H1", "OG:image", "Lang", "Тип"]
ws1.append(cols)
for r in inv:
    ws1.append([r.get(c, "") for c in cols])
for c in ws1[1]:
    c.font = Font(bold=True, color="FFFFFF")
    c.fill = PatternFill("solid", fgColor="751F66")
    c.alignment = Alignment(horizontal="center", wrap_text=True)
ws1.freeze_panes = "A2"
ws1.auto_filter.ref = ws1.dimensions
widths = [60, 8, 30, 55, 40, 30, 16, 40, 40, 40, 6, 12]
for i, w in enumerate(widths, 1):
    ws1.column_dimensions[get_column_letter(i)].width = w

# 404
ws2 = wb.create_sheet("404")
ws2.append(["URL", "Title", "Тип"])
for r in bad:
    ws2.append([r.get("URL", ""), r.get("Title", ""), r.get("Тип", "")])
for c in ws2[1]:
    c.font = Font(bold=True, color="FFFFFF")
    c.fill = PatternFill("solid", fgColor="C00000")
ws2.column_dimensions["A"].width = 80
ws2.column_dimensions["B"].width = 50

# дубли title
ws3 = wb.create_sheet("Дубли title")
ws3.append(["Кол-во", "Title", "URL"])
with io.open(os.path.join(repo, "duplicate-titles.txt"), encoding="utf-8") as f:
    for line in f:
        line = line.rstrip("\n")
        if not line:
            continue
        if line.startswith("\t"):
            ws3.append(["", "", line.strip()])
        else:
            n, t = line.split("\t", 1)
            ws3.append([int(n), t, ""])
for c in ws3[1]:
    c.font = Font(bold=True, color="FFFFFF")
    c.fill = PatternFill("solid", fgColor="751F66")
ws3.column_dimensions["A"].width = 10
ws3.column_dimensions["B"].width = 60
ws3.column_dimensions["C"].width = 80

out = os.path.join(repo, "seo-inventory-2026-12-01.xlsx")
wb.save(out)
print("saved:", out, os.path.getsize(out))
