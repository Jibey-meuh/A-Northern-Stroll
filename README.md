# A Northern Stroll

A cute co-op game for Android, somewhere between Animal Crossing, Stardew Valley and Valheim. Farm and build your village by day, and face creatures from Celtic, Germanic, Slavic and Scandinavian folklore by night.

![A two-storey house from outside, upstairs, and at sunset](captures/godot-0.6.png)

**[Download the Android app](https://jibey-meuh.github.io/A-Northern-Stroll/)** · Android 7 or newer, allow apps from this source when asked.

**Status:** early prototype, not yet tested on many phones. See [what changed in each version](CHANGELOG.md).

## What you can do

- Chop trees, mine rocks, till, sow and harvest.
- Build a home with walls, floors, doors, a bed and a campfire.
- Build a forge, an armoury and a magic table to craft weapons, tools, armour, a magic staff and potions.
- Tame, feed and breed hens, sheep, Highland cows and foxes, and take one along as a companion.
- Sew outfits, pyjamas and animal hats at the loom, and dye them with petals.
- Link places with coloured portals, and cook meals that give bonuses, monster parts included.
- Fight korrigans and will-o'-the-wisps, then call the boss Twrch Trwyth to open the Black Forest.
- Explore a large island made from a three-word code: share the code and a friend gets the same world, dungeons included.
- Go down into eight small dungeons, find the chest, and check the map to find your way.
- Play with friends on the same Wi-Fi: one hosts a village, the others join by its name.
- Or keep a world open day and night on a small Linux server: `curl -fsSL https://raw.githubusercontent.com/Jibey-meuh/A-Northern-Stroll/main/outils/serveur.sh | sudo bash`, then open UDP port 24680.
- Play in English or French.

The game targets older phones too: low-poly 3D, a light renderer, and image quality that drops by itself when the phone struggles.

## Run it

1. Install [Godot 4.7](https://godotengine.org/download).
2. Open `jeu/project.godot` and press Play.
3. Move with WASD or the arrow keys, and turn the view with Q and E.

On Linux, `bash outils/installer.sh` downloads Godot and the Android tools. To build the Android app, create a signing key as `outils/test.keystore` (alias `test`), then run `bash outils/fabriquer.sh`.

## Find your way around

Code comments are in French. [CLAUDE.md](CLAUDE.md) says which file does what. Most content (monsters, items, crops, goals) lives in `jeu/code/donnees.gd`.

## Licence

The code is under the [GNU GPL v3](LICENSE). The Grandstander font is under the [SIL Open Font License](jeu/police/OFL.txt).

---

## En français

Un jeu coopératif mignon pour Android : le jour, on cultive et on bâtit son village ; la nuit, le folklore se réveille. Pour l'essayer, ouvre `jeu/project.godot` avec Godot 4.7. Le jeu existe en anglais et en français.
