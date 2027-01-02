class_name Reseau extends Node
## RÉSEAU. Le jeu ne connaît que : heberger / rejoindre / quitter et les messages ci-dessous.
## Même Wi-Fi (par le nom du village), ou adresse d'un hébergeur ou d'un serveur permanent (serveur.gd).
## Personne n'est admis avant d'avoir donné la bonne version et le mot de passe : l'hôte envoie un nombre au hasard, l'invité répond par une empreinte des deux. Le mot de passe ne voyage jamais.

const PORT := 24680
const PORT_ANNONCE := 24681
const MAX_COPAINS := 9      ## 10 joueurs avec l'hébergeur
const VERSION := "northern21" ## à changer quand les messages changent

signal recu(sujet: String, d: Variant, de: int)
signal parti(id: int)
signal bienvenue   ## invité : on est admis
signal coupe(raison: String)
signal trouve(adresse: String)
signal perime   ## hôte : quelqu'un d'une autre version a essayé d'entrer

var _annonce: PacketPeerUDP; var _ecoute: PacketPeerUDP; var _village := ""; var _tic := 0.0; var _attente := 0.0
var _mot := ""; var _places := MAX_COPAINS; var _defis := {}; var _admis := {}; var _delai := 0.0   ## _defis = nombre envoyé à chacun de ceux qui attendent d'entrer ; _delai = temps laissé à une connexion
const REFUS := {"v": "Vos versions du jeu sont différentes. Mettez le jeu à jour.", "m": "Mauvais mot de passe.", "p": "Le village est complet."}

func _ready() -> void:
	multiplayer.auth_callback = _verifier; multiplayer.auth_timeout = 8; multiplayer.peer_authenticating.connect(_defier); multiplayer.peer_authentication_failed.connect(func(i): _defis.erase(i); _admis.erase(i))
	multiplayer.peer_disconnected.connect(func(id): _admis.erase(id); parti.emit(id))
	multiplayer.connected_to_server.connect(func(): _delai = 0; bienvenue.emit())
	multiplayer.connection_failed.connect(func(): quitter(); coupe.emit("Impossible de joindre ce village."))
	multiplayer.server_disconnected.connect(func(): quitter(); coupe.emit("L’hébergeur a fermé le village."))

func en_ligne() -> bool: return multiplayer.multiplayer_peer is ENetMultiplayerPeer
func hote() -> bool: return not en_ligne() or multiplayer.is_server()
func id() -> int: return multiplayer.get_unique_id() if en_ligne() else 1
static func simplifier(s: String) -> String:
	var r := ""; for c in s.to_lower(): var i := "àâäéèêëîïôöùûüç".find(c); var d: String = "aaaeeeeiioouuuc"[i] if i >= 0 else c; if (d >= "a" and d <= "z") or (d >= "0" and d <= "9"): r += d
	return r.left(20)

func heberger(village: String, mot := "", port := PORT, places := MAX_COPAINS, annoncer := true) -> bool:
	quitter(); var p := ENetMultiplayerPeer.new()
	if p.create_server(port, places + 6) != OK: return false
	multiplayer.multiplayer_peer = p; _mot = mot; _places = places; if not annoncer: return true
	_village = simplifier(village); _annonce = PacketPeerUDP.new(); _annonce.set_broadcast_enabled(true); _annonce.set_dest_address("255.255.255.255", PORT_ANNONCE)
	return true
## Vrai pour 192.168.1.20, mon.serveur.fr ou mon.serveur.fr:24680, faux pour un nom de village
static func est_adresse(s: String) -> bool: return s.is_valid_ip_address() or (s.contains(".") and not s.contains(" ") and not s.ends_with(".") and (s.count(":") == 0 or (s.count(":") == 1 and s.get_slice(":", 1).is_valid_int())))
## ou = nom du village (cherché sur le Wi-Fi) ou adresse
func rejoindre(ou: String, mot := "") -> bool:
	quitter(); ou = ou.strip_edges(); _mot = mot
	if est_adresse(ou): return _connecter(ou)
	_village = simplifier(ou); _ecoute = PacketPeerUDP.new(); _attente = 8
	return _ecoute.bind(PORT_ANNONCE) == OK
func _connecter(a: String) -> bool:
	var p := ENetMultiplayerPeer.new()
	var port := PORT; if a.count(":") == 1: port = clampi(int(a.get_slice(":", 1)), 1, 65535); a = a.get_slice(":", 0)
	if p.create_client(a, port) != OK: return false
	multiplayer.multiplayer_peer = p; _delai = 9; return true
# ---------- entrée : version, place, mot de passe ----------
static func _preuve(mot: String, defi: PackedByteArray) -> PackedByteArray: return Crypto.new().hmac_digest(HashingContext.HASH_SHA256, ("northern" + mot).to_utf8_buffer(), defi)
func _defier(i: int) -> void:
	if multiplayer.is_server(): _defis[i] = Crypto.new().generate_random_bytes(16); multiplayer.send_auth(i, _defis[i])
func _verifier(i: int, d: PackedByteArray) -> void:
	if not multiplayer.is_server():   # l'invité : 16 octets = le nombre au hasard, 1 octet = la réponse
		if d.size() == 16: multiplayer.send_auth(1, VERSION.to_utf8_buffer() + PackedByteArray([0]) + _preuve(_mot, d)); return
		var r := d.get_string_from_utf8()
		if r == "o": multiplayer.complete_auth(1)
		elif REFUS.has(r): (func(): if en_ligne(): quitter(); coupe.emit(REFUS[r])).call_deferred()
		return
	if not _defis.has(i) or d.size() > 200: return
	var defi: PackedByteArray = _defis[i]; _defis.erase(i); var n := d.find(0); var r := "o"
	if n < 0 or d.slice(0, n).get_string_from_utf8() != VERSION: r = "v"; perime.emit()
	elif not Crypto.new().constant_time_compare(_preuve(_mot, defi), d.slice(n + 1)): r = "m"
	elif _admis.size() >= _places: r = "p"
	multiplayer.send_auth(i, r.to_utf8_buffer()); if r == "o": _admis[i] = true; multiplayer.complete_auth(i)   # un refusé part de lui-même, ou au bout de auth_timeout
func quitter() -> void:
	_defis.clear(); _admis.clear(); _delai = 0; if en_ligne(): multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new(); _annonce = null; if _ecoute: _ecoute.close(); _ecoute = null
func adresse() -> String:
	for a in IP.get_local_addresses(): if a.begins_with("192.168.") or a.begins_with("10.") or (a.begins_with("172.") and a.count(".") == 3 and int(a.split(".")[1]) in range(16, 32)): return a
	return ""

func _process(dt: float) -> void:
	_tic -= dt; if _delai > 0: _delai -= dt; if _delai <= 0: quitter(); coupe.emit("Impossible de joindre ce village.")
	if _annonce and _tic < 0: _tic = 1.0; _annonce.put_packet((VERSION + "|" + _village).to_utf8_buffer())
	if _ecoute:
		_attente -= dt
		while _ecoute and _ecoute.get_available_packet_count() > 0:
			if _ecoute.get_packet().get_string_from_utf8() == VERSION + "|" + _village: var a := _ecoute.get_packet_ip(); _ecoute.close(); _ecoute = null; trouve.emit(a); _connecter(a)
		if _ecoute and _attente < 0: quitter(); coupe.emit("Village introuvable sur ce Wi-Fi. Vérifie le nom, ou écris l’adresse affichée chez l’hébergeur.")

## a = 0 : tout le monde, sinon un seul joueur
func envoyer(sujet: String, d: Variant, a := 0) -> void:
	if en_ligne() and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		if a: _sur.rpc_id(a, sujet, d)
		else: _sur.rpc(sujet, d)
func etat(d: Array) -> void:
	if en_ligne() and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED: _vite.rpc(d)
@rpc("any_peer", "call_remote", "reliable") func _sur(sujet: String, d: Variant) -> void: recu.emit(sujet, d, multiplayer.get_remote_sender_id())
@rpc("any_peer", "call_remote", "unreliable_ordered", 1) func _vite(d: Array) -> void: recu.emit("etat", d, multiplayer.get_remote_sender_id())
