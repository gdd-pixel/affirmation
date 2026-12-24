# Catégories : fiche technique

Mosaïque choisie par Antoine le 23 décembre 2026. Captures dans `reference/`. Mêmes règles que l'accueil.

## 1. Ce qui ne change pas

`_toggle`, `selectedCategories`, au moins une catégorie cochée, `recordMission(categories)`, « Mes favoris » qui ouvre `SwipePageFavWidget`, Généralités seule gratuite. Remplacer seulement l'affichage de `category_widget.dart`.

## 2. Écran

- Fond `#3F8F70`. Flèche en haut à gauche, retour au fil. Titre 21 gras à y = 26. « 2 catégories dans ton fil » (« 1 catégorie ») 15 graisse 500 à y = 60. La barre de navigation reste, onglet Affirmations actif.
- La mosaïque défile à partir de y = 88. Marge haute de 22 : des têtes dépassent de leur carte.
- Sans abonnement : bandeau « Débloque toutes les catégories », 358 × 76, à y = 6 dans la zone qui défile, mosaïque décalée de 90. Couronne sur les cartes fermées. Toucher : `showPremiumPaywall(from: 'categories')`.

## 3. Cartes

`assets/jsons/phil_categories.json` donne position, taille et inclinaison des 12 cartes, dans un repère de 358 de large, à x = 16. `categorie` est la valeur de l'enum `Category`, vide pour les favoris. Sur un écran plus large, multiplier par `(largeur − 32) / 358`.

Images dans `categories/`, trois calques par carte :

| Calque | Position dans la carte | Découpe |
|---|---|---|
| `_fond` | 0, 0, l × h | rectangle à 4 du bord, coins 20 |
| `_phil` | −16, −16, (l + 32) × (h + 32) | mêmes côtés et bas, mais **libre en haut** jusqu'à −16 |
| `_devant` | 0, 0, l × h | comme `_fond` |

- Contour de 4, coins 24, ombre basse de 5 : blanc et `rgba(20,50,35,.22)`, ou `#FFCF5C` et `#DFA437` si cochée. Les calques passent par-dessus le contour.
- Titre blanc graisse 600, centré en bas : 15 dans une bande de 28, ou 13,5 / 15,5 sur deux lignes dans 36 (`deuxLignes`).
- En haut à droite, à 5 : coche verte de 26, couronne, ou chevron pour les favoris.
- Toucher : la carte passe de 0,93 à 1,04 puis 1 en 320 ms, la coche de 0 à 1,25 puis 1.

## 4. Phil' ne bouge qu'au défilement

Demande d'Antoine : **rien ne bouge en permanence.** Le calque `_phil` réagit à la vitesse de défilement, puis se pose en moins d'une seconde.

À chaque image, à 60 par seconde, avec `elan` = somme des points défilés depuis la dernière image :

    but = borne(elan / 22, −1, 1) ; elan = elan × 0,6
    v = (v + (but − d) × 0,12) × 0,8 ; d = d + v

`d` pilote tous les calques. Arrêter le calcul quand tout est sous 0,004. Pivot : 50 % de large, 90 % de haut (20 % pour `ham`).

| `mouvement` | Transformation |
|---|---|
| `lev` | y −9 d |
| `vol` | x 9 d, y −6 d, rotation −3° d |
| `ham` | rotation 5° d |
| `glis` | x 9 d, y 9 d |
| `cour` | x 8 d, y −4 d, rotation 5° d |
| `vent` | rotation 8° d |
| `calin` | rotation −6° d |
| `penc` | x −7 d, rotation −3° d |
| `pouss` | hauteur × (1 + 0,07 d) |
| `sang` | y −5 d, rotation 2° d |

« Réduire les animations » : `d` reste à 0.

## 5. Terminé quand

- [ ] Les quatre captures comparées, sans écart visible.
- [ ] Page immobile : aucune image recalculée.
- [ ] Cocher, décocher, dernière catégorie, premium, favoris : comme avant.
- [ ] Rien ne déborde en 375 × 667 et 430 × 932.
