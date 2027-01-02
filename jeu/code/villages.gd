class_name Villages
## VILLAGES. Chaque village sort de la graine : ses cases sont une couche posée entre le terrain et les modifications des joueurs (Monde.batis), jamais sauvée.
## Seul l'endroit des villages est sauvé (« hameaux ») : changer choisir() ne déplace donc pas ceux des mondes déjà commencés, et changer fonder() change leurs maisons partout.
## Plan vu de sa place centrale (0, 0) : palissade à DEMI cases, douze emplacements de maisons, une entrée du côté du chemin. Contenu : VILLAGES, ETALS et PAROLES dans donnees.gd.

const DEMI := 12
const BIOMES := [0, 0, 1, 2, 3]   ## un village par ligne ; le premier est près du départ
const VILLE := 20                ## demi-côté d'une ville ; une par biome, rangées dans « villages » après les villages, et sauvées dans « cites »
const LOT := 4                    ## côté d'un emplacement de maison
## Emplacements : coin nord-ouest, côté de la porte
const LOTS := [[Vector2i(-10, -10), Vector2i.DOWN], [Vector2i(-5, -10), Vector2i.DOWN], [Vector2i(2, -10), Vector2i.DOWN], [Vector2i(7, -10), Vector2i.DOWN], [Vector2i(-10, -5), Vector2i.RIGHT], [Vector2i(7, -5), Vector2i.LEFT],
	[Vector2i(-10, 2), Vector2i.RIGHT], [Vector2i(7, 2), Vector2i.LEFT], [Vector2i(-10, 7), Vector2i.UP], [Vector2i(-5, 7), Vector2i.UP], [Vector2i(2, 7), Vector2i.UP], [Vector2i(7, 7), Vector2i.UP]]

class Village:
	var demi := DEMI; var c := Vector2i.ZERO; var biome := 0; var nom := ""; var porte := Vector2i.DOWN   ## porte = côté de l'entrée
	func ville() -> bool: return demi > DEMI
	var maisons := 0; var gens := []   ## gens = [rôle, position, orientation] ; rôle : garde, habitant ou clé d'ETALS

# ---------- choisir les endroits ----------
## Au bord d'un chemin, sur la terre ferme, loin des autres lieux. bati = cases déjà construites par les joueurs, à laisser tranquilles
static func choisir(w: Monde, bati: Array) -> Array[Vector2i]:
	var S: Array[Vector2i] = []
	for i in BIOMES.size():
		for essai in 400:
			var n := 9000 + i * 2000 + essai * 4; var r := w._de(n, 0, 2) if i == 0 else w._de(n, w.route_nord, w.routes.size() - 1) if BIOMES[i] == 3 else w._de(n, 0, w.route_nord - 1); var L := w.routes[r]; var k := w._de(n + 1, 1, L.size() - 2)
			var d := (L[k + 1] - L[k - 1]).orthogonal().normalized() * (w._de(n + 2, 21, 27) * (1 if w._de(n + 3, 0, 1) else -1)); var c := Vector2i((L[k] + d).round())
			if i == 0 and Monde.centre(c).distance_to(w.depart) > 110: continue
			if _convient(w, c, BIOMES[i], S, bati): S.append(c); break
	return S
## Une ville par biome, une fois les villages et les coffres moussus en place : rien de tout cela ne bouge
static func choisir_villes(w: Monde, bati: Array) -> Array[Vector2i]:
	var S: Array[Vector2i] = []; var pris: Array[Vector2i] = []; for v in w.villages: pris.append(v.c)
	for b in 4:
		for essai in 2600:   # passé 400, on se contente de moins d'espace : le marais est étroit
			var serre := essai >= 400; var n := 30000 + b * 8000 + essai * 4; var r := w._de(n, w.route_nord, w.routes.size() - 1) if b == 3 else w._de(n, 0, w.route_nord - 1); var L := w.routes[r]; var k := w._de(n + 1, 1, L.size() - 2); if w.biome(L[k]) != b: continue
			var d := (L[k + 1] - L[k - 1]).orthogonal().normalized() * (w._de(n + 2, 29, 60 if serre else 37) * (1 if w._de(n + 3, 0, 1) else -1)); var c := Vector2i((L[k] + d).round())
			if b == 0 and essai < 300 and Monde.centre(c).distance_to(w.depart) > 220: continue
			if w.cachettes.any(func(z): return maxi(absi(z.x - c.x), absi(z.y - c.y)) < VILLE + (6 if serre else 20)) or not _convient(w, c, b, pris, bati, VILLE, serre): continue
			S.append(c); pris.append(c); break
	return S
static func _convient(w: Monde, c: Vector2i, b: int, S: Array[Vector2i], bati: Array, D := DEMI, serre := false) -> bool:
	if not dans_le_monde(c) or S.any(func(s): return Vector2(s - c).length() < (56 if serre else 90)): return false
	if (b < 3) != (c.y > 0): return false
	for v in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1), Vector2i(0, -1), Vector2i(0, 1)]: if w.biome(Monde.centre(c + v * (D + (2 if serre else 8)))) != b: return false
	if w.clairs.any(func(l): return l[0].distance_to(Monde.centre(c)) < l[2] + D + (6 if serre else 14)): return false
	for l in [0, 9, 18] if D == DEMI else [0, 8, 16, 24, 31].slice(0, 3 if serre else 5): for v in 8: if not w.terre(Vector2i((Vector2(c) + Vector2.from_angle(v * PI / 4) * l).round())): return false
	for L in w.routes: for k in range(0, L.size(), 3): if absf(L[k].x - c.x) < D + 6 and absf(L[k].y - c.y) < D + 6: return false
	return bati.all(func(q): return maxi(absi(q.x - c.x), absi(q.y - c.y)) > D + 22)
static func dans_le_monde(c: Vector2i) -> bool: return c.x > 40 and c.x < Monde.TAILLE - 40 and c.y < Monde.TAILLE - 40 and (c.y > 40 or (c.y < -40 and c.y > 40 - Monde.NORD))
## Endroits relus ou reçus : null s'ils sont abîmés
static func lire(w: Monde, v, nb := BIOMES.size()):
	if not v is Array or v.size() > nb: return null
	var S: Array[Vector2i] = []
	for c in v: if c is Vector2i and dans_le_monde(c) and not S.any(func(s): return Vector2(s - c).length() < 60) and not w.clairs.any(func(l): return l[0].distance_to(Monde.centre(c)) < l[2] + 20): S.append(c)
	return S if S.size() == v.size() else null

# ---------- bâtir ----------
static func fonder(w: Monde, S: Array[Vector2i]) -> void:
	var nb := {}
	for c in S:
		var v := Village.new(); v.c = c; v.biome = w.biome(Monde.centre(c)); var F: Dictionary = Donnees.VILLAGES[v.biome]; var rang: int = nb.get(v.biome, 0); nb[v.biome] = rang + 1
		v.nom = F.noms[(int(Monde.h(v.biome, 7, w.graine + 90) * F.noms.size()) + rang) % F.noms.size()]; w.villages.append(v); w.clairs.append([Monde.centre(c), 17.0, 20.0])
		for y in range(-17, 18): for x in range(-17, 18): var q := c + Vector2i(x, y); if w._imposes.has(q) and w._imposes[q][1] in ["menhir", "champi", "cairn"]: w._imposes.erase(q)
		_ruelle(w, v); _palissade(w, v, "palissade"); _place(w, v, F); _maisons(w, v, F)
static func fonder_villes(w: Monde, S: Array[Vector2i]) -> void:
	for c in S:
		var v := Village.new(); v.demi = VILLE; v.c = c; v.biome = w.biome(Monde.centre(c)); var F: Dictionary = Donnees.VILLAGES[v.biome]; var N: Array = Donnees.VILLES[v.biome]
		v.nom = N[int(Monde.h(v.biome, 9, w.graine + 90) * N.size())]; w.villages.append(v); w.clairs.append([Monde.centre(c), 28.5, 31.0])
		for y in range(-25, 26): for x in range(-25, 26): var q := c + Vector2i(x, y); if w._imposes.has(q) and w._imposes[q][1] in ["menhir", "champi", "cairn"]: w._imposes.erase(q)
		_ruelle(w, v); _palissade(w, v, "rempart"); _rues(w, v, F); _quartiers(w, v, F)
static func _mettre(w: Monde, c: Vector2i, s: int, o: String, d := 0.0) -> void:
	w.batis.get_or_add(Monde.bloc_de(c), {})[c] = [s, o, d]
	if not w.modifs.has(c) and o != "tableau": w._noter(c, s, o, d)   # le tableau d'un village n'attire pas le colporteur
static func _h(v: Village, n: int, s: int) -> float: return Monde.h(v.c.x * 7 + n, v.c.y * 5 + s, 91)
static func _quart(v: Vector2i) -> int: return [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)].find(v)
## L'entrée regarde le chemin le plus proche, et un sentier les relie
static func _ruelle(w: Monde, v: Village) -> void:
	var pres := Vector2.ZERO; var d := 1e9
	for L in w.routes: for p in L: var q := p.distance_squared_to(Vector2(v.c)); if q < d: d = q; pres = p
	var u := pres - Vector2(v.c); v.porte = Vector2i(int(signf(u.x)), 0) if absf(u.x) > absf(u.y) else Vector2i(0, int(signf(u.y)))
	var a := Vector2(v.c + v.porte * (v.demi + 1)); var b := Vector2(v.c + v.porte * (v.demi + 4)); var T := PackedVector2Array(); for i in 8: T.append(a.lerp(b, i / 7.0))
	var n := ceili(b.distance_to(pres) * 1.5); for i in n + 1: T.append(b.lerp(pres, i / float(maxi(1, n))))
	for p in T: for y in range(-2, 4): for x in range(-2, 4): var c := Vector2i(p.round()) + Vector2i(x, y); if not w._imposes.has(c): w._imposes[c] = [-1, ""]
	for p in T: for y in 2: for x in 2: var c := Vector2i(p.round()) + Vector2i(x, y); if w._imposes[c][1] == "": w._imposes[c] = [3, ""]
	w.ruelles.append(T)
static func _palissade(w: Monde, v: Village, modele: String) -> void:
	var D := v.demi
	for y in range(-D, D + 1):
		for x in range(-D, D + 1):
			var q := Vector2i(x, y); var s := absi(x) + absi(y); var m := maxi(absi(x), absi(y)); var e := q - v.porte * D
			if s > 2 * D - 2 or (m < D and s < 2 * D - 2): continue
			if e.x * v.porte.x + e.y * v.porte.y == 0 and absi(e.x + e.y) < 2: _mettre(w, v.c + q, 3, "seuil" if e != Vector2i.ZERO else "porche", 16.0 * _quart(v.porte)); continue
			_mettre(w, v.c + q, 0, modele, 16.0 if absi(x) == D else 0.0)
## Place, feu, étals, gardes
static func _place(w: Monde, v: Village, F: Dictionary) -> void:
	var cote := Vector2i(-v.porte.y, v.porte.x)
	for y in range(-4, 5): for x in range(-4, 5): if Vector2(x, y).length() < 3.6: _mettre(w, v.c + Vector2i(x, y), 3, "")
	for i in range(3, DEMI): for j in range(-1, 2): if i < 7 or absi(j) < 2: _mettre(w, v.c + v.porte * i + cote * j, 3, "")
	_mettre(w, v.c, 3, "feu"); _mettre(w, v.c + Vector2i(-3, 4), 0, "tableau", 0.0)
	for q in [Vector2i(4, 4), Vector2i(-4, -5)]: _mettre(w, v.c + q, 0, "lanterne")
	_mettre(w, v.c + Vector2i(2, 2), 3, "chaise", 32.0 + 1); _mettre(w, v.c + Vector2i(-2, 2), 3, "chaise", 32.0 + 4)
	var E := ["vivres"]; if w.villages.size() > 1: E.append("bazar")
	for i in E.size(): var q := v.c + Vector2i(3 - 6 * i, -4); _mettre(w, q, 0, Donnees.ETALS[E[i]].etal, 0.0); v.gens.append([E[i], Monde.centre(q) + Vector2(1.05, .15), 0.0])
	var g := Monde.centre(v.c) + Vector2(v.porte) * (DEMI + 1.2); var a := atan2(v.porte.x, v.porte.y); for i in [-1, 1]: v.gens.append(["garde", g + Vector2(cote) * 2.4 * i, a])
	v.gens.append(["habitant", Monde.centre(v.c) + Vector2(-1.7, 3.6), PI * .8])
static func _maisons(w: Monde, v: Village, F: Dictionary) -> void:
	var I := range(LOTS.size()); I.sort_custom(func(a, b): return _h(v, a, 2) < _h(v, b, 2)); v.maisons = 6 + int(_h(v, 1, 3) * 5)
	for r in I.size():
		var i: int = I[r]; var o: Vector2i = v.c + LOTS[i][0]; var s: Vector2i = LOTS[i][1]
		if r >= v.maisons:   # emplacement libre : un petit jardin
			for y in LOT: for x in LOT: if _h(v, i * 16 + y * 4 + x, 4) < .6: _mettre(w, o + Vector2i(x, y), 0, F.jardin)
			_mettre(w, o + Vector2i(1, 1), 0, F.arbre); continue
		var t := Vector2i(3 + int(_h(v, i, 5) * 2), 3 + int(_h(v, i, 6) * 2)); if r == 0: t = Vector2i(4, 4)
		if s == Vector2i.DOWN: o.y += LOT - t.y
		if s == Vector2i.RIGHT: o.x += LOT - t.x
		if s.x: o.y += int(_h(v, i, 7) * (LOT - t.y + 1))
		else: o.x += int(_h(v, i, 7) * (LOT - t.x + 1))
		_maison(w, v, F, Rect2i(o, t), s, i)
		if r == 1: var devant := o + (Vector2i(t.x / 2, t.y if s.y > 0 else -1) if s.y else Vector2i(t.x if s.x > 0 else -1, t.y / 2)); v.gens.append(["habitant", Monde.centre(devant) + Vector2(s.y, s.x) * 1.1, atan2(s.x, s.y)])
## Une maison finie et meublée. s = côté de la porte
static func _maison(w: Monde, v: Village, F: Dictionary, R: Rect2i, s: Vector2i, i: int) -> void:
	var mur: int = F.murs[int(_h(v, i, 10) * F.murs.size())]; var toit: int = F.toits[int(_h(v, i, 11) * F.toits.size())] + 16 * int(_h(v, i, 12) * 3); var sol: int = F.sol; var q := 16.0 * _quart(s); var tapis := 1 + int(_h(v, i, 13) * 5)
	var U := R.size.x if s.y else R.size.y; var W := R.size.y if s.y else R.size.x   # largeur de la façade, profondeur
	for y in R.size.y:
		for x in R.size.x:
			var c := R.position + Vector2i(x, y); var u := x if s.y else y; var p := y if s.y else x; if s.x + s.y > 0: p = W - 1 - p   # p = pas depuis la porte
			var o := ""; var d := q
			if p == W - 1 and u == 0: o = "lit"; d += tapis
			elif p == W - 1 and u == U - 1: o = "etagere"
			elif p == W - 1 and u == 1 and _h(v, i, 15) < .7: o = "malle"
			elif U == 4 and p == 1 and u == 3: o = "table"; d = 0.0
			elif p == 0 and u == 0: o = "plante"; d = 0.0
			_mettre(w, c, Monde.sol_bati(sol, tapis if o == "" and p > 0 and u > 0 and u < U - 1 else 0), o, d); _mettre(w, c + Monde.DESSUS, 6, "toit", toit)
			for k in Monde.COTES:
				if R.has_point(c + k): continue
				var n := "porte" if k == s and u == U / 2 else "fenetre" if (u if k.x == 0 and s.y or k.y == 0 and s.x else p) == 1 else "mur"
				_mettre(w, Monde.arete(c, k), 6, n, int(_h(v, i, 14) * 6) if n == "porte" else mur)

# ---------- villes ----------
## Plan vu de la fontaine (0, 0) : rempart à VILLE cases, maisons le long du rempart, rue qui en fait le tour (12 à 14), place et avenues en croix, quatre quartiers entre les deux :
## l'auberge au nord-ouest, la tour du mage au nord-est, les artisans au sud-ouest, un jardin au sud-est
const COINS := [-18, -13, -8, 5, 10, 15]
const ETALAGE := {"armes": Vector2i(-4, -3), "armures": Vector2i(3, -3), "tailleur": Vector2i(-4, 2), "epicier": Vector2i(3, 2)}
static func _rues(w: Monde, v: Village, F: Dictionary) -> void:
	var cote := Vector2i(-v.porte.y, v.porte.x); var ce := Monde.centre(v.c)
	for y in range(-14, 15): for x in range(-14, 15):
		var m := maxi(absi(x), absi(y)); if m >= 12 or absi(x) < 2 or absi(y) < 2 or Vector2(x, y).length() < 6.3: _mettre(w, v.c + Vector2i(x, y), 3, "")
	for i in range(15, VILLE): for j in range(-1, 2): _mettre(w, v.c + v.porte * i + cote * j, 3, "")
	_mettre(w, v.c, 3, "fontaine")
	for k in ETALAGE: var q: Vector2i = v.c + ETALAGE[k]; _mettre(w, q, 3, Donnees.ETALS[k].etal); v.gens.append([k, Monde.centre(q) + Vector2(1.05, .15), 0.0])
	for q in [Vector2i(-5, -4), Vector2i(5, -4), Vector2i(-5, 4), Vector2i(5, 4)]: _mettre(w, v.c + q, 3, "lanterne")
	for q in [Vector2i(-9, 3), Vector2i(9, -3), Vector2i(-9, -3), Vector2i(4, -9), Vector2i(4, 9), Vector2i(-4, -9)]: _mettre(w, v.c + q, 0, F.arbre)
	for q in [Vector2i(-7, 3), Vector2i(7, -3)]: _mettre(w, v.c + q, 0, "chaise", 16.0 * (0 if q.y < 0 else 2) + 1)
	_mettre(w, v.c + Vector2i(7, 3), 0, "tableau")
	for s in Monde.COTES: if s != v.porte: for j in [-3, 3]: _mettre(w, v.c + s * 17 + Vector2i(s.y, s.x) * j, 0, F.arbre if j < 0 else "lanterne")   # au bout des trois autres avenues
	var a := atan2(v.porte.x, v.porte.y); for i in [-1, 1]: v.gens.append(["garde", ce + Vector2(v.porte) * (VILLE + 1.2) + Vector2(cote) * 2.4 * i, a])
	v.gens.append(["garde", ce + Vector2(v.porte) * 7 + Vector2(cote) * 1.9, a]); v.gens.append(["aventurier", ce + Vector2(5.6, 2.4), PI * .25])
	for i in TOURS: v.gens.append(["citadin", tour(v, i)[0][0], 0.0, i])
static func _quartiers(w: Monde, v: Village, F: Dictionary) -> void:
	var L := []
	for x in COINS: L.append([Vector2i(x, -18), Vector2i.DOWN]); L.append([Vector2i(x, 15), Vector2i.UP])
	for y in COINS.slice(1, 5): L.append([Vector2i(-18, y), Vector2i.RIGHT]); L.append([Vector2i(15, y), Vector2i.LEFT])
	var I := range(L.size()); I.sort_custom(func(a, b): return _h(v, a, 2) < _h(v, b, 2)); v.maisons = 11 + int(_h(v, 1, 3) * 4)
	for r in I.size():
		var i: int = I[r]; var o: Vector2i = v.c + L[i][0]; var s: Vector2i = L[i][1]
		if r >= v.maisons:
			for y in LOT: for x in LOT: if _h(v, i * 16 + y * 4 + x, 4) < .45: _mettre(w, o + Vector2i(x, y), 0, F.jardin)
			if r % 2: _mettre(w, o + Vector2i(1, 1), 0, F.arbre)
			continue
		var t := Vector2i(3 + int(_h(v, i, 5) * 2), 3 + int(_h(v, i, 6) * 2)); if s == Vector2i.DOWN: o.y += LOT - t.y
		if s == Vector2i.RIGHT: o.x += LOT - t.x
		_maison(w, v, F, Rect2i(o, t), s, i)
	_auberge(w, v, F); _tour(w, v); _artisans(w, v, F)
	for y in range(6, 12): for x in range(6, 12):   # le jardin public
		var q := Vector2i(x, y); var o: String = {Vector2i(7, 7): F.arbre, Vector2i(10, 10): F.arbre, Vector2i(10, 7): "lanterne"}.get(q, F.jardin if x in [6, 11] or y in [6, 11] else ""); if x in [8, 9] and y in [6, 11]: o = ""
		_mettre(w, v.c + q, 0, o)
	_mettre(w, v.c + Vector2i(7, 10), 0, "chaise", 16.0 * 2 + 3)
## Murs, plancher et toit d'un bâtiment ; niveaux = étages au-dessus du rez-de-chaussée, sans escalier
static func _batisse(w: Monde, R: Rect2i, s: Vector2i, mur: int, sol: int, porte: int, toit: int, niveaux := 0) -> void:
	for n in niveaux + 1: for y in R.size.y: for x in R.size.x:
		var c := R.position + Vector2i(x, y); var h: Vector2i = c + Monde.DESSUS * n; _mettre(w, h, Monde.sol_bati(sol), ""); if n == niveaux: _mettre(w, h + Monde.DESSUS, 6, "toit", toit)
		for k in Monde.COTES:
			if R.has_point(c + k): continue
			var u := x if k.x == 0 else y; var U := R.size.x if k.x == 0 else R.size.y; var o := "porte" if k == s and u == U / 2 and n == 0 else "fenetre" if u % 2 == 1 and u < U - 1 else "mur"; _mettre(w, Monde.arete(h, k), 6, o, porte if o == "porte" else mur)
static func _auberge(w: Monde, v: Village, F: Dictionary) -> void:
	var o := v.c + Vector2i(-11, -11); _batisse(w, Rect2i(o, Vector2i(6, 6)), Vector2i.DOWN, F.murs[0], F.sol, 1, 2)
	var P := {Vector2i(0, 0): ["cuisine", 0], Vector2i(1, 0): ["etagere", 0], Vector2i(5, 0): ["plante", 0], Vector2i(0, 2): ["comptoir", 0], Vector2i(1, 2): ["comptoir", 0], Vector2i(5, 2): ["table", 0], Vector2i(5, 1): ["chaise", 1], Vector2i(5, 3): ["chaise", 32 + 1], Vector2i(0, 4): ["table", 0], Vector2i(1, 4): ["chaise", 48 + 1], Vector2i(5, 5): ["lanterne", 0], Vector2i(0, 5): ["chaise", 32 + 1]}
	for q in P: _mettre(w, o + q, Monde.sol_bati(F.sol), P[q][0], P[q][1])
	v.gens.append(["aubergiste", Monde.centre(o + Vector2i(1, 1)), 0.0])
## Trois niveaux, deux escaliers : le mage en bas, sa réserve tout en haut
static func _tour(w: Monde, v: Village) -> void:
	var o := v.c + Vector2i(7, -9); const T := Vector2i(4, 4); var D := Monde.DESSUS; _batisse(w, Rect2i(o, T), Vector2i.DOWN, 1, 2, 5, 3, 2)
	for e in [Vector2i(3, 2), Vector2i(0, 2) + D]: _mettre(w, o + e, Monde.sol_bati(2), "escalier", 0.0); _mettre(w, o + e + D, 6, "tremie", 0.0)
	var P := {Vector2i(0, 0): "magie", Vector2i(3, 0): "etagere", Vector2i(0, 3): "plante", Vector2i(0, 0) + D: "etagere", Vector2i(1, 0) + D: "etagere", Vector2i(3, 0) + D * 2: "malle", Vector2i(2, 3) + D * 2: "table", Vector2i(3, 3) + D * 2: "chaise"}
	for q in P: _mettre(w, o + q, Monde.sol_bati(2), P[q], 32.0 + 4 if P[q] == "chaise" else 0.0)
	v.gens.append(["mage", Monde.centre(o + Vector2i(1, 0)) + Vector2(.1, .1), 0.0])
static func _artisans(w: Monde, v: Village, F: Dictionary) -> void:
	var o := v.c + Vector2i(-11, 6); _batisse(w, Rect2i(o, Vector2i(5, 5)), Vector2i.UP, F.murs[1], 1, 4, F.toits[0])
	for q in [[Vector2i(0, 4), "forge"], [Vector2i(2, 4), "armurerie"], [Vector2i(4, 4), "metier"], [Vector2i(0, 0), "etagere"], [Vector2i(4, 0), "plante"]]: _mettre(w, o + q[0], Monde.sol_bati(1), q[1])

# ---------- promenades ----------
## Les passants des villes ne cherchent pas leur chemin : chacun suit une boucle, et sa place ne dépend que de l'heure. Tous les joueurs les voient donc au même endroit, sans rien s'envoyer.
const TOURS := 8
const ALLURE := 1.25   ## cases par seconde
## Boucle du passant n : [[position, moment où il y arrive, arrêt, orientation pendant l'arrêt]], le dernier point étant le retour au premier
static func tour(v: Village, n: int) -> Array:
	var r := 12.9 + .7 * (n % 2); var k := 1.0 if n % 2 else -1.0; var L := []; var q := PI - k * PI / 4   # tourné vers un étal
	match n / 2:
		0: L = [[-r, -r], [r, -r], [r, r], [-r, r]]
		1: L = [[k * 12.3, -12.3], [k * 12.3, 12.3], [k * .8, 12.3], [k * .8, 5.4], [k * 1.9, 4.1, 5.0, q], [k * 1.9, -1.9, 6.0, q], [k * .8, -5.4], [k * .8, -12.3]]
		2: var z := 1.0 if n % 2 else .4; L = [[-12.6, z], [-5, z], [-1.7, 1.25], [1.7, 1.25], [5, z], [12.6, z], [12.6, -z], [7.2, -z, 7.0, 0.0], [1.7, -1.4, 5.0, atan2(-1.7, 1.4)], [-1.7, -1.4], [-12.6, -z]]
		3: for p in [[-.9, 2.2], [-.9, 17.5 - n % 2 * 5], [.9, 17.5 - n % 2 * 5], [.9, 2.2, 4.0, PI]]: var u: Vector2 = Vector2(v.porte) * p[1] + Vector2(-v.porte.y, v.porte.x) * p[0]; L.append([u.x, u.y] + ([p[2], atan2(-v.porte.x, -v.porte.y)] if p.size() > 2 else []))
	var R := []; var t := 0.0; var ce := Monde.centre(v.c)
	for i in L.size() + 1:
		var p: Array = L[i % L.size()]; var x := ce + Vector2(p[0], p[1]); if i: t += x.distance_to(R[-1][0]) / ALLURE
		R.append([x, t, p[2] if p.size() > 2 and i < L.size() else 0.0, p[3] if p.size() > 3 else 0.0]); t += R[-1][2]
	return R
## Où il en est après s secondes de marche : [position, orientation, marche ?]
static func promener(R: Array, s: float) -> Array:
	s = fposmod(s, R[-1][1]); var i := 0; while i < R.size() - 2 and s >= R[i + 1][1]: i += 1
	var a: Array = R[i]; if s < a[1] + a[2]: return [a[0], a[3], false]
	var b: Array = R[i + 1]; var u: Vector2 = b[0] - a[0]; return [a[0] + u * clampf((s - a[1] - a[2]) / (b[1] - a[1] - a[2]), 0, 1), atan2(u.x, u.y), true]
