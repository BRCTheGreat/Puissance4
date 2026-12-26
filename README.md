# Puissance 4 pour CC: Tweaked

La [MEGADEMO](MEGADEMO/README.md) est une animation indépendante pour un mur
de moniteurs 4 × 3, avec musique sur haut-parleur.

Le [shoot'em up Battle Squadron](BATTLESQUADRON/README.md) propose trois
niveaux, des boss, plusieurs armes et une bande-son sur haut-parleur.

Des [bibliothèques réutilisables](Libs/README.md) pour graphismes, sprites,
animations, entrées, interfaces, audio DFPWM, assets et particules sont
disponibles pour les jeux et démos CC: Tweaked.
La [démo des sprites](DEMO/README.md) montre comment les utiliser.

Un prototype pour deux joueurs humains : les pions rouges et jaunes tombent
dans une grille de 7 colonnes par 6 lignes. La partie s'arrête après une
victoire ou un match nul. Le bouton reset démarre une nouvelle partie.

## Matériel et branchements

- Un ordinateur principal et huit ordinateurs pour les boutons.
- Neuf modems **sans fil**, un par ordinateur. Placez chaque modem à l'arrière
  (`back`) de son ordinateur. Les ordinateurs des boutons doivent être à
  portée du principal.
- Un mur rectangulaire de moniteurs **avancés** (couleur), par exemple 7 × 6,
  placé directement au-dessus (`top`) de l'ordinateur principal. Les moniteurs
  doivent former un seul écran connecté.
- Huit boutons physiques : chacun commande un ordinateur distinct. Placez le
  bouton sur la face gauche (`left`) de son ordinateur ou raccordez cette face
  à un bloc alimenté par le bouton.

Les côtés sont relatifs à la face avant de chaque ordinateur. Chaque bouton
utilise un signal redstone local, mais aucun câble redstone ou réseau ne relie
les ordinateurs entre eux. Si nécessaire, modifiez `modemSide`, `monitorSide`
ou `buttonSide` au début des programmes pour adapter les branchements.

## Installation et lancement

1. Copiez `puissance4.lua` sur le principal et `boutons.lua` sur chacun des
   huit ordinateurs de boutons, par exemple avec `edit` et un copier-coller.
2. Exécutez `id` sur chacun des neuf ordinateurs et notez son identifiant.
3. Sur le principal, lancez `puissance4` suivi des **huit ID des ordinateurs
   de boutons**, dans l'ordre des colonnes 1 à 7, puis du reset. Tous les ID
   doivent être distincts.
4. Sur chacun des huit ordinateurs de boutons, lancez `boutons` suivi de l'ID
   du principal. L'action d'un bouton est déterminée par la position de son ID
   dans la commande du principal.

Par exemple, si le principal a l'ID 2 et les boutons les ID 3 à 10 :

```text
Principal : puissance4 3 4 5 6 7 8 9 10
Bouton 1  : boutons 2
Bouton 2  : boutons 2
...
Bouton 7  : boutons 2
Reset     : boutons 2
```

Ici, l'ordinateur 3 commande la colonne 1, l'ordinateur 9 la colonne 7 et
l'ordinateur 10 le reset. Les deux programmes doivent rester en cours
d'exécution : relancez-les après un redémarrage des ordinateurs. Maintenez
Ctrl+T pour arrêter un programme.

Le moniteur doit mesurer au moins 14 colonnes et 14 lignes de texte à
l'échelle 0,5. Les colonnes pleines ne changent pas le tour ; après la fin
d'une partie, seul reset permet de rejouer. Un bouton maintenu n'est compté
qu'une fois jusqu'à son relâchement.

Les messages Rednet ne sont pas authentifiés : ce prototype est destiné à un
réseau de jeu de confiance. La réception des messages n'est pas garantie ;
vérifiez les ID, la portée des modems et les neuf programmes si un bouton ne
répond pas. La grille est remise à zéro au redémarrage du programme principal.

boutons 15
puissance4 18 20 21 22 19 23 24 17

