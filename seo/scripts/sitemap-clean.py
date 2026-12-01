import csv, io, os
repo = r"C:\Users\NevakshonovDA\Documents\deepseek-harness\default-workspace\code\bobrovylog\seo"
exclude = ("/_photo/", "/bitrix/", "/search/", "/local/", "/upload/", "/include/", "/lib/", "/testing/", "/temper/", "/mir/", "/market/", "/marketplace/", "/404")
rows = []
with io.open(os.path.join(repo, "url-inventory-200.csv"), encoding="utf-8-sig") as f:
    r = csv.DictReader(f, delimiter=";")
    for x in r:
        u = x["URL"]
        path = u.replace("https://bobrovylog.ru", "")
        if path.startswith(exclude):
            continue
        if "PAGEN_1=" in path or "?" in path:
            continue
        rows.append(path)
rows = sorted(set(rows))
out = os.path.join(repo, "sitemap-old.xml")
with io.open(out, "w", encoding="utf-8", newline="\n") as f:
    f.write('<?xml version="1.0" encoding="UTF-8"?>\n')
    f.write('<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n')
    for p in rows:
        f.write("  <url><loc>https://bobrovylog.ru%s</loc></url>\n" % p)
    f.write("</urlset>\n")
print("sitemap URLs:", len(rows))
print("файл:", out, os.path.getsize(out), "байт")