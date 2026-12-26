# Bibliothèques CC: Tweaked

Bibliothèques réutilisables pour les jeux et les démos CC: Tweaked :
`graphics.lua`, `sprites.lua`, `animation.lua`, `input.lua`, `ui.lua` et
`audio.lua`, `assets.lua` et `effects.lua`.

## Installation

Copiez le répertoire `Libs` à côté du programme Lua. Respectez la casse :
`Libs` commence par un L majuscule, suivi de lettres minuscules. Dans ce programme :

```lua
local graphics = require("Libs.graphics")
local sprites = require("Libs.sprites")
local animation = require("Libs.animation")
local input = require("Libs.input")
local ui = require("Libs.ui")
local audio = require("Libs.audio")
local assets = require("Libs.assets")
local effects = require("Libs.effects")
```

`require` cherche ces modules relativement au programme : si celui-ci est
dans un sous-répertoire, placez-y aussi `Libs`, ou configurez `package.path`.
Les modules graphiques ne nécessitent pas de haut-parleur ou d'API HTTP ;
`audio` utilise un haut-parleur et `assets` lit les fichiers via `fs`.

## Exemple

```lua
local graphics = require("Libs.graphics")
local sprites = require("Libs.sprites")

local screen = peripheral.find("monitor") or term.current()
local canvas = graphics.new(screen, "f")
local ship = sprites.new({
    ".0.",
    "0e0",
    "e.e",
})

canvas:clear("f")
ship:draw(canvas, 2, 2)
canvas:render()
```

Choisissez un ordinateur ou moniteur avancé pour les couleurs. L'appelant
gère l'échelle du moniteur, le curseur, les événements, les temporisations et
la restauration des réglages. Pour animer, effacez et redessinez le canvas à
chaque image avant `render` : dessiner à une nouvelle position n'efface pas
l'ancienne.

## `graphics`

- `graphics.new(target, background)` crée un canvas pour un terminal ou un
  moniteur. `background` est facultatif et vaut `"f"` (noir) par défaut.
- `canvas:getSize()` renvoie largeur et hauteur en sous-pixels : **2 × 3 par
  caractère** du terminal, mesurés à la création.
- `canvas:clear(color)` remplit le canvas.
- `canvas:setPixel(x, y, color)` écrit un sous-pixel ; hors écran, il est
  ignoré. `canvas:getPixel(x, y)` lit la couleur en mémoire, ou `nil` hors écran.
- `canvas:render()` affiche l'intégralité du canvas avec `blit`. Si la taille
  du terminal a changé, il signale une erreur : recréez le canvas après
  `monitor_resize` ou `term_resize`.

Les coordonnées commencent à 1 et sont arrondies à l'entier le plus proche
avec `math.floor(n + 0.5)`. Les couleurs sont les chiffres `blit` minuscules
`"0"` à `"9"` et `"a"` à `"f"` ; par exemple `"0"` est blanc, `"e"` rouge et
`"f"` noir. Voir [l'API colors](https://tweaked.cc/module/colors.html).

Un caractère ne peut afficher que **deux couleurs** pour ses six sous-pixels.
Le rendu conserve les deux couleurs les plus fréquentes dans chaque cellule ;
en cas d'égalité, la première rencontrée de gauche à droite puis de haut en bas
est prioritaire. Les autres couleurs deviennent la couleur la plus fréquente.
Le canvas en mémoire conserve néanmoins toutes les couleurs d'origine.
Le rendu complet à chaque image privilégie la simplicité ; sa fluidité dépend
de la taille de l'écran et des performances du serveur.

## `sprites`

- `sprites.new(rows)` crée un sprite à partir d'une liste non vide de chaînes
  de même largeur. Chaque caractère est une couleur `blit` ou `"."` pour la
  transparence. Les lignes sont copiées à la création.
- `sprite:getSize()` renvoie sa largeur et sa hauteur en sous-pixels.
- `sprite:draw(canvas, x, y)` dessine son coin supérieur gauche à ces
  coordonnées, avec le même arrondi et découpage que le canvas. Les points
  transparents laissent le contenu précédent intact.
- `sprite:intersects(x, y, other, otherX, otherY)` teste les rectangles
  englobants aux positions indiquées, **sans tenir compte de la transparence**.
- `sprites.frame(frames, duration, elapsed)` renvoie l'image correspondant au
  temps écoulé, en secondes, dans une animation en boucle. `frames` est une
  liste non vide, `duration` la durée positive de chaque image et `elapsed`
  un temps positif ou nul. L'appelant fournit le temps et dessine le résultat.

## `animation`

`animation.tween(from, to, duration, easing)` crée une interpolation scalaire
en secondes. `easing` est facultatif (`"linear"` par défaut) et accepte
`"inQuad"`, `"outQuad"`, `"inOutQuad"`, `"inCubic"`, `"outCubic"` ou
`"smoothstep"` ; les fonctions de la table `animation.easing` peuvent aussi
être fournies directement.

```lua
local move = animation.tween(1, 20, 2, "smoothstep")
local elapsed = os.clock() - startedAt
local x = move:at(elapsed)
if move:done(elapsed) then print("Animation terminee") end
```

`tween:at(seconds)` borne le temps à l'intervalle initial/final. Cadencez les
images avec `os.startTimer` ou les événements de jeu : le module ne démarre
pas de boucle, ne lit pas l'horloge et ne promet pas de fréquence d'images.

## `input`

`input.new()` crée un état d'entrées indépendant. Transmettez-lui les
événements reçus par votre boucle, par exemple
`controls:update(os.pullEvent())`. Les touches sont identifiées par
`"key:" .. tostring(keyCode)` et les boutons de souris par
`"mouse:" .. tostring(button)`.

- `controls:isDown(control)` indique si une touche ou un bouton souris est
  maintenu ; `wasPressed` et `wasReleased` rapportent les changements depuis
  le dernier `clearFrame()`.
- Un événement `monitor_touch` produit `wasPressed("touch")`.
- `getPointer()` renvoie les coordonnées les plus récentes, ou `nil` avant
  toute entrée souris/tactile, en cellules texte (colonnes/lignes). Un toucher
  inclut aussi le nom du moniteur.
- `getCharacter()` et `getScroll()` renvoient respectivement le dernier
  caractère clavier et le dernier sens de défilement depuis `clearFrame()`.
- Appelez `clearFrame()` une fois par image pour effacer les événements
  ponctuels ; les touches maintenues restent actives.

L'appelant conserve la maîtrise de `os.pullEvent`, des filtres d'événements et
du rythme de la boucle.

## `ui`

Les fonctions d'interface dessinent en cellules texte sur un terminal couleur
CC: Tweaked en utilisant `blit`. Elles n'affichent pas de sous-pixels.

- `ui.text(target, x, y, text, foreground, background)` écrit une ligne
  tronquée aux limites de l'écran. Les couleurs sont des chiffres `blit` ;
  le premier plan et le fond valent par défaut `"0"` et `"f"`.
- `ui.centerText(target, y, text, foreground, background)` centre une ligne.
- `ui.panel(target, x, y, width, height, options)` dessine une bordure ASCII
  et renvoie `{ x, y, width, height }`. Options : `title`, `message`,
  `foreground`, `background`, `borderForeground`, `borderBackground`.
- `ui.button(target, x, y, width, label, options)` dessine un bouton de
  3 lignes et renvoie son rectangle.
- `ui.contains(rect, x, y)` teste si une cellule se trouve dans ce rectangle
  (bords gauche/haut inclus, droite/bas exclus). Combinez-le aux coordonnées
  de `input:getPointer()` pour les clics et les touchers.

## `audio`

CC: Tweaked ne lit pas les MP3 nativement. `audio.play(speaker, source,
options)` décode du **DFPWM** avec `cc.audio.dfpwm`, puis transmet les blocs
au haut-parleur. La source est un chemin local ou une URL HTTP(S) ; pour le
streaming réseau, activez l'API HTTP.
La lecture nécessite un haut-parleur compatible `playAudio` et le module
`cc.audio.dfpwm` (CC: Tweaked 1.100 ou plus récent).

```lua
local audio = require("Libs.audio")
parallel.waitForAny(
    function() audio.play(speaker, "music.dfpwm", { volume = 1, loop = true }) end,
    runGame
)
audio.stop(speaker)
```

L'option `volume` est comprise entre 0 et 3 (défaut 1), `loop` vaut
`false` par défaut. La lecture est bloquante, traite le fichier par blocs de
16 Kio, et attend que le tampon du haut-parleur soit vide avant de terminer.
Exécutez-la dans un côté de `parallel.waitForAny` pour la faire cohabiter avec
une boucle de jeu. `audio.stop(speaker)` arrête le périphérique ; Ctrl+T
interrompt la lecture et ferme la source.

L'option facultative `yield` accepte une fonction appelée entre des portions
de 1 Kio du décodage. Le même décodeur est conservé et les échantillons sont
rassemblés avant l'envoi au haut-parleur : les blocs audio restent de 16 Kio.
Dans une boucle `parallel`, cette fonction peut rendre la main aux autres
coroutines, par exemple :

```lua
yield = function()
    os.queueEvent("audio_decode_yield")
    os.pullEvent("audio_decode_yield")
end
```

Sans cette option, chaque bloc est décodé en une fois comme auparavant.
La fonction est responsable de son propre mécanisme de reprise.

Convertissez les MP3 **avant le jeu** en DFPWM et distribuez le fichier
résultant. N'effectuez pas cette conversion sur l'ordinateur CC: Tweaked. Une
connexion HTTP fournit un flux, pas un lecteur MP3 ni une garantie de débit
continu.

## `assets`

`assets.sprite(path)` charge un sprite depuis un fichier texte local et le
met en cache par chemin. Chaque ligne décrit une ligne du sprite avec les
couleurs `blit` minuscules `0-9`, `a-f` et le point `.` transparent, comme
pour `sprites.new`.

```text
..00..
.0ee0.
00ee00
.0..0.
```

`assets.clear(path)` invalide une entrée ; `assets.clear()` vide tout le
cache. L'appelant doit invalider après avoir remplacé un fichier en jeu.
Les erreurs de lecture et les lignes de tailles ou caractères invalides sont
signalées, sans sprite de remplacement silencieux.

## `effects`

`effects.emitter(options)` crée un émetteur de particules pour un canvas
graphique. Options : `color` (défaut `"e"`) ou liste `colors`, `speed`
(défaut 3 sous-pixels/seconde), `lifetime` (défaut 1 seconde), `gravity`
(défaut 0 sous-pixels/seconde²) et `maxParticles` (défaut 256).

- `emitter:emit(x, y, count)` crée un burst à direction aléatoire et renvoie
  le nombre effectivement créé. La limite `maxParticles` est respectée.
- `emitter:update(delta)` avance les particules et retire celles dont la durée
  de vie est écoulée ; `delta` est exprimé en secondes.
- `emitter:draw(canvas)` dessine chaque particule via `canvas:setPixel`.
- `emitter:count()` renvoie le nombre actif ; `emitter:clear()` les supprime.

L'émetteur ne crée pas de boucle ni de source d'aléatoire dédiée. Utilisez-le
dans la boucle de jeu existante et choisissez une graine aléatoire adaptée si
vous avez besoin d'effets reproductibles.

## Tests

Depuis la racine du dépôt, exécutez `lua tests/libs.lua` et
`lua tests/libraries.lua` avec un interpréteur Lua compatible. Les tests
simulent terminaux, événements et périphériques ; un essai dans CC: Tweaked
reste utile pour vérifier les API matérielles et la fluidité.
