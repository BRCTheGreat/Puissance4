# Démo des bibliothèques graphiques

Un vaisseau animé traverse un champ d'étoiles, une planète et un satellite.
La démo utilise le canvas, les sous-pixels, les sprites transparents, les
images d'animation et la détection de collision rectangulaire de `Libs`.
L'indication « CONTACT ! » apparaît lorsque les rectangles du vaisseau et de
la planète se chevauchent.

## Installation et premier lancement dans Minecraft

Sur un ordinateur **avancé** CC: Tweaked avec l'API HTTP activée :

```text
wget run https://raw.githubusercontent.com/BRCTheGreat/Puissance4/main/DEMO/install.lua
```

Cette commande télécharge la démo et les bibliothèques de `Libs` dans un
nouveau répertoire `DEMO`, puis la lance. Elle nécessite que ces fichiers
aient été publiés sur la branche `main`. L'installateur refuse de remplacer un
répertoire `DEMO` existant ; en cas d'erreur d'écriture, une installation
partielle peut rester dans ce répertoire.

Pour les lancements suivants, depuis le répertoire où la démo a été installée :

```text
DEMO/demo
```

La démo utilise le premier moniteur accessible, ou l'écran de l'ordinateur
si aucun moniteur n'est trouvé. Les moniteurs doivent être avancés et reliés
directement ou par modem filaire. Pour choisir un moniteur précis :

```text
DEMO/demo top
```

Remplacez `top` par le nom ou la face du moniteur. L'écran doit mesurer au
moins 18 × 10 caractères, à l'échelle 0,5 pour un moniteur. Appuyez sur
**Q** sur l'ordinateur ou maintenez **Ctrl+T** pour quitter. La démo efface
l'écran à la sortie et restaure les réglages de curseur, de couleurs et
d'échelle qu'elle a modifiés. Les moniteurs ne sont pas obligatoires et aucun
haut-parleur n'est nécessaire.

## Installation manuelle

Copiez `DEMO/demo.lua` et le répertoire `Libs` à côté de `DEMO` :

```text
DEMO/demo.lua
Libs/graphics.lua
Libs/sprites.lua
```

Depuis ce répertoire, exécutez `DEMO/demo`. Le programme accepte aussi une
copie de `Libs` dans `DEMO`, comme celle créée par l'installateur. La démo
utilise `graphics` et `sprites` ; les autres modules sont disponibles pour
vos propres programmes.
La fréquence et la fidélité des couleurs dépendent du serveur, de la taille
de l'écran et des limites de deux couleurs par caractère du terminal.
