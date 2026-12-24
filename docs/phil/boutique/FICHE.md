# Boutique : fiche technique

Enchaînement demandé par Antoine le 23 décembre 2026 (d'après une vidéo de Catzy), dessiné par Studio. Les images de `reference/` font foi, puis cette fiche. `reference/boutique_parcours.mp4` montre tout le parcours : l'extraire en images si besoin (`ffmpeg -i boutique_parcours.mp4 -vf fps=5 img_%03d.png`).

Mesures en points pour 390 × 844, captures en ×2 **sans zone sûre**. Mêmes règles que l'accueil : Rubik (`homeV2Text`), encre `#43301F`, stickers affichés à taille × 1,19, positions du décor multipliées par `largeur / 390`, marges de 16.

## 1. Parcours

1. **Étal** (`01`, `02`, `09`). Remplace `HomeShopPage` : page plein écran, **sans la barre de navigation de l'app**. Une flèche en haut à gauche ramène à l'accueil. Deux rayons en bas : Vêtements, Meubles.
2. **Essayage** (`03`, `04`, `08`, `10` à `12`). S'ouvre quand on touche un article. La page glisse depuis la droite en 380 ms, courbe `cubic-bezier(.3,.8,.3,1)`. La flèche fait l'inverse et l'étal retrouve sa position de défilement.
3. **Achat** (`05`, `06`), puis retour à l'étal, où l'article est marqué « À toi » (`07`).

## 2. Étal

De l'arrière vers l'avant :

| Élément | Image (`boutique/etal/`) | Position |
|---|---|---|
| Fond | `vetements_fond`, `meubles_fond` | 0, 0, 390 × 270 |
| Marchand | `vetements_marchand` | 51, 76, 143,7 × 190 |
| | `meubles_marchand` | 38,7, 94,3, 146,3 × 171,7 |
| Comptoir | `vetements_comptoir` | 0, 147, 390 × 123 |
| | `meubles_comptoir` | 0, 182, 390 × 88 |
| Auvent | `vetements_auvent`, `meubles_auvent` | 0, −70, 390 × 166 |

- Fond, marchand et comptoir défilent avec la page. **L'auvent, la flèche et les pièces restent fixes** au-dessus. L'auvent se prolonge de 70 vers le haut pour la barre d'état : décaler toute la scène de la zone sûre.
- Fond de page `#3F8F70`. Barre des rayons : bande de 78 plus la zone sûre, `#357D61`, deux boutons entre x = 60 et 330, écart 10, hauteur 68, coins 20. Actif : blanc à 24 %. Stickers `onglet_vetements` et `onglet_meubles` (dans `accueil_v2/stickers/`), taille 42, libellé 12,5 graisse 600 blanc.
- Changement de rayon : le marchand monte de derrière le comptoir, 550 ms, de +150 à 0 avec un dépassement de −8 à 65 %. Une seule fois, puis il ne bouge plus.
- Flèche : bouton blanc 46 × 46 à (16, 22), coins 16, en relief (dessous `#D9D6CF`, 4). Pièces : même pastille que l'accueil.
- **Bandeau Premium**, seulement sans abonnement : 358 × 78, `#FFCF5C`, dessous `#DFA437` de 6, coins 24. « Passe au Premium » 18 gras, « Toutes les affirmations » 14 `#5D4527`. Image `premium_phil` à droite. Ouvre `showPremiumPaywall(context, from: 'shop')`.
- Titres de section : 18 gras blanc, x = 20, 22 au-dessus et 11 en dessous.
- Cartes : 3 colonnes, écart 10, blanches, coins 26, dessous `#D9D6CF` de 5. Article : hauteur 138, vignette 88 × 66. Tenue complète : hauteur 172, vignette 88 × 100. Nom 13 graisse 600 `#35312D`. Prix 15 gras avec la pièce de 22, ou « À toi » 13 graisse 500 `#716C65` dès qu'une couleur est possédée. La vignette est celle de la première couleur.
- Ordre : celui du catalogue. Vêtements : tenues complètes, puis vêtements. Meubles : une seule section, « Pour la cabane ».

## 3. Essayage

- Haut de l'écran, 0 à 392. Vêtements : image `essayage_fond` (0, −70, 390 × 470). Phil' : toile de 1199 × 1312 posée à x = 67,4, y = 75,8, soit 1 unité = 0,2136 pt.
- Meubles : la pièce, composée comme au point 5, décalée de −80. Phil' : x = 98, y = 138, 1 unité = 0,1618 pt. Il porte ses vêtements.
- Bas de l'écran : `#FDF4E3` à partir de y = 388, bord festonné : 13 cercles de rayon 16,5, tous les 30, premier centre x = 15, centre à y = 392.
- Nom 20 gras à y = 404. Phrase 14,5 `#6F6558` à y = 431 : « Choisis ta couleur préférée », « Phil' le porte », « Installé dans ta cabane » ou « Il est à toi ».
- Bouton 260 × 60 à (65, 464), coins 20, dessous de 6, texte 18 gras :

| Cas | Texte | Couleurs |
|---|---|---|
| Pas possédé, assez de pièces | prix et pièce | `#FFCF5C`, `#DFA437`, encre |
| Pas possédé, pas assez | « Il te manque N » et pièce | `#E6DFD0`, `#C9C0AD`, `#6F6558` |
| Possédé, pas porté | « Mettre » ou « Installer » | `#5CB873`, `#459A5B`, blanc |
| Possédé, porté | « Enlever », ou « C'est en place » pour lit, coin, tapis et mur s'il n'y a rien à retirer | idem |

- Six couleurs : 3 × 2 à partir de y = 544, x = 16, écart 12, hauteur 118, blanches, coins 26, contour de 4 (`#FFFFFF`, ou `#FFCF5C` pour la couleur choisie). Vignette 96. Coche verte (celle de l'accueil, 26) si cette couleur est possédée.
- On arrive sur la première couleur possédée, sinon la première. Sur un petit écran, le bas défile.

**Phil' pendant l'essayage** : `yeux_rire` et `bouche_rire`. À chaque changement de couleur, petit saut de 500 ms (−70 unités, ±3°). À l'achat, `joy_jump`, 8 petits cœurs et étoiles qui partent en cercle en 1,1 s, et vibration légère. Bouton gris touché : il tremble de ±7 pendant 300 ms, sans acheter.

**Meuble qui arrive** : il part décalé de −110 (lit, mur), +110 (coin) ou 0, et de −30 en hauteur, transparent, puis se pose en 800 ms après 280 ms d'attente. Seulement à l'ouverture, pas à chaque couleur.

## 4. Vêtements en calques

Catalogue complet : `assets/jsons/phil_boutique.json` (noms, prix, emplacements, couleurs, fichiers). **Lire ce fichier dans l'app, ne pas recopier les données en dur.**

Images dans `boutique/vetements/`, 700 × 883. Leur toile couvre x de 0 à 1199 et **y de −200 à 1312** : les dessiner dans le rectangle (0, −200, 1199, 1512) du repère de Phil', avec la transformation du membre qu'elles suivent.

Ordre complet, de l'arrière vers l'avant :

| Calque | Suit |
|---|---|
| `dos` (cape) | `body` |
| oreilles, jambes de Phil' | |
| `jambes` | racine, comme les jambes |
| `body` de Phil', `arm_left`, `arm_right` | |
| `manche_gauche`, `manche_droite` | `arm_left`, `arm_right` |
| `corps` | `body`. **Après les bras** : c'est ce qui garde une épaule propre bras levé |
| `col` | `body` |
| `cou` | `body` |
| `head`, yeux, bouche | |
| `visage` | `head` |
| `tete` | `head` |

Contrôlé par Studio au repos et bras levé à −95°. Un emplacement ne porte qu'un article (`tete`, `visage`, `cou`, `corps`). Une tenue complète remplit plusieurs emplacements d'un coup.

L'étendre dans `PhilRig` : un paramètre `tenue` (emplacement → article et couleur). Phil' garde ses vêtements **partout où il est en calques**, donc aussi sur l'accueil.

## 5. Meubles

Images dans `boutique/meubles/`. Chaque meuble a un `rect` [x, y, l, h] dans le repère du décor de l'accueil (390 de large). Ordre d'affichage :

1. `accueil_v2/decors/cabane_vide.png`, posée à y = −70
2. `plafond`, 3. `mur`, 4. `coin`, 5. `lit`, 6. `tapis`, 7. Phil'

Un meuble par emplacement. Au départ : `mobilierDeBase` (lit corail, poêle, tapis rond, étagère), gratuit, qu'on retrouve quand on touche « Enlever ». `plafond` est vide au départ.

**L'accueil doit montrer les meubles choisis** quand le décor est `cabane` : remplacer l'image unique par cette composition. Avec le mobilier de base, le rendu doit être identique à la cabane actuelle : c'est le premier test à faire.

## 6. Données

- Possédés : un article **dans une couleur**. Acheter une tenue complète donne chacune de ses pièces dans la couleur indiquée par `pieces`.
- Garder sur le téléphone et dans le document de l'utilisateur, comme les pièces. Par exemple `users.shop = {owned: [...], worn: {...}, room: {...}}`. Au chargement, réunir les deux listes de `owned`.
- **Attention aux pièces.** `PhilCoins.load` garde aujourd'hui le plus grand solde entre le téléphone et Firestore. Dès qu'on peut dépenser, cette règle peut rendre les pièces dépensées. Remplacer par deux compteurs qui ne font que monter, total gagné et total dépensé : garder le plus grand de chacun, solde = gagné − dépensé. Reprendre l'ancien solde comme total gagné de départ.
- Un achat enregistre la dépense et l'article ensemble. Bloquer un double toucher.
- Ne déployer aucune règle Firebase sans l'accord d'Antoine. S'il en faut une, l'écrire dans le journal.

## 7. Choix de Studio, à rappeler à Antoine

- Une couleur = un achat. Antoine n'a pas encore tranché. Prévoir une seule constante pour passer à « un achat débloque les six couleurs ».
- Prix de 25 à 320 pièces, pour environ 50 gagnées par jour.
- Pas de nourriture, de recyclage, de renouvellement gratuit ni de cadenas. Les articles ne dépendent pas de l'abonnement.

## 8. Terminé quand

- [ ] Les 12 captures comparées côte à côte, sans écart visible.
- [ ] Chaque article, dans au moins deux couleurs, essayé sur Phil' au repos et pendant `wave` et `joy_jump` : rien ne se décolle.
- [ ] Acheter, porter, enlever, installer : tout est gardé après fermeture de l'app, et visible sur l'accueil.
- [ ] Les pièces dépensées ne reviennent jamais (test automatique sur la fusion).
- [ ] Impossible d'acheter sans assez de pièces, ou deux fois le même article.
- [ ] Rien ne déborde en 375 × 667, 430 × 932 et avec un texte agrandi.
