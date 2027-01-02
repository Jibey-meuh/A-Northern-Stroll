class_name Villages
## VILLAGES. Chaque village sort de la graine : ses cases sont une couche posée entre le terrain et les modifications des joueurs (Monde.batis), jamais sauvée.
## Seul l'endroit des villages est sauvé (« hameaux ») : changer choisir() ne déplace donc pas ceux des mondes déjà commencés, et changer fonder() change leurs maisons partout.
## Plan vu de sa place centrale (0, 0) : palissade à DEMI cases, douze emplacements de maisons, une entrée du côté du chemin. Contenu : VILLAGES, ETALS et PAROLES dans donnees.gd.

const DEMI := 12
const BIOMES := [0, 0, 1, 2, 3]   ## un village par ligne ; le premier est près du départ
const LOT := 4                    ## côté d'un emplacement de maison
## Emplacements : coin nord-ouest, côté de la porte
const LOTS := [[Vector2i(-10, -10), Vector2i.DOWN], [Vector2i(-5, -10), Vector2i.DOWN], [Vector2i(2, -10), Vector2i.DOWN], [Vector2i(7, -10), Vector2i.DOWN], [Vector2i(-10, -5), Vector2i.RIGHT], [Vector2i(7, -5), Vector2i.LEFT],
	[Vector2i(-10, 2), Vector2i.RIGHT], [Vector2i(7, 2), Vector2i.LEFT], [Vector2i(-10, 7), Vector2i.UP], [Vector2i(-5, 7), Vector2i.UP], [Vector2i(2, 7), Vector2i.UP], [Vector2i(7, 7), Vector2i.UP]]

class Village:
	var c := Vector2i.ZERO; var biome := 0; var nom := ""; var porte := Vector2i.DOWN   ## porte = côté de l'entrée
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
static func _convient(w: Monde, c: Vector2i, b: int, S: Array[Vector2i], bati: Array) -> bool:
	if not dans_le_monde(c) or S.any(func(s): return Vector2(s - c).length() < 90): return false
	if (b < 3) != (c.y > 0): return false
	for v in [Vector2i(-20, -20), Vector2i(20, -20), Vector2i(-20, 20), Vector2i(20, 20), Vector2i(0, -20), Vector2i(0, 20)]: if w.biome(Monde.centre(c + v)) != b: return false
	if w.clairs.any(func(l): return l[0].distance_to(Monde.centre(c)) < l[2] + 26): return false
	for l in [0, 9, 18]: for v in 8: if not w.terre(Vector2i((Vector2(c) + Vector2.from_angle(v * PI / 4) * l).round())): return false
	for L in w.routes: for k in range(0, L.size(), 3): if absf(L[k].x - c.x) < 18 and absf(L[k].y - c.y) < 18: return false
	return bati.all(func(q): return maxi(absi(q.x - c.x), absi(q.y - c.y)) > 34)
static func dans_le_monde(c: Vector2i) -> bool: return c.x > 40 and c.x < Monde.TAILLE - 40 and c.y < Monde.TAILLE - 40 and (c.y > 40 or (c.y < -40 and c.y > 40 - Monde.NORD))
## Endroits relus ou reçus : null s'ils sont abîmés
static func lire(w: Monde, v):
	if not v is Array or v.size() > BIOMES.size(): return null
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
		_ruelle(w, v); _place(w, v, F); _maisons(w, v, F)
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
	var a := Vector2(v.c + v.porte * (DEMI + 1)); var b := Vector2(v.c + v.porte * 16); var T := PackedVector2Array(); for i in 8: T.append(a.lerp(b, i / 7.0))
	var n := ceili(b.distance_to(pres) * 1.5); for i in n + 1: T.append(b.lerp(pres, i / float(maxi(1, n))))
	for p in T: for y in range(-2, 4): for x in range(-2, 4): var c := Vector2i(p.round()) + Vector2i(x, y); if not w._imposes.has(c): w._imposes[c] = [-1, ""]
	for p in T: for y in 2: for x in 2: var c := Vector2i(p.round()) + Vector2i(x, y); if w._imposes[c][1] == "": w._imposes[c] = [3, ""]
	w.ruelles.append(T)
## Palissade, entrée, place, feu, étals, gardes
static func _place(w: Monde, v: Village, F: Dictionary) -> void:
	var cote := Vector2i(-v.porte.y, v.porte.x)
	for y in range(-DEMI, DEMI + 1):
		for x in range(-DEMI, DEMI + 1):
			var q := Vector2i(x, y); var s := absi(x) + absi(y); var m := maxi(absi(x), absi(y)); var e := q - v.porte * DEMI
			if s > 2 * DEMI - 2 or (m < DEMI and s < 2 * DEMI - 2): continue
			if e.x * v.porte.x + e.y * v.porte.y == 0 and absi(e.x + e.y) < 2: _mettre(w, v.c + q, 3, "seuil" if e != Vector2i.ZERO else "porche", 16.0 * _quart(v.porte)); continue
			_mettre(w, v.c + q, 0, "palissade", 16.0 if absi(x) == DEMI else 0.0)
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
