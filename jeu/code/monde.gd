class_name Monde extends RefCounted
## LE MONDE : fabriqué par morceaux (blocs de 16 x 16 cases) à partir d'une graine, plus la liste des modifications.
## Seules la graine et les modifications sont sauvées et envoyées aux copains. La graine s'écrit en trois mots (codes.gd).
## Sols : 0 herbe, 1 eau, 2 labour, 3 chemin, 4 plancher, 5 dalle de donjon, 6 vide, 7 glace, 16 et plus : plancher de matière m sous un tapis p, 16 + m + 4p (p = 0 : sans tapis).
## Étages : la case au-dessus de c est c + (0, HAUT). Tout le reste (collisions, sauvegarde, réseau) marche donc pareil à chaque niveau ; au_sol() et niveau() font la traduction.
## Génération : ni sin() ni cos(), pour que tous les appareils fabriquent exactement le même monde. La changer change tous les mondes déjà partagés.

const B := 16
const TAILLE := 1024        ## largeur de l'île en cases
const NORD := 512           ## l'île des Monts gelés va de y = -NORD à 0, au nord de la grande île
const PLAFOND := 1088       ## au-delà de ce y commencent les étages (la case la plus au nord, montée d'un étage, arrive en HAUT - NORD)
const DX := 1280            ## les donjons sont rangés au-delà de la mer, un tous les DPAS cases
const DPAS := 128
const DCOTE := 64
const NB_DONJONS := 12      ## 0 à 3 : prairie, 4 à 7 : mines du nord, 8 et 9 : marais, 10 et 11 : monts
const HAUT := 2048          ## écart en y entre deux niveaux d'une maison (multiple de B)
const DESSUS := Vector2i(0, HAUT)
const BORD_H := Vector2i(4096, 0)    ## bord nord de la case c : c + BORD_H. Murs, fenêtres et portes y sont rangés, entre deux cases
const BORD_V := Vector2i(8192, 0)    ## bord ouest de la case c : c + BORD_V
const SOCLE := Vector2i(12288, 0)    ## c + SOCLE : sol aplani sous une maison, sa hauteur est dans la date
const COTES := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const CERCLE := [Vector2i(5, 2), Vector2i(2, 4), Vector2i(-1, 5), Vector2i(-4, 3), Vector2i(-4, -3), Vector2i(-1, -5), Vector2i(2, -4), Vector2i(5, -2)]

signal change(c: Vector2i)

var graine := 1
var t := 20.0
var difficulte := "normal"   ## clé dans Donnees.DIFFICULTES
var rythme := 0            ## numéro dans Donnees.RYTHMES
var boss1 := false
var vaincus := {}          ## boss vaincus après le premier : nom -> true
var rune := Vector2i.ZERO   ## pierre runique, où dort le Roi des Aulnes
var isba := Vector2i.ZERO   ## maison à pattes de poule, au cœur du marais
var porte2 := Vector2i.ZERO ## passage de la Forêt-Noire au marais
var ygg := Vector2i.ZERO    ## racine d'Yggdrasil, au cœur des Monts gelés
var quais: Array[Vector2i] = []   ## les deux drakkars : au nord du marais, puis au sud des monts
var route_nord := 0         ## à partir de ce numéro, les chemins sont dans les Monts gelés
var secs := {}              ## blocs du marais sans étangs : on y avait bâti avant la 0.11
var habite := false         ## quelqu'un vivait déjà dans le marais avant la 0.11 : il reste ouvert
var nage := false           ## vrai pendant le pas d'un joueur qui sait nager (forme de grenouille)
var ombre := false          ## vrai pendant le pas d'un joueur qui est une ombre : arbres et rochers ne l'arrêtent plus
var modifs := {}            ## Vector2i -> [sol, objet, date]
var feux := {}              ## Vector2i des feux de camp, pour aller vite
var passages := {}          ## Vector2i -> teinte, les portails posés
var bahuts := {}            ## Vector2i des coffres posés par les joueurs
var reserves := {}          ## ce qu'ils contiennent : Vector2i -> {objet: nombre}, sauvé avec le monde
var lampes := {}            ## Vector2i des lanternes et des lampes étoiles
var tableaux := {}          ## Vector2i des tableaux d'annonces
var aretes := {}            ## bloc au sol -> {bord: true}, les murs posés entre deux cases
var socles := {}            ## Vector2i -> hauteur du sol aplani
var animaux: Array[Animaux.Animal] = []   ## sauvages et apprivoisés ; seuls ces derniers sont sauvés
var ancien := false         ## monde d'avant les murs fins : Jeu modernise ses maisons
var hauts := {}             ## bloc au sol -> {case: true}, ce qui existe aux étages
var batis := {}             ## bloc -> {case: [sol, objet, date]}, les villages : au-dessus du terrain, sous les modifications (villages.gd)
var villages: Array[Villages.Village] = []
var ruelles: Array[PackedVector2Array] = []   ## sentiers des villages
var depart := Vector2.ZERO  ## centre de la clairière, d'où partent les chemins
var natal := false   ## on commence dans le premier village (sauvé) ; faux dans les mondes d'avant la 0.35, où l'on commence dans la clairière
## Là où l'on arrive, et où l'on se réveille sans lit
func accueil() -> Vector2: return centre(villages[0].c) + Vector2(0, 1.6) if natal and villages and villages[0].biome == 0 else depart
var autel := Vector2i.ZERO
var entrees: Array[Vector2i] = []   ## entrées des donjons, dans l'ordre de leurs numéros
var routes: Array[PackedVector2Array] = []
var cachettes: Array[Vector2i] = []   ## coffres moussus cachés dans les bois, CACHETTES par biome
var clairs := []            ## lieux dégagés et plats : [centre, rayon dégagé, rayon toujours hors de l'eau]
var _blocs := {}
var _imposes := {}          ## chemins, menhirs, cercles de champignons : [sol, objet], sol -1 = « pas d'eau ici »
var champ := Vector2.ZERO   ## un champ de fleurs près du village du départ
var _front := PackedInt32Array(); var _front2 := PackedInt32Array()
var _plans := {}

class Bloc:
	var s := PackedByteArray()
	var o := PackedStringArray()
	var d := PackedFloat32Array()

func _init(g := 1, habiter := true) -> void:   ## habiter = faux : importer() place les villages lui-même
	graine = g; _front.resize(TAILLE)
	for x in TAILLE: _front[x] = 500 + roundi((bruit(x / 64.0, .5, graine + 5) - .5) * 40)
	var v := Vector2i(512 + _de(1, -70, 70), 0); v.y = front(v.x) + _de(2, 95, 115); depart = centre(v); champ = depart + Vector2(14, -23); var cote := 1 if h(3, 0, graine + 40) < .5 else -1
	autel = v + Vector2i(cote * _de(4, 50, 70), _de(5, -22, 22)); rune = Vector2i(v.x, front(v.x) - 24)
	clairs = [[depart, 6.5, 16.0], [centre(autel), 7.0, 10.0], [centre(rune), 7.0, 9.0]]
	entrees.append(v + Vector2i(-cote * _de(6, 32, 44), _de(7, -12, 22)))
	for i in range(1, 8):   # une moitié dans chaque biome, loin les uns des autres
		var c := Vector2i.ZERO
		for essai in 60:
			var x := _de(100 + i * 60 + essai, 110, 914); var f := front(x); var n := 700 + i * 60 + essai
			c = Vector2i(x, _de(n, f + 50, 900) if i < 4 else _de(n, 110, f - 50))
			if terre(c) and terre(c + Vector2i(0, 9)) and terre(c - Vector2i(0, 9)) and centre(c).distance_to(depart) > 80 and entrees.all(func(e): return Vector2(e - c).length() > 90): break
		entrees.append(c)
	_tracer_marais(v); _tracer_monts()
	for e in entrees: clairs.append([centre(e), 4.0, 8.0])
	_chemin(v, v + Vector2i(0, 8 - v.y + rune.y), 1); _chemin(v, autel + Vector2i(-cote * 4, 0), 2); _chemin(v, entrees[0] + Vector2i(0, 2), 3)
	# chaque donjon est relié au lieu déjà relié le plus proche de son biome : on peut donc toujours y aller à pied
	var nord := Vector2i(porte2.x, front2(porte2.x) - 6); _chemin(rune + Vector2i(2, -2), nord, 20); _chemin(nord, isba + Vector2i(0, 3), 21)
	var relies := [[v, autel + Vector2i(0, 3), entrees[0] + Vector2i(0, 2)], [rune + Vector2i(0, 2)], [nord, isba + Vector2i(0, 3)]]
	for i in range(1, 10):
		var e := entrees[i] + Vector2i(0, 2); var L: Array = relies[biome(centre(e))]; var pres: Vector2i = L[0]
		for q in L: if Vector2(q - e).length() < Vector2(pres - e).length(): pres = q
		_chemin(pres, e, 3 + i); L.append(e)
	# petites curiosités : alignements de menhirs et ronds de sorcières
	for y in range(1, 15):
		for x in range(1, 15):
			var r := h(x, y, graine + 50); if r > .5: continue
			var c := Vector2i(x * 64 + 12 + int(h(x, y, graine + 51) * 40), y * 64 + 12 + int(h(x, y, graine + 52) * 40))
			if clairs.any(func(l): return l[0].distance_to(Vector2(c)) < 24): continue
			if r < .2: for k in 4: _decor(c + Vector2i(k * 3, k % 2), "menhir")
			else: for k in CERCLE: _decor(c + k / 2, "champi")   # toujours les rouges, comme dans les contes
	for k in CERCLE: _imposes[autel + k] = [0, "menhir"]
	_imposes[autel] = [0, "autel"]; _imposes[rune] = [0, "rune"]
	for e in entrees: _imposes[e] = [0, "entree"]
	for k in CERCLE: _imposes[isba + k] = [0, "pieu"]
	for y in range(-1, 2): for x in range(-1, 2): _imposes[isba + Vector2i(x, y)] = [0, "isba_bord" if x or y else "isba"]
	_relier_monts(); if habiter: natal = true; Villages.fonder(self, Villages.choisir(self, [])); _cacher(); Villages.fonder_villes(self, Villages.choisir_villes(self, []))
## Coffres moussus : chacun au milieu d'une toute petite clairière, à l'écart d'un chemin. Ils dépendent des villages, donc de « hameaux »
func _cacher() -> void:
	for b in 4: for i in Donnees.CACHETTES:
		var c := recoin(100000 + (b * 100 + i) * 2000, b); if c == Vector2i.ZERO: continue
		cachettes.append(c); for y in range(-1, 2): for x in range(-1, 2): _imposes[c + Vector2i(x, y)] = [0, "" if x or y else "coffre_mousse"]
## Un endroit discret du biome b, qu'on atteint à pied sec depuis un chemin, loin de tout lieu connu ; à moins de l cases de pres si l est donné. ZERO s'il n'y en a pas
func recoin(n: int, b: int, pres := Vector2.ZERO, l := 0.0) -> Vector2i:
	for essai in 480:
		var m := n + essai * 4; var L := routes[_de(m, route_nord, routes.size() - 1) if b == 3 else _de(m, 0, route_nord - 1)]; var k := _de(m + 1, 1, L.size() - 2); var a := L[k]
		if (l and a.distance_to(pres) > l) or biome(a) != b: continue
		var u := (L[k + 1] - L[k - 1]).orthogonal().normalized() * (1 if _de(m + 3, 0, 1) else -1); var d := _de(m + 2, 9, 20); var p := centre(Vector2i((a + u * d).round())); var c := case_de(p)
		if biome(p) != b or biome(p + Vector2(0, 4)) != b or biome(p - Vector2(0, 4)) != b or clairs.any(func(z): return z[0].distance_to(p) < z[2] + 6) or cachettes.any(func(z): return Vector2(z - c).length() < (50 if essai < 320 else 30)): continue
		if range(-1, 2).any(func(y): return range(-1, 2).any(func(x): return _imposes.has(c + Vector2i(x, y)) or not _sec(c + Vector2i(x, y), b))): continue
		if essai < 320 and b != 2 and bruit(c.x / 32.0, c.y / 32.0, graine + 14) < .5: continue   # de préférence là où les arbres sont serrés
		if range(3, d).all(func(i): return _sec(Vector2i((a + u * i).round()), b)): return c
	return Vector2i.ZERO
## Ni eau, ni étang, ni glace, ni pics, sans fabriquer le bloc
func _sec(c: Vector2i, b: int) -> bool:
	if not terre(c): return false
	if b == 2: return bruit(c.x / 8.0, c.y / 8.0, graine + 7) + (bruit(c.x / 16.0, c.y / 16.0, graine + 12) - .5) * .3 > .35
	var g := bruit(c.x / 32.0, c.y / 32.0, graine + 13) if b == 3 else .5; return g > .31 and g < .67
## Les Monts gelés sont une autre île, au nord de la mer (y négatif) : rien ne change donc sur la grande île, sauf le chemin du drakkar
func _tracer_monts() -> void:
	var a := Vector2i(isba.x, isba.y - 12); while a.y > 5 and not _au_large(a): a.y -= 1
	var b := Vector2i(512 + _de(5000, -50, 50), -24); while b.y > -120 and not range(1, 5).all(func(i): return not _mer_nord(b.x, b.y - i, bruit(b.x / 64.0, (b.y - i) / 64.0, graine + 11), bruit(b.x / 16.0, (b.y - i) / 16.0, graine + 12))): b.y -= 1
	quais = [a, b]; ygg = Vector2i(512 + _de(5001, -60, 60), -335 + _de(5002, -15, 15))
	for i in 2: entrees.append(Vector2i(512 + (1 if i else -1) * _de(5003 + i, 125, 200), -250 + _de(5005 + i, -55, 45)))
	clairs.append([centre(ygg), 8.5, 11.0]); clairs.append([centre(b - Vector2i(0, 7)), 4.0, 5.0])
func _au_large(c: Vector2i) -> bool: return range(3).all(func(i): return _mer(c.x, c.y - i, bruit(c.x / 64.0, (c.y - i) / 64.0, graine + 11), bruit(c.x / 16.0, (c.y - i) / 16.0, graine + 12)))
func _relier_monts() -> void:
	_chemin(isba + Vector2i(4, -5), quais[0] + Vector2i(0, 1), 29); route_nord = routes.size(); var q := quais[1] - Vector2i(0, 2); var pied := ygg + Vector2i(0, 3)
	_chemin(q, pied, 30); for i in 2: var e := entrees[10 + i] + Vector2i(0, 2); _chemin(q if Vector2(q - e).length() < Vector2(pied - e).length() else pied, e, 31 + i)
	for i in range(route_nord, routes.size()):   # des cairns le long des chemins, pour ne pas se perdre dans la neige
		var L := routes[i]; for k in range(20, L.size() - 12, 36): var n := (L[k + 1] - L[k - 1]).orthogonal().normalized() * (4.5 if k % 72 == 20 else -4.5); _decor(Vector2i((L[k] + n).round()), "cairn")
	for c in quais: for y in range(-4, 1) if c == quais[0] else range(0, 5): for x in range(-4, 5): _imposes[c + Vector2i(x, y)] = [1, "" if y or absi(x) > 1 else "drakkar_bord" if x else "drakkar"]
	for e in entrees: _imposes[e] = [0, "entree"]
	for y in range(-1, 2): for x in range(-1, 2): _imposes[ygg + Vector2i(x, y)] = [0, "ygg_bord" if x or y else "ygg"]
## Le marais, tout au nord : sa frontière passe loin des mines, et en laisse au moins une dans la forêt. Puis l'isba et les deux kourganes
func _tracer_marais(v: Vector2i) -> void:
	var base := 260; var note := -1e9; var ys := range(4, 8).map(func(i): return entrees[i].y)
	for b in range(170, 305, 5):
		var sud: int = ys.filter(func(y): return y > b + 24).size(); var ecart: int = ys.map(func(y): return absi(y - b)).min(); var n := minf(ecart, 30) * 3 - absf(b - 265) * .6 + mini(sud, 2) * 60
		if n > note: note = n; base = b
	_front2.resize(TAILLE); for x in TAILLE: _front2[x] = base + roundi((bruit(x / 32.0, .5, graine + 6) - .5) * 16)
	for i in range(4, 8):   # elle contourne les mines trop proches, sans jamais sauter de plus de deux cases d'un coup
		var e := entrees[i]; var d := e.y - front2(e.x); var manque := 14 - absi(d); if manque <= 0: continue
		for x in range(-30, 31): _front2[e.x + x] += roundi(manque * (1 - absf(x) / 30)) * (-1 if d >= 0 else 1)
	porte2.x = v.x + _de(2000, -40, 40); porte2.y = front2(porte2.x)
	for essai in 60:
		isba = Vector2i(porte2.x + _de(2010 + essai, -110, 110), porte2.y - _de(2080 + essai, 45, 90)); if _place_marais(isba): break
	clairs.append([centre(isba), 8.0, 10.0])
	for i in 2:
		var c := Vector2i.ZERO
		for essai in 240:   # un de chaque côté ; faute de place, n'importe où dans le marais, puis plus près des autres
			var cote := 1 if essai > 120 and essai % 2 else -1
			c = Vector2i(porte2.x + (-1 if i else 1) * cote * -1 * _de(2200 + i * 300 + essai, 24, 260), _de(2900 + i * 300 + essai, 60, porte2.y - 24)); var l := 40.0 if essai < 200 else 26.0
			if _place_marais(c) and Vector2(c - isba).length() > l and entrees.all(func(e): return Vector2(e - c).length() > l): break
		entrees.append(c)
func _place_marais(c: Vector2i) -> bool: return c.y < front2(c.x) - 20 and c.y > 20 and terre(c) and terre(c + Vector2i(0, 9)) and terre(c - Vector2i(0, 9)) and entrees.all(func(e): return Vector2(e - c).length() > 24)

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
func front2(x: int) -> int: return _front2[clampi(x, 0, TAILLE - 1)]   ## frontière du Marais slave, plus au nord encore
func monts_ouverts() -> bool: return vaincus.has("yaga")
static func _mer_nord(x: int, y: int, g64: float, g16: float) -> bool: return y > -10 or y < 10 - NORD or Vector2((x - 512) / 360.0, (y + 260) / 200.0).length() > .9 + (g64 - .5) * .3 + (g16 - .5) * .08
func marais_ouvert() -> bool: return habite or vaincus.has("roi")
static func _mer(x: int, y: int, g64: float, g16: float) -> bool: return mini(mini(x, y), TAILLE - 1 - maxi(x, y)) < 6 or Vector2(x - 512, y - 512).length() / 512 > .74 + (g64 - .5) * .42 + (g16 - .5) * .07
## Terre ou eau, sans fabriquer le bloc (pour la carte et le choix des lieux)
func terre(c: Vector2i) -> bool: return not _mer_nord(c.x, c.y, bruit(c.x / 64.0, c.y / 64.0, graine + 11), bruit(c.x / 16.0, c.y / 16.0, graine + 12)) if c.y < 0 else not (bruit(c.x / 32.0, c.y / 32.0, graine + 13) < .15 or _mer(c.x, c.y, bruit(c.x / 64.0, c.y / 64.0, graine + 11), bruit(c.x / 16.0, c.y / 16.0, graine + 12)))

static func bloc_de(c: Vector2i) -> Vector2i: return Vector2i(c.x >> 4, c.y >> 4)
func _bloc(k: Vector2i) -> Bloc:
	var b: Bloc = _blocs.get(k); if b: return b
	if _blocs.size() > 220: for vieux in _blocs.keys().slice(0, 90): _blocs.erase(vieux)   # les blocs quittés depuis longtemps se refabriquent au besoin
	b = Bloc.new(); b.s.resize(B * B); b.o.resize(B * B); b.d.resize(B * B)
	if k.y >= PLAFOND / B or k.x >= BORD_H.x / B: b.s.fill(6)
	elif k.x >= (DX - DPAS / 2) >> 4: _bloc_donjon(k, b)
	elif k.y < 0: _bloc_monts(k, b)
	else: _bloc_ile(k, b)
	if batis.has(k): for c in batis[k]: var v: Array = batis[k][c]; var i: int = (c.y & 15) * B + (c.x & 15); b.s[i] = v[0]; b.o[i] = v[1]; b.d[i] = v[2]
	if modifs:
		for i in B * B:
			var v = modifs.get(Vector2i(k.x * B + (i & 15), k.y * B + (i >> 4)))
			if v: b.s[i] = v[0]; b.o[i] = v[1]; b.d[i] = v[2]
	_blocs[k] = b
	return b
func _bloc_ile(k: Vector2i, b: Bloc) -> void:
	if k.x < 0 or k.y < 0 or k.x >= TAILLE / B or k.y >= TAILLE / B: b.s.fill(1); return
	var g64 := grille(k, 64, graine + 11); var g16 := grille(k, 16, graine + 12); var g32 := grille(k, 32, graine + 13); var g8 := grille(k, 8, graine + 7); var bois := grille(k, 32, graine + 14); var pre_ := grille(k, 32, graine + 15); var sorte := grille(k, 32, graine + 16); var ici := champ.distance_to(Vector2(k * B) + Vector2(8, 8)) < 22
	var mil := Vector2(k * B) + Vector2(8, 8); var pres := clairs.filter(func(l): return l[0].distance_to(mil) < 12 + l[2]); var porte := int(depart.x); var mare := depart + Vector2(-4, 13); var etangs := secs.has(k)   # vrai : pas d'étangs ici
	var coin := h(k.x, k.y, graine + 60); var champi := "champi" if coin < .4 else "girolle" if coin < .75 else "bolet"   # une seule sorte par bloc : un seul appel de dessin
	for x in B:
		var gx := k.x * B + x; var f := front(gx); var f2 := front2(gx)
		for y in B:
			var gy := k.y * B + y; var j := y * 17 + x; var i := y * B + x; var dist := 99.0; var sec := false; var net := false
			for l in pres: dist = l[0].distance_to(Vector2(gx + .5, gy + .5)); if dist < l[2]: sec = true; net = net or dist < l[1]
			var v = _imposes.get(Vector2i(gx, gy))
			if not sec and not (v and v[0] != 0) and (g32[j] < .15 or _mer(gx, gy, g64[j], g16[j])): b.s[i] = 1; continue
			if gy == f or gy == f + 1: b.o[i] = "portail" if absi(gx - porte) < 5 else "ronce"; continue
			if gy == f2 or gy == f2 + 1: b.o[i] = "portail2" if absi(gx - porte2.x) < 5 else "ronce"; continue
			if v and v[0] >= 0: b.s[i] = v[0]; b.o[i] = v[1]; continue
			if Vector2((gx - mare.x) / 1.4, gy - mare.y).length() < 2.6 + g8[j] and not v: b.s[i] = 1; continue
			var r := h(gx, gy, graine)
			if gy < f2: _case_marais(b, i, "luisant" if coin < .6 else "champi", r, g8[j] + (g16[j] - .5) * .3, g16[j], net, sec or v or etangs); continue
			var foret := gy < f
			if net: b.o[i] = "herbe" if r > .92 else "fleur" if r > .88 and not foret else ""
			elif r < ((.08 + g8[j] * .3) * (.45 + bois[j]) if foret else (g8[j] * .3 - .04) * (.1 + bois[j] * 1.5)): b.o[i] = "arbre" if not foret else "aulne" if g16[j] > .66 else "sapin"   # les aulnes poussent en bosquets
			elif r > .97: b.o[i] = "rocher"
			elif r > .9: b.o[i] = "champi" if not foret and r < .912 and bois[j] > .45 and coin < .35 else "herbe"   # en prairie, quelques bois à champignons
			elif r > .88 and (foret or bois[j] < .45): b.o[i] = "fleur" if not foret else "myrtillier" if r > .89 else champi
			elif foret or sec or v: pass
			elif bois[j] > .48 and r > .868 and coin > .6 and coin < .9: b.o[i] = "belle"   # à l'orée des bois
			else:   # champs de fleurs, clairsemés au bord ; r garde les arbres à leur place
				var f_ := (pre_[j] - .6) * 8; if ici: f_ = maxf(f_, 1.6 - champ.distance_to(Vector2(gx + .5, gy + .5)) / 6)
				if f_ > 0 and r > .88 - .55 * minf(f_, 1): b.o[i] = "marguerite" if ici or (sorte[j] > .4 and sorte[j] < .58) else "coquelicot" if sorte[j] < .5 else "bleuet"

## Marais : étangs à nénuphars, roseaux sur les rives, saules et aulnes, canneberges
func _case_marais(b: Bloc, i: int, champi: String, r: float, creux: float, g16: float, net: bool, au_sec: bool) -> void:
	if creux < .33 and not au_sec: b.s[i] = 1; b.o[i] = "nenuphar" if r > .86 else ""; return
	if net: b.o[i] = "herbe" if r > .94 else "roseau" if r > .9 else ""
	elif r < .02 + maxf(0, creux - .33) * .22: b.o[i] = "aulne" if g16 > .62 else "saule"
	elif creux < .42 and r > .5: b.o[i] = "roseau"
	elif r > .975: b.o[i] = "rocher"
	elif r > .93: b.o[i] = "herbe"
	elif r > .895: b.o[i] = "canneberge" if r > .905 else champi

## Monts gelés : neige, lacs pris par la glace, pics, épicéas et bouleaux, cristaux de givre, plaquebières
func _bloc_monts(k: Vector2i, b: Bloc) -> void:
	if k.x < 0 or k.x >= TAILLE / B or k.y < -NORD / B: b.s.fill(1); return
	var g64 := grille(k, 64, graine + 11); var g16 := grille(k, 16, graine + 12); var g32 := grille(k, 32, graine + 13); var g8 := grille(k, 8, graine + 7); var bois := grille(k, 32, graine + 14)
	var mil := Vector2(k * B) + Vector2(8, 8); var pres := clairs.filter(func(l): return l[0].distance_to(mil) < 12 + l[2])
	for x in B:
		var gx := k.x * B + x
		for y in B:
			var gy := k.y * B + y; var j := y * 17 + x; var i := y * B + x; var sec := false; var net := false
			for l in pres: var dist: float = l[0].distance_to(Vector2(gx + .5, gy + .5)); if dist < l[2]: sec = true; net = net or dist < l[1]
			var v = _imposes.get(Vector2i(gx, gy)); if v and v[0] >= 0: b.s[i] = v[0]; b.o[i] = v[1]; continue
			if not sec and not v and _mer_nord(gx, gy, g64[j], g16[j]): b.s[i] = 1; continue
			var r := h(gx, gy, graine)
			if g32[j] + (g8[j] - .5) * .12 < .24 and not sec and not v: b.s[i] = 7; b.o[i] = "cristal" if r > .988 else ""; continue
			if net: b.o[i] = "herbe" if r > .96 else "plaquebiere" if r > .945 else ""; continue
			if r < .14 and g32[j] > .68 and not v: b.o[i] = "pic"
			elif r < (.03 + g8[j] * .24) * (.25 + bois[j]): b.o[i] = "bouleau" if g16[j] > .62 else "epicea"
			elif r > .982: b.o[i] = "rocher"
			elif r > .966: b.o[i] = "cristal"
			elif r > .94: b.o[i] = "herbe"
			elif r > .918: b.o[i] = "plaquebiere"
			elif r > .9176: b.o[i] = "bonhomme"

# ---------- donjons ----------
static func sous_terre(p: Vector2) -> bool: return p.x >= DX - DPAS / 2.0
static func num_donjon(p: Vector2) -> int: return clampi(int((p.x - DX + 32) / DPAS), 0, NB_DONJONS - 1)
static func origine(i: int) -> Vector2i: return Vector2i(DX + i * DPAS, 64)
## Plan d'un donjon : salles d'une grille 3 x 3 reliées par des couloirs ; le coffre est dans la plus lointaine
func plan(i: int) -> Dictionary:
	if _plans.has(i): return _plans[i]
	var s := graine + 1000 * (i + 1); var centres := []; var tailles := []; var sol_ := PackedByteArray(); sol_.resize(DCOTE * DCOTE); var obj := {}
	for k in 9: centres.append(Vector2i(12 + k % 3 * 20 + int(h(k, 1, s) * 5) - 2, 12 + k / 3 * 20 + int(h(k, 2, s) * 5) - 2)); tailles.append(Vector2i(3 + int(h(k, 3, s) * 3), 3 + int(h(k, 4, s) * 3)))
	var feuilles := {}; var prof := {7: 0}; var pile := [7]; var loin := 7; var n := 0
	while pile and prof.size() < 7:
		var k: int = pile[-1]; var suite := []; n += 1
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]: var q: Vector2i = Vector2i(k % 3, k / 3) + d; if q.x >= 0 and q.x < 3 and q.y >= 0 and q.y < 3 and not prof.has(q.y * 3 + q.x): suite.append(q.y * 3 + q.x)
		if suite.is_empty(): pile.pop_back(); continue
		var m: int = suite[int(h(n, 5, s) * suite.size())]; prof[m] = prof[k] + 1; feuilles[m] = true; feuilles.erase(k); pile.append(m); if prof[m] > prof[loin]: loin = m
		var a: Vector2i = centres[k]; var b: Vector2i = centres[m]
		for x in range(mini(a.x, b.x) - 1, maxi(a.x, b.x) + 2): for y in range(-1, 2): sol_[(a.y + y) * DCOTE + x] = 5
		for y in range(mini(a.y, b.y) - 1, maxi(a.y, b.y) + 2): for x in range(-1, 2): sol_[y * DCOTE + b.x + x] = 5
	for k in prof:
		var c: Vector2i = centres[k]; var z: Vector2i = tailles[k]; var champi := "luisant" if h(k, 7, s) < .5 else "champi"
		for y in range(-z.y, z.y + 1):
			for x in range(-z.x, z.x + 1):
				var q := c + Vector2i(x, y); sol_[q.y * DCOTE + q.x] = 5; var r := h(q.x, q.y, s + 6)
				if maxi(absi(x), absi(y)) < 3: continue
				if r > .9: obj[q] = champi
				elif r < .04: obj[q] = "rocher"
				elif r < .075: obj[q] = "jarre"
	# coffrets : au fond des culs-de-sac, ou dans une salle du milieu s'il n'y en a pas
	feuilles.erase(loin); var culs := feuilles.keys(); if culs.is_empty(): culs = prof.keys().filter(func(k): return k != 7 and k != loin and prof[k] == prof[loin] - 2)
	var coffrets := culs.slice(0, 2).map(func(k): return centres[k] + Vector2i(2, -2)); for c in coffrets: obj[c] = "coffret"
	var sans := [sol_.duplicate(), obj.duplicate()]; var cache := _salle_secrete(centres, prof, sol_, obj); _parois(sol_, obj); var voile := {}
	if cache:   # tant que le mur fissuré tient, tout ce que la salle secrète ajoute reste du vide, et ses propres murs aussi
		_parois(sans[0], sans[1]); obj[cache[0]] = "fissure"
		for y in DCOTE: for x in DCOTE: var c := Vector2i(x, y); if c != cache[0] and (sol_[y * DCOTE + x] != sans[0][y * DCOTE + x] or obj.get(c, "") != sans[1].get(c, "")): voile[c] = true
	obj[centres[7]] = "sortie"; obj[centres[loin]] = "coffre"; var o := origine(i)
	_plans[i] = {"s": sol_, "o": obj, "depart": centre(o + centres[7]) + Vector2(0, 1.4), "sortie": o + centres[7], "coffre": o + centres[loin], "coffrets": coffrets.map(func(c): return o + c), "voile": voile, "fissure": o + cache[0] if cache else Vector2i.ZERO, "secret": o + cache[1] if cache else Vector2i.ZERO}
	return _plans[i]
func _parois(sol_: PackedByteArray, obj: Dictionary) -> void:
	for y in range(1, DCOTE - 1):
		for x in range(1, DCOTE - 1):
			if sol_[y * DCOTE + x]: continue
			for v in range(-1, 2): for u in range(-1, 2): if sol_[(y + v) * DCOTE + x + u] == 5: obj[Vector2i(x, y)] = "paroi"
## Vrai pour une case qui n'apparaît qu'une fois le mur fissuré cassé
func voilee(c: Vector2i) -> bool: return sous_terre(centre(c)) and plan(num_donjon(centre(c))).voile.has(c - origine(num_donjon(centre(c))))
func _devoiler(f: Vector2i) -> void:
	var i := num_donjon(centre(f)); var p := plan(i); if p.fissure != f: return
	for l in p.voile:
		var c: Vector2i = origine(i) + l; if modifs.has(c): continue
		var b := _bloc(bloc_de(c)); var n := (c.y & 15) * B + (c.x & 15); b.s[n] = 5 if p.s[l.y * DCOTE + l.x] else 6; b.o[n] = p.o.get(l, ""); change.emit(c)
## Une des deux cases vides de la grille devient une petite salle, reliée par un couloir d'une case que ferme un mur fissuré. Renvoie [fissure, coffret], ou rien si elle toucherait une autre salle
func _salle_secrete(centres: Array, prof: Dictionary, sol_: PackedByteArray, obj: Dictionary) -> Array:
	for k in 9:
		if prof.has(k): continue
		for d: Vector2i in COTES:
			var v := Vector2i(k % 3, k / 3) + d; if v.x < 0 or v.x > 2 or v.y < 0 or v.y > 2 or not prof.has(v.y * 3 + v.x): continue
			var a: Vector2i = centres[v.y * 3 + v.x]; var b: Vector2i = centres[k]; var L: Array[Vector2i] = [a]
			while L[-1] != b: var q := L[-1]; L.append(q + Vector2i(signi(b.x - q.x), 0) if (q.x != b.x if d.x else q.y == b.y) else q + Vector2i(0, signi(b.y - q.y)))
			var n := 0; for i in L.size(): if sol_[L[i].y * DCOTE + L[i].x]: n = i + 1
			var neuf := {}; for i in range(n + 1, L.size()): neuf[L[i]] = true
			for y in range(-2, 3): for x in range(-2, 3): neuf[b + Vector2i(x, y)] = true
			if n >= L.size() - 3 or neuf.keys().any(func(c): return range(-1, 2).any(func(y): return range(-1, 2).any(func(x): return sol_[(c.y + y) * DCOTE + c.x + x] == 5))): continue
			for c in neuf: sol_[c.y * DCOTE + c.x] = 5
			sol_[L[n].y * DCOTE + L[n].x] = 5; obj[b] = "coffret"; for c in [Vector2i(-2, -2), Vector2i(2, 2)]: obj[b + c] = "jarre"
			for c in [Vector2i(2, -2), Vector2i(-2, 2)]: obj[b + c] = "luisant"
			return [L[n], b]
	return []
func _bloc_donjon(k: Vector2i, b: Bloc) -> void:
	b.s.fill(6); var i := (k.x * B - DX) / DPAS; if i >= NB_DONJONS: return
	var l := k * B - origine(i); if l.x < 0 or l.y < 0 or l.x >= DCOTE or l.y >= DCOTE: return
	var p := plan(i); var clos: bool = not modifs.has(p.fissure)
	for y in B:
		for x in B:
			var c := l + Vector2i(x, y); var n := y * B + x; if clos and p.voile.has(c): continue   # du vide, comme autour
			b.s[n] = 5 if p.s[c.y * DCOTE + c.x] else 6; b.o[n] = p.o.get(c, "")

func sol(c: Vector2i) -> int: return _bloc(Vector2i(c.x >> 4, c.y >> 4)).s[(c.y & 15) * B + (c.x & 15)]
func brut(c: Vector2i) -> String: return _bloc(Vector2i(c.x >> 4, c.y >> 4)).o[(c.y & 15) * B + (c.x & 15)]
func date(c: Vector2i) -> float: return _bloc(Vector2i(c.x >> 4, c.y >> 4)).d[(c.y & 15) * B + (c.x & 15)]

## Objet réellement présent maintenant (repousse, passage ouvert)
func objet(c: Vector2i) -> String:
	var k := brut(c)
	if k == "": return k
	if k == "portail" and boss1: return ""
	if k == "portail2" and marais_ouvert(): return ""
	if k == "isba_bord" and isba_levee(): return ""
	var r = Donnees.OBJ[k].get("regrow")
	return r[0] if r and t - date(c) > r[1] else k
func isba_levee() -> bool: return modifs.has(isba) and modifs[isba][1] == "isba_vide"   ## la maison est partie se battre
func stade(c: Vector2i) -> int: return clampi(int((t - date(c)) / Donnees.POUSSE), 0, 3)

func poser(c: Vector2i, s: int, o: String, d := 0.0) -> void:
	var perce := brut(c) == "fissure" and o == ""; modifs[c] = [s, o, d]; var b := _bloc(bloc_de(c)); var i := (c.y & 15) * B + (c.x & 15)
	b.s[i] = s; b.o[i] = o; b.d[i] = d
	_noter(c, s, o, d)
	change.emit(c)
	if perce: _devoiler(c)
func _noter(c: Vector2i, s: int, o: String, d: float) -> void:
	if o in ["feu", "cheminee"]: feux[c] = true
	else: feux.erase(c)
	if o == "passage": passages[c] = teinte(d)
	else: passages.erase(c)
	if o == "bahut": bahuts[c] = true
	else: bahuts.erase(c)
	if o == "tableau": tableaux[c] = true
	else: tableaux.erase(c)
	if o in ["lanterne", "astre", "lampion"]: lampes[c] = true
	else: lampes.erase(c)
	if c.x >= SOCLE.x:
		if o == "socle": socles[c - SOCLE] = clampf(d, -.1, 4)
		else: socles.erase(c - SOCLE)
	elif c.x >= BORD_H.x: _ranger(aretes, c, o != "")
	elif c.y >= PLAFOND: _ranger(hauts, c, o != "" or s != 6)
static func _ranger(D: Dictionary, c: Vector2i, plein: bool) -> void:
	var k := bloc_de(au_sol_c(c))
	if plein: D.get_or_add(k, {})[c] = true
	elif D.has(k): D[k].erase(c); if D[k].is_empty(): D.erase(k)

## Ajoute n objets dans un coffre, ou en retire si n < 0. Renvoie ce qui a vraiment bougé
func mettre(c: Vector2i, k: String, n: int) -> int:
	var D: Dictionary = reserves.get(c, {}); var avant: int = D.get(k, 0); var fait := fixer(c, k, avant + n) - avant
	if fait and brut(c) == "pose": change.emit(c)   # un tas par terre montre ce qu'il contient
	return fait
func fixer(c: Vector2i, k: String, n: int) -> int:
	n = clampi(n, 0, RESERVE_MAX); var D: Dictionary = reserves.get_or_add(c, {}); if n: D[k] = n
	else: D.erase(k)
	if D.is_empty(): reserves.erase(c)
	return n
const RESERVE_MAX := 1000000

# ---------- niveaux et constructions ----------
static func niveau(p: Vector2) -> int: return clampi(floori((p.y + HAUT - PLAFOND) / HAUT), 0, Donnees.ETAGES + 1)
static func au_sol(p: Vector2) -> Vector2: return Vector2(p.x, p.y - niveau(p) * HAUT)
static func niveau_c(c: Vector2i) -> int: return clampi((c.y + HAUT - PLAFOND) >> 11, 0, Donnees.ETAGES + 1)
static func au_sol_c(c: Vector2i) -> Vector2i: return Vector2i(c.x & 4095 if c.x >= BORD_H.x else c.x, c.y - niveau_c(c) * HAUT)
static func plancher(s: int) -> bool: return s == 4 or s >= 16
static func matiere(s: int) -> int: return s & 3 if s >= 16 else 0
static func tapis(s: int) -> int: return (s - 16) >> 2 if s >= 16 else 0
static func sol_bati(m: int, p := 0) -> int: return 16 + m + 4 * p if m or p else 4
## Le bord entre la case c et sa voisine c + v
static func arete(c: Vector2i, v: Vector2i) -> Vector2i: return c + BORD_H if v == Vector2i.UP else c + v + BORD_H if v == Vector2i.DOWN else c + BORD_V if v == Vector2i.LEFT else c + v + BORD_V
static func est_arete(e: Vector2i) -> bool: return e.x >= BORD_H.x and e.x < SOCLE.x
static func debout(e: Vector2i) -> bool: return e.x >= BORD_V.x   ## bord ouest : le mur va du nord au sud
## Les deux cases que ce bord sépare
static func deux_cotes(e: Vector2i) -> Array[Vector2i]: var c := e - (BORD_V if debout(e) else BORD_H); return [c, c + (Vector2i.LEFT if debout(e) else Vector2i.UP)]
## Milieu d'une case ou d'un bord, en position du monde
static func milieu(c: Vector2i) -> Vector2: return centre(c) if c.x < BORD_H.x else Vector2(c - BORD_V) + Vector2(0, .5) if debout(c) else Vector2(c - BORD_H) + Vector2(.5, 0)
## Bord le plus proche d'un point
static func arete_visee(p: Vector2) -> Vector2i:
	var c := case_de(p); var q := p - Vector2(c); var L := [q.y, 1 - q.x, 1 - q.y, q.x]; return arete(c, COTES[L.find(L.min())])
func bord(c: Vector2i, v: Vector2i) -> String: return brut(arete(c, v))
func cloison(c: Vector2i, v: Vector2i) -> bool: return brut(arete(c, v)) in Donnees.PAROIS
## Cases d'une pièce fermée par des murs, vide si elle est ouverte. À l'étage, le vide ouvre la pièce
func piece(c: Vector2i) -> Array[Vector2i]:
	var haut := niveau_c(c) > 0; var rien: Array[Vector2i] = []; if haut and sol(c) == 6 and brut(c) != "tremie": return rien
	var L: Array[Vector2i] = [c]; var vu := {c: true}; var i := 0
	while i < L.size():
		for v in COTES:
			var x: Vector2i = L[i] + v; if vu.has(x) or cloison(L[i], v): continue
			if L.size() >= Donnees.PIECE_MAX or (haut and sol(x) == 6 and brut(x) != "tremie"): return rien
			vu[x] = true; L.append(x)
		i += 1
	return L
## Vrai si ce point est dans un enclos dont une bête ne peut pas sortir
func enclos(p: Vector2) -> bool: return not pre(case_de(p)).is_empty()
## Cases de l'enclos qui contient c, vide s'il est ouvert. dehors : cases qu'on sait déjà ouvertes, complétées au passage
func pre(c: Vector2i, dehors := {}) -> Array[Vector2i]:
	var L: Array[Vector2i] = [c]; var vu := {c: true}; var i := 0
	while i < L.size():
		for v in COTES:
			var x: Vector2i = L[i] + v; if vu.has(x) or bord(L[i], v) in Donnees.BORDS or solide(centre(x), true): continue
			if L.size() >= PIECE_ENCLOS or dehors.has(x): dehors.merge(vu); return [] as Array[Vector2i]
			vu[x] = true; L.append(x)
		i += 1
	return L
## Parties d'avant la 0.18 : une clôture occupait toute une case. La ligne garde sa forme et passe sur les bords (nord et ouest de ses cases) ; un enclos fermé le reste toujours
func _amincir() -> void:
	var F := {}; for c in modifs: if c.x < BORD_H.x and modifs[c][1] in Donnees.CLOTURES: F[c] = modifs[c][1]
	if F.is_empty(): return
	var pres := []; var vus := {}; var dehors := {}   # enclos fermés, avant de toucher à quoi que ce soit
	for c in F: for v in COTES:
		var x: Vector2i = c + v; if F.has(x) or vus.has(x) or dehors.has(x) or solide(centre(x), true): continue
		var L := pre(x, dehors); if L: pres.append(L)
		for y in L: vus[y] = true
	var B := {}; var mettre := func(c: Vector2i, v: Vector2i, k: String): var e := arete(c, v); if brut(e) == "" and B.get(e) != "portillon": B[e] = k
	const E := Vector2i.RIGHT; const S := Vector2i.DOWN; const N := Vector2i.UP; const O := Vector2i.LEFT
	for c in F:
		var k: String = F[c]; var e := F.has(c + E); var s := F.has(c + S); var n := F.has(c + N); var o := F.has(c + O)
		# un portillon garde une seule place ; en bout de ligne, il prend celle de la clôture d'avant
		if e: mettre.call(c, N, "portillon" if k == "portillon" or (F[c + E] == "portillon" and not F.has(c + E + E) and (F.has(c + E + S) or F.has(c + E + N))) else "cloture")
		if s: mettre.call(c, O, "portillon" if (k == "portillon" and not e) or (F[c + S] == "portillon" and not F.has(c + S + S) and (F.has(c + S + E) or F.has(c + S + O)) and not F.has(c + S + E)) else "cloture")
		if not e and not s and not (n and o):   # bout de ligne, ou clôture seule
			if n: mettre.call(c, O, k)
			else: mettre.call(c, N, k)
		if not e and not s and F.has(c + E + S): mettre.call(c, N, k); mettre.call(c + E, O, "cloture")
		if not o and not s and F.has(c + O + S): mettre.call(c, O, k); mettre.call(c + O + S, N, "cloture")
	for c in F: poser(c, sol(c), "")
	for e in B: poser(e, 6, B[e])
	for L in pres:   # bordé d'eau, de murs ou de rochers, il pourrait s'être ouvert : on le referme là où étaient ses clôtures
		if pre(L[0]): continue
		for c in L: for v in COTES: if F.has(c + v) and bord(c, v) == "": poser(arete(c, v), 6, F[c + v])
const PIECE_ENCLOS := 150
func a_porte(L: Array[Vector2i]) -> bool: return L.any(func(c): return COTES.any(func(v): return brut(arete(c, v)) == "porte"))
## Cases couvertes de la maison qui contient c, au niveau juste sous le toit, toutes pièces comprises. Vide si rien n'est couvert
func maison(c: Vector2i) -> Array[Vector2i]:
	var L: Array[Vector2i] = []; while niveau_c(c) < Donnees.ETAGES and (plancher(sol(c + DESSUS)) or brut(c + DESSUS) == "tremie"): c += DESSUS
	if brut(c + DESSUS) != "toit": return L
	L.append(c); var vu := {c: true}; var i := 0
	while i < L.size() and L.size() < 600:
		for v in COTES: var x: Vector2i = L[i] + v; if not vu.has(x) and brut(x + DESSUS) == "toit": vu[x] = true; L.append(x)
		i += 1
	return L
## Vrai si cette case est dans une maison finie : murs fermés, porte, plancher et toit
func dedans(c: Vector2i) -> bool:
	if not plancher(sol(c)) or not couvert(centre(c)): return false
	var L := piece(c); return not L.is_empty() and (niveau_c(c) > 0 or a_porte(L))
## Vrai si cette case est hors de toute maison : ni toit au-dessus, ni murs fermés autour
func dehors(c: Vector2i) -> bool: return not couvert(centre(c)) and piece(c).is_empty()
## Vrai si un mur sépare deux points proches
func separe(a: Vector2, b: Vector2) -> bool:
	if not aretes.has(bloc_de(au_sol_c(case_de(a)))) and not aretes.has(bloc_de(au_sol_c(case_de(b)))): return false
	var n := ceili(a.distance_to(b) / .2); var c := case_de(a)
	for i in range(1, n + 1):
		var x := case_de(a.lerp(b, i / float(n))); var d := x - c; if d == Vector2i.ZERO: continue
		if d.x and cloison(c, Vector2i(d.x, 0)): return true
		if d.y and cloison(c + Vector2i(d.x, 0), Vector2i(0, d.y)): return true
		c = x
	return false
const ARRETE := ["mur", "fenetre", "cloture"]   ## bords qui arrêtent aussi le joueur ; portes et portillons n'arrêtent que les bêtes
const EPAIS := .07   ## demi-épaisseur d'un mur
func _touche_mur(p: Vector2, r: float, bete: bool) -> bool:
	var x := r + EPAIS; var y := r * .6 + EPAIS; var q := au_sol(p)
	if not (aretes.has(bloc_de(case_de(q - Vector2(x, y)))) or aretes.has(bloc_de(case_de(q + Vector2(x, y)))) or aretes.has(bloc_de(case_de(q + Vector2(x, -y)))) or aretes.has(bloc_de(case_de(q + Vector2(-x, y))))): return false
	for i in range(ceili(p.x - x), floori(p.x + x) + 1): for j in range(floori(p.y - y), floori(p.y + y) + 1): var k := brut(Vector2i(i, j) + BORD_V); if k in ARRETE or (bete and k in Donnees.BORDS): return true
	for j in range(ceili(p.y - y), floori(p.y + y) + 1): for i in range(floori(p.x - x), floori(p.x + x) + 1): var k := brut(Vector2i(i, j) + BORD_H); if k in ARRETE or (bete and k in Donnees.BORDS): return true
	return false
static func teinte(d: float) -> int: return int(d) & 15
static func quart(d: float) -> int: return int(d) >> 4 & 3
static func vers_quart(q: int) -> Vector2i: return [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)][q]
## Vrai si une construction couvre ce point : on est à l'intérieur
func couvert(p: Vector2) -> bool:
	var c := case_de(p); if not hauts.has(bloc_de(au_sol_c(c))): return false
	for n in range(niveau_c(c) + 1, Donnees.ETAGES + 2): if sol(c + DESSUS * (n - niveau_c(c))) != 6 or brut(c + DESSUS * (n - niveau_c(c))) != "": return true
	return false
## Escalier, vu d'en bas (« escalier ») ou d'en haut (« tremie ») : avancée de 0 (pied) à 1 (sommet), et écart au milieu
func _marches(p: Vector2) -> Vector2:
	var c := case_de(p); var f := Vector2(-vers_quart(quart(date(c)))); var q := p - centre(c); return Vector2(q.dot(f) + .5, absf(q.cross(f)))
## Hauteur gagnée dans un escalier, comptée depuis le niveau du point (négative en haut de la trémie)
func montee(p: Vector2) -> float:
	var k := brut(case_de(p)); return _marches(p).x if k == "escalier" else _marches(p).x - 1 if k == "tremie" else 0.0
## Change de niveau au milieu d'un escalier, et retombe si le plancher a disparu
func suivre_niveau(p: Vector2) -> Vector2:
	var k := brut(case_de(p))
	if k == "escalier" and _marches(p).x > .5: return p + Vector2(DESSUS)
	if k == "tremie" and _marches(p).x < .42: return p - Vector2(DESSUS)
	return p - Vector2(DESSUS) if niveau(p) > 0 and sol(case_de(p)) == 6 and k != "tremie" else p

static func case_de(p: Vector2) -> Vector2i: return Vector2i(floori(p.x), floori(p.y))
static func centre(c: Vector2i) -> Vector2: return Vector2(c) + Vector2(.5, .5)
func biome(p: Vector2) -> int:
	p = au_sol(p); if sous_terre(p): return 3 if num_donjon(p) >= 10 else num_donjon(p) / 4
	if p.y < 0: return 3
	return 0 if p.y >= front(floori(p.x)) else 1 if p.y >= front2(floori(p.x)) else 2
## Nom du lieu, pour l'affichage
func lieu(p: Vector2) -> String: var i := village(p); return villages[i].nom if i >= 0 else (Donnees.DONJONS if sous_terre(p) else Donnees.BIOMES)[biome(p)]

## Numéro du village qui contient ce point, à marge cases près, ou -1
func village(p: Vector2, marge := .5) -> int:
	p = au_sol(p); for i in villages.size(): var q := p - centre(villages[i].c); if maxf(absf(q.x), absf(q.y)) < villages[i].demi + marge: return i
	return -1
const TRAVERSES := ["arbre", "sapin", "aulne", "saule", "epicea", "bouleau", "rocher", "cristal", "troll_pierre", "menhir", "cairn"]   ## ce qu'une ombre traverse
func solide(p: Vector2, bete := false) -> bool:
	var c := case_de(p); var s := sol(c)
	if s == 1: return bete or not nage or c.x < 8 or maxi(c.x, c.y) > TAILLE - 8 or absi(c.y) < 8 or c.y < 8 - NORD
	var k := objet(c)
	if k == "escalier" or k == "tremie":   # deux rampes sur les côtés ; fermé derrière en bas, devant en haut
		var m := _marches(p); return bete or m.y > .36 or (m.x > .8 if k == "escalier" else m.x < .12)
	if s == 6: return true
	if k == "" or (ombre and not bete and k in TRAVERSES): return false
	var o: Dictionary = Donnees.OBJ[k]; var m := o.has("mobSolid")
	if not o.has("solid") and not (bete and m): return false
	if o.has("plein") or (bete and k == "cloture") or k == "ronce" or k == "portail" or k == "portail2" or m: return true
	var q := p - Vector2(c)
	return q.x > .16 and q.x < .84 and q.y > .22 and q.y < .9   # troncs et rochers : plus étroits que la case
func libre(p: Vector2, r: float, bete := false) -> bool:
	return not (_touche_mur(p, r, bete) or solide(p + Vector2(-r, -r * .6), bete) or solide(p + Vector2(r, -r * .6), bete) or solide(p + Vector2(-r, r * .6), bete) or solide(p + Vector2(r, r * .6), bete))
## Déplacement avec glissement le long des obstacles. Renvoie [position, chemin libre ?]
func bouger(p: Vector2, d: Vector2, r: float, bete := false) -> Array:
	if d.length() > .3:   # par petits pas, pour ne pas sauter par-dessus un mur
		var n := ceili(d.length() / .3); var tout := true
		for i in n: var q := bouger(p, d / n, r, bete); p = q[0]; tout = tout and q[1]
		return [p, tout]
	if not libre(p, r, bete): return [p + d, true]
	var ok := true
	if libre(p + Vector2(d.x, 0), r, bete): p.x += d.x
	else: ok = false
	if libre(p + Vector2(0, d.y), r, bete): p.y += d.y
	else: ok = false
	return [p, ok]

## Portail suivant de la même couleur, ou null s'il est seul
func autre_passage(c: Vector2i):
	var L := passages.keys().filter(func(x): return passages[x] == passages.get(c, -1)); L.sort(); var i := L.find(c); return L[(i + 1) % L.size()] if i >= 0 and L.size() > 1 else null
func defi(cle: String) -> float: return Donnees.DIFFICULTES[difficulte][cle]
func vitesse() -> float: return Donnees.RYTHMES[rythme][1]
func est_nuit() -> bool: return fmod(t, Donnees.JOUR) > Donnees.NUIT
func feu_proche(p: Vector2, d: float):
	for c in feux: if centre(c).distance_to(p) < d: return centre(c)
	return null

func _lieux(villes: bool) -> Array: return villages.filter(func(v): return v.ville() == villes).map(func(v): return v.c)
func exporter() -> Dictionary: return {"v": 4, "natal": natal, "hameaux": _lieux(false), "cites": _lieux(true), "secs": secs.keys(), "habite": habite, "graine": graine, "t": t, "rythme": rythme, "difficulte": difficulte, "boss1": boss1, "vaincus": vaincus.keys(), "modifs": modifs, "reserves": reserves, "animaux": animaux.filter(func(m): return m.ami()).map(func(m): return m.fiche())}
## Relit un monde reçu ou sauvé. Renvoie null si les données sont abîmées.
static func importer(s) -> Monde:
	if not (s is Dictionary and s.get("graine") is int and s.graine >= 0 and s.graine < Codes.NB and s.get("modifs") is Dictionary): return null
	var w := Monde.new(s.graine, false); w.natal = s.get("natal") is bool and s.natal; w.t = float(s.get("t", 20.0)); if s.get("rythme") is int: w.rythme = clampi(s.rythme, 0, Donnees.RYTHMES.size() - 1)
	if s.get("difficulte") is String and Donnees.DIFFICULTES.has(s.difficulte): w.difficulte = s.difficulte
	w.boss1 = bool(s.get("boss1", false)); w.noter_vaincus(s.get("vaincus")); var vieux: bool = s.get("v") == 1; w.ancien = vieux or s.get("v") == 2
	if s.get("animaux") is Array: for v in s.animaux.slice(0, Animaux.MAX_AMIS): var m := Animaux.lire(v); if m: w.animaux.append(m)
	for c in s.modifs:
		var v = s.modifs[c]
		if not (c is Vector2i and modif_valide(v)): continue
		if vieux: if Vector2(c - VIEUX_DEPART).length() > 15: continue   # petite île d'avant la 0.3 : le village déménage avec ses constructions
		if vieux: c += case_de(w.depart) - VIEUX_DEPART
		w.modifs[c] = [v[0], v[1], float(v[2])]; w._noter(c, v[0], v[1], float(v[2]))
	if s.get("reserves") is Dictionary:
		for c in s.reserves: if c is Vector2i and s.reserves[c] is Dictionary: for k in s.reserves[c]: if k is String and Donnees.est_objet(k) and s.reserves[c][k] is int: w.fixer(c, k, s.reserves[c][k])
	if s.get("v") == 4:
		w.habite = bool(s.get("habite", false)); if s.get("secs") is Array: for k in s.secs.slice(0, 4096): if k is Vector2i: w.secs[k] = true
	else:   # monde d'avant le marais : aucun étang autour de ce qui y est déjà bâti, et le passage reste ouvert
		for c in w.modifs:
			var m: Array = w.modifs[c]; var q := au_sol_c(c); if c.x >= SOCLE.x or q.x >= TAILLE or q.y >= w.front2(q.x) + 2 or not (plancher(m[0]) or m[0] == 2 or (m[1] != "" and Donnees.OBJ[m[1]].has("built"))): continue
			w.habite = true; for y in range(-1, 2): for x in range(-1, 2): w.secs[bloc_de(q) + Vector2i(x, y)] = true
	var S = Villages.lire(w, s.get("hameaux"))
	if S == null:   # monde d'avant les villages : ils s'installent loin de tout ce qui est bâti, et les souches de l'endroit disparaissent
		S = Villages.choisir(w, w._construit()); w._nettoyer(S, Villages.DEMI)
	Villages.fonder(w, S); w._cacher(); S = Villages.lire(w, s.get("cites"), 4)
	if S == null: S = Villages.choisir_villes(w, w._construit()); w._nettoyer(S, Villages.VILLE)   # monde d'avant les villes : pareil
	Villages.fonder_villes(w, S); w._blocs.clear(); w._amincir()
	return w
## Cases au sol de tout ce que les joueurs ont bâti ou semé
func _construit() -> Array: return modifs.keys().filter(func(c): var m: Array = modifs[c]; return c.x < SOCLE.x and (plancher(m[0]) or m[0] == 2 or (m[1] != "" and (Donnees.OBJ[m[1]].has("built") or Donnees.OBJ[m[1]].has("crop"))))).map(au_sol_c)
func _nettoyer(S: Array[Vector2i], d: int) -> void: for c in modifs.keys(): if S.any(func(v): return maxi(absi(c.x - v.x), absi(c.y - v.y)) <= d): modifs.erase(c)
## Ajoute des boss vaincus reçus ou relus. Vrai s'il y a du nouveau
func noter_vaincus(L) -> bool:
	var n := vaincus.size()
	if L is Array: for k in L: if k is String and Donnees.MOBS.has(k) and Donnees.MOBS[k].has("boss"): vaincus[k] = true
	return vaincus.size() > n
## Numéro du donjon dont c'est le coffre, ou -1
func donjon_du_coffre(c: Vector2i) -> int: var i := num_donjon(centre(c)); return i if sous_terre(centre(c)) and plan(i).coffre == c else -1
func est_secret(c: Vector2i) -> bool: return sous_terre(centre(c)) and plan(num_donjon(centre(c))).secret == c
const VIEUX_DEPART := Vector2i(36, 50)
static func modif_valide(v) -> bool: return v is Array and v.size() == 3 and v[0] is int and ((v[0] >= 0 and v[0] <= 7) or (v[0] >= 16 and v[0] < 44)) and v[1] is String and (v[1] == "" or Donnees.OBJ.has(v[1])) and (v[2] is float or v[2] is int) and is_finite(v[2])
