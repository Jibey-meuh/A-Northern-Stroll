class_name Reseau extends Node
## RÉSEAU. Le jeu ne connaît que : heberger / rejoindre / quitter et les messages ci-dessous.
## Aujourd'hui : même Wi-Fi (ou adresse de l'hébergeur). Plus tard : relais Internet et serveur autonome, sans toucher au reste du jeu.

const PORT := 24680
const PORT_ANNONCE := 24681
const MAX_COPAINS := 9      ## 10 joueurs avec l'hébergeur
const VERSION := "northern-0.5" ## à changer quand les messages changent

signal recu(sujet: String, d: Variant, de: int)
signal parti(id: int)
signal coupe(raison: String)
signal trouve(adresse: String)

var _annonce: PacketPeerUDP; var _ecoute: PacketPeerUDP; var _village := ""; var _tic := 0.0; var _attente := 0.0

func _ready() -> void:
	multiplayer.peer_disconnected.connect(func(id): parti.emit(id))
	multiplayer.connected_to_server.connect(func(): envoyer("bonjour", VERSION, 1))
	multiplayer.connection_failed.connect(func(): quitter(); coupe.emit("Impossible de joindre ce village."))
	multiplayer.server_disconnected.connect(func(): quitter(); coupe.emit("L’hébergeur a fermé le village."))

func en_ligne() -> bool: return multiplayer.multiplayer_peer is ENetMultiplayerPeer
func hote() -> bool: return not en_ligne() or multiplayer.is_server()
func id() -> int: return multiplayer.get_unique_id() if en_ligne() else 1
static func simplifier(s: String) -> String:
	var r := ""; for c in s.to_lower(): var i := "àâäéèêëîïôöùûüç".find(c); var d: String = "aaaeeeeiioouuuc"[i] if i >= 0 else c; if (d >= "a" and d <= "z") or (d >= "0" and d <= "9"): r += d
	return r.left(20)

func heberger(village: String) -> bool:
	quitter(); var p := ENetMultiplayerPeer.new()
	if p.create_server(PORT, MAX_COPAINS) != OK: return false
	multiplayer.multiplayer_peer = p; _village = simplifier(village); _annonce = PacketPeerUDP.new(); _annonce.set_broadcast_enabled(true); _annonce.set_dest_address("255.255.255.255", PORT_ANNONCE)
	return true
## ou = nom du village (cherché sur le Wi-Fi) ou adresse du type 192.168.1.20
func rejoindre(ou: String) -> bool:
	quitter()
	if ou.strip_edges().is_valid_ip_address(): return _connecter(ou.strip_edges())
	_village = simplifier(ou); _ecoute = PacketPeerUDP.new(); _attente = 8
	return _ecoute.bind(PORT_ANNONCE) == OK
func _connecter(a: String) -> bool:
	var p := ENetMultiplayerPeer.new()
	if p.create_client(a, PORT) != OK: return false
	multiplayer.multiplayer_peer = p; return true
func quitter() -> void:
	if en_ligne(): multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new(); _annonce = null; if _ecoute: _ecoute.close(); _ecoute = null
func adresse() -> String:
	for a in IP.get_local_addresses(): if a.begins_with("192.168.") or a.begins_with("10.") or (a.begins_with("172.") and a.count(".") == 3 and int(a.split(".")[1]) in range(16, 32)): return a
	return ""

func _process(dt: float) -> void:
	_tic -= dt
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
