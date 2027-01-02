class_name Betes
## MONSTRES. Seul l'hôte de la partie les fait vivre ; les autres reçoivent leurs positions.
## Boss qui frappent en cercle (« onde ») : 7 prépare le cercle, 6 frappe dans le cercle. Le Roi des Aulnes : 5 disparaît dans la brume
## Baba Yaga : 8 prépare une fiole, 9 la fiole éclate CIBLE cases devant elle. Le drekavac crie en cercle, comme un petit boss
## Garm enchaîne les ruées. Nidhogg : 11 inspire, 12 souffle son givre droit devant lui. 10 = gelé par le souffle d'un joueur
## États : 0 balade, 1 poursuite, 2 prépare l'attaque, 3 attaque (blesse au contact), 4 récupère

const CIBLE := 4.0   ## distance des bonds et des fioles
class Bete:
	var id := 0; var k := ""; var mod := ""; var p := Vector2.ZERO; var hp := 1; var maxi := 1
	var s := 0; var c := 1.0; var d := Vector2.ZERO; var rec := Vector2.ZERO
	var a := 0.0; var flash := 0.0; var but := Vector2.ZERO; var vs := 0; var chasse := false; var n := 0   ## chasse = un joueur l'a déjà touché (hôte) ; n = bonds ou fioles encore à suivre (hôte) ; vs = dernier état vu ; orientation, éclair de dégât, position reçue du réseau ; mod = autre modèle que celui du monstre
	func def() -> Dictionary: return Donnees.MOBS[k]
	func brume() -> bool: return s == 5 and k == "roi"   ## caché dans la brume, rien ne le touche
	## Vrai si cette bête blesse en ce moment quelqu'un qui est à ce point
	func blesse(q: Vector2) -> bool: var M := def(); return (s == 3 and not M.has("saute") and q.distance_to(p) < M.r + .28) or (s == 6 and M.has("onde") and q.distance_to(p) < M.onde) or (s == 9 and q.distance_to(cible()) < M.onde) or (s == 12 and Betes.dans_souffle(p, a, M.souffle, q))
	func cible() -> Vector2: return p + Vector2(sin(a), cos(a)) * CIBLE   ## où tombe la fiole

const ANGLE := .5   ## demi-ouverture d'un souffle, en radians
static func dans_souffle(p: Vector2, a_: float, l: float, q: Vector2) -> bool: var v := q - p; return v.length() < l and (v.length() < .8 or absf(Vector2(sin(a_), cos(a_)).angle_to(v)) < ANGLE)
static var _id := 0
## Monstres envoyés par l'hôte : 20 octets chacun, pour que tout tienne dans un seul paquet
const OCTETS := 20
static func serrer(L: Array[Bete]) -> PackedByteArray:
	var b := PackedByteArray(); b.resize(L.size() * OCTETS); var K := Donnees.MOBS.keys(); var i := 0
	for m in L:
		b.encode_u32(i, m.id); b.encode_u8(i + 4, K.find(m.k)); b.encode_float(i + 5, m.p.x); b.encode_float(i + 9, m.p.y)
		b.encode_u8(i + 13, m.s); b.encode_half(i + 14, wrapf(m.a, -PI, PI)); b.encode_u16(i + 16, maxi(0, m.hp)); b.encode_u16(i + 18, m.maxi); i += OCTETS
	return b
## Relit cette liste : [id, sorte, position, vie, vie max, état, orientation] pour chacun
static func desserrer(b: PackedByteArray) -> Array:
	var R := []; var K := Donnees.MOBS.keys()
	for i in range(0, b.size() - OCTETS + 1, OCTETS):
		var p := Vector2(b.decode_float(i + 5), b.decode_float(i + 9)); var a := b.decode_half(i + 14); if b[i + 4] < K.size() and p.is_finite() and is_finite(a): R.append([b.decode_u32(i), K[b[i + 4]], p, b.decode_u16(i + 16), b.decode_u16(i + 18), b[i + 13], a])
	return R
static func nouvelle(k: String, p: Vector2, bonus := 1.0) -> Bete:
	var m := Bete.new(); _id += 1; m.id = _id; m.k = k; m.p = p; m.but = p; m.hp = roundi(Donnees.MOBS[k].hp * bonus); m.maxi = m.hp
	return m

static func apparaitre(w: Monde, L: Array[Bete], joueurs: Array[Vector2]) -> void:
	for i in range(L.size() - 1, -1, -1):
		var loin := 60 if L[i].def().has("boss") else 20; if joueurs.all(func(j): return j.distance_to(L[i].p) > loin): L.remove_at(i)
	var ou: Vector2 = joueurs.pick_random() if joueurs else Vector2.ZERO; var dessous := Monde.sous_terre(ou); var nuit := w.est_nuit() or dessous; var maxi := mini(40, roundi(joueurs.size() * (5 if nuit else 3) * (1.0 if dessous else Evenements.fiche(w).get("monstres", 1.0)) * w.defi("nombre")))
	if not dessous and joueurs and L.filter(func(m): return m.def().has("fuit")).size() < mini(6, joueurs.size() * 2) and randf() < .2:   # du gibier, à part des monstres
		var g: Vector2 = ou + Vector2.from_angle(randf() * TAU) * randf_range(10, 13.5); var sorte := Donnees.MOBS.keys().filter(func(k): return Donnees.MOBS[k].has("fuit") and Donnees.MOBS[k].biome == w.biome(g))
		if sorte and w.sol(Monde.case_de(g)) == 0 and w.village(g, 3) < 0 and w.libre(g, .25, true) and joueurs.all(func(j): return j.distance_to(g) > 8): L.append(nouvelle(sorte.pick_random(), g))
	if joueurs.is_empty() or L.filter(func(m): return not m.def().has("fuit")).size() >= maxi or L.any(func(m): return m.def().has("boss") and m.p.distance_to(ou) < 60): return
	var p: Vector2 = ou + Vector2.from_angle(randf() * TAU) * randf_range(9.5, 13.5)
	if w.village(p, 3) >= 0 or w.solide(p, true) or Monde.plancher(w.sol(Monde.case_de(p))) or w.brut(Monde.case_de(p)) != "" or w.feu_proche(p, 7.2) != null or joueurs.any(func(j): return j.distance_to(p) < 8): return
	var ok := Donnees.MOBS.keys().filter(func(k): var m = Donnees.MOBS[k]; return not m.has("boss") and not m.has("fuit") and m.biome == w.biome(p) and not (dessous and m.has("vole")) and (nuit or not m.has("nuit")))
	if ok: L.append(nouvelle(ok.pick_random(), p, w.defi("pv")))

## Renvoie les renforts appelés par le boss
static func simuler(w: Monde, L: Array[Bete], joueurs: Array[Vector2], dt: float, discrets := []) -> Array[Bete]:   ## discrets : pour chaque joueur, part de la vue normale des monstres
	var renforts: Array[Bete] = []
	for m in L:
		var M := m.def(); var boss := M.has("boss"); var vole := M.has("vole"); m.c -= dt * (w.defi("vif") if m.s in [2, 4, 7] and not M.has("fuit") else 1.0)   # il se prépare et se remet plus ou moins vite
		var dist := 1e9; var cible := Vector2.ZERO
		for i in joueurs.size(): var q: float = joueurs[i].distance_to(m.p); if q < dist and (boss or discrets.is_empty() or q < M.vue * discrets[i]): dist = q; cible = joueurs[i]
		var u := (cible - m.p).normalized() if dist < 1e8 else Vector2.ZERO
		if m.s == 10:   # gelé
			m.rec = Vector2.ZERO; if m.c <= 0: m.s = 1; m.c = .4; m.d = Vector2.ZERO
			continue
		if m.rec != Vector2.ZERO:
			m.p = w.bouger(m.p, m.rec * dt, .25, true)[0]; m.rec *= pow(.0001, dt)
			if m.rec.length() < .3: m.rec = Vector2.ZERO
		var feu = null if boss or m.s > 2 else w.feu_proche(m.p, 3.3)
		if feu != null: _va(w, m, (m.p - feu).normalized(), M.v, vole, dt); m.s = 0; continue
		if M.has("fuit"):   # 1 se sauve, 5 reprend son souffle
			match m.s:
				0, 2, 3:
					if m.c <= 0: m.c = randf_range(1, 3); m.d = Vector2.ZERO if randf() < .5 else Vector2.from_angle(randf() * TAU) * .25
					_va(w, m, m.d, M.v, false, dt); if dist < M.vue: m.s = 1; m.c = 1.6; m.d = Vector2.ZERO
				1: if not _va(w, m, -u.rotated(sin(m.id * 7.0 + m.c * 4) * .4 + m.d.x), M.v, false, dt): m.d.x += dt * (9 if m.id % 2 else -9)   # contre un obstacle, il tourne
			if m.s in [1, 4] and m.c <= 0: m.c = .9 if m.s == 1 else 1.4; m.s = 5 if m.s == 1 else 1; m.d = Vector2.ZERO
			elif m.s == 5 and m.c <= 0: m.s = 0
			continue
		if M.has("onde") and m.s > 0: _boss_en_cercle(w, m, u, dist, dt, L, renforts); continue
		match m.s:
			0:
				if m.c <= 0: m.c = randf_range(1, 3); m.d = Vector2.ZERO if randf() < .4 or M.has("cache") else Vector2.from_angle(randf() * TAU) * .4
				_va(w, m, m.d, M.v, vole, dt)
				if dist < M.vue: m.s = 1; m.c = .6
			1:
				_va(w, m, u, M.v, vole, dt)
				if dist > M.vue * 1.7: m.s = 0
				if m.c <= 0 and dist < (7.2 if boss else M.get("bond", 1.6)): m.s = 2; m.c = .85 if boss else .6 if M.has("bond") else .45; m.d = u; m.a = atan2(u.x, u.y)
			2: if m.c <= 0: m.s = 3; m.c = 1.05 if boss else .36 if M.has("bond") else .28
			3:
				var ok := _va(w, m, m.d, 9.0 if boss else 8.5 if M.has("bond") else 5.9, vole, dt)
				if m.c <= 0 or (boss and not ok): m.s = 4; m.c = (1.0 if ok else 1.9) if boss else .9
			4: if m.c <= 0:
				m.s = 1; m.c = .5 if boss else .2
				if boss: _appeler(w, m, L, renforts)
	return renforts
static func _appeler(w: Monde, m: Bete, L: Array[Bete], renforts: Array[Bete]) -> void:
	if m.def().has("appelle") and m.hp < m.maxi / 2.0 and L.size() < 4: for s in [-1.5, 1.5]: var q := m.p + Vector2(s, 0); renforts.append(nouvelle(m.def().appelle, q if w.libre(q, .25, true) else m.p, w.defi("pv")))
## Krampus : bondit 4 cases devant lui, ou tape du sabot si on est tout près. Roi des Aulnes : se fond dans la brume et reparaît à côté de toi, ou file tout droit
static func _boss_en_cercle(w: Monde, m: Bete, u: Vector2, dist: float, dt: float, L: Array[Bete], renforts: Array[Bete]) -> void:
	var M := m.def(); var roi := m.k == "roi"; var faible := m.hp < m.maxi / 2.0
	if not M.has("boss"): _crier(w, m, u, dist, dt); return
	if m.k == "yaga" and _sorciere(w, m, u, dist, dt, faible): return
	if m.k == "garm" and _molosse(w, m, u, dist, dt, faible): return
	if m.k == "nidhogg" and _dragon(w, m, u, dist, dt, faible): return
	match m.s:
		1:
			if dist > .8: _va(w, m, u, M.v, roi, dt)
			if dist > M.vue * 1.7: m.s = 0
			elif m.c <= 0 and dist < (9.0 if roi else 6.5):
				m.d = u; if u != Vector2.ZERO: m.a = atan2(u.x, u.y)
				if roi and randf() < .3: m.s = 5; m.c = 1.3
				elif dist < 2.4: m.s = 7; m.c = .95 if roi else .75
				elif roi and randf() < .55: m.s = 5; m.c = 1.3
				else: m.s = 2; m.c = .8; m.n = 0 if m.k == "krampus" else 2 if faible else 1   # le Vodianoï et la maison enchaînent les bonds
		2: if m.c <= 0: m.s = 3; m.c = .85 if roi else .5
		3:
			_va(w, m, m.d, 9.0 if roi else 8.0, roi, dt)
			if m.c <= 0: m.s = 4 if roi else 6; m.c = 1.3 if roi else .2
		5:
			if dist > 1.5: _va(w, m, u, 6.5, true, dt)
			if m.c <= 0: m.s = 7; m.c = .95
		6: if m.c <= 0:
			if m.n > 0 and dist < 9: m.n -= 1; m.s = 2; m.c = .6; m.d = u; m.a = atan2(u.x, u.y)
			else: m.n = 0; m.s = 4; m.c = 1.1 if faible else 1.6
		7: if m.c <= 0: m.s = 6; m.c = .2
		4: if m.c <= 0: m.s = 1; m.c = .6; _appeler(w, m, L, renforts)
## Garm fonce tout droit, deux ou trois fois de suite, et hurle en cercle si on est tout près
static func _molosse(w: Monde, m: Bete, u: Vector2, dist: float, dt: float, faible: bool) -> bool:
	match m.s:
		1:
			if dist > .9: _va(w, m, u, m.def().v, false, dt)
			if dist > m.def().vue * 1.7: m.s = 0
			elif m.c <= 0 and dist < 7:
				m.d = u; if u != Vector2.ZERO: m.a = atan2(u.x, u.y)
				if dist < 2.1: m.s = 7; m.c = .8
				else: m.s = 2; m.c = .75; m.n = 2 if faible else 1
		3:
			var libre := _va(w, m, m.d, 9.5, false, dt); if m.c > 0 and libre: return true
			if m.n > 0 and dist < 9: m.n -= 1; m.s = 2; m.c = .6; m.d = u; m.a = atan2(u.x, u.y)
			else: m.n = 0; m.s = 4; m.c = 1.2 if libre else 1.8   # étourdi s'il a heurté quelque chose
		_: return false
	return true
## Nidhogg plane à distance et souffle son givre, balaie de la queue si on est tout près, ou pique tout droit
static func _dragon(w: Monde, m: Bete, u: Vector2, dist: float, dt: float, faible: bool) -> bool:
	match m.s:
		1:
			if dist > 3.6 or dist < 2.6: _va(w, m, u if dist > 3 else -u, m.def().v, true, dt)   # il garde ses distances
			if dist > m.def().vue * 1.7: m.s = 0
			elif m.c <= 0 and dist < 8:
				m.d = u; if u != Vector2.ZERO: m.a = atan2(u.x, u.y)
				if dist < 2.3 and randf() < .6: m.s = 7; m.c = .9
				elif dist < 5.4 and randf() < .75: m.s = 11; m.c = 1.05; m.n = 1 if faible else 0
				else: m.s = 2; m.c = .85
		3:
			_va(w, m, m.d, 9.0, true, dt); if m.c <= 0: m.s = 4; m.c = 1.3
		11: if m.c <= 0: m.s = 12; m.c = .45
		12: if m.c <= 0:
			if m.n > 0 and dist < 7: m.n -= 1; m.s = 11; m.c = .8; m.a = atan2(u.x, u.y)
			else: m.n = 0; m.s = 4; m.c = 1.4
		_: return false
	return true
## Il s'approche, gonfle la poitrine, puis crie
static func _crier(w: Monde, m: Bete, u: Vector2, dist: float, dt: float) -> void:
	match m.s:
		1:
			_va(w, m, u, m.def().v, false, dt)
			if dist > m.def().vue * 1.7: m.s = 0
			elif m.c <= 0 and dist < 1.5: m.s = 7; m.c = .9
		7: if m.c <= 0: m.s = 6; m.c = .15
		6: if m.c <= 0: m.s = 4; m.c = 1.3
		_: if m.c <= 0: m.s = 1; m.c = .3
## Baba Yaga garde ses distances et lance ses fioles là où tu es. Renvoie vrai si elle s'en occupe ; sinon elle tape du pilon ou fonce, comme les autres boss
static func _sorciere(w: Monde, m: Bete, u: Vector2, dist: float, dt: float, faible: bool) -> bool:
	match m.s:
		1:
			if dist > CIBLE + .4: _va(w, m, u, m.def().v, true, dt)
			elif dist > 2.2 and dist < CIBLE - .5: _va(w, m, -u, m.def().v * .8, true, dt)
			if dist > m.def().vue * 1.7: m.s = 0
			elif m.c <= 0 and dist < 7:
				m.d = u; if u != Vector2.ZERO: m.a = atan2(u.x, u.y)
				if dist < 2.4: m.s = 7; m.c = .8
				elif dist > 5.6 or randf() < .25: m.s = 2; m.c = .8
				else: m.s = 8; m.c = 1.0; m.n = 2 if faible else 0
			return true
		8: if m.c <= 0: m.s = 9; m.c = .2
		9: if m.c <= 0:
			if m.n > 0 and dist < 7: m.n -= 1; m.s = 8; m.c = .75; m.a = atan2(u.x, u.y)
			else: m.n = 0; m.s = 4; m.c = 1.3
		3:
			_va(w, m, m.d, 9.0, true, dt); if m.c <= 0: m.s = 4; m.c = 1.3
		_: return false
	return true
static func _va(w: Monde, m: Bete, d: Vector2, v: float, vole: bool, dt: float) -> bool:
	if d.length() > .05: m.a = atan2(d.x, d.y)
	if vole: var q := m.p + d * v * dt; if not w.couvert(q): m.p = q; return true   # un toit les arrête
	var r := w.bouger(m.p, d * v * dt, minf(m.def().r, .4) * .8, true); m.p = r[0]
	return r[1]
