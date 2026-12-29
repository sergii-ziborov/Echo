"""Check the static preview without contacting the production site."""
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import unquote, urlsplit

ROOT = Path(__file__).resolve().parent / "dist"
PAGES = ("", "story", "guide", "support", "press", "terms", "privacy", "legacy/privacy", "legacy/terms")


class Page(HTMLParser):
    def __init__(self, path):
        super().__init__()
        self.ids = set()
        self.links = []
        self.assets = []
        self.h1 = 0
        self.language = ""
        self.canonical = ""
        self.alternates = {}
        self.description = ""
        self.title = False
        self.text = path.read_text()
        self.feed(self.text)
        self.close()

    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        if "id" in a:
            self.ids.add(a["id"])
        if tag == "html":
            self.language = a.get("lang")
        elif tag == "h1":
            self.h1 += 1
        elif tag == "title":
            self.title = True
        elif tag == "a":
            self.links.append(a["href"])
        elif tag == "img":
            assert "alt" in a
            self.assets.append(a["src"])
        elif tag == "link":
            if a["rel"] in ("stylesheet", "icon"):
                self.assets.append(a["href"])
            elif a["rel"] == "canonical":
                self.canonical = a["href"]
            elif a["rel"] == "alternate":
                self.alternates[a["hreflang"]] = a["href"]
        elif tag == "meta" and a.get("name") == "description":
            self.description = a.get("content")


if not __debug__:
    raise RuntimeError("Run without -O")
pages = {p: Page(p) for p in ROOT.rglob("index.html")}
expected = {ROOT / lang / page / "index.html" for lang in ("", "ru") for page in PAGES}
assert set(pages) == expected, f"Unexpected page set: {set(pages) ^ expected}"
for file, page in pages.items():
    assert page.h1 == 1 and page.title and page.description and page.canonical, file
    assert set(page.alternates) == {"en", "ru", "x-default"}, file
    assert page.alternates["x-default"] == page.alternates["en"], file
    for alternate in page.alternates.values():
        assert ROOT / urlsplit(alternate).path.strip("/") / "index.html" in pages, alternate
    for href in page.links + page.assets:
        u = urlsplit(href)
        if u.scheme or u.netloc:
            assert href not in page.assets and u.scheme in ("mailto", "https"), href
            continue
        base = ROOT if u.path.startswith("/") else file.parent
        target = base / unquote(u.path).lstrip("/") if u.path else file
        if target.is_dir():
            target = target / "index.html"
        assert target.is_file(), f"{file.relative_to(ROOT)}: missing {href}"
        if u.fragment and target in pages:
            assert unquote(u.fragment) in pages[target].ids, href
    local = "/" + file.parent.relative_to(ROOT).as_posix().strip("./")
    assert urlsplit(page.canonical).path.rstrip("/") == local.rstrip("/"), file
    assert page.language == ("ru" if local.startswith("/ru") else "en"), file
    assert "<script" not in page.text and "<form" not in page.text, file
    if "legacy" not in local:
        assert "monetization-policy.json" not in page.text and "GoogleMobileAds" not in page.text, file
    if local.endswith("/story"):
        assert page.text.count("<li>") == 30, file
for filename in ("monetization-policy.json", "app-ads.txt"):
    assert not (ROOT / filename).exists(), f"Preserve the live 1.x endpoint: {filename}"
print("PASS: 18 local pages, bilingual links, route illustrations, local assets and metadata")
