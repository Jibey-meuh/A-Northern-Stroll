"""Remplit l'onglet « Versions » de la page : python3 outils/page/versions.py CHANGELOG.md index.html   (lancé par outils/publier.sh)
Lit le journal : « ## 0.x.y (date) », une ligne de titre facultative « **anglais / français** », puis « - anglais / français »."""
import html, re, sys
journal, page = sys.argv[1:3]
def deux(t):   # anglais et français ; un texte sans « / » sert pour les deux
    en, _, fr = t.partition(" / ")
    return [re.sub(r"`(.+?)`", r"<code>\1</code>", html.escape(x.strip(), quote=False)) for x in (en, fr or en)]
def date(d, l):
    a, m, j = map(int, d.split("-"))
    en = "January February March April May June July August September October November December".split()
    fr = "janvier février mars avril mai juin juillet août septembre octobre novembre décembre".split()
    return f"{j} {en[m - 1]} {a}" if l == "en" else f"{'1er' if j == 1 else j} {fr[m - 1]} {a}"
blocs = []
for bloc in re.split(r"^## ", open(journal, encoding="utf-8").read(), flags=re.M)[1:]:
    v, d = re.match(r"(\d+\.\d+\.\d+) \((\d{4}-\d\d-\d\d)\)", bloc).groups()
    titre = re.search(r"^\*\*(.+)\*\*$", bloc, re.M); titre = deux(titre[1]) if titre else ["", ""]
    points = [deux(" ".join(p.split())) for p in re.findall(r"^- (.+(?:\n  .+)*)", bloc, re.M)]
    assert points, f"{v} : aucune ligne dans le journal"
    tete = "".join(f'<span class="{l}">{titre[i]}{" · " if titre[i] else ""}<small>{date(d, l)}</small></span>' for i, l in enumerate(("en", "fr")))
    listes = "".join(f'<ul class="{l}">' + "".join(f"<li>{p[i]}</li>" for p in points) + "</ul>\n" for i, l in enumerate(("en", "fr")))
    blocs.append(f'<details{"" if blocs else " open"}><summary><b>{v}</b> {tete}</summary>\n{listes}</details>')
p = open(page, encoding="utf-8").read()
assert blocs and p.count("%VERSIONS%") == 1
open(page, "w", encoding="utf-8").write(p.replace("%VERSIONS%", "\n".join(blocs)))
print(len(blocs), "versions dans l'onglet")
