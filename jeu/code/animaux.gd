class_name Animaux
## ANIMAUX GENTILS : apprivoiser, nourrir, récolter, naissances, suivre. Seul l'hôte les fait vivre ; les autres reçoivent fiches et positions.
## Les animaux apprivoisés sont sauvés avec le monde (Monde.animaux) ; les sauvages apparaissent autour des joueurs.
## États : 0 immobile, 1 marche, 2 broute, 3 mange ce qu'on lui donne, 4 dort

class Animal:
	var id := 0; var k := ""; var p := Vector2.ZERO; var a := 0.0; var nom := ""
	var prive := 0          ## repas donnés ; apprivoisé à partir de « amis »
	var ne := ADULTE        ## heure de naissance
	var repas := -1.0       ## heure du dernier repas, -1 = a faim
	var petit := ADULTE     ## heure de son dernier petit
	var suit := 0           ## joueur suivi, 0 = personne
	var base := Vector2.ZERO ## là où il vit quand il ne suit personne
	var s := 0; var c := 1.0; var d := Vector2.ZERO; var bloque := 0.0; var mord := 0.0; var but := Vector2.ZERO; var saut := 0.0; var att := 0.0
	func def() -> Dictionary: return Donnees.ANIMAUX[k]
	func ami() -> bool: return prive >= def().amis
	func age(t: float) -> float: return clampf((t - ne) / Donnees.JOUR, 0, 1)   ## 1 = adulte
	func faim(t: float) -> bool: return s != 3 and (not ami() or (age(t) >= 1 and repas < 0))
	func pret(t: float) -> bool: return ami() and repas >= 0 and t - repas >= def().attente
	func fiche() -> Array: return [id, k, p, a, nom, prive, ne, repas, petit, suit, base]

const ADULTE := -1e6
const MAX_AMIS := 24       ## animaux apprivoisés par monde
const LOIN := 40.0         ## au-delà, un animal ne bouge plus : il ne coûte rien
static var _id := 0

static func nouvel(k: String, p: Vector2) -> Animal: var m := Animal.new(); _id += 1; m.id = _id; m.k = k; m.p = p; m.but = p; m.base = p; m.a = randf() * TAU; return m
## Relit une fiche sauvée ou reçue ; null si elle est abîmée
static func lire(v) -> Animal:
	if not (v is Array and v.size() == 11 and v[0] is int and v[0] > 0 and v[1] is String and Donnees.ANIMAUX.has(v[1]) and v[2] is Vector2 and v[2].is_finite() and v[3] is float and v[4] is String and v[5] is int and v[6] is float and v[7] is float and v[8] is float and v[9] is int and v[10] is Vector2 and v[10].is_finite()): return null
	if not (is_finite(v[3]) and is_finite(v[6]) and is_finite(v[7]) and is_finite(v[8])): return null
	var m := Animal.new(); m.id = v[0]; m.k = v[1]; m.p = v[2]; m.but = v[2]; m.a = v[3]; m.nom = v[4].left(14); m.prive = clampi(v[5], 0, 9); m.ne = v[6]; m.repas = v[7]; m.petit = v[8]; m.suit = v[9]; m.base = v[10]; _id = maxi(_id, m.id); return m
static func trouver(w: Monde, id: int) -> Animal:
	for m in w.animaux: if m.id == id: return m
	return null

## Animaux sauvages autour des joueurs. Renvoie les nouveaux venus
static func apparaitre(w: Monde, joueurs: Array[Vector2]) -> Array[Animal]:
	var neufs: Array[Animal] = []; var sauvages := 0
	for i in range(w.animaux.size() - 1, -1, -1):
		var m := w.animaux[i]; if m.ami(): continue
		if joueurs.all(func(j): return j.distance_to(m.p) > 30): w.animaux.remove_at(i)
		else: sauvages += 1
	var plus: int = Evenements.fiche(w).get("animaux", 1)
	if joueurs.is_empty() or sauvages >= mini(8, joueurs.size() * 3) * plus or w.est_nuit() or randf() > .3 * plus: return neufs
	var p: Vector2 = joueurs.pick_random() + Vector2.from_angle(randf() * TAU) * randf_range(10, 14); if Monde.sous_terre(p) or Monde.niveau(p) or w.village(p, 3) >= 0: return neufs
	var c := Monde.case_de(p); if w.sol(c) != 0 or w.feu_proche(p, 5) != null or joueurs.any(func(j): return j.distance_to(p) < 9): return neufs
	var choix := []; for k in Donnees.ANIMAUX: if w.biome(p) in Donnees.ANIMAUX[k].biomes: for i in Donnees.ANIMAUX[k].poids: choix.append(k)
	if choix.is_empty(): return neufs
	var k: String = choix.pick_random()
	for i in Donnees.ANIMAUX[k].get("groupe", 1): var q := p + Vector2(i * 1.2, 0); if w.libre(q, .25, true): var m := nouvel(k, q); w.animaux.append(m); neufs.append(m)
	return neufs

## joueurs : [{id, p, marche, ko}]. Renvoie ce que le jeu doit faire : ["broute", animal, case], ["saute", animal] ou ["mord", animal, monstre]
static func simuler(w: Monde, joueurs: Array, betes: Array, pas: float) -> Array:
	var faits := []; var rangs := {}; var nuit := w.est_nuit()
	for m in w.animaux:
		var dt := pas; m.att += dt; if not m.suit and m.att < (.03 if m.s == 1 else .12): continue   # au repos, il ne réfléchit que huit fois par seconde
		var M := m.def(); dt = m.att; m.att = 0.0; m.c -= dt; m.mord -= dt; var pres = null; var dist := 1e9; var maitre = null
		for j in joueurs:
			if m.suit and j.id == m.suit: maitre = j
			var q: float = j.p.distance_to(m.p); if q < dist: dist = q; pres = j
		if m.suit and maitre == null: m.suit = 0; m.base = m.p
		if maitre != null:
			var r: int = rangs.get(m.suit, 0); rangs[m.suit] = r + 1; _suivre(w, m, maitre, r, dt, faits)
			if M.has("croc") and m.mord <= 0: for b in betes: if b.p.distance_to(m.p) < 1.9 and not b.def().has("fuit") and not w.separe(b.p, m.p): m.mord = 1.4; m.a = atan2(b.p.x - m.p.x, b.p.y - m.p.y); faits.append(["mord", m, b]); break
			continue
		if dist > LOIN: continue
		if m.s == 3: if m.c > 0: continue
		# un animal sauvage s'écarte de qui marche, et vient voir qui reste immobile
		if not m.ami() and dist < 6 and not nuit:
			var u: Vector2 = (pres.p - m.p).normalized()
			if pres.marche and dist < 2.4: m.d = -u; m.s = 1; m.c = .5
			elif not pres.marche and dist > 1.3: m.d = u * .5; m.s = 1; m.c = minf(m.c, .3)
			elif not pres.marche: m.s = 0; m.a = atan2(u.x, u.y); m.c = .5
		if m.c <= 0: _choisir(w, m, nuit, faits)
		if m.s == 1:
			m.a = atan2(m.d.x, m.d.y); var r := w.bouger(m.p, m.d * M.v * dt, M.r, true)
			if not r[1]: m.c = minf(m.c, .4)
			m.p = r[0]
	return faits
static func _choisir(w: Monde, m: Animal, nuit: bool, faits: Array) -> void:
	var c := Monde.case_de(m.p); m.c = randf_range(1.5, 4)
	if nuit: m.s = 4; return
	if m.ami() and m.faim(w.t):   # affamé, il cherche une touffe d'herbe et se nourrit seul
		if w.objet(c) == "herbe": m.s = 2; m.c = 3; faits.append(["broute", m, c]); return
		if randf() < .5:
			for i in 12: var q := c + Vector2i(randi_range(-4, 4), randi_range(-4, 4)); if w.objet(q) == "herbe": m.d = (Monde.centre(q) - m.p).normalized() * .6; m.s = 1; m.c = Monde.centre(q).distance_to(m.p) / (.6 * m.def().v); return
	var r := randf(); if r < .35: m.s = 2; return
	if r < .55: m.s = 0; return
	m.s = 1; m.c = randf_range(.8, 2.2); m.d = Vector2.from_angle(randf() * TAU) * .45; if m.ami() and m.p.distance_to(m.base) > 5: m.d = (m.base - m.p).normalized() * .6
static func _suivre(w: Monde, m: Animal, j: Dictionary, rang: int, dt: float, faits: Array) -> void:
	var v: Vector2 = j.p - m.p; var l := v.length(); m.base = m.p
	if l > 10 or m.bloque > 1.5 or Monde.niveau(j.p) != Monde.niveau(m.p):   # perdu ou coincé : il réapparaît à côté
		m.bloque = 0.0; var q = place(w, j.p, 1.1 + rang * .2); if q != null: m.p = q; faits.append(["saute", m])
		return
	if m.s == 3 and m.c > 0: return
	var garde := 1.3 + rang * .6
	if l < garde:
		if m.s == 1 or m.c <= 0: m.s = 0 if m.s == 1 or randf() < .6 else 2; m.c = randf_range(1.5, 3); m.bloque = 0.0
	elif l > garde + .4 or m.s == 1:
		m.s = 1; var u := v / l; m.a = atan2(u.x, u.y); var r := w.bouger(m.p, u * minf(5.5, l * 1.9) * dt, .22); m.bloque = m.bloque + dt if m.p.distance_to(r[0]) < dt * .5 else 0.0; m.p = r[0]
## Un endroit libre autour d'un point, ou null
static func place(w: Monde, p: Vector2, l: float):
	var a := randf() * TAU
	for i in 10: var q := p + Vector2.from_angle(a + i * TAU / 10) * l; if w.libre(q, .22) and not w.separe(p, q): return q
	return null

## Nourrit l'animal. Renvoie "" (pas faim), "confiance", "ami", "miam" ou "petit"
static func nourrir(w: Monde, m: Animal) -> String:
	if not m.faim(w.t): return ""
	m.s = 3; m.c = 2.2
	if not m.ami():
		if m.prive + 1 >= m.def().amis and amis(w) >= MAX_AMIS: return ""
		m.prive += 1; if not m.ami(): return "confiance"
		m.base = m.p; m.nom = _nom(w); return "ami"
	m.repas = w.t
	for o in w.animaux:
		if o == m or o.k != m.k or not o.ami() or o.age(w.t) < 1 or o.repas < 0 or o.p.distance_to(m.p) > 5 or w.t - o.petit < Donnees.JOUR or w.t - m.petit < Donnees.JOUR or amis(w) >= MAX_AMIS: continue
		var b := nouvel(m.k, (m.p + o.p) / 2); if not w.libre(b.p, .2, true): b.p = m.p
		b.prive = m.def().amis; b.ne = w.t; b.nom = _nom(w); b.base = b.p; b.but = b.p; m.petit = w.t; o.petit = w.t; w.animaux.append(b); return "petit"
	return "miam"
static func amis(w: Monde) -> int: return w.animaux.filter(func(m): return m.ami()).size()
static func _nom(w: Monde) -> String:
	var L := Donnees.NOMS.filter(func(n): return not w.animaux.any(func(m): return m.nom == n)); return L.pick_random() if L else Donnees.NOMS.pick_random()
