class_name Betes
## MONSTRES. Seul l'hôte de la partie les fait vivre ; les autres reçoivent leurs positions.
## États : 0 balade, 1 poursuite, 2 prépare l'attaque, 3 attaque (blesse au contact), 4 récupère

class Bete:
	var id := 0; var k := ""; var p := Vector2.ZERO; var hp := 1; var maxi := 1
	var s := 0; var c := 1.0; var d := Vector2.ZERO; var rec := Vector2.ZERO
	var a := 0.0; var flash := 0.0; var but := Vector2.ZERO   ## orientation, éclair de dégât, position reçue du réseau
	func def() -> Dictionary: return Donnees.MOBS[k]

static var _id := 0
static func nouvelle(k: String, p: Vector2, bonus := 1.0) -> Bete:
	var m := Bete.new(); _id += 1; m.id = _id; m.k = k; m.p = p; m.but = p; m.hp = roundi(Donnees.MOBS[k].hp * bonus); m.maxi = m.hp
	return m

static func apparaitre(w: Monde, L: Array[Bete], joueurs: Array[Vector2]) -> void:
	for i in range(L.size() - 1, -1, -1):
		var loin := 60 if L[i].def().has("boss") else 20; if joueurs.all(func(j): return j.distance_to(L[i].p) > loin): L.remove_at(i)
	var ou: Vector2 = joueurs.pick_random() if joueurs else Vector2.ZERO; var dessous := Monde.sous_terre(ou); var nuit := w.est_nuit() or dessous; var maxi := mini(40, joueurs.size() * (5 if nuit else 3))
	if not dessous and joueurs and L.filter(func(m): return m.def().has("fuit")).size() < mini(6, joueurs.size() * 2) and randf() < .2:   # du gibier, à part des monstres
		var g: Vector2 = ou + Vector2.from_angle(randf() * TAU) * randf_range(10, 13.5); var sorte := Donnees.MOBS.keys().filter(func(k): return Donnees.MOBS[k].has("fuit") and Donnees.MOBS[k].biome == w.biome(g))
		if sorte and w.sol(Monde.case_de(g)) == 0 and w.libre(g, .25, true) and joueurs.all(func(j): return j.distance_to(g) > 8): L.append(nouvelle(sorte.pick_random(), g))
	if joueurs.is_empty() or L.filter(func(m): return not m.def().has("fuit")).size() >= maxi or L.any(func(m): return m.def().has("boss") and m.p.distance_to(ou) < 60): return
	var p: Vector2 = ou + Vector2.from_angle(randf() * TAU) * randf_range(9.5, 13.5)
	if w.solide(p, true) or Monde.plancher(w.sol(Monde.case_de(p))) or w.brut(Monde.case_de(p)) != "" or w.feu_proche(p, 7.2) != null or joueurs.any(func(j): return j.distance_to(p) < 8): return
	var ok := Donnees.MOBS.keys().filter(func(k): var m = Donnees.MOBS[k]; return not m.has("boss") and not m.has("fuit") and m.biome == w.biome(p) and not (dessous and m.has("vole")) and (nuit or not m.has("nuit")))
	if ok: L.append(nouvelle(ok.pick_random(), p))

## Renvoie les renforts appelés par le boss
static func simuler(w: Monde, L: Array[Bete], joueurs: Array[Vector2], dt: float) -> Array[Bete]:
	var renforts: Array[Bete] = []
	for m in L:
		var M := m.def(); var boss := M.has("boss"); var vole := M.has("vole"); m.c -= dt
		var dist := 1e9; var cible := Vector2.ZERO
		for j in joueurs: var q: float = j.distance_to(m.p); if q < dist: dist = q; cible = j
		var u := (cible - m.p).normalized() if dist < 1e8 else Vector2.ZERO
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
		match m.s:
			0:
				if m.c <= 0: m.c = randf_range(1, 3); m.d = Vector2.ZERO if randf() < .4 else Vector2.from_angle(randf() * TAU) * .4
				_va(w, m, m.d, M.v, vole, dt)
				if dist < M.vue: m.s = 1; m.c = .6
			1:
				_va(w, m, u, M.v, vole, dt)
				if dist > M.vue * 1.7: m.s = 0
				if m.c <= 0 and dist < (7.2 if boss else 1.6): m.s = 2; m.c = .85 if boss else .45; m.d = u; m.a = atan2(u.x, u.y)
			2: if m.c <= 0: m.s = 3; m.c = 1.05 if boss else .28
			3:
				var ok := _va(w, m, m.d, 9.0 if boss else 5.9, vole, dt)
				if m.c <= 0 or (boss and not ok): m.s = 4; m.c = (1.0 if ok else 1.9) if boss else .9
			4: if m.c <= 0:
				m.s = 1; m.c = .5 if boss else .2
				if boss and m.hp < m.maxi / 2.0 and L.size() < 4: for s in [-1.5, 1.5]: renforts.append(nouvelle("korrigan", m.p + Vector2(s, 0)))
	return renforts
static func _va(w: Monde, m: Bete, d: Vector2, v: float, vole: bool, dt: float) -> bool:
	if d.length() > .05: m.a = atan2(d.x, d.y)
	if vole: var q := m.p + d * v * dt; if not w.couvert(q): m.p = q; return true   # un toit les arrête
	var r := w.bouger(m.p, d * v * dt, minf(m.def().r, .4) * .8, true); m.p = r[0]
	return r[1]
