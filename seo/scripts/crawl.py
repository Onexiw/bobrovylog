import io, os, re, sys, urllib.parse, http.client
from concurrent.futures import ThreadPoolExecutor, as_completed

EX = "/root/exports/seo"
HOST = "bobrovylog.ru"
BASE = "http://127.0.0.1"


def fetch(path, timeout=20):
    p = urllib.parse.quote(path, safe="/?=&%:+")
    conn = http.client.HTTPConnection("127.0.0.1", 80, timeout=timeout)
    try:
        conn.request("GET", p, headers={"Host": HOST, "User-Agent": "SEO-Audit/1.0", "Accept-Encoding": "identity"})
        r = conn.getresponse()
        status = r.status
        headers = dict(r.getheaders())
        body = r.read(600000)
        try:
            text = body.decode("utf-8", "replace")
        except Exception:
            text = ""
        return {"path": path, "status": status, "location": headers.get("Location", ""),
                "content_type": headers.get("Content-Type", ""), "text": text}
    except Exception as e:
        return {"path": path, "status": 0, "location": "", "content_type": "",
                "text": "", "error": "%s: %s" % (type(e).__name__, e)}
    finally:
        conn.close()


def re_first(pattern, text, flags=re.I | re.S):
    m = re.search(pattern, text, flags)
    return m.group(1).strip() if m else ""


def clean(s):
    s = re.sub(r"<[^>]+>", "", s)
    s = s.replace("&quot;", '"').replace("&amp;", "&").replace("&#039;", "'").replace("&lt;", "<").replace("&gt;", ">")
    return re.sub(r"\s+", " ", s).strip()


def analyze(r):
    text = r.get("text", "")
    title = clean(re_first(r"<title[^>]*>(.*?)</title>", text))
    meta = {}
    for name in ("description", "keywords", "robots"):
        meta[name] = clean(re_first(r'<meta[^>]+name=["\']%s["\'][^>]*content=["\'](.*?)["\']' % name, text))
    canonical = re_first(r'<link[^>]+rel=["\']canonical["\'][^>]*href=["\'](.*?)["\']', text)
    h1 = clean(re_first(r"<h1[^>]*>(.*?)</h1>", text))
    og_image = re_first(r'<meta[^>]+property=["\']og:image["\'][^>]*content=["\'](.*?)["\']', text)
    lang = re_first(r"<html[^>]+lang=[\"']([^\"']+)", text)
    return {"title": title, "description": meta["description"], "keywords": meta["keywords"],
            "robots": meta["robots"], "canonical": canonical, "h1": h1, "og_image": og_image, "lang": lang}


def main():
    urls = []
    with io.open(os.path.join(EX, "all-urls.txt"), encoding="utf-8") as f:
        for line in f:
            u = line.rstrip("\n").strip()
            if u and u.startswith("/"):
                urls.append(u)
    print("URL к обходу:", len(urls))
    results = []
    done = 0
    with ThreadPoolExecutor(max_workers=6) as pool:
        futures = {pool.submit(fetch, u): u for u in urls}
        for fut in as_completed(futures):
            r = fut.result()
            results.append(r)
            done += 1
            if done % 250 == 0:
                print("  обработано:", done)
    # сортируем в исходном порядке
    by_path = {r["path"]: r for r in results}
    rows = []
    for u in urls:
        r = by_path[u]
        if r["status"] == 200 and "text/html" in r.get("content_type", ""):
            a = analyze(r)
        else:
            a = {"title": "", "description": "", "keywords": "", "robots": "", "canonical": "", "h1": "", "og_image": "", "lang": ""}
        rows.append((u, r["status"], r["location"], a["title"], a["description"], a["keywords"],
                     a["robots"], a["canonical"], a["h1"], a["og_image"], a["lang"], r.get("content_type", "")))
    out = os.path.join(EX, "inventory.tsv")
    with io.open(out, "w", encoding="utf-8") as f:
        f.write("URL\tstatus\tredirect_to\ttitle\tdescription\tkeywords\trobots\tcanonical\th1\tog_image\tlang\tcontent_type\n")
        for row in rows:
            f.write("\t".join([str(x).replace("\t", " ").replace("\n", " ") for x in row]) + "\n")
    print("saved:", out, "rows:", len(rows))
    from collections import Counter
    print("статусы:", dict(Counter(str(r[1]) for r in rows)))
    print("HTML-уникальных title:", len(set(r[3] for r in rows if r[3])))
    print("без title:", sum(1 for r in rows if r[1] == 200 and not r[3]))
    print("с description:", sum(1 for r in rows if r[4]))


if __name__ == "__main__":
    main()
