# Je manifeste : le carnet de rêves

Design choisi par Antoine le 26 décembre 2026 : **carnet bleu cobalt sur fond rose**. Il remplace les trois onglets actuels (Apprendre, Pratiquer, Mon journal) par un seul carnet. Antoine a choisi le design. Les animations sont une proposition de Studio : il les validera dans l'app.

`reference/manifester_carnet.mp4` montre tout le parcours avec les sons. Les captures sont en ×2, pour 390 × 844, **sans zone sûre** : ajouter les marges de l'appareil comme sur l'accueil. Couleurs, listes et tailles d'images : `assets/jsons/phil_carnet.json`.

**L'esprit.** Un vrai carnet, élégant et adulte. Pas de gros boutons, pas de cartes d'application. Phil' reste un détail : dorure, timbre, sceau.

## 1. Couleurs : le carnet et le fond se choisissent séparément

Demande d'Antoine : l'utilisateur change **la couleur du carnet** et **le fond** directement dans l'app, et peut mélanger librement.

- `carnets` (5) : `toile` (couverture, bord des pages, titres, boutons pleins, barre d'outils), `tranche_et_barre` (dos et barre de navigation), `trame`, `elastique`, `dorure`, `signet_et_cire`, `cire_creux`, `cire_relief`.
- `fonds` (6) : `fond`, `feuillage`, `texte` et `texte_2` (textes posés sur le fond).
- Par défaut : cobalt, rose, dorure Phil', papier uni.
- **Aucune de ces couleurs en dur dans les écrans.** Tout passe par un objet thème construit à partir du JSON, pour ajouter une couleur plus tard en une ligne.
- Le choix s'applique tout de suite, en fondu de 350 ms, et se retrouve au redémarrage et sur un autre appareil. L'enregistrer dans le document de l'utilisateur.

## 2. Polices

| Usage | Police (Google Fonts) |
|---|---|
| Titres imprimés du carnet | **Newsreader** 500, italique 400 pour les questions |
| Ce que la personne écrit | **La Belle Aurore** |
| Boutons, barre, textes d'aide | Rubik, comme partout |

Les embarquer dans l'app, pour qu'elles marchent hors ligne au premier lancement. Vérifier les accents, œ, l'apostrophe et le point médian. Si un caractère manque dans La Belle Aurore, le signaler dans le journal.

## 3. Les écrans

**Couverture** (`01`). Fond uni, `bureau_feuillage` teinté par-dessus. Carnet 280 × 416 à (48, 120), penché de −1,5°. Coins 5 à gauche, 9 à droite. Dos de 25, cadre doré de 1,2, `toile_trame` répétée tous les 5 points, élastique de 9 à 22 du bord droit. Titre Newsreader 35, prénom en italique 17. Une photo dépasse derrière, un eucalyptus est glissé sous l'élastique. Stylo : largeur 190, à (232, 452), −66°. « Touche le carnet pour l'ouvrir », nombre de pages et de rêves arrivés.

**Sommaire** (`02`). Page de 340 × 640 à (22, 84), collée au bord gauche. Titre 28, cinq lignes de 82 séparées par un filet.

| Ligne | `kind` | Mission |
|---|---|---|
| Je manifeste | `manifestation` | `manifestations`, plus `practice` si les trois parties sont remplies |
| Merci | `gratitude` | `manifestations` et `gratitude` |
| Aujourd'hui | `ressenti`, nouveau | `manifestations` |
| Je suis | `affirmation` | `manifestations` et `selfAffirmation` |
| Page libre | `libre`, nouveau | `manifestations` |

En bas, le timbre et « Un mot de Phil' pour t'aider ? » ouvrent les leçons. En haut à droite, `Mes pages`.

**Page** (`03`, `05`). Date en manuscrit 18, titre imprimé 33, texte manuscrit 26, interligne 33. « Je manifeste » a deux questions imprimées, facultatives : « Quand j'y pense, je me sens » et « Mon petit pas ». Les autres pages n'ont que leur titre. Page libre : ni titre ni question. Texte plus long que la page : réduire jusqu'à 20, puis continuer sur une page suivante.
- Le clavier s'ouvre en touchant la page. Chaque lettre apparaît en 130 ms.
- Outils posés sur la barre : Écrire, Stickers, Photo, Ruban, Papier. Celui en cours est relevé de 14.
- La coche garde la page. **Enregistrer aussi un brouillon tout seul**, rien ne doit se perdre.

**Pochette** (`04`). Feuille du bas, 488 de haut. Onglets Tout, Photos, Herbier, Mots, Timbres. Quatre colonnes. Les timbres à gagner y sont en gris, avec leur condition.

**Déplacer** (`11`). Toucher un élément le sélectionne : pointillé et trois poignées (enlever, devant ou derrière, tourner et agrandir). Un doigt pour déplacer, deux pour tourner et agrandir, de 0,4 à 2,5. Toucher ailleurs désélectionne. L'élément reste au moins à moitié dans la page.

**Collage, papier à points** (`12`, `13`). Exemples de ce que la personne doit pouvoir faire. « Papier » propose le papier de la page (uni, points, lignes) et des morceaux de papier déchiré sur lesquels on peut écrire.

**Lecture** (`06`). Une page gardée s'ouvre en lecture : Modifier, C'est arrivé, Marque-page, Supprimer. Glisser à gauche ou à droite tourne les pages. Supprimer demande confirmation, textes actuels.

**C'est arrivé** (`07`). Seulement pour `manifestation` et `libre`. Le sceau se pose à (214, 372) dans la page, la feuille monte. Le nombre de jours est calculé depuis la date de la page. Moins de 2 jours : « Tu l'avais écrit il y a peu. » Le sceau peut être retiré en le touchant longtemps.

**Mes pages** (`10`). Trois colonnes de vignettes 108 × 146, la plus récente en premier. Filtres Toutes, Marque-pages, Arrivés. Chaque vignette est la vraie page en petit : la dessiner une fois et la garder en image.

**Ma couverture** (`08`, `08b` à `08d`). Panneau de 412 de haut. Quatre lignes : Carnet, Fond, Dorure, Titre. Pastilles de 48, une tous les 59. Le titre et le prénom se modifient, 24 caractères au plus.

**Le mot de Phil'** (`09`). Les 4 leçons actuelles, **mêmes textes**, mises en page dans le carnet, en plusieurs pages si besoin. Terminer une leçon valide la mission `lesson`. La progression `manifest_lessons_done` est gardée.

**Premier passage** : la couverture, puis « Ma couverture » proposée une seule fois après la première page écrite.

## 4. Animations

Courbes en cubic-bezier.

| Moment | Animation |
|---|---|
| Ouvrir, 1150 ms | 0 à 460 : le carnet se redresse et grandit de 1 à 1,574, dos calé à x = 22 (.4,0,.2,1). 460 à 1150 : la couverture tourne autour du dos jusqu'à −128° (.5,0,.7,.6), perspective 1500. La page est dessous dès 420 ms |
| Refermer, 1100 ms | L'inverse. À 88 %, le carnet se tasse à 0,985 |
| Tourner la page, 720 ms | Rotation autour du dos jusqu'à −132° (.45,.05,.55,.95), ombre de 0 à 16 %. Dos de page caché après 90°. En arrière : l'inverse |
| Barre et boutons | Barre : monte de 110 en 400 ms. Boutons du haut : descendent de 30 en 350 ms |
| Sticker, 620 ms | Part de sa case à 0,62, monte à 1,16 au-dessus de sa place, retombe à 0,96 puis 1 |
| Photo, 600 ms | Arrive du bas en tournant de 26°, se pose. À 620 ms, le ruban se déroule en 260 ms |
| Déplacer | L'élément se soulève : 1,05 et ombre plus grande. Il se repose en 160 ms |
| Sceau, 500 ms | Tombe de 90, de 2,1 à 0,9 à mi-temps, puis 1,07, puis 1. À l'impact : la page tremble de 5, une onde dorée s'ouvre jusqu'à 1,7, dix éclats partent |
| Feuille « C'est arrivé » | Monte à 950 ms, en 500. Le timbre se pose à 1350 ms |
| Couleurs | Fondu de 350 ms |

« Réduire les animations » : fondus de 200 ms partout.

## 5. Sons et vibrations

Sept nouveaux sons dans `assets/audios/phil/`. Mêmes règles que `vie/FICHE.md`, points 3 et 4 : volume, silencieux, réglages. Studio ne peut pas les entendre, Antoine les écoutera.

| Moment | Son | Vibration |
|---|---|---|
| Ouvrir, refermer | `carnet_ouvre`, `carnet_ferme` | `mediumImpact` quand la couverture se pose |
| Tourner une page | `page_tourne` | `selectionClick` |
| Prendre, coller un élément | `sticker_decolle`, `sticker_colle` | `lightImpact` au contact |
| Ruban | `ruban_adhesif` | `selectionClick` |
| Sceau | `sceau_cire`, puis `mission` à 1,4 s | `heavyImpact` à l'impact, `celebrate` avec le timbre |
| Écrire | aucun | aucune |

## 6. Le côté jeu

- **Timbres** : 4 au départ, puis un nouveau toutes les 3 pages gardées, dans l'ordre de `timbres.a_gagner`. Un rêve arrivé en donne un aussi. Quand il n'y en a plus à gagner, ne plus en parler.
- Une page supprimée ne retire pas un timbre gagné. Compter une page une seule fois.
- Les missions et les pièces restent celles du moteur existant.
- Pas de note, pas de score, pas de suivi d'humeur. Rien ne reproche un jour sans écrire.

## 7. Données

Garder la collection `users/{uid}/myaffirmation` et le champ `text` : le widget, les missions et les statistiques en dépendent.

- Champs à ajouter, tous facultatifs : `page` (papier et liste d'éléments : type, référence, x, y, rotation, échelle, ordre, texte), `feeling`, `step`, `arrivedAt`, `updatedAt`. `favorite` devient le marque-page.
- Positions en unités de la page, 340 × 640, pour un rendu identique sur tous les téléphones.
- **Les anciens écrits restent tous visibles**, chacun sur une page simple. Ne rien migrer ni réécrire en base. Un `title` existant s'affiche au-dessus du texte.
- `ressenti` est intime : **ne jamais l'envoyer au widget ni aux notifications**. Une page `libre` sans texte n'y va pas non plus. Vérifier aussi qu'une ancienne version de l'app ne plante pas sur un `kind` inconnu.
- Aucun texte écrit ni photo dans Firebase Analytics.
- Les règles Firestore actuelles suffisent : l'utilisateur est seul à lire et écrire sa collection. Rien à déployer.

**Photos.** Première version : **gardées sur le téléphone**, dans le dossier privé de l'app, réduites à 1600 px au plus, sans les données de lieu. Une photo absente (autre appareil) laisse un tirage vide « Photo restée sur ton autre téléphone », sans casser la page. Utiliser le sélecteur de photos du système, qui ne demande pas l'accès à toute la galerie. Une photo devient un tirage à bord blanc de 7.
Les sauvegarder en ligne demanderait Firebase Storage, des règles et un coût : décision d'Antoine, ne pas l'installer.

Suppression du compte : effacer aussi les photos locales.

## 8. Terminé quand

- [ ] Les 20 captures comparées, sans écart visible.
- [ ] Les 5 carnets sur les 6 fonds : tout reste lisible.
- [ ] Une page avec 3 photos, 10 stickers et du texte : fluide, et identique après redémarrage.
- [ ] App fermée en pleine écriture : rien n'est perdu.
- [ ] Un compte avec d'anciens écrits et 300 pages : tout est là, le défilement reste fluide.
- [ ] Chaque page compte pour les bonnes missions, une seule fois.
- [ ] Le widget montre toujours les affirmations et manifestations, jamais un ressenti.
- [ ] Hors ligne : on peut écrire, tout part au retour du réseau.
- [ ] Rien ne déborde en 375 × 667, 430 × 932 et avec un texte agrandi. Le clavier ne cache pas la ligne écrite.
- [ ] Lecteur d'écran : le texte de la page est lu, chaque outil a un nom.
