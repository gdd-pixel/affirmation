# Accueil v2 : fiche technique

Écran validé par Antoine le 23 décembre 2026. Les images de `reference/` font foi, puis cette fiche.
Toutes les mesures sont en points, pour un écran de 390 × 844. Les captures sont en ×2, **prises sans zone sûre** : la barre d'état s'ajoute au-dessus.

## 1. Ce qu'on garde du code actuel (1.7.0)

Le principe des missions ne change pas, seul l'habillage change.

- **Moteur** : `lib/backend/daily_missions.dart` (`DailyMission`, `DailyMissions.instance`, programme de la semaine, remise à zéro, `UserStats`). Ne pas le réécrire.
- **Ouverture d'une mission** : `onOpenMission` vers `_openMission` dans `swipe_page_widget.dart`.
- **Validation** : `recordMission` et sa pop-up dans `daily_missions_ui.dart`.
- **Série de jours** : `users.currentstreak`, déjà tenu par `lib/backend/streak.dart`.
- **Classe `DailyGoalsHome`** : garder son nom et ses paramètres (`firstName`, `onOpenMission`, `topInset`, `bottomInset`, `reveal`), car l'introduction de la première visite s'en sert.

La météo (`HomeWeather`), l'ancien Phil' et ses paysages ne s'affichent plus sur l'accueil. Ne pas supprimer leurs fichiers tant qu'Antoine n'a pas validé dans l'app. `homeWeather` colore aussi les coins de la barre de navigation : à remplacer par la couleur du décor.

## 2. Couches, de l'arrière vers l'avant

1. Couleur unie du sol sur tout l'écran.
2. Image du décor, largeur 100 %, calée en haut. Elle finit dans la couleur du sol, donc sans raccord sur un écran plus haut.
3. Forêt : gouttes de pluie (`pluie.json`). Camp : flamme.
4. Forêt : parapluie, derrière Phil'.
5. Phil', puis sa bulle.
6. En-tête : réglages, série, pièces.
7. Bas de page qui défile : humeur, titre, missions.
8. Barre de navigation fixe.

Le décor et Phil' ne défilent pas. Seule la zone sous y = 446 défile. Sur un écran moins haut, garder les mêmes positions en haut et laisser défiler. Sur une autre largeur, multiplier les positions du décor, de Phil' et de sa bulle par `largeur / 390`, et garder les marges de 16.

## 3. Couleurs par décor

| Décor | Sol | Bouton plus | Barre de navigation | Texte |
|---|---|---|---|---|
| `cabane` | `#3F8F70` | `#2F7258` | `#4A9A7A` | `#FFFFFF` |
| `lac` | `#4A9550` | `#367639` | `#569F5C` | `#FFFFFF` |
| `foret` | `#46775A` | `#335C44` | `#528467` | `#FFFFFF` |
| `plage` | `#ECC587` | `#D2A15A` | `#A8713D` | `#5C3A17` |
| `camp` | `#33594F` | `#23423B` | `#42695E` | `#FFFFFF` |

La colonne Texte vaut pour « Humeur de Phil' », le titre des missions et le signe plus. Les libellés de la barre de navigation sont toujours blancs.

## 4. Police

Rubik, avec `google_fonts` déjà installé : `GoogleFonts.rubik`. Elle ne concerne que cet écran et la barre de navigation. Les autres écrans gardent leur police.

| Texte | Taille / interligne | Graisse | Couleur |
|---|---|---|---|
| Bulle | 14,5 / 20 | 500 | `#43301F` |
| Série, pièces | 17 | 600 | `#43301F` |
| « Humeur de Phil' » | 15 / 19 | 500 | selon décor |
| « Encore 3 missions aujourd'hui ! » | 16,5 / 22 | 700 | selon décor |
| Nom de mission | 15 / 20 | 600 | `#35312D` |
| Pièces d'une mission | 15 | 500 | `#6D6A66` |
| Barre de navigation | 12 / 16 | 500 | `#FFFFFF` |

## 5. Mesures

**Stickers.** Chaque PNG est carré ou presque, avec une marge pour la bande blanche et l'ombre. La « taille » ci-dessous est celle de la maquette : afficher le PNG à `taille × 1,19` de large, **centré au même point**, en laissant déborder. Ne pas ajouter d'ombre.

**En-tête**
- Réglages `haut_reglages` : taille 46, centre (38, 42), zone touchable 48 × 48. Ouvre `AvantsettingsWidget`, comme le bouton profil actuel.
- À droite, marge de 16 : deux pastilles blanches, hauteur 38, coins 19, centre vertical 42, écart de 8 plus 6.
- Dans chaque pastille, le sticker déborde de 9 à gauche et de 6 en haut. `haut_flamme` taille 49, texte à 40 du bord. `haut_piece` taille 48, texte à 42 du bord. Marge droite de 14.

**Phil'**
- Calques de 1199 × 1312 unités, affichés à x = 117,4, y = 260, 155,2 × 169,6. Soit 1 unité = 0,1294 pt.
- Pieds au sol à y = 428, centre x = 195.
- Le décor contient déjà son ombre.

**Bulle**
- Cadre blanc à x = 160, y = 224, 136 × 38, coins 18. Pointe en bas à gauche, de x = 189 à 204, qui descend jusqu'à y = 274 environ vers x = 191.
- En forêt : x = 260, y = 282, 124 × 38, texte à 13,5, pointe en bas à gauche vers le visage.
- Si la phrase est plus longue, élargir la bulle vers la droite sans dépasser la marge de 16.

**Bloc Humeur**
- x = 16, y = 446, largeur 358, hauteur 72, coins 26, fond `rgba(20, 30, 20, 0.08)`. Le décor doit se voir à travers.
- Sticker `humeur_*` : taille 48, centre (56, 482).
- Titre à x = 95, y = 458,5.
- Barre : x = 91, y = 481,5, 265 × 24, coins 12, blanche. Remplissage : marge de 3, hauteur 18, coins 9, `#FF7D66`. Reflet : hauteur 3, à 4 du haut et 9 des côtés, `#FFA594`.
- Une seule couleur. Pas de dégradé, pas de chiffre, pas de mot d'humeur.

**Titre des missions**
- Ligne de 34 à y = 528. Texte à x = 22. Bouton plus rond de 26 à x = 340.

**Carte de mission**
- x = 16, première à y = 570, 358 × 72, coins 27, blanche, 8 entre deux cartes.
- Carré `#CBE3EC` de 48 × 48 à x = 27, coins 17, incliné de −6° puis +5° en alternance. Sticker centré dedans, taille 35 (36 pour la respiration, 33 pour les catégories). Le sticker ne suit pas l'inclinaison du carré.
- Nom à x = 83. À droite : nombre, puis `piece_plate` de 21, puis bouton.
- Bouton de 43 × 42 à x = 320, coins 13, en relief : dessous `#D6D5D1`, dessus `#F0F0EE` de 37 de haut, coche `#4FA865`. Fait : dessous `#459A5B`, dessus `#5CB873`, coche blanche. Coche tracée dans un carré de 28 : (6,5 ; 15) (11,5 ; 20,5) (21,5 ; 7,5), épaisseur 4, bouts ronds, affichée à 25.
- Une mission faite n'affiche plus ses pièces.

**Barre de navigation**
- Bande de 78 en bas, plus la zone sûre, couleur du décor. Cinq colonnes égales entre x = 4 et x = 386, hauteur 68.
- Sticker taille 40 (38 pour Manifester), libellé dessous.
- Onglet actif : rectangle blanc à 25 %, coins 15, sur toute la colonne moins 1 de chaque côté.
- Point rouge de la boutique : 10, `#F0525F`, contour blanc de 2,5, en haut à droite du sticker.
- Marge basse de la liste : 88 plus la zone sûre.

**Parapluie** : toile de 390 × 502 posée à (0, 0), réduite à 0,8 autour du point (195, 428). Le bras droit de Phil' est alors tourné de −72° autour de son pivot, en plus des animations.

**Flamme** : 68 × 86 à x = 296, y = 330. Boucle de 700 ms : échelle 0,94 × 1,07 au milieu, depuis le bas au centre.

## 6. Missions

| Mission | Sticker | Pièces |
|---|---|---|
| `breathing` | `mission_breathing` | 20 |
| `manifestations` | `mission_manifestations` | 15 |
| `widget` | `mission_widget` | 10 |
| `likes` | `mission_likes` | 5 |
| `gratitude` | `mission_gratitude` | 15 |
| `selfAffirmation` | `mission_selfAffirmation` | 10 |
| `readAffirmations` | `mission_readAffirmations` | 10 |
| `lesson` | `mission_lesson` | 15 |
| `practice` | `mission_practice` | 20 |
| `categories` | `mission_categories` | 5 |
| `theme` | `mission_theme` | 5 |
| `favorites` | `mission_favorites` | 5 |

- Texte affiché : `shortTitle`, sur une ligne. Nombre de pièces : `points`.
- **Toucher la carte ou son bouton ouvre l'exercice.** Le bouton indique un état, il ne permet pas de cocher sans faire.
- Mission en plusieurs fois déjà commencée : ajouter « 1 sur 3 » sous le nom, en 12, graisse 500, `#8A8680`. Rien tant qu'elle n'est pas commencée.
- Titre : « Encore N missions aujourd'hui ! », « Encore 1 mission aujourd'hui ! », puis « Tout est fait pour aujourd'hui ! ».

## 7. Humeur

Elle dépend du **nombre de missions faites aujourd'hui**, quel que soit leur ordre.

| Faites | Humeur | Bulle | Yeux | Bouche | Pose de la tête |
|---|---|---|---|---|---|
| 0 | triste | « Pas la forme… » | `yeux_tristes` | `bouche_triste` | descendue de 16, tournée de −4° |
| 1 | ronchon | « Mouais… » | `yeux_ronchons` | `bouche_ronchon` | descendue de 6 |
| 2 | content | « Ça va mieux ! » | ouverts et reflets | `bouche_contente` | normale |
| 3 | joyeux | « Je suis content ! » | ouverts et reflets | `bouche_joyeuse` | normale |
| 4 | aux anges | « Trop heureux ! » | `yeux_rire` | `bouche_rire` | normale |

- Barre : points gagnés sur `kDailyGoalPoints`, jamais moins de 9 % de large.
- La pose s'applique ensemble à la tête, aux oreilles, aux yeux et à la bouche, autour du point (600, 560).
- Le visage de Phil' et le sticker de la jauge changent en même temps.

## 8. Phil' en calques et animations

Ordre d'empilement : `ear_left`, `ear_right`, `leg_left`, `leg_right`, `body`, `arm_left`, `arm_right`, `head`, yeux, reflets, bouche. Tous les PNG ont la même toile, il suffit de les empiler.

`animations.json` contient les pivots, les clés et les durées exactes. `../apercu_animations.html` montre le rendu validé.

- Les oreilles, les yeux et la bouche suivent toujours la tête. Appliquer la transformation de `head`, puis la leur.
- Une piste absente revient à la valeur par défaut.
- `Philo_nu` désigne Phil' entier.
- Les reflets sont cachés dès que l'œil est fermé à plus de 45 % (`sy` ≤ 55).
- Expression supplémentaire : fondu court d'environ 120 ms.

**Comportement sur l'accueil**

| Moment | Animation |
|---|---|
| Par défaut | `idle` en boucle, respiration et clignement |
| Content, joyeux, aux anges | toutes les 4 à 8 s, au hasard : `wave`, `wink`, `tilt_curious`, `look_up`, `hop` |
| Triste, ronchon | pas de saut ni de coucou. `idle` ralenti à 70 %, et `tilt_curious` toutes les 8 à 12 s **en gardant son visage triste ou ronchon** |
| On touche Phil' | `pet_happy`, vibration légère, puis il revient à son humeur |
| Arrivée sur l'accueil | `wave` une fois, à partir de content |
| Mission accomplie | la jauge monte, « +15 » et une pièce apparaissent à droite au-dessus du bloc Humeur, puis `joy_jump`, puis la nouvelle humeur |

Pastille de gain : blanche, hauteur 36, coins 18, droite à 16, y = 398, texte 17 graisse 600. Elle monte de 16 en grossissant de 0,7 à 1, avec un léger dépassement, et reste 1,5 s.

Si « réduire les animations » est activé sur le téléphone : garder les visages, couper les mouvements, la pluie et la flamme.

Ces calques servent en attendant le fichier Rive. Isoler Phil' dans un seul widget (humeur, animation demandée, parapluie) pour pouvoir le remplacer plus tard sans toucher à l'écran.

## 9. Choix pris par Studio pour que tout fonctionne

Antoine ne les a pas encore confirmés. Les appliquer pour le premier test et les lui rappeler dans le compte rendu.

| Sujet | Choix |
|---|---|
| Décor affiché | `cabane` par défaut. En version de test (`kTesterTools`), un appui long sur les réglages passe au décor suivant |
| Pièces | Nouveau solde, à partir de 0. Une mission accomplie ajoute ses points, une seule fois par mission et par jour. Garder le solde sur le téléphone et dans le document `users` de l'utilisateur |
| Maison | L'accueil |
| Affirmations | Le fil actuel, « Pour toi » et « Favoris » |
| Manifester | « Je manifeste » actuel |
| Respirer | L'exercice actuel (`PratiqueWidget`) |
| Boutique | Pas encore dessinée. Ouvrir une page simple aux mêmes couleurs : Phil' et « La boutique arrive bientôt ». Le point rouge disparaît après la première visite |
| Catégories et Widgets | Ils n'ont plus d'onglet, mais **restent accessibles**. Catégories : bouton en haut du fil Affirmations. Widgets : ligne dans les réglages. Les deux restent aussi ouverts par leurs missions |
| Bouton plus | Ouvre une feuille avec les exercices de l'app qui ne sont pas au programme du jour. Toucher une ligne ouvre l'exercice, sans pièces |

## 10. Terminé quand

- [ ] Les cinq états de la cabane, comparés côte à côte avec `reference/` en 390 × 844, ne montrent plus d'écart visible de position, taille, couleur ou texte.
- [ ] Les quatre autres décors aussi.
- [ ] Faire chaque type de mission met à jour la carte, la jauge, l'humeur, la bulle et les pièces, et l'état survit à la fermeture de l'app.
- [ ] Le lendemain, tout repart de zéro et les pièces restent.
- [ ] La première visite fonctionne toujours.
- [ ] Rien ne déborde sur un petit iPhone (375 × 667), un grand (430 × 932), et avec un texte système agrandi.
- [ ] Les animations restent fluides sur un vrai téléphone.
- [ ] `flutter analyze` sans nouvelle erreur et `flutter test` au vert.
