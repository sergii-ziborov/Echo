"""Build a local bilingual preview. Does not connect to or update the live host."""
from html import escape
import json
from pathlib import Path
import re
import shutil

ROOT = Path(__file__).resolve().parent
REPO = ROOT.parent
OUT = ROOT / "dist"
CONFIG = json.loads((ROOT / "site.json").read_text())
ORIGIN = CONFIG["origin"].rstrip("/")
EMAIL = CONFIG["contact"]
STORE = "https://apps.apple.com/app/id6811673094"
TITLE = "Santa’s Time Loop"
ART = json.loads((REPO / "docs/cities/art-v3.json").read_text())
IMAGES = REPO / "docs/santa/screens"
CAPTURES = {name: IMAGES / (name + ".jpg") for name in ("rov", "nyc", "ven", "atlas", "home")}
CAPTURES = {name: path for name, path in CAPTURES.items() if path.is_file()}
PAGES = {
    "": ("Home", "Главная"),
    "guide": ("How to play", "Как играть"),
    "story": ("The route", "Маршрут"),
    "support": ("Support", "Поддержка"),
    "press": ("For the press", "Для прессы"),
    "privacy": ("Privacy", "Конфиденциальность"),
    "terms": ("Terms of use", "Условия использования"),
    "legacy/privacy": ("ECHO 1.x privacy", "Конфиденциальность ECHO 1.x"),
    "legacy/terms": ("ECHO 1.x terms", "Условия ECHO 1.x"),
}


def url(language, page=""):
    return ("/ru/" if language == "ru" else "/") + (page + "/" if page else "")


def document(language, page):
    legacy = page.startswith("legacy/")
    kind = page.split("/")[-1]
    if legacy:
        source = ROOT / "sources/legacy" / f"{kind}.{language}.md"
    elif language == "en":
        source = REPO / (kind.upper() + ".md")
    else:
        source = ROOT / "sources" / f"{kind}.ru.md"

    def link(match):
        label, dest = match.groups()
        if dest.endswith("LICENSE"):
            dest = "/license.txt"
        elif dest.endswith("PRIVACY.md"):
            dest = url(language, "legacy/privacy" if legacy else "privacy")
        elif "legacy/" in dest:
            dest = url(language, "legacy/" + dest.split("/")[-1].split(".")[0])
        assert dest.startswith(("https://", "mailto:", "/")), dest
        return f'<a href="{dest}">{label}</a>'

    result = []
    for block in source.read_text().strip().split("\n\n"):
        block = block.strip()
        tag = "h1" if block.startswith("# ") else "h2" if block.startswith("## ") else "p"
        text = escape(re.sub(r"^#{1,2} ", "", block))
        text = re.sub(r"\[([^\]]+)\]\(([^)]+)\)", link, text)
        text = re.sub(r"\*\*(.*?)\*\*", r"<strong>\1</strong>", text)
        result.append(f"<{tag}>{text}</{tag}>")
    return ''.join(result)


def render(lang, page):
    def t(en, ru):
        return ru if lang == "ru" else en

    def link(slug, text=None, style=""):
        here = ' aria-current="page"' if slug == page else ""
        return f'<a class="{style}"{here} href="{url(lang, slug)}">{text or t(*PAGES[slug])}</a>'

    def contact():
        return f'<a href="mailto:{EMAIL}">{EMAIL}</a>'

    def article(title, sections):
        return f'<h1>{title}</h1>' + ''.join(f'<h2>{h}</h2><p>{p}</p>' for h, p in sections)

    def city_frame(n):
        info = ART[n - 1]
        slug = info['id']
        label = info[lang]
        shot = slug in CAPTURES
        asset = slug + ".jpg" if shot else f"city{n:02d}a.png"
        alt = (t("Game view – ", "Кадр игры — ") if shot else t("Model – ", "Модель — ")) + label
        kind = "shot" if shot else "model"
        return f'<figure class="{kind}"><img loading="lazy" src="/assets/{asset}" alt="{alt}"><figcaption><span>{n:02d}</span>{label}</figcaption></figure>'

    heading = t(*PAGES[page])
    title = TITLE if not page else f"{heading} · {TITLE}"
    description = t("Deliver gifts through 30 cities and dodge the sleighs from your earlier flights.",
                    "Развезите подарки по 30 городам и разминитесь с санями из собственных прошлых полётов.")
    if page:
        description = f"{heading} · {TITLE}. " + description

    if not page:
        body = f"""
        <div class="hero">
          <div class="intro">
            <p class="overline">iPhone · iPad · Apple Watch</p>
            <h1>Santa’s<br><em>Time Loop</em></h1>
            <p class="lead">{t("Santa has one night to visit 30 cities. Each time he turns back the clock, his earlier sleighs keep flying.",
                                "У Санты одна ночь на 30 городов. Когда он переводит часы назад, прежние сани продолжают лететь.")}</p>
            {link("guide", t("Learn to fly", "Первый полёт"), "button")}
          </div>
          <div class="cover"><img src="/assets/icon.png" alt="{t("Santa at the reins of his sleigh", "Санта в санях")}"></div>
        </div>
        <section class="chapter">
          <p class="overline">{t("The first crossing", "Первая встреча")}</p>
          <h2>{t("That turn looks familiar.", "Знакомый поворот.")}</h2>
          <p>{t("A ribbon marks a house waiting for a gift. Fly close and watch a window light up. A few seconds later a silver sleigh takes the same turn you did. Circle the river or wait on the far bank to let it pass.",
                 "На крыше с бантом ждут подарок. Пролетите рядом, и в окне зажжётся свет. Через несколько секунд серебряные сани повторят ваш поворот. Обогните реку или подождите на другом берегу, чтобы пропустить их.")}</p>
          <div class="frames">{city_frame(1)}{city_frame(19)}{city_frame(29)}</div>
          {link("story", t("Explore all 30 cities →", "Все 30 городов →"))}
        </section>
        <section class="chapter split">
          <h2>{t("Returning to ECHO?", "Вы играли в ECHO?")}</h2>
          <div><p>{t("The winter journey replaces the space campaign. Look for earlier results in Settings under ECHO history. Version 2.0 has no ads or in-app purchases.",
                  "Зимнее путешествие заменяет космическую кампанию. Прежние результаты ищите в настройках в разделе «История ECHO». В версии 2.0 нет рекламы и покупок.")}</p>
          {link("support", t("Get help with the update →", "Помощь с обновлением →"))}</div>
        </section>"""
    elif page == "story":
        body = f'<h1>{t("One night, 30 cities", "Одна ночь, 30 городов")}</h1><p class="lead">{t("From a frozen river in Rovaniemi to the candlelit courtyards of Santa Fe. Each stop has a different route.", "От замёрзшей реки в Рованиеми до освещённых свечами двориков Санта-Фе. В каждом городе свой маршрут.")}</p>'
        body += '<ol class="route">' + ''.join(
            f'<li><img loading="lazy" src="/assets/city{i:02d}a.png" alt=""><span>{i:02d}</span>{info[lang]}</li>'
            for i, info in enumerate(ART, 1)) + '</ol>'
        body += link("guide", t("How to play →", "Как играть →"))
    elif page == "guide":
        body = article(heading, [
            (t("Find the ribbons", "Ищите банты"), t("Touch and hold where you want the red sleigh to go. You can visit the houses in any order. Fly close to a marked roof to deliver automatically. Your last gift winds the watch back.", "Коснитесь точки, куда должны лететь красные сани, и удерживайте палец. Дома можно посещать в любом порядке. Пролетите у крыши с бантом, и подарок попадёт в дом автоматически. После последнего подарка стрелки часов пойдут назад.")),
            (t("Let the silver sleigh pass", "Пропустите серебряные сани"), t("The silver sleigh follows your earlier turns and stops. Its trail is safe. Lift your finger to stop the red sleigh while the other sleighs keep moving. Use Pause if you need the whole city to wait.", "Серебряные сани повторяют ваши повороты и остановки. Через их след можно лететь. Отпустите палец, чтобы остановить красные сани. Остальные продолжат движение. Кнопка паузы остановит весь город.")),
            (t("Watch the sky", "Смотрите на небо"), t("Skirt frosted spires and leave room for aircraft. A falling star gives a short burst of speed. You can finish every city without it.", "Огибайте шпили с ледяной кромкой и пропускайте самолёты. Падающая звезда ненадолго ускоряет сани. Каждый город можно пройти и без неё.")),
            (t("Try the bend again", "Повторите поворот"), t("After a collision in Journey, rewind up to three seconds once per attempt. Turn on Unhurried before a flight for unlimited rewinds and a city that pauses whenever you lift your finger.", "После столкновения в «Путешествии» один раз за попытку можно вернуть до трёх секунд. Включите «Без спешки» до полёта, чтобы отматывать время без ограничений и останавливать весь город, подняв палец.")),
            (t("Endless Night", "Бесконечная ночь"), t("Collect 30 postcards to unlock a flight that gains a level every three cities. The first crash ends the run.", "Соберите 30 открыток, чтобы открыть этот режим. Уровень растёт каждые три города. Первая авария завершает серию.")),
            ("Apple Watch", t("Rest your finger on the screen and slide it in the direction you want to fly. Standalone routes have fewer roofs and at most two copies. Remote steers the full flight on your paired iPhone.", "Коснитесь экрана и сдвиньте палец в сторону полёта. На часах меньше адресов и не больше двух копий. С пульта можно управлять полным маршрутом на сопряжённом iPhone."))
        ])
    elif page == "support":
        body = article(heading, [
            (t("Write to Sergii", "Написать Сергею"), t("Email ", "Напишите на ") + contact() + t(". Include the city, app version, device, operating system and what you did just before the problem. Leave out passwords and payment details.", ". Укажите город, версию приложения, устройство, операционную систему и действия перед ошибкой. Не присылайте пароли и платёжные данные.")),
            (t("Where are my old maps?", "Где мои старые карты?"), t("The winter journey starts in Rovaniemi for everyone. If your earlier ECHO save was present, check Settings → ECHO history for a summary. The original levels, upgrades and story archive have been retired. Local progress may be lost if you delete the app.", "Все начинают зимнее путешествие в Рованиеми. Если на устройстве было сохранение ECHO, сводка находится в разделе «Настройки» → «История ECHO». Старые уровни, улучшения и сюжетный архив больше недоступны. При удалении приложения можно потерять локальный прогресс.")),
            (t("Do I need Remove Ads?", "Нужно ли отключать рекламу?"), t("Version 2.0 has no ads or in-app purchases. No restoration or additional payment is needed to play. For older versions, see ", "В версии 2.0 нет рекламы и покупок. Для игры не нужно восстанавливать покупку или доплачивать. О предыдущих версиях читайте в разделе ") + link("legacy/terms") + "."),
            (t("Can I play offline?", "Можно играть без сети?"), t("Yes. Flights and postcards work offline. The optional Game Center dashboard needs Apple’s service. New leaderboard submissions are disabled in this build.", "Да. Полёты и открытки работают без интернета. Для Game Center нужна связь с сервисом Apple. В этой сборке отправка результатов в новые таблицы отключена.")),
            (t("How do I change language?", "Как сменить язык?"), t("Open Settings → Language. Choose Automatic, English or Russian.", "Откройте «Настройки» → «Язык». Выберите системный язык, английский или русский."))
        ])
    elif page == "press":
        body = article(heading, [
            (TITLE, t("A one-finger route puzzle for iPhone, iPad and Apple Watch. Santa rewinds his pocket watch and shares the sky with copies of his earlier flights. The 30-city journey replaces the space campaign of ECHO.", "Головоломка для iPhone, iPad и Apple Watch с управлением одним пальцем. Санта отматывает карманные часы и встречает в небе свои прежние сани. Путешествие по 30 городам заменяет космическую кампанию ECHO.")),
            (t("Developer", "Разработчик"), "Sergii Ziborov · " + contact()),
            (t("App record", "Карточка приложения"), f'<a href="{STORE}">App Store · 6811673094</a>'),
            (t("Press inquiries", "Для публикаций"), t("For images, permissions and release information, please contact the developer.", "Чтобы получить изображения, разрешение на использование и информацию о выпуске, напишите разработчику."))
        ])
    else:
        body = document(lang, page)
        if page.startswith('legacy/'):
            body = f'<p class="overline">{t("Earlier version", "Прежняя версия")} · 1.x</p>' + body

    other = "en" if lang == "ru" else "ru"
    alternates = ''.join(f'<link rel="alternate" hreflang="{key}" href="{ORIGIN}{url(value, page)}">' for key, value in (("en", "en"), ("ru", "ru"), ("x-default", "en")))
    nav = ''.join(link(slug) for slug in ("story", "guide", "support"))
    footer = ''.join(link(slug) for slug in ("support", "privacy", "terms", "press"))
    dest = OUT / url(lang, page).strip("/")
    dest.mkdir(exist_ok=True, parents=True)
    cls = "home" if not page else ("atlas" if page == "story" else "page")
    html = f"""<!doctype html>
<html lang="{lang}"><head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>{escape(title)}</title>
<meta name="description" content="{escape(description)}">
<meta name="theme-color" content="#11273a">
<meta property="og:image" content="{ORIGIN}/assets/icon.png">
<link rel="icon" href="/assets/icon.png">
<link rel="canonical" href="{ORIGIN}{url(lang, page)}">
{alternates}<link rel="stylesheet" href="/style.css">
</head><body>
<header><a class="brand" href="{url(lang)}"><img src="/assets/icon.png" alt="">{TITLE}</a>
<nav>{nav}<a class="switch" lang="{other}" aria-label="{t("Русский","English")}" href="{url(other, page)}"><span>{t("Русский","English")}</span><abbr>{other.upper()}</abbr></a></nav></header>
<main class="{cls}">{body}</main>
<footer><span>Sergii Ziborov · 2026</span><nav>{footer}</nav></footer>
</body></html>"""
    (dest / "index.html").write_text(html)


def build():
    (OUT / "assets").mkdir(parents=True, exist_ok=True)
    shutil.copyfile(ROOT / "src/style.css", OUT / "style.css")
    shutil.copyfile(REPO / "LICENSE", OUT / "license.txt")
    shutil.copyfile(REPO / "Echo/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png", OUT / "assets/icon.png")
    for image in (REPO / "Shared/Art").rglob("city??a.png"):
        shutil.copyfile(image, OUT / "assets" / image.name)
    for path in CAPTURES.values():
        shutil.copyfile(path, OUT / "assets" / path.name)
    for lang in ("en", "ru"):
        for page in PAGES:
            render(lang, page)
    print(f"Built {len(PAGES) * 2} pages, {len(CAPTURES)} simulator captures found. Preview only.")


if __name__ == "__main__":
    build()
