---
name: cc-tweaked-games
description: Créer ou modifier des jeux et démos Lua pour CC Tweaked dans ce dépôt, en réutilisant ses bibliothèques graphiques et de sprites.
---

# Jeux et démos CC: Tweaked

Avant de coder, lire `Libs/README.md` et les modules concernés. Utiliser leurs
API existantes plutôt que recopier leur rendu ou inventer des fonctions.
Les chemins et la casse `Libs` sont importants ; `require` résout les modules
relativement au programme.

- Les coordonnées graphiques sont en sous-pixels 2 × 3 par caractère, mais
  chaque caractère ne peut afficher que deux couleurs. Respecter les règles de
  réduction et de transparence documentées.
- Redessiner le canvas avant chaque rendu animé. Gérer les événements et les
  changements de taille du terminal dans l'application ; recréer le canvas
  après un redimensionnement.
- Gérer les périphériques absents et restaurer les réglages modifiés en sortie.
  Ne pas supposer que HTTP ou un haut-parleur est disponible.
- Pour l'audio, CC: Tweaked décode le DFPWM ; ne pas supposer qu'il lit le MP3
  nativement. Aucune bibliothèque audio de ce dépôt n'est encore disponible.
- Tester les changements avec les tests Lua existants et documenter les API ou
  contraintes ajoutées. Ne pas promettre une fréquence d'images garantie.
