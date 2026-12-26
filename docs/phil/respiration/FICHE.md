# Respiration : fiche technique, version 2

**Remplace entièrement la fiche du 24 décembre.** Si l'ancienne version est déjà codée, garder sa logique et changer l'habillage. Antoine a demandé l'envoi le 26 décembre 2026. Il a aimé « Se calmer » et « Se réveiller ». Deux choix sont de Studio et restent à valider dans l'app : la barque pour l'anxiété et le trampoline.

`reference/respiration.mp4` montre tout le parcours avec les sons (séances raccourcies). Captures en ×2, pour 390 × 844, **sans zone sûre**. Images : `assets/images/respirer_v2/`. Positions, couleurs, textes : `assets/jsons/phil_respiration.json`.

**L'esprit.** Phil' est en situation dans un décor différent par exercice. Pendant la respiration, il ne reste que sa tête, le cercle et un mot. Antoine a écarté une version trop chargée : **ne rien ajouter à l'écran.**

## 1. Ce qui ne change pas

- `kBreathingRhythms` : identifiants, phases, durées. **Seul le titre de `relax` change : « S'endormir ».** Vérifier les autres endroits où « Se relaxer » s'affiche.
- `recordMission(DailyMission.breathing)`, événements Firebase, `UserStats`, `nextNotificationAt`, `_BreathState.fill`, préférences retenues.
- `BreathingSession` et `BreathingStartPrompt` servent aussi à l'onboarding, qui garde son habillage actuel. Passer par un nouveau widget ou un paramètre, et vérifier que l'onboarding marche toujours.
- Arrêter ne valide pas la mission.

## 2. Écran 1, choisir (`01` à `07`)

| Élément | Place | Style |
|---|---|---|
| Titre | y = 26, centré | 28 gras, `couleurs.titre` |
| Phrase | y = 64, centrée | 15,5 graisse 500, deux lignes au plus |
| Scène | plein écran, `scene.calques` dans l'ordre | `phil: true` = place de Phil' |
| Commencer | 24, 562, 248 × 58 | blanc, coins 29, ombre de 4 en bas, texte `couleurs.texte_boutons` |
| Durée | 282, 562, 84 × 58 | idem. Chaque toucher passe à 1, 3, 5 min |
| Vignettes | 82 × 82, centre (195, 681), coins 28 | les voisines à ± 82 et ± 146, taille 0,72 et 0,6, baissées de 6, opacité 0,95 et 0,75. Celle du milieu a un contour blanc de 4 |
| Technique et chiffres | y = 732, centré | 14 graisse 600, blanc |
| Barre de navigation | comme ailleurs | fond `rgba(20,10,40,.28)` par-dessus la scène |

**Changer d'exercice** : toucher une vignette ou glisser l'écran. Les cinq tournent en boucle. Chaque calque glisse de `60 + 300 × prof` points, 750 ms, courbe (.35, .05, .2, 1), et la scène fond en 450 ms : les calques proches vont plus vite, c'est ce qui donne la profondeur. Avec le doigt, les calques suivent le geste.

### Phil' en situation

Utiliser `PhilRig` (même toile 700 × 766), à `phil.x`, `phil.y`, `phil.largeur`. `jambes` et `bras` disent quoi afficher. L'accessoire suit la tête, au-dessus d'elle. Phil' garde l'accessoire de l'exercice, pas ses vêtements de la boutique.

Nouvelles pièces au format du rig : `rig/yeux_grands`, `yeux_serres`, `yeux_baisses`, `bouche_nez`, `bouche_retient`, `bouche_baille`, `bouche_inquiet`, `joue_gauche`, `joue_droite`.

| Exercice | Boucle | Ce qu'il fait |
|---|---|---|
| `coherence` | 9 s | Respire dans l'eau (monte et descend de 3 en 4,5 s), yeux ouverts puis baissés, souffle de 2 à 3,4 s, grand sourire à 7,6 s |
| `relax` | 6 s | Yeux clos, tête penchée de −5°, souffle de 3 à 5,4 s. `couette` monte de 9 quand il inspire |
| `sigh` | 9 s | Voir ci-dessous |
| `bellows` | 0,86 s | Saute de 66. À l'atterrissage (16 % du temps), il s'écrase à 109 % × 88 % et `toile` descend de 7. Bras de 24° à 50°, tête ± 5°, visage qui rit. `rayons` font un tour en 26 s |
| `square` | 7 s | 0 à 1,5 s endormi. 1,5 à 3,5 s : s'étire en bâillant, bras à 48° avec un petit tremblement. Puis ouvre grand les yeux et sourit. Rideaux : ± 1,5° d'inclinaison en 6 s. `reveil` sonne (± 9°) une fois toutes les 6,5 s |

**`sigh`, la mer se calme.** Une valeur `n` (tempête) pilote tout :

| Temps | `n` | Phil' |
|---|---|---|
| 0 à 2,6 s | 1 | triste, bouche inquiète, tremble de ± 2,2 |
| 2,6 à 4,2 s | 1 | yeux clos, inspire par le nez, joues qui gonflent |
| 4,2 à 5,9 s | 1 vers 0 | souffle, yeux serrés |
| 5,9 à 8,5 s | 0 | yeux baissés puis ouverts, sourire |
| 8,5 à 9 s | 0 vers 1 | retour |

- `voile_gris` opacité `n`. `soleil` et `arc_en_ciel` opacité `1 − n`. `nuage` part à droite de `330 × (1 − n)`, avec ses gouttes.
- Vagues : dessinées dans le code. Motif de 130 de large, répété, qui défile de 130 en `duree_s` : `C(x+45, y)(x+62, y−creux)(x+88, y−creux)` puis `C(x+84, y−0,45·creux)(x+104, y)(x+130, y)`, trait de 6. Hauteur × `0,22 + 0,78 × n`, ancrée en `y`. Rempli jusqu'en bas.
- Barque et Phil' ensemble : rotation `(1,2 + 6n) × sin(2,4 t)`, hauteur `(2 + 7n) × sin(3,1 t)`. Bras à 30°. Pattes dessinées sur le bord de `mer_barque`.

## 3. Écran 2, la séance (`08` à `20`)

**Entrée.** Les calques avancent (`translateY 40 + 60 × prof`, échelle `1 + 0,9 × prof`) et disparaissent en 450 ms, pendant que la grosse tête grandit de 0,5 à 1 en 700 ms. Puis 3, 2, 1 en 60 gras à y = 96, et « Installe-toi, et suis-moi… » à y = 586, 18 graisse 500.

**Pour `bellows`, ce texte est remplacé par « Respire vite et fort. Arrête-toi si la tête tourne. »** (`16`). C'est l'avertissement actuel de l'app : ne pas l'enlever.

Fond uni `couleurs.fond_seance`, et `seance_sol` en bas. Pour `square`, un soleil (`extras.soleil_reveil_seance`) monte derrière le sol, de +140 à +20, au fil de la séance.

| Élément | Mesures |
|---|---|
| Croix, pause | 44 × 44, y = 22, x = 16 et 330, blanches |
| « Encore 12 respirations » | y = 32, 16 graisse 600. Accorder au singulier |
| Disque | centre (195, 372), rayon 146, blanc à `0,22 + 0,20 × fill` |
| Cercle | rayon 158, trait 16. Fond blanc à 45 %, remplissage `couleurs.anneau` depuis le haut, longueur = `fill` |
| Mot | y = 566, 38 gras. Inspire, Inspire encore, Retiens, Expire, Pause |
| Secondes | y = 614, 20 graisse 600 |

**Rien d'autre** : pas d'affirmation, pas d'objets autour du cercle, pas de pièces.

### La tête

Images `tete/*`, repère 1199 × 1312, 0,34 point par unité, le point (600, 400) sur (195, 372). **Elle ne dépasse jamais du cercle**, accessoire compris.

- Échelle `0,60 + 0,24 × fill`, à multiplier par 0,92 pour `relax` (le bonnet). Hauteur `6 − 4 × fill`, plus 12 pour `relax`.
- Joues : `joue_*` autour de (600, 500), échelle `0,72 + 0,5 × j`.

| Phase | Yeux | Bouche | `j` | Rotation |
|---|---|---|---|---|
| Inspire | grands, puis clos à 75 % | nez | `0,9 × fill` | `−2,5° × fill` |
| Retiens | serrés | retient | 1 | tremble de ± 0,6° |
| Expire | serrés 10 %, puis baissés | souffle, sourire à 94 % | descend à 0 en 60 % | 0 |
| Pause (`square`) | clos | sourire | 0 | 0 |

Expiration : trois petites bouffées blanches partent de la bouche vers le bas (92 points), grandissent de 0,35 à 1,45 et s'effacent, toutes les 1,5 s.

**Pause** (`20`) : carte blanche 342 × 226 à 24 du bord et 28 du bas, coins 34. « On fait une pause », interrupteurs Sons et Vibrations, « Reprendre » en jaune. La croix arrête tout de suite et revient au choix.

## 4. Écran 3, la fin (`12`, `13`)

La scène de l'exercice revient, apaisée (`n` = 0). Phil' rit et saute de 26 (10 pour `relax`). Les pièces de la mission volent au compteur, voir `vie/FICHE.md`. Si la mission était déjà faite aujourd'hui : pas de pièces.

- Bulle blanche (40, 78, 310), 16 graisse 500 : « Bravo ! Tu te sens mieux ? »
- Trois réponses 342 × 54, y = 588, 656, 724 : « Oui, bien mieux », « Un petit peu », « Pas encore ».
- Ensuite : « Garde cette sensation avec toi aujourd'hui. » ou, pour « Pas encore », « C'est normal. On peut recommencer, ou juste souffler. »
- Puis « Écrire dans mon carnet » (une nouvelle page « Aujourd'hui »), « Encore une fois », « Terminer » en jaune.
- La réponse **n'est pas enregistrée** comme un suivi d'humeur.

## 5. Vibrations : le plus important pour Antoine

Il veut « un vraiment bon retour haptique » pour inspirer **et** pour expirer. **L'expiration n'est donc plus silencieuse**, contrairement au code actuel. Tout passe par le canal existant `philo/breath_haptics`, méthode `pattern` : rien à changer côté natif.

| Phase | Ressenti | Motif, `d` = durée de la phase |
|---|---|---|
| Inspire, Inspire encore | Ça se remplit | Impulsions de plus en plus longues, fortes et rapprochées. À `p` (0 à 1) : durée `8 + 34p` ms, écart `210 − 165p` ms, intensité `0,25 + 0,60p`, `sharpness` 0,35 |
| Retiens, Pause | Presque rien | Deux petits chocs, à 0 et 0,1 s, intensité 0,25 |
| Expire | Une vague qui s'éloigne | Sur 80 % de la phase : durée `78 − 70p` ms, écart `24 + 150p` ms, intensité `0,65 − 0,55p`, `sharpness` 0,1 |
| Fin | Fête | `celebrate` |

- Calculer le motif une fois au début de la phase et l'envoyer d'un coup.
- Pause, croix, appel ou arrière-plan : `stop` tout de suite. À la reprise, repartir du bon endroit dans la phase.
- Sans contrôle d'intensité : `lightImpact`, `mediumImpact` puis `heavyImpact` pour inspirer, l'inverse pour expirer.
- **À régler avec Antoine, téléphone en main.** Mettre ces valeurs en constantes, au même endroit.

## 6. Sons

Déjà livrés dans `assets/audios/phil/`. Mêmes règles que `vie/FICHE.md`.

| Moment | Son |
|---|---|
| Choisir, durée, réponse | `toucher` |
| Commencer, Terminer | `onglet` |
| 3, 2, 1 | `decompte` |
| Inspire (sauf `bellows` et « encore »), Retiens, Expire (sauf `bellows`) | `respire_inspire`, `respire_retiens`, `respire_expire` |
| Fin, pièces | `respire_fin`, `piece_1` à `piece_4`, `pieces_fin` |

La vidéo contient aussi un léger bruit d'air. Il est livré : `air_inspire`, `air_expire`, 4,6 s. L'étirer ou le couper à la durée de la phase, fondu de 200 ms, volume bas.

## 7. Terminé quand

- [ ] Les 20 captures comparées, sans écart visible, et les mouvements comparés à la vidéo.
- [ ] Les 5 rythmes suivis en entier : mot, cercle, tête, son et vibration calés, même après une pause ou un passage en arrière-plan.
- [ ] La tête ne dépasse jamais du cercle, avec les quatre accessoires.
- [ ] Yeux fermés, on distingue inspirer et expirer rien qu'à la vibration, sur l'Android d'Antoine.
- [ ] L'avertissement du soufflet est affiché.
- [ ] Finir valide la mission une seule fois. Arrêter ne la valide pas.
- [ ] L'onboarding fonctionne comme avant.
- [ ] « Réduire les animations » : scènes fixes, cercle et visages gardés.
- [ ] L'écran reste allumé pendant la séance.
- [ ] Rien ne déborde en 375 × 667, 430 × 932 et avec un texte agrandi.
- [ ] 60 images par seconde en changeant d'exercice sur l'Android.
