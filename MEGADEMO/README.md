# MEGADEMO pour CC: Tweaked

Une démo en boucle inspirée des mégadémos Amiga : plasma, tunnel, copper
bars, rotozoomer, shadebobs, glenz vectors, feu, explosion de particules,
objets 3D en vector balls et vaisseau polygonal en plein écran. Les objets et
effets gardent des palettes stables pendant leurs animations.
Les caractères graphiques du moniteur offrent une résolution de 2 × 3
sous-pixels par caractère. Le texte du bas défile sur une sinusoïde par pas
d'un sous-pixel, avec un rafraîchissement indépendant jusqu'à 20 fois par
seconde. Le vaisseau utilise tout l'écran : le texte disparaît pendant ce tableau.
La bande-son est le morceau `music.mp3`, converti en DFPWM pour CC:Tweaked.

## Installation

- Un ordinateur CC: Tweaked, un mur rectangulaire de **4 moniteurs avancés
  de large sur 3 de haut**, reliés en un seul écran.
- CC:Tweaked 1.100 ou plus récent et un haut-parleur relié à l'ordinateur
  pour la musique. Sans haut-parleur, la démo fonctionne aussi, mais sans son.
- Branchez directement les périphériques ou utilisez des modems filaires et
  des câbles réseau. Un modem sans fil ne permet pas de relier les moniteurs.
- Avec l'API HTTP activée sur le serveur, téléchargez et lancez directement
  la dernière version :

```text
wget run https://raw.githubusercontent.com/BRCTheGreat/Puissance4/main/MEGADEMO/megademo.lua
```

Sinon, copiez `megademo.lua` sur l'ordinateur, par exemple avec `edit` et un
copier-coller, puis lancez :

```text
megademo
```

Le programme détecte automatiquement le premier moniteur et le premier
haut-parleur accessibles. Pour choisir les périphériques lorsqu'il y en a
plusieurs, indiquez leurs noms (face ou nom de réseau) :

```text
megademo top speaker_0
```

Avec `wget run`, ajoutez ces mêmes noms après l'URL.

L'écran passe à l'échelle 0,5 et doit mesurer au minimum 25 × 14 caractères
à cette échelle. Les dimensions sont détectées automatiquement ; les treize
tableaux alternent toutes les 18 secondes avec des transitions variées :
balayage, dissolution, volets, iris, rideaux, losange et damier. Maintenez
**Ctrl+T** pour arrêter :
l'écran est effacé et ses réglages d'origine sont rétablis.

## Musique

Avec un haut-parleur, le programme cherche d'abord `music.dfpwm` dans le
répertoire courant, puis `MEGADEMO/music.dfpwm` depuis ce répertoire. Sinon,
il récupère le fichier depuis GitHub avec l'API HTTP et le lit par blocs, sans
le sauvegarder sur le disque de l'ordinateur. Le fichier doit avoir été publié
sur la branche `main` pour que ce téléchargement fonctionne. Une erreur est
affichée si la musique ne peut pas être ouverte ou téléchargée.

Le morceau et les tableaux tournent en boucle indépendamment : leur
synchronisation et la fluidité dépendent du serveur et du temps de chargement.
Le haut-parleur utilise le volume maximal (3) et la bande-son a été
remasterisée plus fort. Le volume perçu dépend aussi du réglage sonore
Minecraft et de la distance au haut-parleur.
Pour une utilisation hors ligne, copiez le fichier DFPWM à l'un des
emplacements ci-dessus ; il occupe environ 1,1 Mo, ce qui peut dépasser la
capacité par défaut d'un ordinateur CC:Tweaked. Un fichier local est toujours
prioritaire : remplacez-le pour profiter d'une nouvelle version de la musique.

Pour reconvertir le MP3 après modification :

```text
ffmpeg -i music.mp3 -map 0:a:0 -ac 1 -ar 48000 -af "acompressor=threshold=0.1:ratio=3:attack=10:release=120:makeup=5,alimiter=limit=0.95:level=disabled" -c:a dfpwm -f dfpwm music.dfpwm
```
