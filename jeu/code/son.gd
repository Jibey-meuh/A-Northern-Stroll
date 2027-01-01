class_name Son extends Node
## BRUITAGES fabriqués par calcul, sans fichier audio. Une ligne = [forme, fréquence départ, fin, durée, volume, souffle 0..1, tremblement en Hz facultatif]
## Formes : s douce, t ronde, c carrée, d dent de scie
const SONS := {
	"bois": ["t", 230, 95, .1, .5, .35], "craque": ["t", 160, 50, .3, .55, .5], "pierre": ["c", 560, 250, .06, .2, .4], "coup": ["d", 320, 90, .1, .3, .2],
	"vent": ["s", 420, 180, .1, .12, .8], "terre": ["t", 130, 70, .13, .5, .6], "pose": ["t", 260, 360, .1, .4, .1], "cueille": ["s", 520, 1040, .14, .35, 0],
	"ploc": ["s", 700, 1250, .07, .25, 0], "pouf": ["t", 620, 130, .22, .35, .3], "aie": ["c", 260, 110, .17, .2, 0], "quete": ["s", 660, 990, .28, .35, 0],
	"boss": ["d", 90, 45, 1.1, .5, .2], "victoire": ["t", 440, 1320, .6, .4, 0], "tonnerre": ["d", 70, 28, 1.6, .5, .7], "feuilles": ["s", 300, 200, .22, .2, 1],
	"pas": ["t", 110, 70, .05, .05, .7], "pas_bois": ["t", 190, 120, .05, .065, .2], "clic": ["s", 880, 1180, .05, .2, 0], "babil": ["t", 420, 470, .055, .2, 0],
	"esquive": ["s", 300, 640, .17, .2, .8], "forme": ["d", 65, 190, .55, .4, .45], "charge": ["d", 150, 60, .35, .35, .5],
	"cot": ["d", 480, 720, .07, .14, .12], "bele": ["d", 500, 420, .55, .15, .05, 12], "meugle": ["d", 165, 118, .9, .24, .08], "jappe": ["t", 720, 1150, .1, .25, .1], "croque": ["t", 300, 180, .06, .3, .6],
	"tisse": ["t", 210, 140, .07, .35, .45], "mijote": ["s", 170, 420, .16, .3, .3], "passage": ["s", 260, 1300, .5, .25, .25, 9],
	"hulule": ["s", 400, 350, .42, .16, .06, 6], "pic": ["t", 900, 500, .035, .1, .4], "renifle": ["s", 520, 760, .07, .16, .8], "cloche": ["s", 1180, 1165, .9, .3, .02, 7],
	"coa": ["d", 210, 150, .24, .2, .12, 34], "glouglou": ["s", 260, 620, .12, .12, .05], "glousse": ["d", 620, 820, .5, .12, .1, 17], "cri": ["d", 900, 380, .7, .24, .25, 15], "fiole": ["c", 1500, 500, .18, .2, .45],
	"pas_neige": ["t", 300, 190, .08, .09, .9], "tinte": ["s", 1900, 2600, .2, .16, .04], "givre": ["s", 1400, 300, .55, .26, .75, 23], "hurle": ["s", 330, 480, 1.3, .22, .06, 5], "bise": ["s", 240, 420, 2.2, .07, .93], "vague": ["s", 190, 110, 1.0, .25, .92],
	"enclume": ["c", 1150, 900, .16, .16, .05], "sort": ["s", 620, 1750, .26, .28, .12],
	"oiseau": ["s", 2300, 3100, .09, .07, 0], "grillon": ["c", 4100, 4150, .035, .025, 0], "goutte": ["s", 900, 1700, .05, .08, 0],
}
## Sons réglés par le volume « Ambiance » (avec la pluie) ; tous les autres suivent « Bruitages »
const AMBIANCE := ["oiseau", "grillon", "goutte", "tonnerre", "hulule", "pic", "coa", "glouglou", "bise"]
## Cris des animaux : [son, retard, hauteur]
const CRIS := {"poule": [["cot", 0, 1.0], ["cot", .14, .95], ["cot", .3, 1.35]], "mouton": [["bele", 0, 1.0]], "vache": [["meugle", 0, 1.0]], "renard": [["jappe", 0, 1.0], ["jappe", .16, 1.15]], "herisson": [["renifle", 0, 1.0], ["renifle", .13, 1.2]], "renne": [["meugle", 0, 1.9], ["renifle", .5, .8]], "grue": [["glousse", 0, 1.0], ["glousse", .55, 1.1]]}
const HZ := 22050
var _flux := {}; var _voix: Array[AudioStreamPlayer] = []; var _n := 0; var _pluie := AudioStreamPlayer.new()
var _chant := 2.0; var muet := false; var vol_ambiance := 1.0; var vol_bruits := 1.0   # volumes de 0 à 1

func _ready() -> void:
	for k in SONS: _flux[k] = _fabriquer(SONS[k])
	for i in 12: var v := AudioStreamPlayer.new(); add_child(v); _voix.append(v)
	var d := PackedByteArray(); d.resize(HZ * 2 * 2); var y := 0.0   # bruit de pluie en boucle
	for i in HZ * 2: y = lerpf(y, randf_range(-1, 1), .35); d.encode_s16(i * 2, int(y * 14000))
	var s := AudioStreamWAV.new(); s.format = AudioStreamWAV.FORMAT_16_BITS; s.mix_rate = HZ; s.data = d; s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_end = HZ * 2
	_pluie.stream = s; _pluie.volume_db = -80; add_child(_pluie)

func _fabriquer(r: Array) -> AudioStreamWAV:
	var n := int(r[3] * HZ); var d := PackedByteArray(); d.resize(n * 2); var ph := 0.0; var bruit := 0.0
	for i in n:
		var q := i / float(n); ph += r[1] * pow(float(r[2]) / r[1], q) / HZ; var f := fmod(ph, 1.0); var v := 0.0
		match r[0]:
			"s": v = sin(f * TAU)
			"t": v = 1 - 4 * absf(f - .5)
			"c": v = .7 if f < .5 else -.7
			"d": v = 1 - 2 * f
		bruit = lerpf(bruit, randf_range(-1, 1), .5); v = lerpf(v, bruit * 1.5, r[5]); if r.size() > 6: v *= .55 + .45 * sin(i * TAU * r[6] / HZ)
		d.encode_s16(i * 2, int(clampf(v * r[4] * pow(1 - q, 1.8) * minf(1, i / 60.0), -1, 1) * 32000))
	var s := AudioStreamWAV.new(); s.format = AudioStreamWAV.FORMAT_16_BITS; s.mix_rate = HZ; s.data = d
	return s

## loin = distance en cases, pour adoucir les bruits éloignés
func jouer(k: String, hauteur := 1.0, loin := 0.0) -> void:
	var vol := vol_ambiance if k in AMBIANCE else vol_bruits
	if muet or vol <= 0 or loin > 16: return
	var v := _voix[_n]; _n = (_n + 1) % _voix.size()
	v.stream = _flux[k]; v.pitch_scale = hauteur * randf_range(.93, 1.08); v.volume_db = linear_to_db(vol) - loin * 1.3; v.play()

func crier(k: String, hauteur: float, loin: float) -> void:
	for c in CRIS[k]: get_tree().create_timer(c[1]).timeout.connect(jouer.bind(c[0], c[2] * hauteur, loin))

## Ambiance : pluie, oiseaux le jour, grillons la nuit
func ambiance(c: Dictionary, dt: float) -> void:
	if muet or vol_ambiance <= 0: _pluie.stop(); return
	c = c.duplicate(); var flocons: float = c.pluie; c.pluie *= 1 - c.neige   # la neige tombe sans bruit
	if c.pluie > .03 and not _pluie.playing: _pluie.play()
	_pluie.volume_db = linear_to_db(maxf(.0001, c.pluie * (.2 if c.abri else .5) * vol_ambiance)); _pluie.pitch_scale = lerpf(_pluie.pitch_scale, .6 if c.abri else 1.0, minf(1, dt * 6))   # sous un toit, la pluie devient un doux tambour
	_chant -= dt
	if _chant > 0 or c.pluie > .2: return
	if c.neige > .5 and randf() < .6:   # dans les monts : la bise, et au loin des loups la nuit
		_chant = randf_range(1.5, 4) * (.5 if flocons > .3 else 1.0); jouer("bise", randf_range(.8, 1.3))
		if c.nuit > .6 and randf() < .25: var g := randf_range(1.0, 1.3); for i in 2: get_tree().create_timer(i * .9).timeout.connect(jouer.bind("hurle", g * (1 + i * .12), 9))
	elif c.foret > .5 and randf() < .35:   # dans la Forêt-Noire : chouette la nuit, pic le jour
		_chant = randf_range(3, 7)
		if c.nuit > .6: for l in [[0, 1.0], [.55, .94], [.75, .94]]: get_tree().create_timer(l[0]).timeout.connect(jouer.bind("hulule", l[1]))
		else: for i in 7: get_tree().create_timer(i * .055).timeout.connect(jouer.bind("pic"))
	elif c.marais > .5 and randf() < (.6 if c.nuit > .6 else .3):   # au marais, les grenouilles se répondent
		_chant = randf_range(1.2, 4); var g := randf_range(.8, 1.5)
		for i in randi_range(2, 4): get_tree().create_timer(i * .3).timeout.connect(jouer.bind("coa", g * (1.25 if i % 2 else 1.0), 4))
	elif c.nuit > .6:
		_chant = randf_range(.5, 1.6)
		for i in 3: get_tree().create_timer(i * .07).timeout.connect(jouer.bind("grillon"))
	else:
		_chant = randf_range(2, 7); var hh := randf_range(.75, 1.25)
		for i in randi_range(2, 4): get_tree().create_timer(i * .13).timeout.connect(jouer.bind("oiseau", hh * randf_range(.85, 1.2)))
