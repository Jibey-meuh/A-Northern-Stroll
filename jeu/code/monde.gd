class_name Monde extends RefCounted
## LE MONDE : fabriqué par morceaux (blocs de 16 x 16 cases) à partir d'une graine, plus la liste des modifications.
## Seules la graine et les modifications sont sauvées et envoyées aux copains. La graine s'écrit en trois mots (codes.gd).
## Sols : 0 herbe, 1 eau, 2 labour, 3 chemin, 4 plancher, 5 dalle de donjon, 6 vide.
## Génération : ni sin() ni cos(), pour que tous les appareils fabriquent exactement le même monde. La changer change tous les mondes déjà partagés.

const B := 16
const TAILLE := 1024        ## largeur de l'île en cases
const DX := 1280            ## les donjons sont rangés au-delà de la mer, un tous les DPAS cases
const DPAS := 128
const DCOTE := 64
const NB_DONJONS := 8
const CERCLE := [Vector2i(5, 2), Vector2i(2, 4), Vector2i(-1, 5), Vector2i(-4, 3), Vector2i(-4, -3), Vector2i(-1, -5), Vector2i(2, -4), Vector2i(5, -2)]

signal change(c: Vector2i)

var graine := 1
var t := 20.0
var boss1 := false
var modifs := {}            ## Vector2i -> [sol, objet, date]
var feux := {}              ## Vector2i des feux de camp, pour aller vite
var depart := Vector2.ZERO  ## centre du village
var autel := Vector2i.ZERO
var entrees: Array[Vector2i] = []   ## entrées des donjons, dans l'ordre de leurs numéros
var routes: Array[PackedVector2Array] = []
var clairs := []            ## lieux dégagés et plats : [centre, rayon dégagé, rayon toujours hors de l'eau]
var _blocs := {}
var _imposes := {}          ## chemins, menhirs, cercles de champignons : [sol, objet], sol -1 = « pas d'eau ici »
var _front := PackedInt32Array()
var _plans := {}

class Bloc:
	var s := PackedByteArray()
	var o := PackedStringArray()
	var d := PackedFloat32Array()

func _init(g := 1) -> void:
	graine = g; _front.resize(TAILLE)
	for x in TAILLE: _front[x] = 500 + roundi((bruit(x / 64.0, .5, graine + 5) - .5) * 40)
	var v := Vector2i(512 + _de(1, -70, 70), 0); v.y = front(v.x) + _de(2, 95, 115); depart = centre(v); var cote := 1 if h(3, 0, graine + 40) < .5 else -1
	autel = v + Vector2i(cote * _de(4, 50, 70), _de(5, -22, 22)); var rune := Vector2i(v.x, front(v.x) - 24)
	clairs = [[depart, 6.5, 16.0], [centre(autel), 7.0, 10.0], [centre(rune), 4.0, 8.0]]
	entrees.append(v + Vector2i(-cote * _de(6, 32, 44), _de(7, -12, 22)))
	for i in range(1, NB_DONJONS):   # une moitié dans chaque biome, loin les uns des autres
		var c := Vector2i.ZERO
		for essai in 60:
			var x := _de(100 + i * 60 + essai, 110, 914); var f := front(x); var n := 700 + i * 60 + essai
			c = Vector2i(x, _de(n, f + 50, 900) if i < 4 else _de(n, 110, f - 50))
			if terre(c) and terre(c + Vector2i(0, 9)) and terre(c - Vector2i(0, 9)) and centre(c).distance_to(depart) > 80 and entrees.all(func(e): return Vector2(e - c).length() > 90): break
		entrees.append(c)
	for e in entrees: clairs.append([centre(e), 4.0, 8.0])
	_chemin(v, v + Vector2i(0, 8 - v.y + rune.y), 1); _chemin(v, autel + Vector2i(-cote * 4, 0), 2); _chemin(v, entrees[0] + Vector2i(0, 2), 3)
	# chaque donjon est relié au lieu déjà relié le plus proche de son biome : on peut donc toujours y aller à pied
	var relies := [[v, autel + Vector2i(0, 3), entrees[0] + Vector2i(0, 2)], [rune + Vector2i(0, 2)]]
	for i in range(1, NB_DONJONS):
		var e := entrees[i] + Vector2i(0, 2); var L: Array = relies[0 if i < 4 else 1]; var pres: Vector2i = L[0]
		for q in L: if Vector2(q - e).length() < Vector2(pres - e).length(): pres = q
		_chemin(pres, e, 3 + i); L.append(e)
	# petites curiosités : alignements de menhirs et ronds de sorcières
	for y in range(1, 15):
		for x in range(1, 15):
			var r := h(x, y, graine + 50); if r > .5: continue
			var c := Vector2i(x * 64 + 12 + int(h(x, y, graine + 51) * 40), y * 64 + 12 + int(h(x, y, graine + 52) * 40))
			if clairs.any(func(l): return l[0].distance_to(Vector2(c)) < 24): continue
			if r < .2: for k in 4: _decor(c + Vector2i(k * 3, k % 2), "menhir")
			else: for k in CERCLE: _decor(c + k / 2, "champi")
	for k in CERCLE: _imposes[autel + k] = [0, "menhir"]
	_imposes[autel] = [0, "autel"]; _imposes[rune] = [0, "rune"]
	for e in entrees: _imposes[e] = [0, "entree"]

func _de(n: int, a: int, b: int) -> int: return a + int(h(n, 0, graine + 40) * (b - a + 1))
func _decor(c: Vector2i, o: String) -> void: if not _imposes.has(c): _imposes[c] = [0, o]
static func h(x: int, y: int, s := 0) -> float:
	var n := (x * 374761393 + y * 668265263 + s * 1274126177) & 0xffffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0xffffffff
	return float(n ^ (n >> 16)) / 4294967296.0

static func bruit(x: float, y: float, s: int) -> float:
	var a := floori(x); var b := floori(y); var u := x - a; var v := y - b
	u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v)
	return lerpf(lerpf(h(a, b, s), h(a + 1, b, s), u), lerpf(h(a, b + 1, s), h(a + 1, b + 1, s), u), v)
## Le même bruit pour les 17 x 17 coins d'un bloc, bien plus vite. pas : 4, 8, 16, 32 ou 64 cases.
static func grille(k: Vector2i, pas: int, s: int) -> PackedFloat64Array:
	var R := PackedFloat64Array(); R.resize(17 * 17); var x0 := k.x * B; var y0 := k.y * B; var U := PackedFloat64Array(); U.resize(17); var V := PackedFloat64Array(); V.resize(17); var P := float(pas)
	for i in 17: var u := posmod(x0 + i, pas) / P; U[i] = u * u * (3 - 2 * u); var v := posmod(y0 + i, pas) / P; V[i] = v * v * (3 - 2 * v)
	var y := 0
	while y < 17:
		var b := floori((y0 + y) / P); var y1 := mini(17, (b + 1) * pas - y0); var x := 0
		while x < 17:
			var a := floori((x0 + x) / P); var x1 := mini(17, (a + 1) * pas - x0); var p := h(a, b, s); var q := h(a + 1, b, s); var r := h(a, b + 1, s); var w := h(a + 1, b + 1, s)
			for j in range(y, y1):
				var v := V[j]; var g := p + (r - p) * v; var d := q + (w - q) * v - g; var l := j * 17
				for i in range(x, x1): R[l + i] = g + d * U[i]
			x = x1
		y = y1
	return R

## Chemin sinueux de deux cases de large, sur une chaussée qui traverse lacs et rivières
func _chemin(a: Vector2i, b: Vector2i, s: int) -> void:
	var A := Vector2(a); var D := Vector2(b - a); var cotes := Vector2(-D.y, D.x).normalized(); var n := ceili(D.length() * 1.5); var L := PackedVector2Array()
	for k in n + 1: var q := k / float(n); L.append(A + D * q + cotes * (bruit(q * 4, s, graine + 9) - .5) * 64 * q * (1 - q))
	for i in range(0, L.size(), 2): for y in range(-2, 4): for x in range(-2, 4): var c := Vector2i(roundi(L[i].x) + x, roundi(L[i].y) + y); if not _imposes.has(c): _imposes[c] = [-1, ""]
	for p in L: for y in 2: for x in 2: _imposes[Vector2i(roundi(p.x) + x, roundi(p.y) + y)] = [3, ""]
	routes.append(L)

func front(x: int) -> int: return _front[clampi(x, 0, TAILLE - 1)]   ## frontière de la Forêt-Noire, au nord
static func _mer(x: int, y: int, g64: float, g16: float) -> bool: return mini(mini(x, y), TAILLE - 1 - maxi(x, y)) < 6 or Vector2(x - 512, y - 512).length() / 512 > .74 + (g64 - .5) * .42 + (g16 - .5) * .07
## Terre ou eau, sans fabriquer le bloc (pour la carte et le choix des lieux)
func terre(c: Vector2i) -> bool: return not (bruit(c.x / 32.0, c.y / 32.0, graine + 13) < .15 or _mer(c.x, c.y, bruit(c.x / 64.0, c.y / 64.0, graine + 11), bruit(c.x / 16.0, c.y / 16.0, graine + 12)))

static func bloc_de(c: Vector2i) -> Vector2i: return Vector2i(c.x >> 4, c.y >> 4)
func _bloc(k: Vector2i) -> Bloc:
	var b: Bloc = _blocs.get(k); if b: return b
	if _blocs.size() > 220: for vieux in _blocs.keys().slice(0, 90): _blocs.erase(vieux)   # les blocs quittés depuis longtemps se refabriquent au besoin
	b = Bloc.new(); b.s.resize(B * B); b.o.resize(B * B); b.d.resize(B * B)
	if k.x >= (DX - DPAS / 2) >> 4: _bloc_donjon(k, b)
	else: _bloc_ile(k, b)
	if modifs:
		for i in B * B:
			var v = modifs.get(Vector2i(k.x * B + (i & 15), k.y * B + (i >> 4)))
			if v: b.s[i] = v[0]; b.o[i] = v[1]; b.d[i] = v[2]
	_blocs[k] = b
	return b
func _bloc_ile(k: Vector2i, b: Bloc) -> void:
	if k.x < 0 or k.y < 0 or k.x >= TAILLE / B or k.y >= TAILLE / B: b.s.fill(1); return
	var g64 := grille(k, 64, graine + 11); var g16 := grille(k, 16, graine + 12); var g32 := grille(k, 32, graine + 13); var g8 := grille(k, 8, graine + 7); var bois := grille(k, 32, graine + 14)
	var mil := Vector2(k * B) + Vector2(8, 8); var pres := clairs.filter(func(l): return l[0].distance_to(mil) < 12 + l[2]); var porte := int(depart.x); var mare := depart + Vector2(-4, 13)
	for x in B:
		var gx := k.x * B + x; var f := front(gx)
		for y in B:
			var gy := k.y * B + y; var j := y * 17 + x; var i := y * B + x; var dist := 99.0; var sec := false; var net := false
			for l in pres: dist = l[0].distance_to(Vector2(gx + .5, gy + .5)); if dist < l[2]: sec = true; net = net or dist < l[1]
			var v = _imposes.get(Vector2i(gx, gy))
			if not sec and not (v and v[0] != 0) and (g32[j] < .15 or _mer(gx, gy, g64[j], g16[j])): b.s[i] = 1; continue
			if gy == f or gy == f + 1: b.o[i] = "portail" if absi(gx - porte) < 5 else "ronce"; continue
			if v and v[0] >= 0: b.s[i] = v[0]; b.o[i] = v[1]; continue
			if Vector2((gx - mare.x) / 1.4, gy - mare.y).length() < 2.6 + g8[j] and not v: b.s[i] = 1; continue
			var r := h(gx, gy, graine); var foret := gy < f
			if net: b.o[i] = "herbe" if r > .92 else "fleur" if r > .88 and not foret else ""
			elif r < ((.08 + g8[j] * .3) * (.45 + bois[j]) if foret else (g8[j] * .3 - .04) * (.1 + bois[j] * 1.5)): b.o[i] = "sapin" if foret else "arbre"
			elif r > .97: b.o[i] = "rocher"
			elif r > .9: b.o[i] = "herbe"
			elif r > .88 and (foret or bois[j] < .45): b.o[i] = "champi" if foret else "fleur"

# ---------- donjons ----------
static func sous_terre(p: Vector2) -> bool: return p.x >= DX - DPAS / 2.0
static func num_donjon(p: Vector2) -> int: return clampi(int((p.x - DX + 32) / DPAS), 0, NB_DONJONS - 1)
static func origine(i: int) -> Vector2i: return Vector2i(DX + i * DPAS, 64)
## Plan d'un donjon : salles d'une grille 3 x 3 reliées par des couloirs ; le coffre est dans la plus lointaine
func plan(i: int) -> Dictionary:
	if _plans.has(i): return _plans[i]
	var s := graine + 1000 * (i + 1); var centres := []; var tailles := []; var sol_ := PackedByteArray(); sol_.resize(DCOTE * DCOTE); var obj := {}
	for k in 9: centres.append(Vector2i(12 + k % 3 * 20 + int(h(k, 1, s) * 5) - 2, 12 + k / 3 * 20 + int(h(k, 2, s) * 5) - 2)); tailles.append(Vector2i(3 + int(h(k, 3, s) * 3), 3 + int(h(k, 4, s) * 3)))
	var prof := {7: 0}; var pile := [7]; var loin := 7; var n := 0
	while pile and prof.size() < 7:
		var k: int = pile[-1]; var suite := []; n += 1
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]: var q: Vector2i = Vector2i(k % 3, k / 3) + d; if q.x >= 0 and q.x < 3 and q.y >= 0 and q.y < 3 and not prof.has(q.y * 3 + q.x): suite.append(q.y * 3 + q.x)
		if suite.is_empty(): pile.pop_back(); continue
		var m: int = suite[int(h(n, 5, s) * suite.size())]; prof[m] = prof[k] + 1; pile.append(m); if prof[m] > prof[loin]: loin = m
		var a: Vector2i = centres[k]; var b: Vector2i = centres[m]
		for x in range(mini(a.x, b.x) - 1, maxi(a.x, b.x) + 2): for y in range(-1, 2): sol_[(a.y + y) * DCOTE + x] = 5
		for y in range(mini(a.y, b.y) - 1, maxi(a.y, b.y) + 2): for x in range(-1, 2): sol_[y * DCOTE + b.x + x] = 5
	for k in prof:
		var c: Vector2i = centres[k]; var z: Vector2i = tailles[k]
		for y in range(-z.y, z.y + 1):
			for x in range(-z.x, z.x + 1):
				var q := c + Vector2i(x, y); sol_[q.y * DCOTE + q.x] = 5; var r := h(q.x, q.y, s + 6)
				if maxi(absi(x), absi(y)) < 3: continue
				if r > .9: obj[q] = "champi"
				elif r < .04: obj[q] = "rocher"
	for y in range(1, DCOTE - 1):
		for x in range(1, DCOTE - 1):
			if sol_[y * DCOTE + x]: continue
			for v in range(-1, 2): for u in range(-1, 2): if sol_[(y + v) * DCOTE + x + u] == 5: obj[Vector2i(x, y)] = "paroi"
	obj[centres[7]] = "sortie"; obj[centres[loin]] = "coffre"; var o := origine(i)
	_plans[i] = {"s": sol_, "o": obj, "depart": centre(o + centres[7]) + Vector2(0, 1.4), "sortie": o + centres[7], "coffre": o + centres[loin]}
	return _plans[i]
func _bloc_donjon(k: Vector2i, b: Bloc) -> void:
	b.s.fill(6); var i := (k.x * B - DX) / DPAS; if i >= NB_DONJONS: return
	var l := k * B - origine(i); if l.x < 0 or l.y < 0 or l.x >= DCOTE or l.y >= DCOTE: return
	var p := plan(i)
	for y in B: for x in B: var c := l + Vector2i(x, y); var n := y * B + x; b.s[n] = 5 if p.s[c.y * DCOTE + c.x] else 6; b.o[n] = p.o.get(c, "")

func sol(c: Vector2i) -> int: return _bloc(Vector2i(c.x >> 4, c.y >> 4)).s[(c.y & 15) * B + (c.x & 15)]
func brut(c: Vector2i) -> String: return _bloc(Vector2i(c.x >> 4, c.y >> 4)).o[(c.y & 15) * B + (c.x & 15)]
func date(c: Vector2i) -> float: return _bloc(Vector2i(c.x >> 4, c.y >> 4)).d[(c.y & 15) * B + (c.x & 15)]

## Objet réellement présent maintenant (repousse, passage ouvert)
func objet(c: Vector2i) -> String:
	var k := brut(c)
	if k == "": return k
	if k == "portail" and boss1: return ""
	var r = Donnees.OBJ[k].get("regrow")
	return r[0] if r and t - date(c) > r[1] else k
func stade(c: Vector2i) -> int: return clampi(int((t - date(c)) / Donnees.POUSSE), 0, 3)

func poser(c: Vector2i, s: int, o: String, d := 0.0) -> void:
	modifs[c] = [s, o, d]; var b := _bloc(bloc_de(c)); var i := (c.y & 15) * B + (c.x & 15)
	b.s[i] = s; b.o[i] = o; b.d[i] = d
	if o == "feu": feux[c] = true
	else: feux.erase(c)
	change.emit(c)

static func case_de(p: Vector2) -> Vector2i: return Vector2i(floori(p.x), floori(p.y))
static func centre(c: Vector2i) -> Vector2: return Vector2(c) + Vector2(.5, .5)
func biome(p: Vector2) -> int:
	if sous_terre(p): p = centre(entrees[num_donjon(p)])
	return 1 if p.y < front(floori(p.x)) else 0
## Nom du lieu, pour l'affichage
func lieu(p: Vector2) -> String: return (Donnees.DONJONS if sous_terre(p) else Donnees.BIOMES)[biome(p)]

func solide(p: Vector2, bete := false) -> bool:
	var c := case_de(p); var s := sol(c)
	if s == 1 or s == 6: return true
	var k := objet(c)
	if k == "": return false
	var o: Dictionary = Donnees.OBJ[k]; var m := o.has("mobSolid")
	if not o.has("solid") and not (bete and m): return false
	if k == "mur" or k == "ronce" or k == "portail" or m: return true
	var q := p - Vector2(c)
	return q.x > .16 and q.x < .84 and q.y > .22 and q.y < .9   # troncs et rochers : plus étroits que la case
func libre(p: Vector2, r: float, bete := false) -> bool:
	return not (solide(p + Vector2(-r, -r * .6), bete) or solide(p + Vector2(r, -r * .6), bete) or solide(p + Vector2(-r, r * .6), bete) or solide(p + Vector2(r, r * .6), bete))
## Déplacement avec glissement le long des obstacles. Renvoie [position, chemin libre ?]
func bouger(p: Vector2, d: Vector2, r: float, bete := false) -> Array:
	if not libre(p, r, bete): return [p + d, true]
	var ok := true
	if libre(p + Vector2(d.x, 0), r, bete): p.x += d.x
	else: ok = false
	if libre(p + Vector2(0, d.y), r, bete): p.y += d.y
	else: ok = false
	return [p, ok]

func est_nuit() -> bool: return fmod(t, Donnees.JOUR) > Donnees.NUIT
func feu_proche(p: Vector2, d: float):
	for c in feux: if centre(c).distance_to(p) < d: return centre(c)
	return null

func exporter() -> Dictionary: return {"v": 2, "graine": graine, "t": t, "boss1": boss1, "modifs": modifs}
## Relit un monde reçu ou sauvé. Renvoie null si les données sont abîmées.
static func importer(s) -> Monde:
	if not (s is Dictionary and s.get("graine") is int and s.graine >= 0 and s.graine < Codes.NB and s.get("modifs") is Dictionary): return null
	var w := Monde.new(s.graine); w.t = float(s.get("t", 20.0)); w.boss1 = bool(s.get("boss1", false)); var vieux: bool = s.get("v") == 1
	for c in s.modifs:
		var v = s.modifs[c]
		if not (c is Vector2i and modif_valide(v)): continue
		if vieux: if Vector2(c - VIEUX_DEPART).length() > 15: continue   # petite île d'avant la 0.3 : le village déménage avec ses constructions
		if vieux: c += case_de(w.depart) - VIEUX_DEPART
		w.modifs[c] = [v[0], v[1], float(v[2])]; if v[1] == "feu": w.feux[c] = true
	return w
const VIEUX_DEPART := Vector2i(36, 50)
static func modif_valide(v) -> bool: return v is Array and v.size() == 3 and v[0] is int and v[0] >= 0 and v[0] < 6 and v[1] is String and (v[1] == "" or Donnees.OBJ.has(v[1])) and (v[2] is float or v[2] is int)
