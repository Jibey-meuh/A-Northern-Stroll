class_name Codes
## CODES DES MONDES. Une graine (0 à 16 777 215) = trois mots parmi 256, qui s'écrivent pareil en anglais et en français, sans accent.
## Ne jamais changer l'ordre ni les mots : les codes déjà partagés mèneraient ailleurs.

const NB := 1 << 24
static var MOTS := "acacia accent agile album alphabet artisan badge bagel ballet bandana banjo baobab baron biscuit bison bonbon bongo bouquet bracelet bravo brioche bronze bungalow burger bus cacao cactus cake camping canal canyon carafe caramel cargo caribou carton cascade chalet champion chef chutney clown cobalt cobra code concerto condor confetti cookie corgi corridor cosmos costume cottage courage cowboy coyote crayon crocus cube cumin curry cyclamen cyclone dahlia delta denim dessert dialogue dingo disco dodo dolmen domino double dragon ferry festival fiction fjord fondue football fuchsia garage gecko geyser gibbon glacier globe gnocchi gnome golem golf gouache gratin griffon guide hibiscus hockey horizon husky iceberg igloo illusion impala iris jade jaguar jazz journal judo jungle kayak ketchup kilt kimono kiwi koala kraken krill kumquat lichen lion lotus macaron magnolia maracas marathon marlin melon menhir message million mimosa minute mirage monument muffin musical nectar ninja noble nova oasis okapi olive omelette onyx orange origami palace panda paprika parasol parmesan passion patience patio pesto photo phrase piano pigeon piranha pirate pizza plateau polka pollen pompon poncho portrait prairie praline prince prologue puma puzzle python quartz question quiche radar radio ragtime raisin ravioli refrain risotto robot rock rose royal rugby rumba sage salsa samba sandwich satin sauce scooter signal silence slalom soda solo solstice sombrero sonar sorbet source sphinx sprint steppe sultan surf surprise sushi table tandem tango tapioca tapir taxi temple tempo tennis ticket titan tofu tombola tortilla totem toucan train tram triangle tricycle trio troll trolley trombone tropical tuba tunnel turban tutu valise viking village voyage wagon wasabi yacht zigzag".split(" ")

static func ecrire(g: int) -> String: return "-".join([MOTS[(g >> 16) & 255], MOTS[(g >> 8) & 255], MOTS[g & 255]])
## Relit un code. Majuscules, espaces et ponctuation sont libres. Renvoie {"g": graine} ou {"erreur": texte, "mots": [mot écrit, mot proposé]}
static func lire(s: String) -> Dictionary:
	var L := []; var m := ""
	for c in s.to_lower() + " ":
		if c >= "a" and c <= "z": m += c
		elif m: L.append(m); m = ""
	if L.size() != 3: return {"erreur": "Un code de monde s’écrit en trois mots."}
	var g := 0
	for x: String in L:
		var i := MOTS.find(x)
		if i < 0:
			var mieux := ""; var note := .0
			for y in MOTS: var n: float = x.similarity(y); if n > note: note = n; mieux = y
			return {"erreur": "Mot inconnu : « %s ». Peut-être « %s » ?", "mots": [x, mieux]}
		g = g * 256 + i
	return {"g": g}
