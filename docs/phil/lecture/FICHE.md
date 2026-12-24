# Lecture des affirmations et thèmes : fiche technique

Direction choisie par Antoine le 23 décembre 2026. Captures dans `reference/`, animation dans `reference/lecture_animee.mp4`. Mêmes règles que l'accueil (390 × 844, Rubik, stickers × 1,19).

## 1. Ce qui ne change pas

Le fil vertical, « Pour toi » et « Favoris », le cœur, le double toucher pour aimer, les catégories, `recordMission`. Seuls l'habillage et les thèmes changent. Pas de bouton partager ni d'autre bouton ajouté.

## 2. Écran de lecture

- Fond : le paysage du thème, plein écran, derrière l'interface. Il **reste en place** quand on passe d'une affirmation à l'autre.
- En-tête : `haut_categories` (sticker 30 dans un bouton blanc 48 à x = 16, y = 22) ouvre Catégories. Sélecteur « Pour toi », « Favoris » à x = 84, y = 24, 222 × 46, coins 18, fond `rgba(20,30,20,.12)`, onglet actif blanc coins 14, texte 15 graisse 600. `haut_reglages` (32) dans un bouton de 48 à x = 326.
- Catégorie : pastille de 32, coins 16, texte 14 graisse 600, centrée, y = 122. Fond blanc à 55 % le jour, 18 % la nuit.
- Affirmation : 33 / 42, graisse 600, centrée, largeur 334, 20 sous la pastille. Si elle dépasse 5 lignes, réduire par pas jusqu'à 24.
- Cœur : bouton blanc 76 × 72 à (157, 668), coins 26, relief de 6 `#D9D6CF`. Vide : contour `#43301F`. Aimé : sticker `coeur` de 44.
- Couleur du texte et de la barre de navigation : `texte` et `barre` de `phil_paysages.json`.

## 3. Paysages

`assets/jsons/phil_paysages.json` : 8 lieux, chacun en `jour` et `nuit`. Images dans `lecture/paysages/`. Chaque calque a un `rect` dans un repère de 390 × 844.

Ordre : `ciel` (dégradé vertical de y = 0 à `hauteur`, première couleur au-dessus, dernière couleur en dessous), `etoiles`, `halo`, `fond`, `reflets`, puis `plan1`, `plan1_sapins`, `plan2`... jusqu'à `plan5`. Certains calques manquent selon le lieu.

Échelle : la plus grande de `largeur / 390` et `hauteur / 844`, **calée en bas** et centrée. La barre de navigation recouvre le bas. Les plans débordent de 65 à gauche et à droite, exprès.

`phil` (Vallée jour et nuit, Montagnes nuit) : `lecture/phil_mini`, largeur 58, centré sur `centreX`, bas des pieds à `pieds`, entre `plan3` et `plan4`.

## 4. Mouvements, très doux

| Élément | Mouvement |
|---|---|
| Étoiles | opacité 1 → 0,25 → 1 en 3,6 s. Tout le calque, ou découpé en 3 zones décalées |
| Halo | échelle 1 → 1,07 en 6 s, autour de son centre |
| Sapins | inclinaison (`skewX`) de ±1,1° en 5 s, depuis leur base |
| Mer, plans | plan n : de (−13, 0) à (13, 4) aller-retour en (9 − n) s, décalés entre eux |
| Mer, reflets | ±5 en largeur, opacité 1 → 0,55, en 3,4 s |
| Petit Phil' | échelle 1,012 × 1,03 en 3,6 s, depuis les pieds |
| Affirmation suivante | l'ancienne sort en 220 ms (−26, transparence), la nouvelle entre en 600 ms (+34). Vers le haut = suivante, vers le bas = précédente |
| Paysage pendant ce passage | le plan n bouge de (0,8 n² + 2) dans le même sens puis revient, 950 ms |
| Aimer | bouton de 0,8 à 1,14 puis 1 en 350 ms, 6 petits cœurs partent en 850 ms |
| Jour vers nuit | fondu de 1,1 s, texte et barre compris |

« Réduire les animations » coupe tout sauf les fondus. Mettre les boucles en pause quand l'écran n'est pas visible.

## 5. Écran Thèmes

Remplace la grille de `themepop_widget.dart` (captures `themes_*`).

- Fond `#3F8F70`, croix en haut à gauche, titre « Thèmes ». Sélecteur Auto, Jour, Nuit à y = 84. Phrase 14,5 à y = 138 : « Clair en journée, étoilé le soir », « Toujours en plein jour », « Toujours sous les étoiles ».
- 8 lieux, 2 colonnes de 172 à partir de y = 172, écarts 14 et 11. Vignette 126 de haut, coins 24, contour blanc de 4, ombre basse de 5 `rgba(20,50,35,.22)`. Choisi : contour `#FFCF5C`, ombre `#DFA437`, coche verte à gauche. Nom 14 graisse 600 blanc, 11 dessous.
- Images `lecture/vignettes/{lieu}_{jour|nuit}`. En Auto, la vignette de nuit recouvre celle de jour dans le polygone (62 %, 0) (100 %, 0) (100 %, 100 %) (38 %, 100 %).
- Pastille à droite : « Gratuit » ou couronne, seulement sans abonnement.
- Toucher un lieu gratuit ou permis l'applique tout de suite, comme aujourd'hui (`recordMission(theme)` compris).
- Lieu premium sans abonnement : ouvrir l'**aperçu** plein écran (`theme_apercu_*`) avec Jour, Nuit et « Débloquer ce thème », qui ouvre `showPremiumPaywall(from: 'themes')`.

## 6. Données

- `users.currentheme` : identifiants `collines`, `vallee`, `foret`, `dunes`, `mer`, `montagnes`, `nuages`, `lac`. Nouveau champ pour le mode : `auto` (par défaut), `jour`, `nuit`. Garder `darkmode` à jour.
- Auto : jour de 7 h à 19 h, heure du téléphone, revérifié au retour dans l'app.
- **Gratuit : Collines.** Les autres avec l'abonnement.
- Anciens thèmes : ne plus les proposer, mais **ne supprimer ni leurs fichiers ni leurs données**. Un utilisateur qui en avait un passe sur Collines. Antoine doit encore confirmer ce retrait.
- L'onboarding utilise `ThemeGrid` et `kPhilThemes` : il doit continuer à marcher. Il sera refait plus tard.

## 7. Terminé quand

- [ ] Les 16 paysages et les écrans Thèmes comparés aux captures.
- [ ] Défilement fluide sur un vrai téléphone, paysages compris.
- [ ] Mode Auto testé à 6 h 59, 7 h, 18 h 59 et 19 h.
- [ ] Compte avec un ancien thème, compte sans abonnement, onboarding : tout marche.
