class_name Monde extends RefCounted
## LE MONDE : fabriqué par morceaux (blocs de 16 x 16 cases) à partir d'une graine, plus la liste des modifications.
## Seules la graine et les modifications sont sauvées et envoyées aux copains. Sols : 0 herbe, 1 eau, 2 labour, 3 chemin, 4 plancher.

const B := 16
const TAILLE := 72          ## largeur de l'île en cases
const FRONT := 27           ## frontière de la Forêt-Noire
const DEPART := Vector2(36.5, 50.5)
const AUTEL := Vector2i(54, 46)

signal change(c: Vector2i)

var graine := 1
var t := 20.0
var boss1 := false
var modifs := {}            ## Vector2i -> [sol, objet, date]
var feux := {}              ## Vector2i des feux de camp, pour aller vite
var _blocs := {}
var _imposes := {}          ## chemins, cercle de menhirs, ronces

class Bloc:
	var s := PackedByteArray()
	var o := PackedStringArray()
	var d := PackedFloat32Array()

func _init(g := 1) -> void:
	graine = g
	_chemin(Vector2(36, 47), Vector2(36, 13)); _chemin(Vector2(39, 49), Vector2(51, 46))
	for x in TAILLE: for y in [FRONT, FRONT + 1]: _imposes[Vector2i(x, y)] = [-1, "portail" if x > 33 and x < 40 else "ronce"]
	for k in 9:
		if k == 4: continue
		var a := k / 9.0 * TAU + .35
		_imposes[AUTEL + Vector2i(roundi(cos(a) * 5), roundi(sin(a) * 5))] = [0, "menhir"]
	_imposes[AUTEL] = [0, "autel"]; _imposes[Vector2i(36, 11)] = [0, "rune"]

static func h(x: int, y: int, s := 0) -> float:
	var n := (x * 374761393 + y * 668265263 + s * 1274126177) & 0xffffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0xffffffff
	return float(n ^ (n >> 16)) / 4294967296.0

static func bruit(x: float, y: float, s: int) -> float:
	var a := floori(x); var b := floori(y); var u := x - a; var v := y - b
	u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v)
	return lerpf(lerpf(h(a, b, s), h(a + 1, b, s), u), lerpf(h(a, b + 1, s), h(a + 1, b + 1, s), u), v)

func _chemin(a: Vector2, b: Vector2) -> void:
	var n := ceili(a.distance_to(b) * 2)
	for k in n + 1:
		var q := k / float(n); var p := a.lerp(b, q)
		for dx in 2: _imposes[Vector2i(roundi(p.x + sin(q * 9) * 1.2 * sin(q * PI)) + dx, roundi(p.y))] = [3, ""]

## Génération d'une case : [sol, objet]. Ne dépend que de la graine et de la position.
func _case(c: Vector2i) -> Array:
	var x := c.x; var y := c.y
	var bord := mini(mini(x, y), mini(TAILLE - 1 - x, TAILLE - 1 - y))
	if bord < 0 or bord < 3 + bruit(x / 5.0, y / 5.0, graine) * 4: return [1, ""]
	if Vector2((x - 23) / 1.4, y - 55).length() < 3.2 + bruit(x / 2.0, y / 2.0, graine): return [1, ""]
	if _imposes.has(c): var i: Array = _imposes[c]; return [maxi(i[0], 0), i[1]]
	var d := bruit(x / 6.0, y / 6.0, graine + 7); var r := h(x, y, graine); var foret := y < FRONT
	if Vector2(x - 36, y - 50).length() < 6.5 or Vector2(c - AUTEL).length() < 7: return [0, "herbe" if r > .9 else ""]
	if r < (.1 + d * .3 if foret else d * .26 - .03): return [0, "sapin" if foret else "arbre"]
	return [0, "rocher" if r > .965 else "herbe" if r > .9 else ""]

static func bloc_de(c: Vector2i) -> Vector2i: return Vector2i(c.x >> 4, c.y >> 4)
func _bloc(k: Vector2i) -> Bloc:
	if _blocs.has(k): return _blocs[k]
	var b := Bloc.new(); b.s.resize(B * B); b.o.resize(B * B); b.d.resize(B * B)
	for y in B:
		for x in B:
			var c := k * B + Vector2i(x, y); var v: Array = modifs[c] if modifs.has(c) else _case(c)
			var i := y * B + x; b.s[i] = v[0]; b.o[i] = v[1]; b.d[i] = v[2] if v.size() > 2 else 0.0
	_blocs[k] = b
	return b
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
static func biome(p: Vector2) -> int: return 1 if p.y < FRONT else 0

func solide(p: Vector2, bete := false) -> bool:
	var c := case_de(p)
	if sol(c) == 1: return true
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

func exporter() -> Dictionary: return {"v": 1, "graine": graine, "t": t, "boss1": boss1, "modifs": modifs}
## Relit un monde reçu ou sauvé. Renvoie null si les données sont abîmées.
static func importer(s) -> Monde:
	if not (s is Dictionary and s.get("graine") is int and s.get("modifs") is Dictionary): return null
	var w := Monde.new(s.graine); w.t = float(s.get("t", 20.0)); w.boss1 = bool(s.get("boss1", false))
	for c in s.modifs:
		var v = s.modifs[c]
		if c is Vector2i and modif_valide(v): w.modifs[c] = [v[0], v[1], float(v[2])]; if v[1] == "feu": w.feux[c] = true
	return w
static func modif_valide(v) -> bool: return v is Array and v.size() == 3 and v[0] is int and v[0] >= 0 and v[0] < 5 and v[1] is String and (v[1] == "" or Donnees.OBJ.has(v[1])) and (v[2] is float or v[2] is int)
