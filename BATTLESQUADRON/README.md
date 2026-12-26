# Battle Squadron — shoot'em up CC: Tweaked

Trois niveaux à défilement vertical, chacun avec un boss intermédiaire et un
boss final. Détruisez les ennemis, évitez leurs tirs et terminez les trois
niveaux avant d'épuiser vos trois vies. Après un impact, le vaisseau
clignote : il est temporairement invulnérable.

## Installation

- CC: Tweaked 1.100 ou plus récent et un ordinateur ou moniteur **avancé**
  couleur d'au moins 26 × 16 caractères. Un mur de moniteurs plus grand est
  conseillé. Le moniteur est automatiquement réglé à l'échelle 0,5.
- Avec l'API HTTP activée, installez et lancez depuis la branche `main` :

  ```text
  wget run https://raw.githubusercontent.com/BRCTheGreat/Puissance4/main/BATTLESQUADRON/install.lua
  ```

  Ajoutez éventuellement le nom du moniteur après l'URL. L'installateur refuse
  d'écraser un dossier `BATTLESQUADRON` existant ; après installation, lancez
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

- Lancez `BATTLESQUADRON/battlesquadron`. Le premier moniteur détecté est
  utilisé, sinon l'écran de l'ordinateur. Pour choisir un moniteur, ajoutez
  son nom : `BATTLESQUADRON/battlesquadron top`. Le clavier de l'ordinateur
  commande aussi le jeu affiché sur un moniteur.

## Commandes

- **Entrée** : commencer ou rejouer ; **Échap** : quitter ; **P** : pause.
- **Flèches**, **ZQSD** ou **WASD** : déplacer le vaisseau. Le tir est
  automatique.
- **1, 2, 3** : choisir respectivement laser, tir divergent et plasma,
  une fois l'arme correspondante débloquée.

Tous les quatre ennemis détruits, un bonus descend à l'écran. Ramassez-le
pour débloquer d'abord le tir divergent, puis le plasma ; les bonus suivants
augmentent la puissance de l'arme sélectionnée jusqu'au niveau 3. Les boss
libèrent aussi un bonus de puissance. Chaque arme conserve son niveau quand
on en change. La barre en haut indique la vie du boss.

## Musique

Le fichier fourni `music.dfpwm` est la conversion du fichier source
`Battle Squadron - Ingame Theme (AMIGA OST).mp3` fourni dans le dépôt de
travail. Branchez un haut-parleur : la musique joue en boucle pendant la
partie. En l'absence de fichier local, le jeu lit la musique en flux HTTP
depuis GitHub si l'API HTTP est disponible. L'installation `wget run`
n'enregistre pas la musique : elle nécessite une connexion active pour le son.
Sans haut-parleur, ou sans fichier local ni API HTTP, le jeu fonctionne sans
musique et l'indique sur l'écran d'accueil. Les erreurs de lecture sont
signalées. La pause arrête le jeu, pas la musique.

Le DFPWM local occupe environ 1,6 Mo : prévoyez un stockage CC: Tweaked suffisant.
Pour le recréer depuis le MP3
sur votre ordinateur hôte, avec FFmpeg :

```text
ffmpeg -i "Battle Squadron - Ingame Theme (AMIGA OST).mp3" -map 0:a:0 -ac 1 -ar 48000 -c:a dfpwm -f dfpwm BATTLESQUADRON/music.dfpwm
```

Le rendu et la musique partagent les ressources du serveur : leur fluidité
dépend notamment de la taille de l'écran et des performances disponibles.
Le jeu restaure les réglages de l'écran à la sortie, y compris après Ctrl+T.

## Tests

Depuis la racine du dépôt, exécutez `lua tests/battlesquadron.lua`. Les tests
simulent les combats, la progression, les commandes, les périphériques et les
redimensionnements ; un essai en jeu dans CC: Tweaked reste recommandé.
