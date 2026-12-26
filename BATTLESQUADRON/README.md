# Battle Squadron — shoot'em up CC: Tweaked

Trois niveaux à défilement vertical, chacun avec un boss intermédiaire et un
boss final. Détruisez les ennemis, évitez leurs tirs et terminez les trois
niveaux avant d'épuiser vos trois vies. Après un impact, le vaisseau
clignote : il est temporairement invulnérable.

Chaque niveau possède son décor défilant et ses deux adversaires, aux
silhouettes et aux tirs distincts :

1. Champ d'astéroïdes : **Sentinel** et **Dreadnought**.
2. Monde océanique : **Raider** et **Manta**.
3. Zone volcanique : **Bastion** et **Overlord**.

Les boss de fin sont plus grands et plus résistants que les boss de
milieu de niveau.

Les tirs ennemis sont des projectiles vert clair à centre blanc, distincts
des explosions orange et rouges. Leur zone de collision reste plus petite
que leur dessin.

## Installation

- CC: Tweaked 1.100 ou plus récent et un ordinateur **avancé** couleur dont
  l'écran mesure au moins 26 × 16 caractères. Le jeu s'affiche sur l'ordinateur,
  même si un moniteur est connecté.
- Avec l'API HTTP activée, installez et lancez depuis la branche `main` :

  ```text
  wget run https://raw.githubusercontent.com/BRCTheGreat/Puissance4/main/BATTLESQUADRON/install.lua
  ```

  L'installateur refuse d'écraser un dossier `BATTLESQUADRON` existant ; après installation, lancez
  `BATTLESQUADRON/battlesquadron`. Les fichiers doivent d'abord être publiés
  sur `main` pour que cette commande fonctionne.
- Pour une installation manuelle, copiez le dossier `BATTLESQUADRON` complet ainsi que le dossier `Libs` du
  dépôt à côté de celui-ci sur l'ordinateur CC: Tweaked :

  ```text
  BATTLESQUADRON/
    battlesquadron.lua
    game.lua
    music.dfpwm
  Libs/
    graphics.lua, sprites.lua, animation.lua, input.lua, ui.lua, audio.lua, effects.lua
  ```

- Lancez `BATTLESQUADRON/battlesquadron` sur l'ordinateur avancé.

## Commandes

- **Entrée** : commencer ou rejouer ; **Échap** : quitter ; **P** : pause.
- **Flèches**, **ZQSD** ou **WASD** : déplacer le vaisseau. Le tir est
  automatique.
- **1, 2, 3** : choisir à tout moment l'une des trois armes :
  - **bleu clair : laser**, rapide et rectiligne, avec davantage de rayons
    parallèles aux niveaux supérieurs ;
  - **orange : tir divergent**, qui couvre une zone de plus en plus large ;
  - **violet : missiles à tête chercheuse**, qui se dirigent vers l'ennemi ou
    le boss visible le plus proche. Leur nombre et leurs dégâts augmentent
    avec leur niveau ; sans cible, ils continuent tout droit.

Tous les quatre ennemis détruits, un bonus descend à l'écran ; les boss en
libèrent aussi. Les bonus alternent dans cet ordre :
**bleu clair** (laser), **orange** (tir divergent), **violet** (missiles),
**jaune** (vitesse) et **rose** (module).

Chaque bonus d'arme améliore **l'arme de sa couleur**, même si une autre est
sélectionnée. Chaque arme commence au niveau 1 et atteint au maximum le
niveau 3. Le bonus jaune augmente la vitesse du vaisseau, elle aussi limitée
au niveau 3. Le bonus rose ajoute un satellite qui tourne autour du vaisseau
et intercepte les tirs ennemis, mais pas les collisions avec les vaisseaux.
Un seul satellite peut être actif ; les bonus roses supplémentaires n'en
ajoutent pas. Ces améliorations persistent après la perte d'une vie et entre
les niveaux, jusqu'à la fin de la partie.

L'interface affiche les niveaux des armes dans leurs couleurs ; `>` indique
l'arme active. En bas, `VIT` indique la vitesse et `MOD ON` la présence du
satellite. La barre en haut indique la vie du boss.

## Musique et bruitages

Le fichier fourni `music.dfpwm` est la conversion du fichier source
`Battle Squadron - Ingame Theme (AMIGA OST).mp3` fourni dans le dépôt de
travail. Branchez un haut-parleur : la musique joue en boucle pendant la
partie. En l'absence de fichier local, le jeu lit la musique en flux HTTP
depuis GitHub si l'API HTTP est disponible. L'installation `wget run`
n'enregistre pas la musique : elle nécessite une connexion active pour le son.
Sans haut-parleur, ou sans fichier local ni API HTTP, le jeu fonctionne sans
musique et l'indique sur l'écran d'accueil. Les erreurs de lecture sont
signalées. La pause arrête le jeu, pas la musique.

Les tirs, explosions, impacts, bonus et boss utilisent des notes Minecraft
jouées par le haut-parleur, simultanément avec la musique. Un seul
haut-parleur suffit ; sans haut-parleur, le jeu reste jouable. Les bruitages
rapprochés sont limités et peuvent être omis si le haut-parleur atteint sa
limite de notes par tick.

Le DFPWM local occupe environ 1,6 Mo : prévoyez un stockage CC: Tweaked suffisant.
Pour le recréer depuis le MP3
sur votre ordinateur hôte, avec FFmpeg :

```text
ffmpeg -i "Battle Squadron - Ingame Theme (AMIGA OST).mp3" -map 0:a:0 -ac 1 -ar 48000 -c:a dfpwm -f dfpwm BATTLESQUADRON/music.dfpwm
```

Le décodage de la musique est réparti entre les images pour limiter les
pauses. Le rendu et la musique partagent néanmoins les ressources du serveur :
leur fluidité dépend notamment de la taille de l'écran et des performances disponibles. Le
jeu limite le retard rattrapé après une longue interruption pour conserver des
collisions fiables ; il peut donc ralentir si le serveur est surchargé.
Le jeu restaure les réglages de l'écran à la sortie, y compris après Ctrl+T.

## Tests

Depuis la racine du dépôt, exécutez `lua tests/battlesquadron.lua`. Les tests
simulent les combats, la progression, les commandes, les périphériques et les
redimensionnements ; un essai en jeu dans CC: Tweaked reste recommandé.
