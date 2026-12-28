# Local website preview

Build and check from the repository root using Python 3. There are no third-party Python packages, remote assets, analytics scripts or contact forms.

```sh
python3 website/build.py
python3 website/verify.py
python3 -m http.server 8042 --bind 127.0.0.1 --directory website/dist
```

Open [English](http://127.0.0.1:8042/) or [Русский](http://127.0.0.1:8042/ru/). The generated directory is ignored by Git. Rebuilding picks up available simulator screenshots in `docs/santa/screens`. Until then, the homepage uses the app’s own city models and labels them as illustrations. The route guide always uses the 30 city models. The two home pages use the actual iOS icon. No gameplay mockup or historical 1.x screenshot is used as evidence.

The builder reads the English policies from [PRIVACY.md](../PRIVACY.md) and [TERMS.md](../TERMS.md), the Russian versions from [sources](sources), and the earlier ECHO policies from [sources/legacy](sources/legacy). Contact and canonical domain come from [site.json](site.json). Existing home, story, guide, support, press, terms and privacy paths are retained in both languages. The visible 1.x links lead to archived local policy pages.

**Preview only.** No build or verification command publishes a site. The host continues to own the existing `/monetization-policy.json` and `/app-ads.txt` endpoints for installed ECHO 1.x clients. This preview deliberately does not supply replacements. Before any separately authorized deployment, preserve those live endpoints and any platform-level routes. Never mirror this directory to the host with deletion enabled. Check the approved policies, support paths, contact address, press permissions and fresh media before release.
