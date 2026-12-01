import io, os, re, csv
from collections import Counter, defaultdict

EX = "/root/exports/seo"
BASE = "https://bobrovylog.ru"

rows = []
with io.open(os.path.join(EX, "inventory.tsv"), encoding="utf-8") as f:
    header = f.readline().rstrip("\n").split("\t")
    for line in f:
        p = line.rstrip("\n").split("\t")
        while len(p) < len(header):
            p.append("")
        rows.append(dict(zip(header, p)))

print("всего:", len(rows))
print("статусы:", dict(Counter(r["status"] for r in rows)))
html = [r for r in rows if r["status"] == "200" and "text/html" in r["content_type"]]
print("HTML 200:", len(html))
print("с description:", sum(1 for r in html if r["description"]))
print("с canonical:", sum(1 for r in html if r["canonical"]))
print("с og:image:", sum(1 for r in html if r["og_image"]))
print("с robots:", sum(1 for r in html if r["robots"]))
print("без title:", sum(1 for r in html if not r["title"]))
titles = Counter(r["title"] for r in html if r["title"])
dups = [(t, c) for t, c in titles.items() if c > 1]
print("дубли title (групп):", len(dups), "| примеры:", dups[:5])
print("языки:", dict(Counter(r["lang"] for r in html)))

# ---------- CSV для Excel (все + 200 + 404) ----------
def write_csv(path, data):
    with io.open(path, "w", encoding="utf-8-sig", newline="") as f:
        w = csv.writer(f, delimiter=";")
        w.writerow(["URL", "Статус", "Редирект", "Title", "Description", "Keywords", "Robots",
                    "Canonical", "H1", "OG:image", "Lang", "Тип"])
        for r in data:
            w.writerow([BASE + r["URL"], r["status"], r["redirect_to"], r["title"], r["description"],
                        r["keywords"], r["robots"], r["canonical"], r["h1"], r["og_image"], r["lang"],
                        "HTML" if "text/html" in r["content_type"] else r["content_type"]])
write_csv(os.path.join(EX, "url-inventory.csv"), rows)
write_csv(os.path.join(EX, "url-inventory-200.csv"), [r for r in rows if r["status"] == "200"])
write_csv(os.path.join(EX, "url-404.csv"), [r for r in rows if r["status"] == "404"])

# ---------- sitemap ----------
def sitemap_urls():
    out = []
    for r in rows:
        if r["status"] != "200" or "text/html" not in r["content_type"]:
            continue
        u = r["URL"]
        if "PAGEN_1=" in u:
            continue
        if re.search(r"[?&]", u):
            continue
        out.append(u)
    return sorted(set(out))

sm = sitemap_urls()
with io.open(os.path.join(EX, "sitemap-old.xml"), "w", encoding="utf-8", newline="\n") as f:
    f.write('<?xml version="1.0" encoding="UTF-8"?>\n')
    f.write('<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n')
    for u in sm:
        f.write("  <url><loc>%s%s</loc></url>\n" % (BASE, u))
    f.write("</urlset>\n")
print("sitemap: URL =", len(sm))

# ---------- redirects template ----------
with io.open(os.path.join(EX, "redirects-template.csv"), "w", encoding="utf-8-sig", newline="") as f:
    w = csv.writer(f, delimiter=";")
    w.writerow(["Старый URL", "Новый URL (заполнить)", "Тип", "Примечание"])
    for u in sm:
        note = ""
        if u.startswith("/news/"):
            note = "новость"
        elif u.startswith("/events/"):
            note = "событие"
        elif u.startswith("/qna/"):
            note = "вопрос-ответ"
        elif u.startswith("/services/"):
            note = "услуга"
        elif u.startswith("/tenders-ended/"):
            note = "закупка"
        elif u.startswith("/jobs/"):
            note = "вакансия"
        elif u.startswith("/konkursi/"):
            note = "конкурс"
        else:
            note = "страница"
        w.writerow([BASE + u, "", "301", note])

# ---------- 404 список ----------
with io.open(os.path.join(EX, "404-urls.txt"), "w", encoding="utf-8", newline="\n") as f:
    for r in rows:
        if r["status"] == "404":
            f.write(BASE + r["URL"] + "\n")

# ---------- дубли title ----------
with io.open(os.path.join(EX, "duplicate-titles.txt"), "w", encoding="utf-8", newline="\n") as f:
    for t, c in sorted(dups, key=lambda x: -x[1]):
        f.write("%d\t%s\n" % (c, t))
        for r in html:
            if r["title"] == t:
                f.write("\t" + BASE + r["URL"] + "\n")

# ---------- robots / counters / DNS ----------
with io.open(os.path.join(EX, "robots.txt"), "w", encoding="utf-8", newline="\n") as f:
    pass  # заменим ниже shell'ом

stats = {
    "total": len(rows),
    "status_200": sum(1 for r in rows if r["status"] == "200"),
    "status_404": sum(1 for r in rows if r["status"] == "404"),
    "html_200": len(html),
    "desc": sum(1 for r in html if r["description"]),
    "canonical": sum(1 for r in html if r["canonical"]),
    "og": sum(1 for r in html if r["og_image"]),
    "robots": sum(1 for r in html if r["robots"]),
    "dup_groups": len(dups),
    "sitemap_urls": len(sm),
}
with io.open(os.path.join(EX, "stats.txt"), "w", encoding="utf-8") as f:
    for k, v in stats.items():
        f.write("%s=%s\n" % (k, v))
print("stats:", stats)
