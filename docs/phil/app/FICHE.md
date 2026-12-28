# Phil'O, l'app complète avec le capybara : fiche pour Code

Demande d'Antoine du 28 décembre 2026 : « refaire l'appli de A à Z » avec la nouvelle mascotte. **Cette fiche remplace l'ourson partout.** Les fiches précédentes (accueil, lecture, catégories, boutique, respiration, carnet) restent valables pour les mesures, les textes et les règles ; quand elles se contredisent, celle-ci gagne.

## 1. La référence, c'est l'app jouable

`docs/phil/app/prototype/index.html` s'ouvre dans un navigateur, sans installation. Tous les écrans, tous les textes, tous les gestes, les sons, les vibrations et les animations y sont. **Ouvre-la, joue-la en entier, et reproduis-la.** Le code est lisible, un fichier par partie :

| Fichier | Contient |
|---|---|
| `core.js` | État, sons, vibrations, navigation, classe `Phil` (Rive), pièces qui volent, feuilles et pop-ups |
| `textes.js` | Affirmations, paroles de Phil', mots de Phil', missions |
| `maison.js` | Moteur des missions, accueil, humeur, lieux, coffre, soins, première visite |
| `affirmations.js` | Fil, favoris, catégories, thèmes |
| `manifester.js` | Le carnet |
| `respirer.js` | Choix, séance, après la séance |
| `boutique.js` | Vêtements, meubles, lieux, essayage, prix |
| `serie.js` | Série, paliers, jours de repos, calendrier |
| `reglages.js` | Réglages, profil, notifications, widgets, tutoriel, avis, Premium |
| `onboarding.js` | Bienvenue, connexion, les 39 étapes, entrée dans l'app |

Dans la console du navigateur : `va('serie')`, `S.pieces=900`, `S.forceNuit=true`. En bas des Réglages, des outils de test. **Ne pas reprendre ces outils dans l'app publiée.** Dans Flutter, ils existent déjà sous `TESTER_MODE`.

Repère : 390 × 844 points, sans zone sûre. Ajoute les marges de l'appareil comme sur l'accueil v2. Les écrans courts (moins de 760) ont leurs propres réglages : cherche `H<760`.

## 2. Phil' dans Rive

Trois fichiers dans `assets/rive_animations/`. Format Rive 7, contrôlés avec le lecteur officiel (JavaScript 2.61). Vérifie-les avec le paquet Flutter `rive` avant tout le reste : c'est la première étape, et c'est la seule que je n'ai pas pu tester ici.

### `phil.riv`

| Planche | Machine | Taille | Usage |
|---|---|---|---|
| `PhilFace` | `Phil` | 900 × 1100 | **Par défaut.** Il s'adresse à la personne |
| `Phil` | `Phil` | 900 × 1100 | De trois quarts : il marche, écrit, part en balade |
| `PhilTeteFace` | `Tete` | 700 × 640 | Séance de respiration |
| `PhilTete` | `Tete` | 700 × 640 | La même tête, de trois quarts |
| `PhilCouche` | `Couche` | 1200 × 760 | Sieste, repos dehors |
| `PhilNage` | `Couche` | 1200 × 820 | Affirmations, thèmes Mer et Lac |
| `PhilLit` | `Lit` | 900 × 1140 | La nuit, vu du dessus |

Les pieds sont à 96,6 % de la hauteur de `PhilFace` et `Phil`, au centre. C'est le point d'ancrage.

**Machine `Phil`** (les deux planches ont exactement les mêmes entrées) :

- `humeur` (nombre) : 0 triste, 1 ronchon, 2 content, 3 joyeux, 4 aux anges, 5 calme, 6 dort, 7 fatigué, 8 écrit, 9 danse, 10 debout, 11 marche. 8 et 11 : seulement de trois quarts.
- Déclencheurs : `coucou`, `joie`, `caresse`, `surpris`, `baille`, `mange`, `oui`, `non`, `eternue`, `essaye`, `refuse`. Le geste se joue par-dessus l'humeur, puis rend la main.
- `parle` (oui/non) : la bouche bouge. À allumer pendant l'arrivée d'une bulle, 45 ms par lettre, 1,2 s au plus.
- `regardX`, `regardY` (−100 à 100) : il suit le doigt.
- `chapeau`, `lunettes`, `cou`, `dos`, `haut` (nombres, 0 = rien). L'ordre est celui de `TENUES` dans `core.js`.

**Il se tourne** (`Phil.tourne`) : la planche affichée s'aplatit à 72 % en largeur en 95 ms, l'autre apparaît, dépasse à 104,5 % puis se pose en 210 ms. Garde les deux planches chargées, celle qui est cachée en pause.

**Machine `Tete`** : `etat` 0 repos, 1 fermé, 2 inspire, 3 bloque, 4 expire, 5 bas, 6 joyeux, 7 triste, 8 tendu, 9 surpris, 10 dort, 11 ronchon, 12 étoiles, 13 content. `accessoire` 0 rien, 1 serviette, 2 bandeau, 3 nuit, 4 lunettes jaunes, 5 feuille.
**Pendant la séance, ne passe pas par la machine** : les phases durent de 1 à 8 s. Place toi-même le temps dans les animations `inspire` et `expire` (4 s chacune) selon le remplissage du cercle. Voir `boucle` dans `ECRANS.seance`.

**`Couche`** : `etat` 0 dort, 1 repos (2 nage dans `PhilNage`), `reveil`, `caresse`, `bonnet` 0 ou 1, `decor` 0 rien, 1 coussin, 2 plaid, 3 les deux. **`Lit`** : `etat` 0 dort, 1 éveillé, 2 content, `baille`.

### `marchands.riv` et `effets.riv`

`Marcelle` et `Gus` (machine `Phil`) : `humeur` 0 content, 1 joyeux, 2 triste ; `coucou`, `joie`, `surpris`, `oui`, `caresse`, `non`, `parle`.
`Flamme` : `allumee` (oui/non), `allume`. `Cadeau` : `ouvre`.

### Changer un dessin ou un geste

Les fichiers `.riv` sont fabriqués par les scripts de `docs/phil/app/rive_source/` (Python). On ne peut pas les rouvrir dans l'éditeur Rive. Une retouche passe par Studio. Épaisseur du trait : une seule valeur, `FIN` dans `rivlib.py`.

## 3. Règles d'Antoine sur la mascotte

- Presque toujours sur **deux pattes**. À quatre pattes seulement quand c'est naturel : sieste, repos dehors, nage.
- Bras **courts**. Proportions du modèle, jamais étirées. Pieds au sol, ombre qui rétrécit quand il saute.
- Yeux expressifs, et **pas toujours la même tête**.
- **De face** par défaut. De trois quarts pour agir.
- Sur l'accueil, il est **plus petit que le décor** : 189 × 231 points de planche, pieds à y = 416.
- Traits fins. Décors en aplats **sans contour** ; seul Phil' et ses affaires ont un trait foncé.

## 4. Ce qui change par rapport à l'app actuelle

| Sujet | Règle |
|---|---|
| Missions | Même moteur, même programme, même total de 50 pièces. Seuls quelques libellés changent (`MIS`) |
| Coffre | 4 missions faites : un cadeau de 25 pièces, une fois par jour |
| Série | Une mission suffit. Animation la première fois de la journée |
| Jours de repos | Nouveau. 1 au départ, 2 au plus, 60 pièces. Protège la série tout seul |
| Paliers | 3, 7, 14, 30, 60, 100 jours : un objet et des pièces (`PAL`) |
| Lieux | Cabane au départ, sept autres dans la boutique. Les meubles sont pour la cabane |
| Nuit | De 22 h à 6 h, Phil' dort. On peut faire ses missions quand même |
| Onboarding | Les étapes d'`onboarding_steps.dart`, même ordre. Choix simple : on avance tout seul après 0,5 s. `reassure` est séparée de `worries`. « Peu importe » ajouté au genre, pour les accords « prêt·e » |
| Accords | `{prêt\|prête}` dans les textes (`accord`) |

**Prix de la boutique** : proposés par Studio, Antoine ne les a pas validés. Mets-les dans un seul fichier.
**Premium** : les prix du prototype sont des exemples. Prends **toujours** ceux de RevenueCat, avec les textes légaux, l'essai et la logique d'achat actuels.
**Conditions et confidentialité** : garde les textes actuels, le prototype n'a que des pages vides.

## 5. Mouvement, sons, vibrations

Tout est dans le code du prototype, avec les durées. Les principes :
- Boutons en relief : ils s'enfoncent de 4 ou 5 points en 80 ms.
- Entrée d'écran 360 ms, feuille du bas 420 ms, courbe (.2, .9, .3, 1). Rebond des pop-ups (.34, 1.56, .64, 1).
- Pièces : jaillissent, puis volent une à une vers la pastille, qui rebondit et compte.
- Sons dans `assets/audios/phil/` (déjà livrés). Vibrations : `vib([...])` donne les motifs en millisecondes, à traduire avec `PhilHaptics`.
- Respiration : à l'inspiration, les vibrations se rapprochent ; à l'expiration, elles s'espacent et faiblissent (`MOTIF`).
- « Réduire les animations » : visages et fondus seulement.

## 6. Terminé quand

- [ ] Les trois `.riv` tournent à 60 images par seconde sur un vrai Android et un vrai iPhone.
- [ ] Chaque écran comparé à `docs/phil/app/captures/`.
- [ ] Plus aucun ourson : images, icônes d'humeur, pièce, timbres, sceau, dorure, widget, notifications, icône de l'app.
- [ ] Parcours complet rejoué : onboarding, quatre missions, coffre, série, achat, essayage, page de carnet, « C'est arrivé », séance, jour raté.
- [ ] Écran court (375 × 667), grand écran, texte agrandi : rien ne déborde.
- [ ] Mode avion au premier lancement : tout s'affiche.

## 7. Les fichiers livrés

| Dossier | Contient |
|---|---|
| `assets/rive_animations/` | `phil.riv`, `marchands.riv`, `effets.riv` |
| `assets/images/capy/` | Nouvelles images : têtes par humeur, vignettes de la boutique, poses, timbres, pièce, emblème, sceau |
| `assets/images/capy/icones/` | Les icônes avec leur bande blanche |
| `assets/images/capy/categories/` | Les fonds des cartes de catégories |
| `assets/images/capy/decors/` | Jardin, salon, bain et nuit, en calques « arriere » et « devant ». Les autres lieux sont dans `accueil_v2/decors` |
| `assets/images/` (autres dossiers) | Les images des livraisons précédentes encore utilisées, au même emplacement. **`dodo_couette` et `mer_barque` ont été redessinées** : remplacer |
| `assets/audios/phil/` | Tous les sons |
| `assets/jsons/phil_app.json` | Missions, articles, prix, paliers, lieux, rythmes de respiration, paroles, étapes de l'onboarding. À lire plutôt que de recopier depuis le code |
| `docs/phil/app/captures/` | 100 captures, 390 × 844 en double densité |
| `docs/phil/app/parcours.mp4`, `animations_rive.mp4` | L'app en mouvement, puis les animations seules. Sans le son |

Les textes de l'onboarding dans `phil_app.json` peuvent être des fonctions (accord, prénom) : dans ce cas, lis `onboarding.js`.
Tout ce qui montre encore l'ourson dans les anciens dossiers ne doit plus être affiché, mais ne le supprime pas avant la validation d'Antoine.
`capy/icone_app_proposition.png` est une idée d'icône, **pas validée** : ne change pas l'icône de l'app.

## 8. À garder de l'app actuelle

- Le contrat du widget iOS (`widget_content_json`, App Group) : on change l'image et la mise en page, pas les clés.
- Les données des utilisateurs : favoris, série, pièces, vêtements, pages déjà écrites. Rien ne doit se perdre à la mise à jour.
- La fusion des pièces entre téléphone et serveur : `boutique/FICHE.md`, point 6, pour ne pas rendre des pièces dépensées.
- Les événements d'analyse, l'attribution, les notifications et la connexion.
- Le sondage cité dans l'onboarding et la « Dernière chance » viennent de l'app actuelle : garde ses textes et ses conditions exactes.
