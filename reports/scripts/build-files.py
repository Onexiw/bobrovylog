import io, os, re
from openpyxl import Workbook
from openpyxl.styles import Font, Alignment, PatternFill, Border, Side
from openpyxl.utils import get_column_letter
from openpyxl.worksheet.hyperlink import Hyperlink

work = r"C:\Users\NevakshonovDA\Documents\deepseek-harness\default-workspace\.work\lists"
repo = r"C:\Users\NevakshonovDA\Documents\deepseek-harness\default-workspace\code\bobrovylog\reports"
os.makedirs(repo, exist_ok=True)
BASE = "https://bobrovylog.ru"


def parse(path, cols):
    rows = []
    with io.open(path, encoding="utf-8") as f:
        for line in f:
            line = line.rstrip("\n")
            if not line.strip():
                continue
            p = line.split("\t")
            while len(p) < cols:
                p.append("")
            rows.append(p[:cols])
    return rows


def broken(code):
    if not code.strip():
        return "пустой код — нет ЧПУ"
    if re.search(r"[^a-z0-9_-]", code):
        return "код с пробелами/верхним регистром/спецсимволами"
    return ""


news = parse(os.path.join(work, "checked-news2026.tsv"), 9)
events = parse(os.path.join(work, "checked-events2026.tsv"), 8)

news_rows = []
for r in news:
    eid, code, name, dman, dcreate, af, tags, url, status = r
    date = dman or dcreate
    news_rows.append({"id": eid, "url": BASE + url, "path": url, "name": name, "date": date,
                      "created": dcreate, "status": status, "note": broken(code)})
events_rows = []
for r in events:
    eid, code, name, date, dcreate, af, url, status = r
    events_rows.append({"id": eid, "url": BASE + url, "path": url, "name": name, "date": date,
                        "created": dcreate, "status": status, "note": broken(code)})

# ---------- CSV ----------
def write_csv(path, rows):
    with io.open(path, "w", encoding="utf-8-sig", newline="") as f:
        f.write("URL;Заголовок;Дата;Дата публикации;ID;Примечание\n")
        for x in rows:
            f.write(";".join([x["url"], x["name"].replace(";", ","), x["date"], x["created"], x["id"], x["note"]]) + "\n")

write_csv(os.path.join(repo, "news-2026.csv"), news_rows)
write_csv(os.path.join(repo, "events-2026.csv"), events_rows)

# ---------- URL-списки ----------
with io.open(os.path.join(repo, "news-2026-urls.txt"), "w", encoding="utf-8", newline="\n") as f:
    for x in news_rows:
        f.write(x["url"] + "\n")
with io.open(os.path.join(repo, "events-2026-urls.txt"), "w", encoding="utf-8", newline="\n") as f:
    for x in events_rows:
        f.write(x["url"] + "\n")

# ---------- XLSX ----------
wb = Workbook()
ws = wb.active
ws.title = "Сводка"
head_font = Font(bold=True, color="FFFFFF", size=11)
head_fill = PatternFill("solid", fgColor="751F66")
thin = Side(style="thin", color="DDDDDD")
border = Border(left=thin, right=thin, top=thin, bottom=thin)


def style_header(sheet, row=1):
    for c in sheet[row]:
        c.font = head_font
        c.fill = head_fill
        c.alignment = Alignment(horizontal="center", vertical="center", wrap_text=True)
        c.border = border
    sheet.freeze_panes = "A2"


ws.column_dimensions["A"].width = 34
ws.column_dimensions["B"].width = 70
ws["A1"] = "Ссылки на перенос: новости и события с 01.01.2026"
ws["A1"].font = Font(bold=True, size=14)
ws["A3"] = "Дата подготовки"; ws["B3"] = "01.12.2026"
ws["A4"] = "Источник"; ws["B4"] = "bobrovylog.ru (Битрикс, инфоблоки news/events)"
ws["A5"] = "Новостей за 2026"; ws["B5"] = len(news_rows)
ws["A6"] = "Событий за 2026"; ws["B6"] = len(events_rows)
ws["A7"] = "Все URL проверены"; ws["B7"] = "200 OK — %d из %d" % (
    sum(1 for x in news_rows + events_rows if x["status"] == "200"), len(news_rows) + len(events_rows))
ws["A8"] = "Критерий"; ws["B8"] = "дата публикации/события в 2026 году (01.01.2026–31.12.2026)"
ws["A9"] = "Теги/категории новостей"; ws["B9"] = "в БД у статей 2026 не заполнены (теги есть только у старых: FUNCUP, Горнолужник, FunArtDay, Лыжи мечты, Снежные бобронавты)"
ws["A10"] = "События с «битым» ЧПУ"; ws["B10"] = "%d из %d — требуют новых slug при переносе (лист «Требуют внимания»)" % (
    sum(1 for x in events_rows if x["note"]), len(events_rows))
ws["A11"] = "Метод"; ws["B11"] = "выгрузка из БД + проверка каждого URL запросом к прод-серверу"
ws["A13"] = "Файлы"; ws["A13"].font = Font(bold=True)
files = [
    ("news-2026.csv", "новости: URL; заголовок; дата; дата публикации; ID"),
    ("events-2026.csv", "события: то же"),
    ("news-2026-urls.txt", "только URL новостей (для редиректов/импорта)"),
    ("events-2026-urls.txt", "только URL событий"),
    ("news-events-2026.xlsx", "этот файл"),
]
for i, (fn, desc) in enumerate(files, start=14):
    ws["A%d" % i] = fn
    ws["B%d" % i] = desc

# лист новостей
ws1 = wb.create_sheet("Новости 2026")
cols = ["№", "URL", "Заголовок", "Дата", "Дата публикации", "ID", "Статус"]
ws1.append(cols)
for i, x in enumerate(news_rows, 1):
    ws1.append([i, x["url"], x["name"], x["date"], x["created"], x["id"], x["status"]])
style_header(ws1)
widths = [6, 70, 60, 14, 16, 8, 8]
for i, w in enumerate(widths, 1):
    ws1.column_dimensions[get_column_letter(i)].width = w
for row in ws1.iter_rows(min_row=2, max_row=ws1.max_row, min_col=2, max_col=2):
    c = row[0]
    c.hyperlink = c.value
    c.font = Font(color="1155CC", underline="single")
ws1.auto_filter.ref = ws1.dimensions

# лист событий
ws2 = wb.create_sheet("События 2026")
ws2.append(["№", "URL", "Заголовок", "Дата события", "Дата публикации", "ID", "Статус", "Примечание"])
for i, x in enumerate(events_rows, 1):
    ws2.append([i, x["url"], x["name"], x["date"], x["created"], x["id"], x["status"], x["note"]])
style_header(ws2)
for i, w in enumerate([6, 70, 60, 14, 16, 8, 8, 44], 1):
    ws2.column_dimensions[get_column_letter(i)].width = w
for row in ws2.iter_rows(min_row=2, max_row=ws2.max_row, min_col=2, max_col=2):
    c = row[0]
    c.hyperlink = c.value
    c.font = Font(color="1155CC", underline="single")
ws2.auto_filter.ref = ws2.dimensions

# лист «требуют внимания»
ws3 = wb.create_sheet("Требуют внимания")
ws3.append(["ID", "Текущий URL", "Заголовок", "Дата события", "Проблема", "Что сделать"])
bad = [x for x in events_rows if x["note"]]
for x in bad:
    ws3.append([x["id"], x["url"], x["name"], x["date"], x["note"], "задать новый ЧПУ (slug) при переносе"])
style_header(ws3)
for i, w in enumerate([8, 70, 60, 14, 44, 40], 1):
    ws3.column_dimensions[get_column_letter(i)].width = w

out = os.path.join(repo, "news-events-2026.xlsx")
wb.save(out)
print("saved:", out)
print("news:", len(news_rows), "events:", len(events_rows), "bad:", len(bad))
