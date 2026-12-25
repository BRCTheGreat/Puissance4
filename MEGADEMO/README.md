# MEGADEMO pour CC: Tweaked

Une démo en boucle : étoiles, objets 3D en vector balls, texte défilant
multicolore et techno générée en direct. Aucun téléchargement audio nécessaire.

## Installation

- Un ordinateur CC: Tweaked, un mur rectangulaire de **4 moniteurs avancés
  de large sur 3 de haut**, reliés en un seul écran.
- Un haut-parleur CC: Tweaked relié à l'ordinateur pour la musique. Sans lui,
  la démo fonctionne aussi, mais sans son.
- Branchez directement les périphériques ou utilisez des modems filaires et
  des câbles réseau. Un modem sans fil ne permet pas de relier les moniteurs.
- Copiez `megademo.lua` sur l'ordinateur, par exemple avec `edit` et un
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

L'écran passe à l'échelle 0,5 et doit mesurer au minimum 25 × 14 caractères
à cette échelle. Les dimensions sont détectées automatiquement ; les trois
scènes alternent toutes les 15 secondes. Maintenez **Ctrl+T** pour arrêter :
l'écran est effacé et ses réglages d'origine sont rétablis.

La musique utilise les instruments intégrés du haut-parleur ; sa cadence et
la fluidité des animations dépendent des performances du serveur.
