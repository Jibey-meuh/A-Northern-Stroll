class_name Donnees
## TOUT LE CONTENU DU JEU. Ajouter un monstre, un objet ou une culture = ajouter une ligne ici. Distances en cases, temps en secondes.

const JOUR := 300.0   ## durée d'un cycle ; la nuit commence à NUIT
const NUIT := 200.0
const POUSSE := 25.0   ## secondes par stade de culture (3 stades)

const ITEMS := {
	"bois": "Bois",
	"pierre": "Pierre",
	"graine": "Graines de navet",
	"navet": "Navet",
	"poudre": "Poudre de fée",
	"corne": "Bougie de kobold",
	"defense": "Défense de Twrch Trwyth",
	"potion": "Potion de soin",
	"retour": "Pierre de retour",
}
## Objets à utiliser depuis le sac : l'effet est dans Jeu.utiliser_objet()
const USAGES := ["potion", "retour"]

## Objets posés sur la carte. hp = coups, drop = [objet, min, max], next = ce qui reste, regrow = [redevient, secondes]
## solid = bloque, mobSolid = bloque les monstres, built = construit par les joueurs, crop = culture
const OBJ := {
	"arbre": {"solid": 1, "hp": 3, "drop": [["bois", 2, 3]], "next": "souche"},
	"sapin": {"solid": 1, "hp": 4, "drop": [["bois", 3, 5]], "next": "souche2"},
	"souche": {"regrow": ["arbre", 240]},
	"souche2": {"regrow": ["sapin", 240]},
	"rocher": {"solid": 1, "hp": 4, "drop": [["pierre", 2, 3]], "next": "gravats"},
	"gravats": {"regrow": ["rocher", 300]},
	"herbe": {"hp": 1, "drop": [["graine", 0, 1]], "next": "tonte"},
	"tonte": {"regrow": ["herbe", 150]},
	"menhir": {"solid": 1},
	"ronce": {"solid": 1},
	"portail": {"solid": 1},
	"rune": {"solid": 1},
	"autel": {"solid": 1},
	"entree": {"solid": 1},
	"sortie": {"solid": 1},
	"paroi": {"solid": 1},
	"coffre": {"solid": 1},
	"coffre_ouvert": {"solid": 1, "regrow": ["coffre", 900]},
	"fleur": {},
	"champi": {},
	"navet": {"crop": 1},
	"mur": {"solid": 1, "built": "mur"},
	"porte": {"built": "porte", "mobSolid": 1},
	"lit": {"solid": 1, "built": "lit"},
	"feu": {"solid": 1, "built": "feu", "light": 120},
	"cloture": {"solid": 1, "built": "cloture"},
	"forge": {"solid": 1, "built": "forge"},
	"armurerie": {"solid": 1, "built": "armurerie"},
	"magie": {"solid": 1, "built": "magie"},
}

## Barre d'outils, dans l'ordre. cost = prix de pose, si = équipement qu'il faut posséder pour la voir, put = objet posé, ground = sol posé
const TOOLS := [
	{"id": "epee", "n": "Épée"},
	{"id": "baton", "n": "Bâton", "si": "baton"},
	{"id": "houe", "n": "Houe"},
	{"id": "graine", "n": "Semer", "cost": {"graine": 1}, "put": "navet"},
	{"id": "mur", "n": "Mur", "cost": {"bois": 2}, "put": "mur"},
	{"id": "sol", "n": "Plancher", "cost": {"bois": 1}, "ground": 4},
	{"id": "porte", "n": "Porte", "cost": {"bois": 3}, "put": "porte"},
	{"id": "lit", "n": "Lit", "cost": {"bois": 6}, "put": "lit"},
	{"id": "feu", "n": "Feu", "cost": {"bois": 3, "pierre": 3}, "put": "feu"},
	{"id": "cloture", "n": "Clôture", "cost": {"bois": 1}, "put": "cloture"},
	{"id": "forge", "n": "Forge", "cost": {"bois": 6, "pierre": 10}, "put": "forge"},
	{"id": "armurerie", "n": "Armurerie", "cost": {"bois": 10, "pierre": 4}, "put": "armurerie"},
	{"id": "magie", "n": "Magie", "cost": {"bois": 6, "pierre": 4, "poudre": 5}, "put": "magie"},
	{"id": "marteau", "n": "Démonter"},
]

## Dégâts de chaque niveau d'épée
const EPEES := [1, 2, 3]
const SORT := {"dmg": 3, "portee": 7.0, "recharge": 1.1, "cout": 15.0, "v": 14.0}   ## bâton : dégâts, portée, secondes entre deux sorts, endurance, vitesse du trait

## Établis : titre et phrase d'accueil
const ETABLIS := {
	"forge": {"n": "Forge", "d": "Armes et outils"},
	"armurerie": {"n": "Armurerie", "d": "Armures et équipements"},
	"magie": {"n": "Table de magie", "d": "Sorts, potions et pierres"},
}
## Recettes. chez = établi, img = modèle de l'icône. Soit f + niv = équipement gardé pour toujours (un niveau après l'autre), soit donne = [objet, nombre].
## Effet de l'équipement : pare = part des dégâts évités, vite = vitesse en plus, coupe = [décor, force en plus, butin en plus]
const RECETTES := [
	{"chez": "forge", "f": "epee", "niv": 1, "n": "Épée de pierre", "d": "2 dégâts par coup", "img": "epee1", "cost": {"bois": 5, "pierre": 8}},
	{"chez": "forge", "f": "epee", "niv": 2, "n": "Épée féérique", "d": "3 dégâts par coup", "img": "epee2", "cost": {"pierre": 10, "poudre": 6}},
	{"chez": "forge", "f": "hache", "niv": 1, "n": "Hache", "d": "Coupe plus vite, 1 bois de plus par arbre", "img": "hache", "cost": {"bois": 4, "pierre": 6}, "coupe": [["arbre", "sapin"], 1, 1]},
	{"chez": "forge", "f": "pioche", "niv": 1, "n": "Pioche", "d": "Casse plus vite, 1 pierre de plus par rocher", "img": "pioche", "cost": {"bois": 4, "pierre": 8}, "coupe": [["rocher"], 1, 1]},
	{"chez": "armurerie", "f": "plastron", "niv": 1, "n": "Plastron de bois", "d": "Évite un quart des dégâts", "img": "plastron1", "cost": {"bois": 15}, "pare": .25},
	{"chez": "armurerie", "f": "plastron", "niv": 2, "n": "Plastron de pierre", "d": "Évite 40 % des dégâts", "img": "plastron2", "cost": {"bois": 8, "pierre": 20}, "pare": .4},
	{"chez": "armurerie", "f": "casque", "niv": 1, "n": "Casque de bois", "d": "Évite 10 % des dégâts", "img": "casque1", "cost": {"bois": 8, "pierre": 2}, "pare": .1},
	{"chez": "armurerie", "f": "casque", "niv": 2, "n": "Casque du sanglier", "d": "Évite 20 % des dégâts", "img": "casque2", "cost": {"pierre": 12, "defense": 1}, "pare": .2},
	{"chez": "armurerie", "f": "sabots", "niv": 1, "n": "Sabots de marche", "d": "Marche 12 % plus vite", "img": "sabots", "cost": {"bois": 10, "graine": 4}, "vite": .12},
	{"chez": "magie", "f": "baton", "niv": 1, "n": "Bâton de fée", "d": "Lance un trait magique de loin, 3 dégâts", "img": "baton", "cost": {"bois": 6, "poudre": 8}},
	{"chez": "magie", "donne": ["potion", 1], "n": "Potion de soin", "d": "Rend tous les cœurs", "img": "i_potion", "cost": {"navet": 2, "poudre": 1}},
	{"chez": "magie", "donne": ["retour", 1], "n": "Pierre de retour", "d": "Ramène à la maison, même depuis un donjon", "img": "i_retour", "cost": {"pierre": 5, "poudre": 2}},
]
## Modèle tenu en main, dans l'ordre envoyé aux copains
const LAMES := ["epee0", "epee1", "epee2", "hache", "pioche", "baton"]

## v = vitesse, r = rayon, vue = distance de détection, nuit = n'apparaît que la nuit, biome = index dans BIOMES
const MOBS := {
	"korrigan": {"n": "Korrigan", "hp": 4, "v": 1.44, "dmg": 1, "r": 0.31, "vue": 4.06, "biome": 0, "drop": [["poudre", 1, 1], ["graine", 0, 2]]},
	"follet": {"n": "Feu follet", "hp": 3, "v": 1.81, "dmg": 1, "r": 0.25, "vue": 5.31, "biome": 0, "nuit": 1, "vole": 1, "drop": [["poudre", 1, 2]]},
	"kobold": {"n": "Kobold", "hp": 8, "v": 1.69, "dmg": 2, "r": 0.34, "vue": 4.69, "biome": 1, "drop": [["corne", 0, 1], ["pierre", 1, 2]]},
	"nachtkrapp": {"n": "Nachtkrapp", "hp": 7, "v": 2.44, "dmg": 2, "r": 0.34, "vue": 5.94, "biome": 1, "nuit": 1, "vole": 1, "drop": [["poudre", 1, 3]]},
	"twrch": {"n": "Twrch Trwyth, le sanglier maudit", "hp": 50, "v": 1.5, "dmg": 2, "r": 0.75, "vue": 28.13, "boss": 1, "drop": [["defense", 1, 1], ["poudre", 4, 4]], "biome": -1},
}

## Transformations gagnées sur les boss, une seule à la fois. boss = qui la donne, preuve = objet qui prouve la victoire dans une ancienne partie, v = vitesse, peau = dégâts en moins
## charge : v = vitesse, t = durée, dmg = dégâts (et coups donnés aux arbres et aux rochers), cout = endurance
const FORMES := {
	"sanglier": {"n": "Forme du sanglier", "boss": "twrch", "preuve": "defense", "v": 1.3, "peau": 1, "charge": {"v": 10.0, "t": .55, "dmg": 4, "cout": 30.0}},
}
## Compétences : elles montent quand on les pratique, jusqu'au niveau NIVEAU_MAX. Leurs effets sont dans Jeu (chercher « niveau( »).
const COMPETENCES := {
	"bucheron": {"n": "Bûcheron", "d": "Arbres et rochers donnent parfois plus"},
	"fermier": {"n": "Fermier", "d": "Les récoltes donnent parfois plus"},
	"epeiste": {"n": "Épéiste", "d": "Certains coups frappent deux fois plus fort"},
	"batisseur": {"n": "Bâtisseur", "d": "Construit de plus loin"},
	"coureur": {"n": "Coureur", "d": "Plus vite, avec plus d’endurance"},
}
const NIVEAU_MAX := 10
static func seuil(n: int) -> float: return 4.0 * n * (n + 1)   ## expérience totale pour atteindre le niveau n
const ENDURANCE := 100.0
const ESQUIVE := {"v": 9.0, "t": .3, "cout": 25.0}

const BIOMES := ["La Clairière celte", "La Forêt-Noire"]
## Donjons : un genre par biome, et ce que contient leur coffre
const DONJONS := ["Tumulus des korrigans", "Mine des kobolds"]
const COFFRES := [[["poudre", 4, 6], ["graine", 4, 6], ["pierre", 5, 8]], [["poudre", 6, 9], ["corne", 2, 3], ["pierre", 8, 12]]]

## Objectifs guidés : la condition de chacun est dans Jeu.objectif_atteint()
const QUETES := [
	"Coupe des arbres : 8 bois",
	"Laboure la terre avec la houe",
	"Sème 3 graines de navet",
	"Construis 4 murs pour ta maison",
	"Pose un feu : les monstres le craignent",
	"Pose un lit, puis touche-le pour dormir",
	"Pose une forge, touche-la et forge l’épée de pierre",
	"Récolte 3 navets mûrs",
	"Offre 3 navets à l’autel des menhirs (vois la carte)",
	"Bats Twrch Trwyth, le sanglier maudit",
	"Touche la tête de sanglier pour te transformer",
	"Les ronces du nord sont ouvertes : explore !",
	"Ouvre le coffre d’un donjon (vois la carte)",
	"Construis l’armurerie et la table de magie",
	"Prototype terminé. Ton village t’attend !",
]
