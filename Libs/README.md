# Bibliothèques CC: Tweaked

Premières briques pour les jeux et les démos : `graphics.lua` et `sprites.lua`.
Elles utilisent le terminal ou un moniteur et ne modifient pas la MEGADEMO.

## Installation

Copiez le répertoire `Libs` à côté du programme Lua. Respectez la casse :
`Libs` commence par un L majuscule, suivi de lettres minuscules. Dans ce programme :

```lua
local graphics = require("Libs.graphics")
local sprites = require("Libs.sprites")
```

`require` cherche ces modules relativement au programme : si celui-ci est
dans un sous-répertoire, placez-y aussi `Libs`, ou configurez `package.path`.
Ces modules utilisent les API de terminal standard de CC: Tweaked ; ils ne
nécessitent pas de haut-parleur ou d'API HTTP.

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

## Tests

Depuis la racine du dépôt, exécutez `lua tests/libs.lua` avec un interpréteur
Lua compatible. Le test simule un terminal ; un essai dans CC: Tweaked reste
utile pour vérifier le rendu et la fluidité sur le matériel cible.
