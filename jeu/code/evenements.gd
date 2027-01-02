class_name Evenements
## ÉVÉNEMENTS ET ANNONCES. Tout sort du code du monde et de son heure : chaque joueur voit donc la même chose, sans rien s'envoyer.
## Le contenu est dans donnees.gd (EVENEMENTS, ANNONCES, TROCS). Une « tranche » = un jour (numéro pair) ou une nuit (impair).

const PERIODE := Donnees.JOUR * 3   ## durée d'affichage des annonces
static var force = null   ## pour les essais : clé d'un événement, ou "" pour aucun
static var _vu := Vector2i(-1, -1); static var _k := ""

static func tranche(t: float) -> int: return int(t / Donnees.JOUR) * 2 + int(fmod(t, Donnees.JOUR) >= Donnees.NUIT)
## Événement d'une tranche, ou "". Le premier jour est calme ; le deuxième jour et la deuxième nuit ont toujours quelque chose
static func prevu(graine: int, n: int) -> String:
	if n < 2 or (n > 3 and Monde.h(n, 91, graine) > .45): return ""
	var L := Donnees.EVENEMENTS.keys().filter(func(k): return Donnees.EVENEMENTS[k].has("nuit") == (n % 2 == 1)); return L[int(Monde.h(n, 92, graine) * L.size())]
static func actuel(w: Monde) -> String:
	if force != null: return force
	var v := Vector2i(w.graine, tranche(w.t)); if v != _vu: _vu = v; _k = prevu(v.x, v.y)
	return _k
static var force_passant = null   ## pour les essais : clé d'un passant, ou "" pour aucun
static var _vu2 := Vector2i(-1, -1); static var _k2 := ""
static func _passe(graine: int, n: int) -> bool: return n > 3 and (n < 6 or Monde.h(n, 93, graine) < .5)
## Passant d'une tranche, ou "". Chacun son tour, dans un ordre différent à chaque fois : on les voit donc tous
static func passant_prevu(graine: int, n: int) -> String:
	if not _passe(graine, n): return ""
	var L := Donnees.PASSANTS.keys().filter(func(k): return Donnees.PASSANTS[k].has("nuit") == (n % 2 == 1)); var rang := 0; for i in range(n % 2, n, 2): if _passe(graine, i): rang += 1
	var tour := rang / L.size(); var I := range(L.size()); I.sort_custom(func(a, b): return Monde.h(tour * 2 + n % 2, 600 + a, graine) < Monde.h(tour * 2 + n % 2, 600 + b, graine)); return L[I[rang % L.size()]]
static func passant(w: Monde) -> String:
	if force_passant != null: return force_passant
	if force != null: return ""
	var v := Vector2i(w.graine, tranche(w.t)); if v != _vu2: _vu2 = v; _k2 = passant_prevu(v.x, v.y)
	return _k2
static func fiche(w: Monde) -> Dictionary: return Donnees.EVENEMENTS.get(actuel(w), {})
## Le prochain événement : [clé, dans combien de jours, la nuit ?], ou [] si rien n'est prévu bientôt
static func prochain(w: Monde) -> Array:
	var n := tranche(w.t); for i in range(n + 1, n + 9): var k := prevu(w.graine, i); if k: return [k, i / 2 - n / 2, i % 2 == 1]
	return []
## Biomes déjà ouverts dans ce monde, de 0 (la clairière) à 3 (les monts)
static func avance(w: Monde) -> int: return 3 if w.monts_ouverts() else 2 if w.marais_ouvert() else 1 if w.boss1 else 0
## n lignes tirées de L pour le moment « quand », parmi celles des biomes ouverts
static func tirer(w: Monde, L: Array, n: int, quand: int, sel: int) -> Array:
	var a := avance(w); var I := range(L.size()).filter(func(i): return L[i].get("b", 0) <= a); I.sort_custom(func(x, y): return Monde.h(quand, sel + x, w.graine) < Monde.h(quand, sel + y, w.graine)); return I.slice(0, n).map(func(i): return L[i])
static func annonces(w: Monde) -> Array: return tirer(w, Donnees.ANNONCES, 3, int(w.t / PERIODE), 300)
static func trocs(w: Monde) -> Array: return tirer(w, Donnees.TROCS, 3, int(w.t / Donnees.JOUR), 500)
## Ce qu'un étal de village échange aujourd'hui : les spécialités de son biome passent devant
static func etal(w: Monde, i: int, genre: String) -> Array:
	var b: int = w.villages[i].biome; var L: Array = Donnees.ETALS[genre].trocs.filter(func(o): return o.get("b", b) == b); var q := int(w.t / Donnees.JOUR)
	var I := range(L.size()); I.sort_custom(func(x, y): return Monde.h(q, 700 + i * 40 + x, w.graine) - int(L[x].has("b")) < Monde.h(q, 700 + i * 40 + y, w.graine) - int(L[y].has("b"))); return I.slice(0, 4).map(func(x): return L[x])
## Là où s'arrête le visiteur : près du premier tableau d'annonces, sinon au village. null s'il n'y a pas de place
static func halte(w: Monde):
	var T := w.tableaux.keys(); T.sort(); var o: Vector2 = Monde.centre(T[0]) if T else w.accueil()
	for i in range(3, 60): var q := o + Vector2.from_angle(i * 2.4) * (1.2 + i * .08); if w.sol(Monde.case_de(q)) in [0, 3] and w.libre(q, .3) and not w.couvert(q): return q
	return null
## Là où l'on attend un passant : l'entrée du premier donjon, l'étang du village, le tableau d'annonces ou le village
static func origine(w: Monde, lieu: String) -> Vector2:
	if lieu == "donjon": return Monde.centre(w.entrees[0]) + Vector2(0, 2)
	var T := w.tableaux.keys(); T.sort(); return w.depart if lieu == "eau" else Monde.centre(T[0]) if T and lieu == "" else w.accueil()
## Endroit exact, avec de la place autour (r), ou null. Le pêcheur se met face à l'eau : [endroit, orientation]
static func coin(w: Monde, lieu: String, r: float):
	var o := origine(w, lieu)
	if lieu == "eau":
		var best = null; var bd := 30.0; var c0 := Monde.case_de(o)
		for y in range(-20, 21):
			for x in range(-20, 21):
				var c := c0 + Vector2i(x, y); var d := Vector2(x, y).length(); if d >= bd or d < 4 or w.sol(c) != 0 or not w.brut(c) in Donnees.RASES: continue
				for v in [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP]: if w.sol(c + v) == 1 and w.sol(c + v * 2) == 1: bd = d; best = [Monde.centre(c) + Vector2(v) * .1, atan2(v.x, v.y)]; break
		if best: return best
	for i in 90:
		var q := o + Vector2.from_angle(i * 2.4 + 1) * ((1.6 if lieu == "donjon" else 4.4 + r) + i * .1); if not w.sol(Monde.case_de(q)) in [0, 3] or not w.libre(q, .3) or w.couvert(q): continue
		if r == 0 or range(8).all(func(j): var z := q + Vector2.from_angle(j * PI / 4) * r; return w.sol(Monde.case_de(z)) in [0, 3] and w.libre(z, .3) and not w.couvert(z)): return [q, .8]
	return null
## Une case d'herbe libre, à quelques pas de p, ou null
static func place(w: Monde, p: Vector2):
	if Monde.sous_terre(p): return null
	for i in 12: var c := Monde.case_de(Monde.au_sol(p) + Vector2.from_angle(randf() * TAU) * randf_range(3, 9)); if w.sol(c) == 0 and w.brut(c) == "" and not w.couvert(Monde.centre(c)): return c
	return null
