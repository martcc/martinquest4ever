"""Download Freesound HQ previews: python fs_get.py outdir id [id...]. Checks the page says CC0 and logs author/title/url to outdir/sources.tsv"""
import sys, re, html, urllib.request, os
out = sys.argv[1]; os.makedirs(out, exist_ok=True)
UA = {"User-Agent": "Mozilla/5.0"}
def get(u): return urllib.request.urlopen(urllib.request.Request(u, headers=UA), timeout=60)
for sid in sys.argv[2:]:
    r = get(f"https://freesound.org/s/{sid}/"); page = r.url; h = r.read().decode("utf8")
    mp3 = re.search(r"data-ogg=\"([^\"]+)\"", h).group(1).replace("-lq.ogg", "-hq.mp3")
    title = html.unescape(re.search(r'data-title="([^"]*)"', h).group(1))
    user = re.search(r"/people/([^/]+)/", page).group(1)
    cc0 = "publicdomain/zero" in h
    fn = f"{out}/{sid}.mp3"
    if not os.path.exists(fn): open(fn, "wb").write(get(mp3).read())
    with open(f"{out}/sources.tsv", "a", encoding="utf8") as f: f.write(f"{sid}\t{user}\t{title}\t{page}\t{'CC0' if cc0 else 'CHECK-LICENSE'}\n")
    print(sid, user, title, "CC0" if cc0 else "NOT CC0?!")
