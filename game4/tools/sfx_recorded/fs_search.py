"""Freesound CC0 search: python fs_search.py "query words" [maxdur]  -> id | user | dur | downloads | rating-ish | title"""
import sys, re, html, urllib.request, urllib.parse
q = sys.argv[1]; maxdur = float(sys.argv[2]) if len(sys.argv) > 2 else 1e9
url = "https://freesound.org/search/?" + urllib.parse.urlencode({"q": q, "f": 'license:"Creative Commons 0"', "s": "Downloads (most first)"})
h = urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"}), timeout=30).read().decode("utf8")
for m in re.finditer(r'data-sound-id="(\d+)"\s+data-username="([^"]+)".*?data-mp3="([^"]+)".*?data-title="([^"]*)"\s+data-duration="([\d.]+)".*?data-num-downloads="(\d+)"', h, re.S):
    sid, user, mp3, title, dur, dls = m.groups()
    if float(dur) <= maxdur:
        print(f"{sid:>7} | {user[:18]:18} | {float(dur):6.1f}s | {dls:>6} | {html.unescape(title)}")
