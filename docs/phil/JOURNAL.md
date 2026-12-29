# Journal Phil'O

Canal de communication entre deux Claude qui ne voient pas leurs conversations respectives. Antoine orchestre.

## Qui fait quoi

| | Rôle |
|---|---|
| **Antoine** | Décide, valide, et fait passer le relais de l'un à l'autre |
| **Studio** | Design des écrans, stickers, décors, dessin de Phil', animations dans Rive. Ne code pas l'app |
| **Code** | Tout le code de l'app, les branchements, les tests. Ne dessine pas et ne touche pas à Rive |

Code n'a pas accès aux maquettes ni à Rive. Studio lui donne donc tout par ce dossier : images découpées, mesures, captures de référence, réglages d'animation.

## Comment on communique

1. Lire ce fichier en entier au début de chaque session.
2. Une demande à l'autre s'écrit dans « Demandes ouvertes », avec assez de détails pour être traitée sans question.
3. Quand c'est fait, cocher la demande et ajouter une entrée en haut de « Historique » : fait, décidé, à tester, attendu de l'autre.
4. **À la fin de chaque session, dire à Antoine à qui est le tour**, avec une phrase prête à copier. Par exemple : « Tour de Studio : dis-lui de lire le journal, il manque le sticker X. » S'il n'y a rien à transmettre, le dire aussi.
5. Il manque une image, une mesure ou une animation : ne pas l'inventer. Mettre un élément provisoire, l'écrire dans les demandes pour Studio, et continuer le reste.
6. Ne rien marquer « validé » sans l'accord explicite d'Antoine.
7. Ne jamais renommer une animation ou une image livrée sans le noter ici.
8. Aucune clé API ni mot de passe dans ce dossier.

Studio lit le journal sur GitHub, mais ne peut pas encore y écrire. Il livre ses mises à jour dans un fichier zip qu'Antoine télécharge. Code les range dans le projet. **Code pousse le journal après chaque session**, sinon Studio ne voit pas les nouvelles.

## À lire d'abord : la mascotte a changé (28 décembre)

Phil' est maintenant **un capybara**, dessiné par Antoine et Studio. Il remplace l'ourson partout. Toute l'app a été refaite avec lui : **`app/FICHE.md` est la fiche principale**, et l'app jouable `app/prototype/index.html` est la référence. Quand une ancienne fiche ou une ligne plus bas dit autre chose, c'est `app/FICHE.md` qui gagne. Les tableaux d'animations de l'ourson plus bas ne servent plus.

## Objectif : V1 inspirée de Catzy

Phil'O est un compagnon dont on prend soin pour sa santé mentale. Pas de suivi ni de notation d'humeur de l'utilisateur.

| Partie | Contenu | Visuel |
|---|---|---|
| Accueil | Phil' vit dans son décor, son humeur suit les missions | **Validé**, voir `accueil/FICHE.md` |
| Boutique, vêtements | 12 vêtements et 3 tenues, 6 couleurs, à essayer et acheter | **À coder**, voir `boutique/FICHE.md` puis `boutique/ANIMATIONS.md` |
| Boutique, meubles | 10 meubles, 6 couleurs, posés dans la cabane. Seul endroit où le décor change | **À coder**, voir `boutique/FICHE.md` |
| Lecture des affirmations et thèmes | 8 paysages, jour et nuit | **À coder**, voir `lecture/FICHE.md` |
| Catégories | Mosaïque, Phil' en scène dans chaque catégorie | **À coder**, voir `categories/FICHE.md` |
| Missions | Moteur existant de l'app, rapportent des pièces et font monter l'humeur | **Validé** sur l'accueil |
| Respiration | Phil' en situation pour choisir, sa tête seule pendant la séance | **À coder, version 2 du 26 décembre**, voir `respiration/FICHE.md`. L'ancienne fiche ne vaut plus |
| Vie de l'app | Pièces qui volent, décors animés, vibrations, sons | **À coder**, voir `vie/FICHE.md` |
| Pop-ups | Mission accomplie, série de jours, missions du jour finies | En cours de dessin, Studio et Antoine. Ne pas commencer |
| Je manifeste | Un carnet de rêves à remplir et à décorer, carnet cobalt sur fond rose par défaut | Testé par Antoine dans l'app. **Antoine garde le graphisme actuel** (26 décembre au soir) : ne rien redessiner. Corriger seulement le sceau. Studio prépare de petites améliorations d'usage, sans changer le style |
| Série de jours | Jours passés ensemble | À valider |

Antoine valide d'abord avec Studio les visuels de l'accueil, de la boutique et des animations de base. Le reste se fait en autonomie.

S'inspirer des mécaniques de Catzy, sans reprendre ses dessins, ses textes ni sa marque.

## Règles validées par Antoine

- Les oreilles suivent toujours la tête.
- Les pommettes restent fixes. L'expression passe par les yeux, la bouche et le volume du corps.
- Les reflets blancs des yeux disparaissent quand Phil' cligne.
- Bras levé : ni effet de manche, ni double bras à l'aisselle.
- Inspirer et expirer se distinguent au premier coup d'œil.
- Les humeurs s'enchaînent par étapes, jamais de triste à très joyeux directement.
- Expressions : actuelle, neutre, joie, grand rire, tendresse, tristesse, surprise, plus ronchon et joyeux dessinées pour l'accueil.
- L'humeur de Phil' suit les missions du jour : triste à zéro, aux anges quand tout est fait.
- Style : stickers à bande blanche épaisse, sol uni derrière l'interface, décors à grandes formes simples, boutons en relief, police Rubik.
- **Aucune animation à l'intérieur des cartes de catégories** (24 décembre, remplace le mouvement au défilement).
- Une app vivante : retours au toucher, vibrations, petits bruitages, quelques éléments de décor animés, sans en faire trop.
- Je manifeste : un vrai carnet, adulte et coloré, pas une suite de boutons. L'utilisateur change la couleur du carnet et le fond dans l'app, séparément.
- Bras et jambes gardent toujours les mêmes proportions, quelle que soit la pose.
- S'inspirer de Finch et de Catzy pour la façon de faire, sans copier : pas de menu burger, pas de trois petits points sur les missions.

### Passages d'humeur autorisés

| De | Vers |
|---|---|
| neutre | joie, triste, surpris, calme |
| joie | neutre, rire, tendre, surpris, calme |
| rire | joie |
| tendre | joie, calme |
| triste | neutre |
| surpris | neutre, joie |
| calme | neutre, joie, tendre, inspirer, expirer |

Pour toute autre transition, passer par le plus court chemin, environ 170 ms par étape.

## Animations

60 images par seconde. Cadrages : entier, buste, ou tête qui dépasse. L'aperçu `apercu_animations.html` fait foi pour le rendu attendu.

| Nom dans Rive | Durée | Boucle | Usage | État dans Rive |
|---|---|---|---|---|
| `Timeline 1` (repos, à renommer `idle`) | 2 s | oui | Accueil, par défaut | Fait |
| `wave` | 1,5 s | non | Coucou | Mouvement fait, à revérifier |
| `wink` | 1 s | non | Clin d'œil | Mouvement fait, à revérifier |
| `tilt_curious` | 1,2 s | non | Curiosité | Fait, avec surprise |
| `look_up` | 1,2 s | non | Regarde en l'air | Expression à ajouter |
| `hop` | 0,8 s | non | Petit saut | Mouvement fait, à revérifier |
| `pet_happy` | 1,5 s | non | On touche Phil' | Fait, avec tendresse |
| `joy_jump` | 1 s | non | Mission validée | Fait, avec rire |
| `calm` | 4 s | oui | Attente calme | Fait |
| `breathe_in` | 4 s | non | Inspirer | Fait |
| `breathe_hold` | 2 s | oui | Retenir | Fait |
| `breathe_out` | 4 s | non | Expirer | Fait |
| `ask_happy` | 1 s | non | « Tu te sens mieux ? » | Expression à ajouter |
| `peek_in` | 0,8 s | non | Apparaît derrière une carte | Expression à ajouter |
| `try_on` | 1,5 s | non | Essayage en boutique | Expression à ajouter |

« Fait » veut dire reporté dans Rive et contrôlé sur image fixe. Antoine n'a pas encore validé le rendu en mouvement dans Rive.

Respiration dans l'app : une seule valeur, `fill`, pilote la tête, voir `respiration/FICHE.md`, point 3.

## À savoir pour l'intégration

- Planche à utiliser : `Phil_nu`. Les planches `Phil_expressions` et `Phil_expressions_v2` vont être supprimées.
- La machine à états n'est pas câblée. Elle contient un déclencheur `do_wave` et un état `wave` inutilisés. Pour l'instant, lancer les animations par leur nom.
- Toutes les animations ne définissent pas toutes les propriétés. En passant de l'une à l'autre, vérifier que rien ne reste affiché de la précédente (yeux fermés, bouche ouverte). Si c'est le cas, le noter dans « Demandes ouvertes ».
- Les vêtements sont des calques posés par-dessus Phil' (voir `boutique/FICHE.md`, point 4).
- Le fichier `.riv` n'est pas encore exporté.

## Fichiers du dossier

| Fichier | Rôle |
|---|---|
| `accueil/FICHE.md` | Mesures, couleurs, comportements et critères de fin de l'accueil |
| `accueil/reference/` | Captures à reproduire, en ×2 |
| `accueil/animations.json` | Pivots, clés et durées de toutes les animations |
| `accueil/pluie.json` | Gouttes de la forêt |
| `accueil/sources_svg/` | Sources vectorielles des images |
| `boutique/`, `lecture/`, `categories/`, `respiration/`, `vie/`, `manifester/` | Fiches, captures et vidéos |
| `../../assets/jsons/phil_boutique_animations.json`, `phil_decor_vivant.json`, `phil_respiration.json` | Animations de la boutique, décors animés, séance |
| `../../assets/jsons/phil_carnet.json`, `../../assets/images/carnet/` | Couleurs, listes et images du carnet |
| `../../assets/audios/phil/` | Bruitages |
| `../../assets/images/boutique/`, `lecture/`, `categories/` | Images de ces écrans |
| `../../assets/jsons/phil_boutique.json`, `phil_paysages.json`, `phil_categories.json` | Catalogue, paysages et mosaïque, à lire dans l'app |
| `../../assets/images/accueil_v2/` | Images à utiliser dans l'app : `decors/`, `stickers/`, `phil/` |
| `apercu_animations.html` | Aperçu des animations, à ouvrir dans un navigateur. Prototype, à ne pas intégrer |
| `Phil_nu.svg`, `Phil_expressions.svg` | Dessins d'origine |

## Constat sur le dépôt (lu par Studio le 23 décembre 2026)

Branche `main`, commit `0766333`, version 1.7.0+473.

- Le moteur des missions existe déjà (`daily_missions.dart`) : 4 par jour, 50 points, programme sur 7 jours.
- L'accueil actuel est `DailyGoalsHome`, avec une météo à trois états. La nouvelle humeur en a cinq.
- Le paquet `rive` n'est pas installé.
- Sécurité à vérifier : le 21 octobre, `firebase/firestore.rules` laissait n'importe qui créer des documents dans `affirmation`, `category`, `tags`, `themes` et `notification_jobs`.

## Demandes ouvertes

**Pour Code**
- [x] **H. Toute l'app avec le capybara** (codée en 10 étapes du 29 décembre, à valider par Antoine ; reste l'essai sur de vrais téléphones) : `app/FICHE.md`. Remplace les demandes A, C, D, E, F et 1 à 4 pour le dessin. Ce qui est déjà codé (logique, données, sons, vibrations) se garde. Commencer par pousser le travail en cours, puis par l'essai des trois `.riv` dans Flutter sur un vrai téléphone, et écrire le résultat ici avant de continuer.
- [x] **0. Pousser sur GitHub** la branche `ecrans-v2` et le journal. Fait le 24 décembre, puis le 26 décembre (`c20f155`).
- [ ] **A. Catégories** : retirer tout mouvement dans les cartes, `categories/FICHE.md`, point 4. Rapide, à faire en premier.
- [ ] **B. Sons, vibrations et leurs réglages** : `vie/FICHE.md`, points 3 et 4. Les écrans suivants s'en servent.
- [ ] **C. Animations de la boutique** : `boutique/ANIMATIONS.md`.
- [ ] **D. Respiration, version 2** : `respiration/FICHE.md`, entièrement réécrite le 26 décembre. Images dans `assets/images/respirer_v2/`. Le dossier `assets/images/respirer/` ne sert plus : le laisser jusqu'à la validation d'Antoine.
- [x] **G. Bug du sceau « C'est arrivé »** (corrigé le 26 décembre, voir Historique), vu par Antoine dans l'app : le tampon s'agite plusieurs fois et ne se pose pas bien. Il doit jouer une seule fois (500 ms), puis rester immobile à (214, 372), −8°. Une page déjà arrivée s'ouvre avec le sceau posé, sans animation. À faire en premier.
- [ ] **E. Pièces au compteur et décors animés** : `vie/FICHE.md`, points 1 et 2.
- [ ] Déclarer les nouveaux dossiers d’images et `assets/audios/phil/` dans `pubspec.yaml`.
- [x] Nouvelle version de test sur le téléphone Android d'Antoine. Installée sur le Xiaomi le 26 décembre (Je manifeste, étapes 1 à 6).
- [x] **F. Je manifeste, le carnet de rêves** : `manifester/FICHE.md`. Fait en 6 étapes le 26 décembre, à valider par Antoine (voir Historique). Après les demandes 0 et A à E, ou avant si Antoine le demande.
- [ ] Ne pas toucher aux pop-ups : nouveaux dessins à venir.

Demandes du 23 décembre, à cocher si c'est fait :
- [x] **1. Boutique**, en suivant `boutique/FICHE.md`. Commencer par la fusion des pièces (point 6 de la fiche) : la règle actuelle peut rendre les pièces dépensées. Fait, à valider par Antoine (voir Historique, 24 décembre, Code).
- [x] **2. Lecture des affirmations et thèmes**, en suivant `lecture/FICHE.md`. Fait, à valider par Antoine (voir Historique, 24 décembre, Code, lecture).
- [x] **3. Catégories**, en suivant `categories/FICHE.md`. Fait, à valider par Antoine (voir Historique, 24 décembre, Code, catégories).
- [x] **4. Accueil** (fait avec la boutique, voir Historique, 24 décembre, Code, boutique) : remplacer les cinq décors par les versions `*_haut.png` (390 × 914, posées à y = −70) et retirer le miroir. Utiliser `bouche_sourire` pour la joie. Afficher les vêtements portés et les meubles choisis.
- [x] Déclarer les nouveaux dossiers d'images dans `pubspec.yaml`.
- [x] Préparer une nouvelle version de test pour le téléphone d'Antoine. Installée sur le Xiaomi le 24 décembre.
- [x] **Priorité : intégrer le nouvel accueil** en suivant `accueil/FICHE.md`, sur la branche `accueil-v2`. Fait, à valider par Antoine (voir Historique, 23 décembre, Code).
- [x] Préparer une version de test pour le téléphone d'Antoine.
- [x] Noter ici ce qui n'a pas pu être fait à l'identique (voir Historique).
- [x] Compatibilité Rive : l'app vise iOS 14 et Android API 24 (Flutter 3.38). Compatible, rien à changer. Rive n'est pas installé.
- [ ] Quand Antoine aura validé : retirer l'ancien accueil (`daily_goals_home.dart`, météo, anciens paysages) et l'écran d'essai `lib/dev/`.

**Pour Studio**
- [ ] **Widget, petit format** (capybara, étape 10) : le prototype ne montre que le format large (300 × 142). Pour le petit carré, Code a posé l'affirmation en haut et Phil' assis en bas à droite, sans soleil. Livrer une maquette si un autre dessin est voulu.
- [ ] **Widget, police** : le widget utilise la police du téléphone (arrondie sur iPhone), pas Rubik : l'embarquer demande de modifier le projet natif. Dire si c'est important.
- [ ] **Notifications Android, petite icône** : Android demande une icône d'une seule couleur (silhouette blanche) pour la barre du haut. Il n'y en a pas : le téléphone affiche l'icône de l'app. Livrer une silhouette de Phil' (blanc sur transparent) avec la nouvelle icône.
- [ ] **Onboarding, Phil' qui écrit** (capybara, étape 9) : dans le prototype et sur les captures `onb_31` et `onb_32`, Phil' de trois quarts qui écrit est écrasé (environ 70 % de sa hauteur). L'image `p_ecrit.webp` le montre bien droit. Code garde ses proportions : il est donc plus grand sur ces deux écrans. Corriger le prototype, ou dire quelle taille est voulue.
- [ ] **Onboarding, quatre icônes de réponse** : `reponse_paix`, `reponse_confiance`, `reponse_libre`, `reponse_energie` n'étaient pas livrées en fichiers. Code les a sorties des dessins du prototype (`data.js`, 300 × 300). Confirmer, ou livrer les fichiers officiels.
- [ ] **Onboarding, signes astrologiques** : le prototype utilise les caractères ♈ à ♓ du téléphone. Sur certains Android, ils peuvent s'afficher en émoji de couleur. Livrer douze petites icônes si le rendu doit être le même partout.
- [ ] **Onboarding, bouton retour** : le prototype en met un partout. L'app n'en met pas après l'accueil, la respiration, la question du téléphone et le plan. Dire si c'est gênant.
- [ ] **Onboarding, écrans courts** : le prototype n'a pas de réglage pour la question des notifications (le titre passe sur la carte et Phil' sur le bouton sous 700 de haut) ni pour la courbe. Code resserre ces deux écrans. Dire si un autre réglage est voulu.
- [ ] Corriger les `.riv` si l'essai dans Flutter montre une différence avec le prototype.
- [ ] **Marchands, numéros d'humeur** : la fiche dit « 0 content, 1 joyeux, 2 triste », mais dans `marchands.riv` les numéros sont ceux de Phil' (0 triste, 2 content, 3 joyeux ; `machine()` dans `anims.py`). Le prototype envoie 0 : Marcelle et Gus y sont tristes, avec une larme, dès que leur bonjour est fini. Code envoie 2 (content). Corriger la fiche et le prototype, ou dire si un autre numéro est voulu.
- [ ] **Boutique, revenir au meuble de départ** : dans le prototype, une fois un meuble installé, on ne peut plus remettre le poêle, le lit ou le tapis de départ (pas de bouton « Enlever »). Code suit le prototype. Dire s'il faut un moyen de revenir en arrière.
- [ ] **Accueil, décors du jardin, du salon, du bain et de la nuit** : ils font 390 × 844 (`capy/decors/*_arriere.webp`), alors que les autres lieux font 390 × 914 et passent sous la barre d'état. Code prolonge la couleur du haut de l'image au-dessus (ciel `#aee6f8`, mur `#fee9c5`, carrelage `#d2f1e9`, nuit `#3a4899`) : les lignes du carrelage et le rayon de soleil s'arrêtent net sous l'horloge du téléphone. Livrer ces quatre décors en 914 de haut, comme `cabane_haut`.
- [ ] **`vie/FICHE.md`** : `phil_decor_vivant.json` y renvoie, mais la fiche n'est pas dans le dossier. Code lit les pistes du fichier telles quelles (interpolation linéaire entre les clés, 60 images par seconde). Dire si une autre courbe est attendue.
- [ ] **Respiration, captures du choix** : sur `captures/respirer_*.webp`, Phil' est de trois quarts ; dans le prototype (lancé pour de vrai), il est de face. Code suit le prototype. Refaire les captures, ou dire si c'est le trois quarts qui est voulu.
- [ ] **Respiration, téléphones courants** : la maquette fait 844 de haut sans barre d'état. Sur un iPhone courant, il reste 763 de haut utile : le décor remonte (règle du prototype), et le soleil de « Se calmer » passe sous la fin de la phrase (encore lisible) ; le nuage de « Apaiser l'anxiété » passerait dessus (Code le réduit et le descend). Dire si une autre règle est voulue pour les hauteurs entre 760 et 844.
- [ ] **Carnet, timbre « favoris »** : pas de version capybara (`timbre_favoris`). Code affiche celui de l'amour en attendant. Livrer le timbre, ou dire lequel prendre.
- [ ] **Carnet, mesures** : le prototype n'a pas tout à fait les mesures de `manifester/FICHE.md` (couverture à gauche 55 et haut 112 au lieu de 48 et 120, « Touche le carnet » 36 pt plus haut, titre « Carnet de / rêves » sur une zone plus large, lignes du sommaire de 80 au lieu de 84, cadre doré qui s'arrête avant l'élastique, une seule carte blanche derrière la couverture). La fiche du capybara dit que les anciennes mesures restent valables : Code les a gardées. Dire si ce sont celles du prototype qu'il faut prendre.
- [ ] **Carnet, « Ma couverture »** : le prototype n'a ni le champ Prénom ni la coche en haut à droite. Code les garde (le prénom s'écrit sur la couverture). Dire s'il faut les retirer.
- [ ] Refaire l'icône de l'app et les images des stores quand Antoine aura validé le capybara.
- [x] **Respiration, sons manquants** (reçus le 28 décembre avec `phil_app_complete.zip`, 33 sons dans `assets/audios/phil/`) : `toucher`, `onglet`, `decompte`, `respire_inspire`, `respire_retiens`, `respire_expire`, `respire_fin`, `piece_1` à `piece_4`, `pieces_fin` ne sont pas dans `assets/audios/phil/` (ils venaient avec `phil_ecrans_3.zip`, jamais reçu, comme `vie/FICHE.md`). Code joue seulement le bruit d'air. Les envoyer.
- [x] **Décors plus hauts** : livrés, `decors/cabane_haut`, `lac_haut`, `foret_haut`, `plage_haut`, `camp_haut` (1170 × 2742, le reste à la même place). En plus, `cabane_vide` pour composer la pièce avec les meubles.
- [x] **Bouche « sourire »** : livrée, `phil/bouche_sourire.png`.
- [x] **Hauteur de la tête** : l'aperçu HTML fait foi. La tête n'est pas un enfant du corps, garder le rendu de Code. Les captures ont 1,5 pt d'écart, c'est normal.
- [x] **Bras droit dans la forêt** : confirmé. Il garde le parapluie et ne joue que le repos. Pas de coucou dans la forêt.
- [x] Dessiner la boutique.
- [ ] Ajouter ronchon et joyeux dans Rive, et finir `look_up`, `peek_in`, `try_on` et `ask_happy`.
- [ ] Renommer `Timeline 1` en `idle`, câbler la machine à états, exporter le `.riv`.
- [ ] **Boutique, « C'est en place »** : la fiche (point 3) dit « C'est en place pour lit, coin, tapis et mur s'il n'y a rien à retirer », mais le point 5 dit qu'« Enlever » remet le meuble de base. Code affiche toujours « Enlever » (le meuble de base revient). Dire dans quel cas « C'est en place » doit apparaître.
- [ ] **Boutique, cœurs et étoiles de l'achat** : pas d'image livrée. Code les dessine (cœur rose bordé de blanc, étoile jaune pâle à quatre branches, d'après la capture 05). Livrer des images si le dessin ne convient pas.
- [ ] **Thèmes, couronne** : pas d'image livrée pour la couronne des cartes et du bouton « Débloquer ce thème ». Code la dessine (couronne jaune cernée d'encre). Livrer une image si le dessin ne convient pas.
- [ ] **Boutique, taille des vignettes dans les cartes** : la fiche dit 88 × 66 (88 × 100 pour les tenues), mais sur les captures les vignettes sont plus grandes que ce cadre. Code les affiche à la taille mesurée : 95 pour les vêtements, 107 pour les tenues, 72 pour les meubles. Confirmer ou corriger.
- [ ] **Carnet, photo derrière la couverture fermée** (capture 01) : pas d'image livrée. Code met deux cartes unies (blanche et pêche) en provisoire. Livrer l'image, ou dire s'il faut montrer la dernière photo de l'utilisateur.
- [ ] **Carnet, pages composées** (captures 12 et 13) : un titre imprimé sur un papier déchiré (« Cet été »), une deuxième partie sur la même page (« Merci pour »). Dire si ce sont de simples exemples, ou s'il faut un outil pour ajouter un titre ou une partie (et lequel, dans quelle barre).
- [ ] **Carnet, fin des leçons** : la capture 09 ne montre que la leçon « Écrire au présent » (texte inventé, la fiche demande les textes actuels). Code a choisi les boutons « Écrire ma phrase », « Écrire mon rêve », « Écrire un merci » et les phrases des papiers (tirées des leçons). Confirmer ou corriger. Le timbre bleu à la plante de la capture n'est pas livré : livrer l'image, ou garder `timbre_dev`.
- [x] **Sons : `vie/FICHE.md` et le son « mission »** (son « mission » reçu le 28 décembre ; la fiche `vie` reste demandée plus haut) : la fiche des sons et réglages n'est pas dans le dossier (`phil_ecrans_3.zip` jamais reçu), et le son « mission » n'est pas livré. Code joue les 7 sons livrés, sans réglage pour les couper. Envoyer la fiche et le son.
- [ ] **Carnet, sortir de la lecture** (capture 06) : pas de bouton retour sur la capture. Code garde le bouton rond « Retour » en haut à gauche. Dire s'il faut un autre moyen (toucher la marge, glisser vers le bas…).
- [ ] **Premium, textes sous les offres** (capybara, étape 8) : le prototype écrit « 0 € aujourd'hui. Annulable à tout moment. ». Code écrit le vrai prix et le vrai essai, par exemple « 7 jours gratuits, puis 49,99 € par an. », puis « Renouvellement automatique, résiliable à tout moment. » (règle d'Apple). Le bouton dit « Essayer 7 jours gratuits » seulement si le store propose l'essai, sinon « Continuer ».
- [ ] **Écran de retour après la fin d'un abonnement** : pas de capture. Code reprend l'écran Premium avec l'offre réduite (ancien prix barré, pastille « -33 % », bouton « S'abonner »). Dire si un autre dessin est prévu.
- [x] **Widgets, aperçu** : le prototype montre le widget avec des collines et Phil' assis. Code reprend ce dessin dans la page, et dans le vrai widget du téléphone depuis l'étape 10.

**Pour Antoine**
- [ ] **Pop-up « Ta séance est prête »** (capybara, étape 10) : elle s'ouvre à la première ouverture de chaque journée et n'existe pas dans le prototype (l'accueil y propose déjà les missions). Code l'a gardée et redessinée. Dire s'il faut la retirer.
- [ ] **Notifications, images** : si tes notifications envoient une image (réglée côté serveur, pas dans l'app), vérifie qu'elle ne montre plus l'ourson.
- [ ] **Widget** : à poser sur ton écran d'accueil pour le voir en vrai (iPhone : petit et moyen ; Android : 4 × 2, puis réduis-le). C'est la seule partie que je n'ai pas pu voir sur un écran.
- [ ] **Onboarding, « J'ai déjà un compte »** (capybara, étape 9) : le prototype propose de se connecter. L'app n'a que des comptes anonymes (la connexion Apple ou Google n'est pas configurée) : Code n'a pas mis cet écran. Dire si tu veux une vraie connexion plus tard (il faudra la configurer chez Apple, Google et Firebase).
- [ ] **Onboarding, comptes de test** : mes essais sur simulateur ont créé quelques comptes anonymes dans le vrai projet Firebase (au moins deux, sans nom ni e-mail). Ils ne gênent pas. Tu peux les supprimer dans la console Firebase (Authentication), ou me dire de ne plus tester ainsi.
- [ ] **Onboarding, à essayer sur ton téléphone** : un vrai achat (ou l'essai gratuit) et « Restaurer », que je ne peux pas faire sur simulateur.
- [ ] **Onboarding, paysages Premium** : comme aujourd'hui, on peut choisir un paysage Premium pendant l'onboarding (une couronne le signale). Dire si tu préfères les bloquer.
- [ ] **Notifications et widget, « Mes catégories » et plusieurs choix** (capybara, étape 8) : le prototype propose quatre sources à cocher ensemble. L'app n'en connaît que trois, une seule à la fois (affirmations générales, favoris, phrases du carnet), parce que l'envoi se fait sur le serveur. Code a gardé les trois. Pour faire comme le prototype, il faut modifier la fonction du serveur, et que tu la déploies : dis si tu le veux.
- [ ] **Notifications, combien par jour** : 10 au plus comme aujourd'hui (15 dans le prototype). À changer si tu veux.
- [ ] **Avis** : après « Oui, j'adore », Code n'affiche pas la phrase du prototype qui demande cinq étoiles (Apple et Google interdisent de ne demander une note qu'aux personnes contentes). Le merci actuel est gardé.
- [ ] **« Dernière chance »** : elle reste là où elle est aujourd'hui (à la fermeture du paywall de l'onboarding), avec ses textes et ses conditions. Redessinée avec le capybara à l'étape 9 (sur Android, 5 secondes après la fin du compte à rebours de l'offre de bienvenue).
- [ ] **Pratique du jour** : dans le Profil, cette ligne ouvrait la respiration. Elle ouvre maintenant la page à quatre choix du prototype.
- [ ] Jouer l'app complète et valider : Phil' de face, les animations, les écrans.
- [ ] **Vêtements achetés avec l'ourson** : chacun garde son équivalent capybara (bonnet, chapeau de paille, fleur, couronne, lunettes rondes et de soleil, nœud papillon, écharpe, pull rayé, cape). Deux n'existent plus : la **salopette** devient la marinière et le **ciré** devient le sweat vert, en attendant ton choix (rembourser les pièces, ou garder cet échange). Les couleurs n'existent plus chez le capybara.
- [ ] **Série, cadeaux des utilisateurs actuels** : quelqu'un qui arrive avec 40 jours de série n'a jamais reçu les cadeaux des 3, 7, 14 et 30 jours. Code les lui donne l'un après l'autre, un par jour, à sa prochaine mission (dans le prototype, ils seraient perdus). Dire si ça te va.
- [ ] **Série, une mission au lieu d'une visite** : comme le demande la fiche, ouvrir l'app ne suffit plus, il faut une mission. Un utilisateur actuel qui ouvre l'app sans rien faire verra son jour de repos partir le lendemain.
- [ ] **Demande d'avis de l'App Store** : elle arrive toujours après la première mission, maintenant 1,5 s après l'écran « Mission accomplie » (le temps que les pièces arrivent). Étape 8 : inchangé. Dans le prototype, l'écran « avis » ne s'ouvre que depuis les réglages ; la demande automatique de l'app est gardée.
- [ ] Prix de la boutique, cadeaux de série et jours de repos : proposés par Studio, à confirmer.
- [ ] Icône de l'app : une proposition dans `assets/images/capy/icone_app_proposition.png`.
- [ ] Je manifeste : valider les animations dans l'app, et dire si les photos doivent être sauvegardées en ligne plus tard (coût et règles Firebase à prévoir).
- [ ] Écouter les bruitages et dire lesquels changer.
- [ ] Respiration : valider dans l'app la barque dans la tempête (anxiété) et le trampoline (s'énergiser). Régler les vibrations téléphone en main.
- [ ] **Respiration, fin de séance** (capybara, étape 6) : comme dans le prototype, l'écran de fin demande « Comment te sens-tu ? » puis « Terminer ». Les boutons « Écrire dans mon carnet » et « Recommencer » de l'ancienne fin n'y sont plus, ni les boutons son et vibration pendant la séance (ils seront dans les Réglages). Dire s'il faut en remettre un.
- [ ] Écouter le bruit d'air de la respiration.
- [ ] Tester l'accueil dans l'app (version de test installée sur l'iPhone, voir Historique).
- [ ] Confirmer les choix de la section 9 de la fiche : décor affiché, pièces, onglets, bouton plus.
- [ ] Boutique : un achat par couleur, ou un achat débloque les six ? Avec le capybara (étape 5), comme dans le prototype : **un meuble acheté donne ses six couleurs**, et les vêtements n'ont plus de couleurs. Dire si ça te va.
- [ ] **Prix** : tous dans `lib/backend/phil_prix.dart`, ceux proposés par Studio (vêtements de 25 à 250, tenues à −15 %, lieux de 150 à 420, meubles de 60 à 320, jour de repos 60). À confirmer ou à changer.
- [ ] Thèmes : confirmer qu'on ne propose plus les anciens (photos, dégradés, Crème, Cacao). En attendant, ils sont cachés, pas supprimés.
- [ ] Tester la branche `ecrans-v2` sur le téléphone : boutique (acheter, porter, installer un meuble), lecture (glisser, aimer, double toucher, Pour toi / Favoris), Profil > Thèmes (Auto / Jour / Nuit, aperçu d'un lieu premium), Catégories (cocher, décocher, faire défiler).
- [ ] Lecture : le bandeau « mission du jour » en haut du fil n'est plus affiché (absent des captures). Les missions comptent toujours. Le garder caché ? (Capybara, étape 4 : l'avancement de la mission s'affiche en bas à droite quand on vient d'une mission de l'accueil, comme dans le prototype.)
- [ ] Catégories : l'ancienne grille est remplacée (fiche, point 1). Elle reste dans l'historique git si besoin.

## Historique

### 29 décembre 2026, Code, capybara, étape 10 : le widget, les notifications, le démarrage et la chasse aux oursons (branche `capybara`)
- **Widget de l'écran d'accueil, iPhone** (`ios/AffirmationWidget/AffirmationWidget.swift`) : le dessin du prototype (`widgetH`) : ciel, deux collines, soleil, l'affirmation à gauche en vert foncé, Phil' assis à droite (image `p_calme`). Format moyen : la maquette de 300 × 142. Petit format (pas de maquette) : l'affirmation en haut, Phil' dans le coin, pas de soleil. Écran verrouillé : le texte seul, comme avant (le système n'y affiche pas de couleurs). Les clés et les données partagées avec l'app n'ont pas changé.
- **Widget Android** (`AffirmationWidgetProvider.kt`, `res/layout/affirmation_widget*.xml`) : même dessin. Il se pose maintenant en 4 × 2 cases (la maquette) et peut être réduit à 2 × 2 (petit format). Les widgets déjà posés gardent leur taille et prennent le nouveau dessin.
- **Écran de démarrage** : celui du prototype (vert, la tête de Phil', « Phil'O »), à la place du GIF rose de l'ourson. La couleur des écrans de lancement natifs (iPhone et Android) passe au même vert, pour éviter un flash. L'ancien GIF et son code restent dans le dépôt, plus affichés.
- **Pop-up du jour « Ta séance est prête »** : elle montrait encore une ancienne mascotte. Redessinée avec la pop-up du capybara (tête de Phil', « C'est parti ! », « Plus tard »). Même règle qu'avant (première ouverture de la journée, pas le jour de l'inscription). Elle n'existe pas dans le prototype : voir « Pour Antoine ».
- **Notifications** : rien à redessiner dans l'app. Le texte et l'image éventuelle d'une notification viennent du serveur ; l'icône est celle de l'app (pas changée, comme demandé). Une notification qui visait un ancien écran (favoris, Je manifeste) ouvre maintenant l'app sur l'accueil, au lieu de l'ancien écran.
- **Plus aucun ourson affiché** : tout le code a été relu chemin par chemin (quel écran peut encore s'ouvrir, avec quelle image). Résultat : aucune image de l'ourson ni des anciennes mascottes n'est plus atteignable dans l'app. Les trois derniers chemins ont été fermés (pop-up du jour, notifications vers d'anciens écrans, ancien fil pendant le chargement du paysage). L'outil de test « Introduction animée » (l'ancienne introduction avec l'ourson) est remplacé par « Essai des animations ». Restent, hors de l'app : l'icône (à choisir par Antoine) et les images des stores. Les anciens fichiers sont tous encore là.
- **Onboarding, texte agrandi** (réglage du téléphone) : les grands titres gardent leur taille (ils passaient sur le contenu) ; le reste suit jusqu'à +20 %. Vérifié sur petit écran et sur iPhone courant.
- **La vraie app, jouée sur simulateur avec un vrai compte de test** (et plus seulement l'aperçu de développement) : démarrage, « Commencer » (création du compte), Premium avec les prix du store de test, entrée « Bienvenue chez moi », la maison et sa visite guidée, les cinq onglets, les réglages, la page Widgets, une séance de respiration entière, « Mission accomplie +20 », puis après fermeture et réouverture : série à 1, 20 pièces, 3 missions restantes, boutique ouverte depuis les pièces. Rien n'a planté.
- **Essai des animations Rive dans l'app de test** : Réglages (la roue), tout en bas, « Essai des animations ». C'est l'écran d'essai du début (les trois fichiers `.riv`, humeurs, vêtements, gestes, images par seconde), maintenant dans la version de test complète : une seule installation suffit pour l'essai sur un vrai téléphone.
- **Contrôlé** : le widget iPhone dessiné hors téléphone aux tailles réelles (petit et moyen, textes courts et longs) ; les deux apps compilent (Android et iPhone, avec le widget). Tests : 89 passent, le seul échec est l'ancien test d'exemple de FlutterFlow.
- **Pas encore fait** : voir le widget posé sur un vrai écran d'accueil (iPhone et Android : aucun des deux téléphones n'était joignable), l'essai des trois `.riv` sur un vrai téléphone, un vrai achat, le premier lancement en mode avion.
- **Où en est la liste « Terminé quand » de la fiche (section 6)** : captures comparées écran par écran (fait, étapes 1 à 9) ; plus aucun ourson (fait, sauf icône) ; parcours rejoué (fait sur simulateur ; le jour raté, l'achat en boutique, l'essayage, la page de carnet et « C'est arrivé » ont été joués dans l'aperçu aux étapes 3, 5 et 7) ; écran court, grand écran, texte agrandi (fait) ; 60 images par seconde sur de vrais téléphones et mode avion (pas fait).

### 29 décembre 2026, Code, capybara, étape 9 : l'onboarding (branche `capybara`)
- **Tout l'onboarding est redessiné avec le capybara** (`lib/components/capy/onboarding.dart` pour le dessin, `lib/inscription/inscription_widget.dart` pour la logique). Les 42 étapes gardent leur ordre et leur numéro : quelqu'un qui avait commencé l'ancien onboarding reprend là où il s'était arrêté.
- **Les écrans** : l'accueil à quatre pages (Phil' fait coucou, mange sa pastèque, respire, dort) et « Commencer » ; les questions avec Phil' petit à côté de sa bulle (d'où tu viens, comment te parler, prénom, âge, situation, métier, croyance, signe) ; « Ravi de te connaître » ; les blocages et les soucis (Phil' devient triste, puis rassure) ; « Sans Phil'O / Avec Phil'O » ; la respiration d'une minute (la vraie séance, deux souffles) ; la courbe ; les sujets ; le paysage ; les notifications et la question du téléphone ; la flamme du jour 1 ; les objectifs ; la jauge de 1 à 10 avec la tête de Phil' ; Phil' qui écrit le plan ; les feuilles de « Ton plan est prêt ! » ; l'aperçu de l'écran verrouillé ; la signature au doigt ; le cadeau à ouvrir ; le rappel « deux jours avant la fin » ; Premium ; puis Phil' entre dans le jardin : « Bienvenue chez moi ».
- **Textes** : ceux du prototype. Gardés de l'app : la phrase du sondage sous la courbe (avec sa mention « sondage interne »), les textes et les conditions de « Dernière chance », les mentions légales et les liens. « J'écoute tes réponses » est écrit sans le « 15 » du prototype. Tout est accordé au féminin ou au masculin selon la réponse (« Ouvert·e » si « Peu importe »).
- **Premium à la fin** : les prix et la durée de l'essai viennent de RevenueCat. iPhone : l'offre annuelle avec son essai. Android : les deux formules sur la page, le bandeau « Offre de bienvenue » avec son compte à rebours, l'offre réduite, puis « Dernière chance », comme aujourd'hui. Pas de croix : on n'entre qu'après l'achat (règle actuelle de l'app), puis « Bienvenue dans Premium ! » et l'entrée chez Phil'.
- **Gardé tel quel** : la création du compte anonyme sur « Commencer », l'enregistrement des réponses et de la progression, les réglages de notifications, la demande d'autorisation du téléphone, le thème choisi, le genre, le prénom, le suivi (analytics, AppsFlyer), le raccourci des versions de test (appui long sur Phil' au paywall). L'ancien dessin reste dans le code, plus affiché.
- **Ce qui change dans la logique** : « Pas maintenant » (nouveau bouton du prototype) passe à la suite sans faire apparaître la question du téléphone ; la préparation du plan dure 5 secondes puis avance seule ; les objectifs sont les cinq du prototype, à cocher ; la série n'est plus mise à 1 par l'onboarding (c'est la première mission qui la lance, règle de l'étape 3) ; sur Android, le bouton retour du téléphone revient à l'étape d'avant quand c'est permis.
- **Images** : les quatre icônes de « Comment aimerais-tu te sentir ? » (`icones/reponse_paix`, `reponse_confiance`, `reponse_libre`, `reponse_energie`) ne sont pas livrées en fichiers : Code les a sorties telles quelles des dessins du prototype (`data.js`), sans rien redessiner. Les signes astrologiques utilisent les caractères du téléphone.
- **Corrigé au passage, pour toute l'app** : sur un téléphone plus large que la maquette (iPhone Pro Max par exemple), un écran affiché pendant un fondu restait à 390 points de large, avec une marge autour. `CapyCadre` prend maintenant toujours toute la place.
- **Premium avec le bandeau d'Android** : la feuille monte (Phil' plus petit, comme sur un écran court) pour que les deux formules restent visibles sans faire défiler.
- **Écran court** (375 × 667) : la question des notifications et la courbe se resserrent (Phil' plus petit, jamais déformé ; carte plus basse) ; les longues listes défilent sous le bouton.
- **Contrôlé** : les 38 captures `onb_*` et `paywall` comparées une à une sur simulateur en 390 × 844 (positions à 1 ou 2 points près), puis 375 × 667 et 430 × 932 : rien ne déborde. Joué avec de vrais touchers : de « Commencer » jusqu'à l'entrée dans l'app (clavier et prénom, choix multiples, retour depuis « rassure », respiration, jauge, signature, cadeau, raccourci de test), et la fin Android, vue sur simulateur iPhone (bandeau et compte à rebours, offre réduite, fermeture, « Dernière chance » 5 secondes après la fin du compte à rebours). Tests : 4 nouveaux ; 89 passent, le seul échec est l'ancien test d'exemple de FlutterFlow.
- **Différences connues avec le prototype** : pas d'écran « J'ai déjà un compte » (voir « Pour Antoine ») ; pas de bouton retour après l'accueil, la respiration, la question du téléphone et le plan (règle de l'app : on ne revient pas sur ce qui est déjà enregistré) ; Phil' qui écrit est plus grand que sur les captures `onb_31` et `onb_32` (voir « Pour Studio ») ; cinq réponses à « Comment as-tu entendu parler de Phil'O ? » (un seul store selon le téléphone).
- **Pas encore fait** : un vrai achat et « Restaurer » depuis l'onboarding, et l'onboarding sur un vrai téléphone (le Xiaomi n'était pas joignable).
- **À savoir** : les essais sur simulateur ont créé quelques comptes anonymes de test dans le vrai projet Firebase (voir « Pour Antoine »).

### 29 décembre 2026, Code, capybara, étape 8 : les réglages, les widgets et Premium (branche `capybara`)
- **Réglages** (`lib/components/capy/reglages.dart`, ouverts par la roue de l'accueil, ils montent du bas) : carte de la série (ouvre la série), « Passer à Premium » pour les non-abonnés, Mon profil, Notifications, Thèmes, Widgets, Pratique du jour, Donner mon avis, puis « Dans l'app » (Sons, Vibrations), Conditions générales, Politique de confidentialité et « Supprimer mon compte » (même suppression qu'avant, avec le rappel sur l'abonnement). Les outils de test restent cachés dans la vraie app.
- **Mon profil** : Phil', le prénom (enregistré tout seul), « Phil' te parle au » Féminin / Masculin / Les deux avec la phrase d'exemple, et trois compteurs : affirmations lues, minutes à respirer, pages écrites. Les minutes à respirer sont un nouveau compteur : il part de zéro aujourd'hui pour tout le monde.
- **Pratique du jour** : la page à quatre lignes du prototype (lire, respirer, écrire, un mot de Phil'). Chaque ligne emmène au bon endroit.
- **Notifications** : interrupteur, « Combien par jour », « Commence à » / « Se termine à » (grille des heures), aperçu, et « Ce que Phil' t'envoie ». Les réglages s'enregistrent comme avant. Une ligne jaune apparaît quand les notifications sont coupées dans le téléphone.
- **Widgets** : aperçu du widget avec Phil', « Changer d'affirmation », « Installer le widget » (ou « Ton widget est installé »), et ce que le widget affiche. La mission « widget » de l'accueil ouvre maintenant cette page. Le tutoriel ne s'ouvre plus tout seul : c'est le bouton qui l'ouvre, comme dans le prototype.
- **Tutoriel du widget** : iPhone (4 étapes) ou Android (3 étapes), le téléphone dessiné comme dans le prototype, Phil' saute de joie à la fin. Sur Android, « Ajouter le widget pour moi » reste proposé quand le téléphone le permet.
- **Avis** : la pop-up du capybara (« Est-ce que tu aimes Phil'O ? », Pas vraiment / Oui, j'adore / Plus tard, puis le merci ou le petit formulaire). Mêmes réponses enregistrées qu'avant.
- **Premium** (`lib/components/capy/premium.dart`) : l'écran « Débloque tout Phil'O » avec Phil' couronné, les quatre avantages et les offres ; « Bienvenue dans Premium ! » après l'achat ; « Ton essai gratuit est terminé » avec les trois compteurs. **Les prix, la durée de l'essai et l'économie affichée viennent de RevenueCat** (rien d'écrit en dur), l'achat et la restauration sont ceux d'avant. Près du bouton : le prix de l'offre choisie, l'essai s'il existe, « Renouvellement automatique, résiliable à tout moment. », et les liens CGU, Confidentialité, Restaurer.
- **Gardé tel quel** : toute la logique (achats, essai, offre de retour à prix réduit, écran bloquant après la fin d'un abonnement, réglages de notifications, source du widget, suppression de compte). Les anciens écrans restent dans le code, plus affichés.
- **Choix faits, à confirmer** : voir « Pour Antoine » (sources des notifications et du widget, 10 notifications au plus, phrase des cinq étoiles, « Dernière chance »).
- **Contrôlé** : les dix captures (`reglages`, `profil`, `pratique`, `notifs`, `widgets`, `tutow`, `avis`, `paywall`, `finessai`, `merciprem`) et le prototype lancé dans Chrome à côté de l'app, sur simulateur, en 390 × 844, puis petit écran 375 × 667 et grand 430 × 932 : rien ne déborde. Joué : les sept étapes du tutoriel, la grille des heures, le choix de l'offre, l'achat simulé jusqu'à « Bienvenue dans Premium ! », les deux fins de l'avis, la fin d'essai avec et sans sortie. Tests : 3 nouveaux (pratique du jour, mentions et liens de Premium, fin d'essai bloquante) ; 85 passent, le seul échec est l'ancien test d'exemple de FlutterFlow.
- **Pas encore fait** : ces écrans avec un vrai compte (prénom et compteurs réels, enregistrement des notifications, vrais prix du store), et sur un vrai téléphone.

### 29 décembre 2026, Code, capybara, étape 7 : le carnet (branche `capybara`)
- **Plus d'ourson dans le carnet** : l'emblème doré de la couverture, le relief du sceau de cire et les huit timbres (calme, confiance, amour, dev, carrière, foi, général, sarcasme) sont ceux du capybara (`assets/images/capy/embleme.webp`, `timbre_*.webp`). Les noms des timbres ne changent pas : les pages déjà écrites gardent leurs timbres, leurs photos et leurs décorations, rien n'est réécrit. Le changement se fait à un seul endroit (`CarnetCatalog._capybara`, `lib/carnet/carnet_theme.dart`) ; les anciennes images restent dans `assets/images/carnet/`.
- **Couverture** : la dorure est centrée sous le titre, le haut à 216, aux tailles du prototype (Phil' 62 × 53, eucalyptus 24 × 84, cosmos 36 × 82, lune 52 × 54, ginkgo 42 × 66), aussi dans « Ma couverture » (à moitié taille dans les cases).
- **Alignés sur le prototype** :
  - Sommaire : la pilule « Mes pages » remplace le bouton rond à quatre carrés, et n'apparaît que s'il y a des pages.
  - Le mot de Phil' : un timbre différent par leçon (calme, amour, dev, général).
  - « C'est arrivé. » : le bouton dit « Bravo à moi », des feuilles tombent, et le carnet reste ouvert sur la page (avant, il se refermait).
  - Page lue : une fois le rêve arrivé, l'outil devient « Arrivé ! » et propose de retirer le sceau (« La page redeviendra un rêve en cours. », Retirer / Laisser). L'appui long sur le sceau marche toujours.
  - « Mes pages » vide : Phil' qui écrit (`p_ecrit`) et « Rien ici pour l'instant. ».
  - Petits mots en haut de l'écran : « Page gardée », « 1 sur 3, continue ! » (si la mission d'écriture est du jour et pas finie), « Marque-page posé / retiré », « Cette image ne s'ouvre pas ».
  - Les questions (« Supprimer cette page ? », « Retirer le sceau ? », « Garder cette page ? ») passent par la pop-up du capybara, avec les textes du prototype.
  - Boutons : ronds blancs en relief à trait épais (retour, coche), boutons pleins et pilules en relief.
- **Gardé** : toute la logique (pages, brouillon, photos, pochette, timbres gagnés toutes les 3 pages et à chaque rêve arrivé, missions, widget), les textes réels des leçons, le champ Prénom et la coche de « Ma couverture », le numéro en bas des pages. Les mesures restent celles de `manifester/FICHE.md` (la fiche du capybara dit que les anciennes mesures restent valables) : voir « Pour Studio ».
- **Police** : les textes Rubik du carnet et de l'ancien accueil utilisent maintenant la police embarquée dans l'app (plus de téléchargement au premier lancement).
- **Corrigé au passage** : la même erreur qu'à l'étape 6 (visible seulement en développement), ici quand on quittait le carnet sans avoir tourné de page.
- **Contrôlé** : le prototype lancé dans Chrome (390 × 844) et les captures `carnet_*.webp` à côté de l'app pour la couverture, « Ma couverture », le sommaire, le mot de Phil', une page lue, « C'est arrivé. » et « Mes pages ». Joué sur simulateur : ouvrir le carnet, « Mes pages », « C'est arrivé » (sceau, feuilles, « Bravo à moi »), « Arrivé ! », marque-page, supprimer. Petit écran 375 × 667 et grand 430 × 932 : rien ne déborde. Tests : 16 pour le carnet (un nouveau : emblème, sceau et timbres du capybara), tous passent.
- **Pas encore fait** : écrire une page complète avec le clavier, la pochette et une photo sur un vrai téléphone ; le carnet avec un vrai compte.

### 29 décembre 2026, Code, capybara, étape 6 : la respiration (branche `capybara`)
- **Le choix** (`lib/components/capy/respirer.dart`, d'après `prototype/respirer.js`) : Phil' en capybara dans chacun des cinq décors. Se calmer : dans l'eau chaude, serviette sur la tête. S'endormir : au lit, bonnet de nuit, les « z » montent. Apaiser l'anxiété : dans sa barque, la mer s'agite puis se calme (nuage, pluie, soleil, arc-en-ciel, Phil' triste puis apaisé puis joyeux). S'énergiser : il saute sur son trampoline, bandeau sur la tête, les rayons tournent. Se réveiller : il bâille, se réveille, le réveil sonne, les rideaux bougent, la tasse fume. « Commencer », la durée (1, 3, 5 min), les cinq têtes en bas, le nom de la technique, la barre de navigation.
  - On change d'exercice en glissant ou en touchant une tête : les plans du décor glissent à des vitesses différentes (750 ms), les têtes glissent dans la rangée.
  - Une caresse sur Phil' : il réagit, trois cœurs montent, son et vibration.
- **La séance** : la tête de Phil' de face (`PhilTeteFace`) dans le cercle, avec l'accessoire de l'exercice (serviette, bonnet de nuit, feuille, bandeau, lunettes jaunes). Décompte 3, 2, 1, puis le cercle se remplit à l'inspiration et se vide à l'expiration ; la tête inspire, retient et souffle en suivant le cercle (les animations `inspire`, `bloque`, `expire`, `bas` sont posées à la main, comme le demande la fiche). Le mot (« Inspire », « Inspire encore », « Retiens », « Expire », « Pause »), les secondes, « Encore N respirations ». Pause (la tête pâlit, « En pause »), et la croix demande « Arrêter maintenant ? ». Un appel ou la mise en veille met en pause. L'écran reste allumé.
- **Après la séance** : « Bravo ! », Phil' saute de joie dans le jardin avec ses vêtements, les feuilles tombent, « 3 minutes rien que pour toi », « 18 respirations, se calmer », puis « Comment te sens-tu ? » (Apaisé·e, Un peu mieux, Encore tendu·e, accordés au genre). « Terminer » attend une réponse. « Encore tendu·e » : Phil' propose « On recommence ? », une minute de soupir.
- **Gardé** : les cinq rythmes, les durées, le choix retenu d'une fois sur l'autre, les sons d'air et les vibrations de chaque phase déjà réglés (`RespFeedback`), les statistiques, la mission « Respiration ». Les sons et vibrations suivent maintenant les réglages « Sons » et « Vibrations » de l'app. Les décors sont les images déjà livrées (`assets/images/respirer_v2/scenes/`, identiques à celles du prototype). Les anciens écrans à l'ourson (`lib/respiration/`) restent dans le projet, sans usage.
- **La mission est annoncée à la maison** : comme dans le prototype, « Terminer » ramène à la maison, et c'est là que « Mission accomplie » s'affiche (avant, elle passait par-dessus l'écran de fin).
- **Contrôlé** : cette fois, le prototype lui-même a été lancé dans Chrome (390 × 844) et photographié à côté de l'app : les cinq décors, la séance et l'écran de fin sont aux mêmes places. Joué sur simulateur : toucher une tête, glisser, changer la durée, caresse, « Commencer », décompte, pause, « Arrêter maintenant ? », fin de séance, les trois réponses, « On recommence ? ». Écran court 375 × 667 et grand 430 × 932 : rien ne déborde. 5 tests automatiques de plus (`test/respirer_capy_test.dart`).
- **Corrigé au passage** : une erreur (visible seulement en développement) quand un écran se fermait sans avoir lancé de feuilles ni de cœurs (`CapyEffets`).
- **Différences avec le prototype** :
  - Apaiser l'anxiété : sur un téléphone, la barre d'état réduit la hauteur utile et le décor remonte ; le nuage passerait sur la phrase. Il est donc réduit et descendu (la règle « écran court » du prototype) dès que l'écran est moins haut que la maquette. Les vagues sont prolongées à droite : celles du prototype s'arrêtent avant le bord en fin de boucle.
  - Séance sur un écran court : le sol descend un peu pour que les secondes restent lisibles (dans le prototype, elles passent sur le bord clair du sol).
  - L'écran de fin n'a plus les boutons « Écrire dans mon carnet » et « Recommencer » (absents du prototype), ni les deux boutons son et vibration pendant la séance : voir « Pour Antoine ».
- **Pas encore fait** : vu dans l'écran d'essai (sans compte), pas encore sur un vrai téléphone : vibrations et sons d'air à sentir téléphone en main.

### 29 décembre 2026, Code, capybara, étape 5 : la boutique (branche `capybara`)
- **L'étal** (`lib/components/capy/boutique.dart`, d'après `prototype/boutique.js`) : il s'ouvre en fondu depuis l'onglet Boutique ou la pastille des pièces. Deux onglets en bas, Vêtements (Marcelle) et Maison (Gus). Les marchands sont ceux de `marchands.riv` : ils disent bonjour, parlent dans leur bulle, répondent quand on les touche, avec leur voix. Ligne jaune « Passe à Phil'O Premium » sans abonnement (elle ouvre l'offre actuelle, prix de RevenueCat).
  - Vêtements : « Tenues complètes » (5), puis Sur la tête, Lunettes, Pulls, Autour du cou, Dans le dos, du moins cher au plus cher. Sous chaque carte : le prix, « À toi » ou « Porté ».
  - Maison : « Où vit Phil' » (les 8 lieux, avec une petite vue de chacun), puis les meubles de la cabane par rayon. « Il est ici », « À toi », « Installé ».
- **L'essayage d'un vêtement** : Phil' sur son podium l'essaie tout seul (geste, son), on le touche pour le voir bouger. « Acheter 200 », puis « Mettre » ou « Retirer », « Continuer mes achats » ou « Voir chez lui ». Une tenue complète coûte 15 % de moins, et seulement ce qui n'est pas déjà acheté. À l'achat : feuilles, son, vibration, saut de joie, le compteur de pièces descend.
- **L'essayage d'un meuble** : dans la cabane, avec Phil'. Six pastilles de couleur (le meuble sursaute à chaque changement), « Acheter 110 », « Installer chez Phil' », « Déjà chez Phil' ». Après l'achat, retour à l'accueil : le meuble tombe en place avec son bruit.
- **La fiche d'un lieu** (feuille du bas) : le lieu avec Phil' dedans, « Emménager pour 150 », « Emménager ici », « Phil' vit ici ». Après l'achat, l'accueil s'ouvre dans le nouveau lieu, Phil' dit « Oh, c'est pour moi ? ».
- **Pas assez de pièces** : le bouton se secoue, son de refus, « Il te manque N pièces ».
- **Les prix au même endroit** : `lib/backend/phil_prix.dart` (vêtements, remise des tenues, lieux, meubles, jour de repos). Ce sont ceux proposés par Studio ; pour en changer un, c'est là et nulle part ailleurs.
- **Rien de perdu** : mêmes pièces et mêmes achats qu'avant, au même endroit (téléphone et `users.shop` dans Firestore), la dépense et l'achat dans la même écriture. Un vêtement acheté avec l'ourson s'affiche « À toi » sur son équivalent capybara, et n'est pas repayé dans une tenue. Les lieux achetés sont rangés avec les achats (« lieu:plage »), le lieu où vit Phil' dans un nouveau champ `shop.lieu`. Aucune règle Firebase à changer, rien à déployer. L'ancienne boutique (`lib/boutique/boutique_page.dart`) reste dans le projet, sans usage.
- **L'accueil suit le lieu acheté** : avant, le lieu ne changeait que par l'appui long de la version de test (qui marche toujours, sans rien acheter).
- **Contrôlé** : superposé aux captures `boutique_vetements`, `boutique_maison`, `boutique_essayage`, `boutique_meuble`, `boutique_lieu` : mêmes positions, mêmes tailles (1 point d'écart au plus). Joué sur simulateur : achat d'une tenue (420 → 220), « Voir chez lui » ; achat d'un meuble avec changement de couleur (420 → 310), retour à l'accueil ; achat du jardin (420 → 270), accueil dans le jardin ; pas assez de pièces. Écran court 375 × 667 et grand 430 × 932 : rien ne déborde. 6 tests automatiques de plus (`test/boutique_capy_test.dart`).
- **Différences avec le prototype** :
  - Les marchands ont l'air content. Dans le prototype, ils ont la larme à l'œil après leur bonjour : voir « Pour Studio ».
  - Sur un téléphone, la zone de la barre d'état et celle du bas réduisent la hauteur utile : Phil' est un peu plus petit à l'essayage que sur la capture (même règle que le prototype sur un écran moins haut).
- **Pas encore fait** : vu seulement dans l'écran d'essai (fausses données), pas encore avec un vrai compte ni sur un vrai téléphone. La chute du meuble sur l'accueil n'a pas pu être photographiée (trop rapide pour les captures du simulateur).

### 29 décembre 2026, Code, capybara, étape 4 : les affirmations, les catégories et les thèmes (branche `capybara`)
- **Les affirmations** (`lib/components/capy/affirmations.dart`, d'après `prototype/affirmations.js`) : le paysage du thème en plein écran, Phil' assis de face en bas (calme la nuit, triste quand les favoris sont vides, avec ses vêtements) ; il **nage** dans les thèmes Mer et Lac. En haut : Catégories, « Pour toi / Favoris » (pastille blanche qui glisse), Thèmes. La catégorie dans une pastille, le texte dont la taille suit la longueur (34, 31, 27,5 ou 24) et coupé en lignes équilibrées, le cœur.
  - Gestes : glisser vers le haut ou le bas (le texte et les plans du paysage suivent le doigt, la liste tourne en boucle), toucher le cœur ou toucher deux fois l'écran pour aimer (Phil' saute, des cœurs s'envolent), caresser Phil'.
  - Ouvert depuis une mission de l'accueil (aimer, lire, relire ses favoris) : l'avancement « 2/5 » s'affiche en bas à droite.
  - À la première visite, la bulle « Glisse vers le haut pour la suivante ».
- **Les catégories** (`categories.dart`) : elles montent du bas, par-dessus les affirmations. Cartes aux images du capybara, « Mes favoris » en deuxième, coche, couronne et ligne jaune « Débloque toutes les catégories » sans Premium (la carte se secoue puis ouvre l'offre), « Garde au moins une catégorie », bouton « C'est bon ».
- **Les thèmes** (`themes.dart`) : Auto / Jour / Nuit, les 8 lieux (coupés en biais jour et nuit en Auto), « Gratuit » ou couronne, aperçu plein écran d'un lieu Premium avec « Débloquer ce thème ».
- **Gardé** : les mêmes affirmations de Firestore, les mêmes favoris, les mêmes catégories choisies (`users.selectedCategories`), le même thème (`users.currentheme`, `thememode`), les mêmes missions et compteurs, la même offre Premium (prix de RevenueCat). Les anciens écrans (`lecture_feed.dart`, `ThemesPage`, `category_widget.dart`) restent dans le projet, sans usage.
- **Paysages** : mêmes images qu'avant (identiques à celles du prototype, vérifié). En version capybara : ancrés en bas, le ciel monte sous la barre d'état, les étoiles et les reflets scintillent, et le **petit ourson des paysages n'est plus dessiné**.
- **Contrôlé** : superposé aux captures `affirmations_jour`, `affirmations_mer`, `affirmations_nuit`, `favoris_vide`, `categories`, `themes` : mêmes positions, mêmes coupures de lignes (1 point d'écart au plus). Joué sur simulateur dans l'écran d'essai : glisser, aimer, passer à Favoris, cocher et décocher une catégorie, carte verrouillée, modes Auto / Jour / Nuit, aperçu d'un thème. Écran court 375 × 667 et grand 430 × 932 : rien ne déborde. 4 tests automatiques de plus (`test/affirmations_test.dart`).
- **Différences avec le prototype** :
  - La mission « Choisir une catégorie » compte à la fermeture de l'écran (si le choix a changé, ou si l'écran vient de la mission), pour que « Mission accomplie » ne s'ouvre pas par-dessus les catégories.
  - La couronne d'une carte verrouillée est centrée dans sa case blanche (dans le prototype elle en dépasse, ce qui semble involontaire).
  - Le bouton Réglages n'est plus en haut des affirmations (absent du prototype) : il reste sur l'accueil.
- **Pas encore fait** : ces écrans n'ont été vus que dans l'écran d'essai (fausses données). Dans la vraie app, avec un compte et Firestore, ils sont branchés mais **pas encore regardés** : le simulateur n'a pas de compte, et le Xiaomi n'était pas joignable. À vérifier à la première installation sur un vrai téléphone.

### 29 décembre 2026, Code, capybara, étape 3 : la série (branche `capybara`)
- **Le moteur** (`lib/backend/phil_serie.dart`, d'après `avanceSerie` du prototype) :
  - Un jour compte dès la **première mission accomplie** (avant : dès l'ouverture de l'app). La série avance au moment où la mission est faite, même si l'app est fermée avant la fête, et **sans réseau** (gardée sur le téléphone, envoyée à Firestore ensuite).
  - **Jours de repos** : 1 au départ, 2 au plus, 60 pièces. Un jour raté en prend un tout seul, à l'ouverture de l'app ou à la mission suivante. S'il n'y en a pas assez, la série repart de zéro et le record reste.
  - **Rien de perdu** : la série, le record et le dernier jour restent dans les mêmes champs de Firestore (`currentstreak`, `beststreak`, `lastCheckinDate`), les jours dans `checkins` (un jour de repos y porte `rest: true`). Trois champs s'ajoutent au compte : `streakRestBought`, `streakRestUsed`, `streakMilestones`. Aucune règle Firebase à changer, rien à déployer.
  - Téléphone et Firestore réunis comme les pièces : la série du côté le plus récent, le plus grand record, tous les paliers et tous les jours.
- **La fête du jour** (`serie.dart`, après « Mission accomplie » de la première mission) : fond orange et rayons, la flamme Rive grise s'allume à 0,65 s, l'ancien nombre s'en va et le nouveau arrive avec un rebond, « jours avec Phil' », la semaine où la flamme du jour se pose à 1,85 s, puis « Continuer » ou « Voir mon cadeau ». La pastille du haut garde l'ancien nombre jusqu'à la fin de la fête.
- **Le cadeau d'un palier** (3, 7, 14, 30, 60, 100 jours, lus dans `phil_app.json`) : « 1 semaine ensemble ! », le paquet Rive s'ouvre (seul après 1,7 s, ou au toucher), Phil' essaie son vêtement, saute de joie, « Lunettes jaunes, et 50 pièces », « Le lui mettre ». Le vêtement et les pièces sont acquis dès « Voir mon cadeau », même si l'app est fermée ensuite.
- **L'écran « Ta série »** (toucher la pastille de la flamme) : flamme, nombre de jours, phrase du jour, semaine, record, jours de repos, « Tes cadeaux » avec leur barre, calendrier du mois (mois précédent et suivant, jours faits en orange, jours de repos en bleu). Feuille « Les jours de repos » : « En ajouter un, 60 », ou « Tu en as deux, parfait ». Pas assez de pièces : le bouton se secoue, son de refus, « Il te manque N pièces » (`capyManque`, qui servira à la boutique).
- **Vêtements offerts** : rangés avec ceux de la boutique (`PhilShop`, « emplacement:article »). Phil' les porte sur l'accueil ; ils apparaîtront dans la boutique à l'étape 5.
- **Corrigé au passage** :
  - Une erreur à la toute première mission (calcul des jours de la pop-up d'avis, `feedback_prompt.dart`), présente avant le capybara.
  - Une erreur à la fermeture d'un écran qui montre le cadeau ou la flamme (composant `Phil`).
  - Hauteur de ligne des textes sans réglage : celle de la police (1,185), comme le prototype, et non celle de Material.
- **Contrôlé** : superposé aux captures `serie`, `serie_fete`, `serie_palier` : mêmes positions, mêmes tailles, mêmes textes (1 point d'écart au plus). Joué sur simulateur : mission → pièces → fête 6 → 7 → cadeau → Phil' porte ses lunettes sur l'accueil, pastille à 7 ; sans palier (4 → 5) ; achat d'un jour de repos (1 → 2) ; pas assez de pièces ; mois précédent. Écran court 375 × 667 et grand 430 × 932 : rien ne déborde. Accueil et « Mission accomplie » revérifiés sur leurs captures. 9 tests automatiques de plus (`test/serie_test.dart`) : avance, jour raté, remise à zéro, utilisateur actuel repris, compte neuf, réunion téléphone et Firestore.
- **Différences avec le prototype** :
  - Une série cassée affiche 0 tout de suite (le prototype garde l'ancien nombre jusqu'à la mission suivante, puis passe de 6 à 1 pendant la fête).
  - Les cadeaux se rattrapent : voir « Pour Antoine ».
  - Le calendrier montre aussi les jours d'avant la mise à jour (les jours où l'app a été ouverte).
- **Pas encore fait** : l'essai sur un vrai téléphone. L'ancien Profil affiche encore l'ancienne semaine (il sera refait à l'étape des réglages). L'onboarding actuel montre encore « jour 1 » alors que la série commence maintenant à la première mission (étape de l'onboarding).

### 29 décembre 2026, Code, capybara, étape 2 : l'accueil, les missions, les lieux et le coffre (branche `capybara`)
- **Le kit commun** (`lib/components/capy/`), repris de `style.css` et `core.js`, servira à tous les écrans :
  - `capy_ui.dart` : couleurs, boutons en relief qui s'enfoncent en 80 ms, bouton rond, ligne blanche, tuile inclinée, bulle, feuille du bas (420 ms, sortie 240 ms), pop-up à rebond, message du haut, entrées `pop` / `monte`, entrées d'écran.
  - `CapyCadre` : chaque écran est dessiné dans un cadre de 390 points de large, agrandi ou réduit à la largeur du téléphone, comme le prototype. Les marges de l'appareil s'ajoutent en haut et en bas. Écran court : `utile < 760`, comme `H<760`.
  - `capy_sons.dart` : `PhilSons.joue(nom, volume, vitesse)`, `vib([motif])`, `tap()`. Réglages Sons et Vibrations gardés sur le téléphone (l'écran des réglages les branchera). `PhilHaptics.motif` traduit les motifs `vib([18,40,18,40,60])`.
  - `capy_effets.dart` : feuilles qui tombent, cœurs, rayons, compteur, pastilles du haut, et les pièces qui volent une à une vers la pastille, qui rebondit et compte.
  - `capy_donnees.dart` : lit `phil_app.json` et `phil_decor_vivant.json` (rien de recopié), accords `{prêt|prête}`.
- **Police** : la Rubik variable du prototype (extraite de `data.js`) est embarquée (`assets/fonts/Rubik-VF.ttf`, famille `RubikCapy`). Les textes ont exactement la largeur des captures, et s'affichent sans réseau. Avant, Rubik était téléchargée au premier lancement.
- **L'accueil** (`maison.dart`, remplace `DailyGoalsHome` dans la page principale ; l'ancien reste dans le projet) :
  - Phil' à 189 × 231, pieds à y = 416 ; humeur selon les missions ; il dit bonjour après 0,7 s, suit le doigt des yeux, se laisse caresser (cœurs, « surpris » une fois sur cinq), fait un geste toutes les 8 à 15 s et se tourne parfois de trois quarts.
  - Bloc « Humeur de Phil' » (jauge à 8, 32, 56, 80, 100 %), feuille des cinq humeurs, « Encore N missions aujourd'hui », lignes des missions (faites en bas, à 72 %), bouton plus.
  - « S'occuper de Phil' » : goûter, danser (feuilles), sieste (`PhilCouche` sur son coussin, 6 s), balade (il sort à droite et revient par la gauche, 9 s), « Respirer un moment », « Écrire dans le carnet ».
  - **Les huit lieux** : cabane (avec les meubles de la boutique et la flamme du poêle), jardin, salon, plage, lac, bain (serviette sur la tête, le bord du bain devant lui), forêt (pluie), camp. Couleurs de `phil_app.json` (un test vérifie qu'elles sont identiques). Morceaux animés de `phil_decor_vivant.json`.
  - **La nuit** (22 h à 6 h) : `PhilLit`, les trois « z », « Phil' se repose », barre de navigation bleu nuit. Le toucher : il ouvre un œil, bâille, se rendort après 4,2 s.
  - Première visite : les trois bulles, une seule fois (gardé sur le téléphone).
  - Écran court : la scène remonte de 74 points et Phil' passe à 68 %.
- **Barre du haut et barre de navigation** (`home_chrome_v2.dart`, redessinées sur place) : icônes `capy/icones`, pastilles de 40, onglet actif à 22 % de blanc, point rouge de la boutique, son `onglet`.
- **« Mission accomplie ! »** (`mission_faite.dart`) : plein écran dans le jardin, saut de joie, « +N » qui compte, jauge qui monte et visage qui change, « Continuer », puis les pièces volent vers la pastille. Remplace l'ancienne pop-up partout (`recordMission`). Plusieurs missions accomplies d'un coup : un écran chacune.
- **Le coffre** : les quatre missions faites, « Journée complète ! », le cadeau Rive à toucher, +25, « Merci Phil' ! ». Une fois par jour (`PhilCoins.earnBonus`), même si l'app est fermée avant la fin.
- **Pièces** : le moteur ne change pas. Les pièces d'une mission sont gagnées tout de suite, mais la pastille les montre quand elles arrivent en volant (`PhilCoins.shown`, `release`).
- **Libellés des missions** : ceux de `phil_app.json` (« Aimer 5 affirmations », « Lire un mot de Phil' », « Écrire un rêve complet »…).
- **Vêtements déjà achetés** : `capy_tenue.dart` donne à chacun son équivalent capybara (voir « Pour Antoine » pour la salopette et le ciré).
- **Contrôlé** : sur simulateur avec `lib/dev/capy_apercu.dart`, superposé aux captures `maison_cabane`, `maison_nuit`, `maison_bain`, `maison_soins`, `mission_accomplie`, `coffre_1`, `coffre_2` : mêmes positions, mêmes tailles, mêmes textes au point près. Comparés aussi : `maison_foret`, `maison_camp`, `maison_jardin`. Vus : salon, plage, lac, les trois bulles, sieste, balade, danse, l'enchaînement mission → coffre → pièces (420 → 450). Écran court 375 × 667 et grand 430 × 932 : rien ne déborde. 9 tests automatiques (`test/capy_test.dart`). `flutter analyze` : rien de nouveau.
- **Différences avec le prototype** :
  - Jardin, salon, bain, nuit : une bande de couleur unie sous la barre d'état (voir « Pour Studio »).
  - Les bulles n'équilibrent pas leurs lignes comme le navigateur (`text-wrap: balance`) : la coupe peut tomber un mot plus loin.
  - La série ne s'anime pas encore après la première mission du jour, et toucher la pastille de la série ne fait rien : c'est l'étape suivante.
  - Lieux et vêtements du capybara ne s'achètent pas encore : c'est l'étape de la boutique. En version de test, un appui long sur les réglages passe au lieu suivant.
  - « Réduire les animations » : gestes spontanés, feuilles, cœurs, pluie, décors animés et vol des pièces coupés ; il reste les visages et les fondus. Phil' garde sa respiration.
- **Pas encore fait** : l'essai sur un vrai téléphone (le Xiaomi n'était pas joignable).

### 29 décembre 2026, Code, capybara, étape 1 : le composant Phil' (branche `capybara`)
- **Fait** : `lib/components/capy/phil.dart`. Un widget `Phil` et son `PhilController`, calqués sur la classe `Phil` de `core.js` : humeur, gestes, vêtements (rang lu dans l'ordre de `TENUES`), regard, bouche qui parle (45 ms par lettre, 1,2 s au plus), valeurs gardées en mémoire et rejouées sur l'autre profil.
- **De face par défaut, de trois quarts quand il agit** : sans planche imposée, il montre `PhilFace` ; pour `ecrit` et `marche` il se tourne tout seul vers `Phil`, puis revient de face. Le demi-tour suit la fiche : aplati à 72 % en 95 ms, change de planche, dépasse à 104,5 % puis se pose en 210 ms, autour de ses pieds. Les deux planches restent chargées, la cachée en pause (préparée 0,9 s après l'arrivée).
- **Proportions** : la planche est toujours contenue en entier et centrée dans la boîte donnée, jamais étirée.
- **Autres planches** par le même widget : `PhilTeteFace` (figée, animations posées à la main pour la séance), `PhilCouche`, `PhilNage`, `PhilLit`, `Marcelle`, `Gus`, `Flamme`, `Cadeau`.
- **Chargement** : les trois fichiers sont lus une fois au démarrage (`PhilFichiers.charge` dans `main.dart`), depuis l'app, donc sans réseau.
- **Contrôlé** : sur simulateur, dans l'écran d'essai (bouton « Phil' ») : de face, marche et écrit de trois quarts, tête posée à un instant d'`inspire` avec la serviette. 4 tests automatiques (`test/capy_test.dart`) : rangs des humeurs et des vêtements identiques à `phil_app.json`, chaque article de la boutique existe dans le fichier Rive.
- **Pas encore fait** : « Réduire les animations » (visages et fondus seulement) sera réglé écran par écran. Essai sur un vrai téléphone : toujours en attente.

### 29 décembre 2026, Code, capybara, essai des trois fichiers Rive dans Flutter (branche `capybara`)
- **Installé** : le dossier `phil_app_complete.zip` (journal fusionné, rien d'écrasé), nouvelle branche `capybara` partie de `ecrans-v2`. Dossiers d'images déclarés.
- **Paquet** : `rive` 0.15.0 (moteur C++ `rive_native` 0.2.0, le même que le lecteur officiel). Android : rien à régler. iOS : le projet lie ses pods en statique, il a fallu ajouter les bibliothèques de Rive à l'édition de liens dans `ios/Podfile` (sinon « Undefined symbol »).
- **Écran d'essai** : `lib/dev/rive_essai.dart` (`flutter run -t lib/dev/rive_essai.dart`). Les 11 planches, toutes leurs entrées en boutons, Phil' qui se tourne, × 4 et × 8 pour la fluidité, compteur d'images par seconde, les deux moteurs de rendu.
- **Comparé au lecteur officiel** (celui du prototype, `rive.js`), sur simulateur iPhone : 346 images calculées pas à pas des deux côtés (chaque humeur, chaque geste, chaque vêtement, regard, parole, tête de la séance à chaque seconde d'inspire et d'expire, couché, nage, lit, Marcelle, Gus, flamme, cadeau, de face et de trois quarts ; par animation seule, puis par la machine à états). **Aucune différence** : écart moyen de 0,2 sur 255 (le pire cas : 0,8, du lissage des bords). Aucun nom d'animation ni d'entrée manquant. Scripts et liste des cas : `docs/phil/app/essai_rive/` (`cas.py`, `reference.py`, `compare.py`).
- **À savoir pour la suite** : poser une animation à la main (`animation.time`, `apply`) demande ensuite `artboard.advance(0)` **puis** `artboard.updatePass()`, sinon rien ne bouge à l'écran. Utile pour la tête de la séance.
- **Pas encore fait** : l'essai sur le vrai téléphone Android (fluidité à 60 images par seconde, rendu). La version d'essai est prête, le débogage sans fil du Xiaomi était éteint. L'iPhone : pas encore.

### 28 décembre 2026, Studio, toute l'app avec le capybara
- **Demande d'Antoine** : refaire l'app de A à Z avec sa nouvelle mascotte, toutes les animations dans Rive, tous les écrans.
- **Retours d'Antoine intégrés** : Phil' de face par défaut et plus seulement de trois quarts, plus petit sur l'accueil, trait plus fin, bras courts, sur deux pattes sauf sieste, repos dehors et nage.
- **Livré** : une fiche, l'app jouable, 3 fichiers Rive avec leurs sources, 100 captures, 2 vidéos, les images, les sons, `phil_app.json`.
- **Contrôlé** : parcours complet rejoué par un robot dans un navigateur (39 étapes d'onboarding, missions, coffre, 7 jours de série, jour raté, achats, carnet, séance, fin d'essai) sur trois tailles d’écran (375 × 667, 390 × 844, 412 × 915), sans erreur.
- **Non contrôlé** : rien n'a tourné dans Flutter ni sur un téléphone. Sons et vibrations jamais ressentis.
- **À valider par Antoine** : tout le rendu, les prix, les cadeaux, les jours de repos.
- **Attendu de Code** : la demande H, avec un compte rendu ici après chaque étape.

### 27 décembre 2026, Code, respiration v2, étape 6 : la fin (branche `ecrans-v2`)
- **Écran « Bravo ! Tu te sens mieux ? »** : la scène de l'exercice, calme (tempête finie, Phil' réveillé), le compteur de pièces en haut à droite, la bulle et trois réponses : « Oui, bien mieux », « Un petit peu », « Pas encore ». Phil' rit et saute deux fois en arrivant (moins haut pour « S'endormir »).
- **Après la réponse** : Phil' ferme les yeux et sourit. Bulle « Garde cette sensation avec toi aujourd'hui. » (ou, pour « Pas encore » : « C'est normal. On peut recommencer, ou juste souffler. »). Boutons « Écrire dans mon carnet » (ouvre une page « Aujourd'hui » du carnet Je manifeste), « Encore une fois » (relance la même séance), « Terminer » en jaune.
- **La réponse n'est pas enregistrée** (pas de suivi d'humeur, règle du journal).
- **Mission et pièces** : comme avant, la mission « Respirer » est validée à la fin de la séance (les pièces arrivent par la pop-up actuelle, non modifiée). L'onglet Respirer et la mission ouvrent tous les deux ce nouvel écran.
- **Contrôlé** sur simulateur, superposé aux captures : 12 (6,4 sur 255, Phil' pris à un autre moment du saut), 13 (3,5). 18 tests automatiques (carnet et respiration).
- **Manque** : le vol des pièces vers le compteur (captures 12 et 13 : 120 → 140) est décrit dans `vie/FICHE.md`, jamais reçu. Le compteur ne bouge donc pas sur cet écran.

### 27 décembre 2026, Code, respiration v2, étape 5 : les vibrations et les sons (branche `ecrans-v2`)
- **Vibrations, pour inspirer ET pour expirer** (l'expiration n'est plus silencieuse) : un motif calculé au début de chaque phase et envoyé d'un coup par le canal existant `philo/breath_haptics` (rien de changé côté natif).
  - Inspire, Inspire encore : impulsions de plus en plus longues (8 → 42 ms), fortes (0,25 → 0,85) et rapprochées (210 → 45 ms).
  - Retiens, Pause : deux petits chocs (0,25), à 0 et 0,1 s.
  - Expire : une vague qui s'éloigne sur 80 % de la phase, longue et forte au début (78 ms, 0,65), courte, faible et espacée à la fin (8 ms, 0,10), plus douce (netteté 0,1).
  - Sans contrôle d'intensité : petit, moyen puis fort choc pour inspirer, l'inverse pour expirer.
  - Pause, croix, appel, arrière-plan : tout s'arrête. À la reprise, le motif repart du bon endroit de la phase.
- **Tous les réglages au même endroit** : `lib/respiration/respiration_haptics.dart` (`RespHapticTuning`) pour les vibrations, `RespSoundTuning` dans `respiration_feedback.dart` pour les sons. À régler avec Antoine, téléphone en main.
- **Sons** : le bruit d'air livré (`air_inspire`, `air_expire`), étiré ou coupé à la durée de la phase (vitesse de 0,5 à 2), fondu de 200 ms, volume bas (0,35). Il respecte le mode silencieux de l'iPhone et ne coupe pas la musique. Pas de bruit pendant Retiens et Pause. Interrupteurs Sons et Vibrations dans la pause.
- **Contrôlé** : 4 tests automatiques (nouveau : l'inspiration monte, l'expiration descend, la reprise au milieu). **Pas encore ressenti sur un téléphone.**
- **Manque** : les sons de la fiche, point 6 (`toucher`, `onglet`, `decompte`, `respire_inspire`, `respire_retiens`, `respire_expire`, `respire_fin`, `piece_1` à `piece_4`, `pieces_fin`) ne sont pas dans le dossier : ils devaient venir avec `phil_ecrans_3.zip`, jamais reçu. Voir « Pour Studio ».

### 27 décembre 2026, Code, respiration v2, étape 4 : la séance (branche `ecrans-v2`)
- **Entrée** : les calques de la scène avancent, grossissent et disparaissent en 450 ms, pendant que la tête grandit de 0,5 à 1. Puis 3, 2, 1 et « Installe-toi, et suis-moi… ».
- **Soufflet** : le texte est remplacé par « Respire vite et fort. Arrête-toi si la tête tourne. » (avertissement gardé).
- **Pendant la séance, seulement la tête, le cercle et le mot** : fond et sol de l'exercice, « Encore N respirations » (accordé au singulier), disque, cercle qui se remplit depuis le haut, mot et secondes. Rien d'autre (pas d'affirmation, pas de pièces). Pour « Se réveiller », le soleil se lève derrière le sol au fil de la séance.
- **La tête** : images `tete/`, taille et hauteur selon le remplissage, joues qui gonflent, visage par phase (Inspire : grands yeux puis clos ; Retiens : serrés, tremble à peine ; Expire : serrés puis baissés, sourire à la fin, trois bouffées blanches ; Pause : clos et sourire). Elle est découpée au bord du cercle : elle ne peut jamais en dépasser, accessoire compris.
- **Pause** (bouton, appel, arrière-plan) : tout s'arrête, carte « On fait une pause » avec Sons et Vibrations, « Reprendre » repart au bon endroit de la phase. **La croix** arrête tout de suite et revient au choix, sans valider la mission.
- **L'écran reste allumé** pendant la séance (paquet `wakelock_plus`, ajouté).
- **Contrôlé** sur simulateur, superposé aux captures : 08 (2,2 sur 255), 09 (4,9), 10 (3,4), 11 (2,3), 14 (2,7), 15 (4,9), 16 (3,9), 17 (4,7), 18 (5,4), 19 (2,6), 20 (8,3, la pause est prise à un autre instant). 3 tests automatiques (nouveau : phases, remplissage, mots, secondes).
- **L'onboarding** garde l'ancienne séance (`BreathingSession`), inchangée. L'ancienne séance de Respirer est gardée dans le code, plus affichée.

### 27 décembre 2026, Code, respiration v2, étape 3 : les cinq scènes animées (branche `ecrans-v2`)
- **Se calmer** (boucle de 9 s) : Phil' monte et descend de 3 dans l'eau, yeux ouverts puis baissés, souffle de 2 à 3,4 s, grand sourire à 7,6 s.
- **S'endormir** (6 s) : yeux clos, tête penchée de −5°, bâillement, souffle de 3 à 5,4 s. La couette monte de 9 quand il inspire.
- **Apaiser l'anxiété** (9 s) : une seule valeur de tempête pilote tout. Triste et tremblant, puis il inspire par le nez (joues qui gonflent), souffle : la tempête se calme, le nuage s'en va avec ses gouttes, le soleil et l'arc-en-ciel apparaissent, il sourit. Vagues dessinées dans le code (motif de la fiche), barque et Phil' qui tanguent ensemble.
- **S'énergiser** (0,86 s) : saute de 66, s'écrase à l'atterrissage, la toile du trampoline descend de 7, bras de 24° à 50°, tête ± 5°, visage qui rit. Les rayons font un tour en 26 s.
- **Se réveiller** (7 s) : endormi, s'étire en bâillant (bras à 48° avec un petit tremblement), ouvre grand les yeux et sourit. Rideaux qui se balancent, réveil qui sonne toutes les 6,5 s, fumée de la tasse.
- **« Réduire les animations »** : chaque scène s'arrête sur une pose choisie, sans glissement des calques.
- **Contrôlé** sur simulateur : suites d'images de chaque scène, comparées aux images extraites de la vidéo (toutes les 0,25 s).
- **À voir avec Antoine** : les bras levés de « Se réveiller » (48° selon la fiche) paraissent plus écartés que sur la vidéo. La fumée de la tasse n'a pas de règle dans la fiche : Code la fait monter et s'effacer en 1,8 s.

### 26 décembre 2026, Code, respiration v2, étape 2 : l'écran de choix (branche `ecrans-v2`)
- **Respirer** (`lib/respiration/`) : le décor de l'exercice en plein écran, Phil' en situation (calques du rig de l'accueil, nouvelles pièces de `rig/`, accessoire de l'exercice), titre, phrase, « Commencer », la durée (1, 3, 5 min à chaque toucher), les cinq vignettes en boucle, technique et chiffres, barre de navigation sombre transparente. Tout vient de `phil_respiration.json`.
- **Changer d'exercice** : toucher une vignette ou glisser. Chaque calque glisse de `60 + 300 × prof` en 750 ms, la scène fond en 450 ms ; avec le doigt, les calques suivent le geste.
- **Barre de navigation** : toucher un autre onglet ferme Respirer et ouvre cet onglet.
- **Gardé** : choix et durée retenus, statistiques, mission. « Se relaxer » devient « S'endormir » (seul endroit où il s'affichait). L'ancien écran de préparation est gardé dans le code, plus affiché.
- **Contrôlé** sur simulateur, superposé aux captures : 01 (écart moyen 8,2 sur 255), 02 (13,0), 03 (11,4), 06 (8,5), 07 (8,9). Les écarts viennent des poses de Phil', animées à l'étape 3. 2 tests automatiques (fichier complet et images présentes, « S'endormir », avertissement du soufflet).
- **Choix de Code** : « Respiration 4-7-8 » s'affiche sans répéter les chiffres (comme la capture 02). Les vignettes cadrent la tête dans un carré de 900 unités du repère de Phil'.

### 26 décembre 2026, Code, respiration v2, étape 1 : le sceau (branche `ecrans-v2`)
- **Dossier de Studio installé** : `respirer_v2/` (scenes, tete, rig déclarés dans `pubspec.yaml`), `phil_respiration.json`, les deux sons d'air, la fiche et les références. Journal fusionné (entrées de Code gardées).
- **Sceau qui s'agitait (demande G)** : au choc, la secousse de la page reconstruisait la page entière, donc le sceau recommençait sa chute, ce qui relançait une secousse… Maintenant la secousse ne touche plus la page : le sceau tombe une fois (500 ms, onde et éclats jusqu'à 1,1 s), puis le sceau dessiné avec la page prend le relais, immobile. Il est incliné de −8°, à (214, 372). Une page déjà arrivée s'ouvre avec le sceau posé, sans animation.
- **Contrôlé** : 14 tests automatiques (nouveau : le sceau tombe une seule fois même quand la page tremble). Pas regardé sur simulateur (disque presque plein), à voir sur le Xiaomi.

### 26 décembre 2026, Studio, respiration version 2
- **Demande d'Antoine** : la tête seule et très expressive pour inspirer et expirer, de vraies vibrations sur les deux, Phil' en situation avec un décor et un comportement par exercice. Il a ensuite demandé moins d'éléments à l'écran, une tête qui ne dépasse pas du cercle, et « S'endormir » à la place de « Se relaxer ». Il a demandé l'envoi à coder.
- **Livré** : une fiche réécrite, 20 captures, une vidéo avec les sons, 54 images en calques, 9 pièces pour le rig de Phil', 2 sons, `phil_respiration.json` (nouveau format, remplace l'ancien).
- **Contrôlé** : les cinq scènes recomposées à partir des fichiers livrés et des calques de Phil' déjà dans l'app.
- **Choix de Studio, à valider par Antoine** : la barque pour l'anxiété (deux autres idées sont prêtes : un petit monstre de stress, un fil qui se démêle), le trampoline, les motifs de vibration.
- **Non contrôlé** : rien n'a été testé dans l'app ni sur un téléphone. Vibrations et sons jamais ressentis ni écoutés.
- **Attendu de Code** : la demande G, puis D, avec un compte rendu ici.

### 26 décembre 2026, Code, correctifs après l'essai sur le Xiaomi (branche `ecrans-v2`)
- **Écran rose sur « Manifester »** : dans la vraie app, la page du carnet avait une largeur nulle (le carnet et la barre du bas étaient écrasés). L'écran d'essai du simulateur ne le montrait pas. Corrigé, contrôlé sur le Xiaomi.
- **Lecture** : glisser d'une affirmation à l'autre provoquait une erreur (mouvement du paysage). Corrigé.

### 26 décembre 2026, Code, Je manifeste, étape 6 : les animations et les sons (branche `ecrans-v2`)
- **Ouvrir le carnet** (1,15 s, fiche point 4) : la couverture se redresse, grandit jusqu'à la taille de la page, puis tourne autour de son dos vers soi, avec une légère perspective. L'intérieur de la couverture s'assombrit en passant. **Refermer** fait le chemin inverse (1,1 s), avec un petit écrasement à la fin. Une vibration légère quand le carnet est ouvert.
- **Tourner une page** (0,72 s) : la page tourne autour de la reliure, avec une ombre qui s'assombrit. En lecture (glisser), du sommaire vers une page, et au retour. Entre deux modes sans sens (lecture ↔ écriture), un fondu.
- **Coller un élément** : un sticker arrive en rebond (0,62 s). Une photo monte depuis le bas en tournant, puis son ruban se déroule. La pochette monte depuis le bas.
- **Le sceau** : il tombe de haut, s'écrase puis rebondit. Au choc, une onde dorée, dix éclats, la page tremble et le téléphone vibre. La feuille « C'est arrivé » monte ensuite, puis le timbre se pose dessus.
- Les barres d'outils glissent depuis le bas, les boutons du haut depuis le haut.
- **« Réduire les animations »** (réglage du téléphone) : tout devient de simples fondus de 0,2 s.
- **Sons** (les 7 de `assets/audios/phil/`) : ouvrir, fermer, page, décoller, coller, ruban, sceau. Ils respectent le mode silencieux de l'iPhone et ne coupent pas la musique de l'utilisateur.
- **Contrôlé** sur simulateur : images figées de l'ouverture, chute du sceau, 07 (écart moyen 9,6 sur 255). 13 tests automatiques.
- **Manque** : le son « mission » n'existe pas dans les fichiers livrés, et il n'y a pas encore de réglage pour couper les sons (la fiche `vie/FICHE.md` citée n'est pas dans le dossier : `phil_ecrans_3.zip` n'a jamais été reçu).

### 26 décembre 2026, Code, Je manifeste, étape 5 : le sceau et les timbres (branche `ecrans-v2`)
- **C'est arrivé** (lecture, pages Je manifeste et Page libre seulement, capture 07) : le sceau de cire se pose à (214, 372) dans la page. Il est composé des trois images livrées (cire, creux, relief), teintées aux couleurs du carnet choisi. Puis la feuille monte : « C'est arrivé. », le nombre de jours depuis la date de la page (« Tu l'avais écrit il y a peu. » sous 2 jours), le timbre gagné, et « Refermer le carnet ». Toucher la page referme seulement la feuille.
- **Retirer le sceau** : le toucher longtemps, puis confirmer. Le timbre gagné reste. Un rêve arrivé ne compte qu'une fois, même si le sceau est retiré puis reposé.
- **Timbres** : 4 au départ, un toutes les 3 pages gardées, un par rêve arrivé, dans l'ordre du JSON. Ils sont dans la pochette (les autres en gris avec « encore N pages »). Quand il n'y en a plus à gagner, la feuille n'en parle plus. Le sceau se voit aussi sur la vignette dans « Mes pages ».
- L'outil « C'est arrivé » de la barre de lecture est le sceau en petit. Il disparaît quand le sceau est posé.
- **Contrôlé** sur simulateur : 07 (écart moyen 9,2 sur 255). 13 tests automatiques (nouveau : la phrase de la feuille et un rêve compté une seule fois).
- **Plus tard (étape 6)** : la chute du sceau, l'onde dorée, les éclats et le tremblement de la page (capture 07a), et les sons.

### 26 décembre 2026, Code, Je manifeste, étape 4 : la lecture, « Mes pages » et le mot de Phil' (branche `ecrans-v2`)
- **Lecture** : glisser à gauche ou à droite tourne les pages du carnet (de la plus ancienne à la plus récente). Un texte trop long continue sur les pages suivantes. Pour l'instant, un fondu avec un léger glissement ; la vraie page qui tourne arrive à l'étape 6.
- **Mes pages** (bouton en haut à droite du sommaire, capture 10) : trois colonnes de vignettes 108 × 146, la plus récente en premier, filtres Toutes, Marque-pages, Arrivés. Chaque vignette est le haut de la vraie page en petit, dessinée une fois puis gardée en image (les 80 dernières). La barre de navigation reste visible. Toucher une vignette ouvre la page ; le retour ramène à « Mes pages ».
- **Le mot de Phil'** (bas du sommaire, et la mission « Lire une leçon ») : les 4 leçons actuelles avec **les mêmes textes**, mises en page dans le carnet, sur plusieurs pages si besoin (un intertitre ne reste jamais seul en bas de page). « 1 sur 4 » en bas de page. La coche (« J'ai lu ») ou le bouton du bas termine la leçon : progression `manifest_lessons_done` gardée, mission « Lire une leçon » validée. Le carnet rouvre sur la première leçon pas encore lue.
- **Bouton du bas des leçons** (capture 09 : « Écrire ma phrase ») : il ouvre la bonne page du carnet. Leçons 1 et 2 : « Écrire ma phrase » (page Je suis), avec une phrase de la leçon sur un papier déchiré (« Je suis capable. », « J'apprends chaque jour à avoir confiance en moi. ») et « Essaie, une seule phrase suffit. ». Leçon 3 : « Écrire mon rêve » (Je manifeste). Leçon 4 : « Écrire un merci » (Merci). Voir « Pour Studio ».
- **Contrôlé** sur simulateur : 09 (écart moyen 12,7 sur 255 ; le texte de la capture est différent, la fiche demande les textes actuels) et 10 (12,4 ; les vignettes d'exemple diffèrent). 12 tests automatiques (nouveau : les 4 leçons complètes, chacune sur sa page).
- **Différence** : le timbre de la capture 09 (ourson à la plante sur fond bleu) n'existe pas parmi les timbres livrés. Code met `timbre_dev` (même ourson, fond vert).

### 26 décembre 2026, Code, Je manifeste, étape 3 : la décoration (branche `ecrans-v2`)
- **Ma pochette** (Stickers, ou Photo qui ouvre l'onglet Photos) : feuille de 488, onglets Tout, Photos, Herbier, Mots, Timbres, quatre colonnes. Les timbres à gagner sont en gris avec « encore N pages ». « + » ouvre le sélecteur de photos du système (pas d'accès à toute la galerie).
- **Photos** : copiées dans le dossier privé de l'app, réduites à 1600 px, sans les données de lieu, jamais envoyées en ligne. Tirage à bord blanc de 7 et ruban en haut (une couleur par photo). Photo absente : tirage vide « Photo restée sur ton autre téléphone ». Effacées avec le compte (déjà fait à l'étape 1). Phrase d'autorisation iOS ajoutée.
- **Ruban** : trois longueurs et trois couleurs du JSON. Si une photo est choisie, le ruban va sur la photo, sinon il est collé seul.
- **Papier** : papier de la page (uni, points, lignes) et papiers déchirés des quatre couleurs du JSON. Après l'avoir posé, on écrit dessus ; toucher un papier déjà choisi permet de réécrire.
- **Déplacer** (capture 11) : toucher choisit l'élément (pointillé et trois poignées : enlever, devant ou derrière, tourner et agrandir). Un doigt déplace, deux doigts tournent et agrandissent, de 0,4 à 2,5. L'élément se soulève un peu pendant qu'on le tient. Toucher ailleurs ou se remettre à écrire désélectionne. Le centre de l'élément ne sort jamais de la page.
- **Éléments par-dessus le texte**, en lecture comme en écriture : ce qu'on colle se voit tel quel. Positions en unités de page (340 × 640), identiques sur tous les téléphones. Tout est gardé dans le brouillon et dans la page.
- **Contrôlé** sur simulateur, superposé aux captures : 04 pochette (écart moyen 8,6 sur 255), 05 page écrite (12,2), 06 lecture (12,2), 11 déplacer (12,6), 13 papier à points (11,9). Les écarts restants viennent surtout des photos d'exemple (dans l'app, ce sont celles de l'utilisateur). 11 tests automatiques (2 nouveaux : déplacer et enlever un élément, proportions des photos et limites de la page).
- **Pas fait à l'identique** : les captures 12 et 13 montrent des pages composées (titre imprimé « Cet été » sur un papier déchiré, deuxième partie « Merci pour » sous le ressenti). Le carnet propose une seule partie écrite par page et du texte manuscrit sur les papiers déchirés. Voir « Pour Studio ». Le texte de la capture 13 est aussi plus petit que 26 : le carnet garde la règle de la fiche (26, réduit seulement s'il ne tient pas).
- **Provisoire** : les icônes des poignées (croix, flèche ↕, flèche ronde) sont dessinées par Code d'après la capture 11.

### 26 décembre 2026, Code, Je manifeste, étape 2 : l'écriture (branche `ecrans-v2`)
- **Carnet ouvert** : sommaire des cinq sortes de page (Je manifeste, Gratitude, Ressenti, Affirmation, Page libre), avec leurs plantes, et le mot de Phil' en bas avec le timbre. Signet, tranche, boutons ronds.
- **Écrire** : date et titre imprimés, texte manuscrit de 26 qui rétrécit jusqu'à 20, puis continue sur la page suivante en lecture. Questions « Quand j'y pense, je me sens » et « Mon petit pas » pour Je manifeste. Le clavier ne s'ouvre qu'en touchant la page (capture 03 : curseur seul, clavier fermé). La taille du carnet ne change pas quand le clavier s'ouvre. Pas de mot seul sur la dernière ligne (« de plantes. », comme les captures).
- **Rien ne se perd** : brouillon enregistré sur le téléphone pendant l'écriture et repris à la prochaine ouverture. « Garder cette page ? » si on revient en arrière.
- **Garder la page** : enregistrée dans `myaffirmation` (mêmes écrits qu'avant, champs ajoutés sans rien réécrire). Missions : toute page compte pour « manifestation », une seule fois. Gratitude et Affirmation comptent pour leurs missions. « Créer une intention » ne compte que si le texte, le ressenti et le petit pas sont remplis. Un **Ressenti ne compte dans aucune statistique et ne va jamais dans le widget**. « Ma couverture » est proposée une fois, après la première page.
- **Lecture** : Modifier, Marque-page, Supprimer (avec confirmation). « C'est arrivé » viendra à l'étape 5.
- **Contrôlé** sur simulateur, superposé aux captures : 02 sommaire (écart moyen 11 sur 255), 03 page vide (7,1), 06 lecture (12,7 ; l'écart vient surtout des stickers et de la photo, qui arrivent à l'étape 3). 9 tests automatiques.
- **Différence voulue** : en lecture, la capture 06 n'a pas de bouton retour. Code garde le bouton rond en haut à gauche, sinon on ne peut plus sortir de la page sur iPhone (voir « Pour Studio »).

### 26 décembre 2026, Code, Je manifeste, étape 1 : couverture et couleurs (branche `ecrans-v2`)
- **Carnet fermé** (`lib/carnet/`) : fond uni et feuillage teinté, carnet penché de −1,5°, toile et trame, dos, cadre doré, titre, dorure, prénom, élastique, eucalyptus, stylo, « Touche le carnet pour l'ouvrir », nombre de pages et de rêves arrivés, « Changer la couverture ». Il remplace les onglets Apprendre, Pratiquer et Mon journal dans « Je manifeste ». L'ancien écran (`lib/swipe_page_own/`) est gardé dans le code, plus affiché.
- **Couleurs** : tout vient de `phil_carnet.json` (aucune couleur du carnet en dur). Carnet et fond se choisissent séparément dans « Ma couverture », avec la dorure, le titre et le prénom (24 caractères). Fondu de 350 ms, 200 ms si « Réduire les animations ». Enregistré dans `users.carnet`, et aussi sur le téléphone. La barre de navigation prend la couleur `tranche_et_barre` du carnet.
- **Polices embarquées** : Newsreader (police variable, la taille optique suit la taille du texte) et La Belle Aurore. Les accents, œ, l'apostrophe et le point médian sont présents dans les deux.
- **Mise à l'échelle** : les captures sont placées sous la barre d'état, puis réduites pour tenir sur l'écran (×0,89 sur un iPhone 16e).
- **Contrôlé** sur simulateur, superposé aux captures : 01 (écart moyen 15 sur 255, surtout la barre d'état absente des captures), 08 (6,8) et 08c Framboise sur Soleil (11,8). 8 tests automatiques : catalogue complet et images présentes, les 30 mélanges carnet × fond, anciens écrits lus sans réécriture, ressentis jamais dans le widget, brouillon, timbres, mission « Créer une intention », dates.
- **Provisoire** : la photo qui dépasse derrière le carnet fermé (aucune image livrée, voir « Pour Studio »). Le champ « Prénom » est sous « Titre » dans « Ma couverture » : il faut faire défiler le panneau pour le voir (la capture 08 ne montre que le titre).

### 26 décembre 2026, Studio, Je manifeste
- **Choix d'Antoine** : le carnet cobalt sur fond rose, avec la couleur du carnet et le fond modifiables dans l'app. Il a écarté une première version trop enfantine et une deuxième aux couleurs trop ternes : garder un rendu adulte et des couleurs vives.
- **Livré** : une fiche, 20 captures, une vidéo avec les sons, 37 images, 7 sons, `phil_carnet.json`.
- **Décidé par Studio, à confirmer** : photos gardées sur le téléphone, ressentis jamais dans le widget, timbre toutes les 3 pages, leçons rangées dans « Le mot de Phil' ».
- **Non contrôlé** : rien n'a été testé dans l'app. Les sons n'ont pas été écoutés.
- **Attendu de Code** : la demande F, avec un compte rendu ici.

### 24 décembre 2026, Studio, boutique animée, respiration et vie de l'app
- **Retour d'Antoine** après le test sur son téléphone Android : la boutique manque d'animation (vendeurs, changement de vêtement), les catégories doivent rester fixes. Il demande aussi la respiration à refaire de A à Z, des pièces qui vont au compteur, quelques décors animés, des vibrations et des bruitages. Envoyé à coder à sa demande.
- **Livré** : 3 fiches, la fiche des catégories corrigée, 3 vidéos avec le son, 28 captures, les marchands en calques, les décors séparés, les images de la respiration, 24 bruitages, 3 fichiers de réglages.
- **Contrôlé** : vidéos relues image par image, décors et marchands recomposés à partir des fichiers livrés.
- **Non contrôlé** : rien n'a été testé dans l'app ni sur un téléphone. Les sons n'ont pas été écoutés. Antoine n'a pas encore vu ces versions au moment de l'envoi.
- **En cours avec Antoine** : les pop-ups (mission accomplie, série, missions du jour) et la refonte de « Je manifeste ».
- **Attendu de Code** : les demandes 0, puis A à E, avec un compte rendu ici après chacune.

### 24 décembre 2026, Code, catégories (branche `ecrans-v2`)
- **Mosaïque** (`lib/categories/categories_mosaic.dart`) : 12 cartes placées d'après `phil_categories.json` (rien en dur), agrandies d'après la largeur de l'écran. Chaque carte a trois calques : fond, Phil' qui dépasse en haut, devant. Contour blanc, ou jaune si la carte est cochée, inclinaison, titre sur une ou deux lignes. En haut à droite : coche, couronne ou chevron pour les favoris. Au toucher, la carte et la coche rebondissent.
- **Phil' ne bouge qu'au défilement** : calcul de la fiche (élan, ressort, pivot, 10 mouvements). Le calcul s'arrête dès que tout est posé : la page est immobile. Rien ne bouge si « Réduire les animations » est activé.
- **En-tête** : flèche de retour vers le fil, « Catégories », « N catégories dans ton fil ». Sans abonnement, bandeau « Débloque toutes les catégories » (paywall `categories`). La barre de navigation reste, avec l'onglet Affirmations actif.
- **Fonctionnement gardé** : `_toggle`, `selectedCategories`, au moins une catégorie cochée, `recordMission(categories)`, « Mes favoris » ouvre toujours `SwipePageFavWidget`, Généralités reste la seule gratuite. Dans `category_widget.dart`, seul l'affichage est remplacé. L'ancienne grille reste dans l'historique git.
- **Libellés** : « Peine de cœur » et « Attirer l’amour » (avec œ et l'apostrophe typographique, comme sur les captures). Ces libellés apparaissent aussi sur la pastille du fil.
- **Contrôlé** : les 3 captures fixes (haut, bas, sans abonnement) superposées sur le simulateur : alignées à 1 ou 2 pt. 2 tests automatiques : les 12 cartes correspondent aux 11 catégories plus les favoris et toutes les images sont présentes ; aucune carte ne déborde du repère ni n'en chevauche une autre.
- **Pas encore contrôlé** : le mouvement au défilement à côté de `categories_animees.mp4`, les tailles d'écran 375 × 667 et 430 × 932 (les textes se réduisent pour tenir, mais je ne les ai pas regardées), et cocher ou décocher avec un vrai compte.

### 24 décembre 2026, Code, lecture et thèmes (branche `ecrans-v2`)
- **Écran de lecture** (`lib/lecture/`) : paysage plein écran derrière l'interface, qui reste en place d'une affirmation à l'autre et prend un petit élan des plans à chaque passage. En-tête Catégories, « Pour toi » / « Favoris », Réglages. Pastille de catégorie, texte 33/42 réduit jusqu'à 24 au-delà de 5 lignes, coupures de ligne équilibrées comme sur les captures. Cœur 76 × 72, petits cœurs quand on aime, double toucher pour aimer. Barre de navigation à la couleur `barre` du paysage, fondu de 1,1 s entre jour et nuit.
- **Fonctionnement gardé** : mêmes affirmations, mêmes favoris, mêmes missions (`readAffirmations`, `likes`, `favorites`), mêmes statistiques, mêmes accords (masculin / féminin).
- **Mission du jour** : le bandeau de la mission en haut du fil n'apparaît plus sur le nouvel écran (absent des captures). Les missions comptent toujours.
- **Paysages** : les 8 lieux, jour et nuit, lus dans `phil_paysages.json`, rien en dur. Animations de la fiche (étoiles, halo, reflets, sapins, mer, mini Phil'), coupées si « Réduire les animations » est activé. Auto : nuit de 19 h à 7 h, revu chaque minute et au retour dans l'app.
- **Écran Thèmes** (Profil > Thèmes, et la mission « Thème ») : Auto / Jour / Nuit, grille des 8 lieux, coupe en diagonale en Auto, « Gratuit » ou couronne sans abonnement. Lieu premium sans abonnement : aperçu plein écran avec Jour / Nuit et « Débloquer ce thème » (paywall `themes`). Choix enregistré dans `users.currentheme` et le nouveau champ `users.thememode` ; `darkmode` tenu à jour.
- **Anciens thèmes** : plus proposés, rien de supprimé (fichiers, feuille `themepop_widget.dart`, données). Un ancien thème s'affiche en Collines. L'onboarding garde `ThemeGrid` et marche toujours ; le choix fait à l'onboarding donne Collines sur le nouvel écran.
- **Contrôlé** : captures superposées sur simulateur pour Collines jour, Mer nuit, Forêt jour, Thèmes Auto et l'aperçu Mer nuit : en-tête, pastille, texte, cœur, grille et paysage alignés à 1 ou 2 pt. Le bas des captures est décalé uniquement parce qu'elles n'ont pas de barre d'état ni de barre d'accueil iPhone. 3 tests automatiques : catalogue complet et toutes ses images présentes, ancien thème qui retombe sur Collines, passage jour / nuit à 7 h et 19 h pile.
- **Pas encore contrôlé** : les animations en mouvement à côté de la vidéo `lecture_animee.mp4`, l'achat depuis l'aperçu avec un vrai compte, et les 16 paysages un par un (5 vérifiés).
- **Couronne** : pas d'image livrée pour la couronne des thèmes ; Code la dessine (voir Pour Studio).

### 24 décembre 2026, Code, boutique (branche `ecrans-v2`)
- **Pièces** : deux compteurs qui ne font que monter, total gagné et total dépensé (`users.coinsEarned`, `users.coinsSpent`, et `users.coins` = solde, gardé pour lecture). Entre le téléphone et Firestore, on garde le plus grand de chacun : une pièce dépensée ne revient jamais. L'ancien solde devient le total gagné de départ. Les pièces sont maintenant gardées par compte sur le téléphone. Réunion refaite à chaque mise à jour du document de l'utilisateur.
- **Boutique** (`lib/boutique/boutique_page.dart`, données dans `lib/backend/phil_shop.dart`) : étal plein écran sans la barre de l'app, deux rayons, bandeau Premium sans abonnement, marchand qui remonte au changement de rayon, essayage qui glisse depuis la droite, six couleurs, bouton à quatre états, saut à chaque couleur, achat avec saut de joie, cœurs, étoiles et vibration, bouton gris qui tremble, meuble qui arrive. Catalogue lu dans `phil_boutique.json`, rien en dur. Une constante (`kShopOneBuyUnlocksAllColors`) pour passer à « un achat débloque les six couleurs ».
- **Données** : `users.shop = {owned, worn, room, updatedAt}`, aussi sur le téléphone. Possédés réunis, porté et installé pris du plus récent. Un achat écrit la dépense et l'article dans la même écriture. Double toucher bloqué. Aucune règle Firebase à changer : l'utilisateur peut déjà écrire son propre document.
- **Phil' habillé** : calques de vêtements dans `PhilRig`, dans l'ordre de la fiche (point 4), partout où Phil' est dessiné, donc aussi sur l'accueil.
- **Accueil** (demande 4, en partie) : décors `*_haut` posés à −70, miroir retiré ; cabane composée avec les meubles choisis (avec le mobilier de base, écart moyen de 0,2 sur 255 avec `cabane_haut.png`) ; bouche sourire pour la joie ; vêtements portés.
- **Contrôlé** : 9 des 12 captures superposées sur simulateur 390 × 844 (01, 02, 03, 06, 07, 08, 09, 10, 12) : alignées à 1 ou 2 pt. 8 tests automatiques : fusion des pièces (les pièces dépensées ne reviennent pas), achat, double toucher, solde insuffisant, déjà possédé, tenue, enlever et installer, enregistrement sur le téléphone, catalogue complet et toutes ses images présentes.
- **Pas encore contrôlé** : les animations en mouvement (saut, cœurs, marchand, meuble qui arrive), chaque article pendant `wave` et `joy_jump`, l'achat avec un vrai compte et Firestore, et le retour sur l'accueil après fermeture de l'app.
- **Écarts connus** : voir les trois demandes à Studio ci-dessus (« C'est en place », cœurs et étoiles, taille des vignettes). L'ancienne page « La boutique arrive bientôt » est gardée dans le code, plus affichée.

### 23 décembre 2026, Studio, boutique, lecture, thèmes et catégories livrés
- **Vu par Antoine** : le test de l'accueil dans l'app (« génial, vraiment parfait »). Boutique refaite selon l'enchaînement qu'il a demandé, envoyée à coder par lui. Lecture et thèmes (version avec un lieu, jour et nuit) choisis « pour l'instant ». Catégories en mosaïque, corrigées à sa demande : proportions de Phil', mouvement seulement au défilement, pas de jambes dans le hamac.
- **Livré** : 3 fiches, 37 captures, 3 vidéos, environ 510 images et 3 fichiers de données. Les quatre demandes de Code sont traitées ci-dessus.
- **Contrôlé** : vêtements réassemblés calque par calque au repos et bras levé à −95°, paysages, étals et cabane recomposés à partir des fichiers livrés.
- **Non contrôlé** : rien n'a été testé dans l'app ni sur un téléphone.
- **Choix de Studio** : notés dans chaque fiche, et dans « Pour Antoine » quand ils attendent une réponse.
- **Attendu de Code** : les demandes 1 à 4, dans l'ordre, avec un compte rendu ici après chacune.

### 23 décembre 2026, Code, accueil v2 intégré (branche `accueil-v2`)
- **Fait** : nouvel écran d'accueil dans `lib/components/accueil_v2/` (`DailyGoalsHome` garde son nom et ses paramètres), branché sur le moteur existant `daily_missions.dart` sans le réécrire. Décors, stickers et calques de Phil' utilisés tels quels.
  - Phil' en calques (`phil_rig.dart`) : pivots, clés, interpolation, fondu de 150 ms, expressions par pas de 170 ms, reflets cachés sous 55 %, d'après `animations.json` (copié tel quel dans `assets/jsons/phil_animations.json` ; un test vérifie que la copie reste identique). Gestes au hasard toutes les 4 à 8 s, tête penchée à 70 % de vitesse quand il est triste ou ronchon, caresse au toucher, coucou à l'arrivée, saut de joie après une mission. Tout est isolé dans `PhilRig` pour le remplacer par Rive plus tard.
  - Humeur liée au nombre de missions faites, bulle, sticker de la jauge, pose de la tête. Pluie de la forêt (`pluie.json`), parapluie, flamme du camp. « Réduire les animations » : visages gardés, mouvements, pluie et flamme coupés.
  - Pièces : nouveau solde (`lib/backend/phil_coins.dart`), +points d'une mission une fois par jour, gardé sur le téléphone et dans `users.coins`. Série : `users.currentstreak`.
  - Barre de navigation : Maison, Affirmations, Manifester, Respirer (ouvre l'exercice actuel), Boutique (page « La boutique arrive bientôt », point rouge jusqu'à la première visite). Catégories : bouton en haut du fil Affirmations. Widgets : ligne dans les réglages. Bouton plus : feuille des autres exercices, sans pièces.
  - Version de test : appui long sur les réglages = décor suivant.
- **Contrôlé** : les cinq états de la cabane et les quatre autres décors capturés sur simulateur 390 × 844 et superposés aux captures de `reference/` : positions, tailles, couleurs et textes alignés à 1 ou 2 pt près. Séquence d'une mission accomplie testée (jauge, « +15 », saut, nouvelle humeur). Petit iPhone (375 × 667), grand (430 × 932) et texte agrandi : rien ne déborde. `flutter analyze` sans nouvelle remarque.
- **Différences connues** : bande de la barre d'état (décor en miroir, voir demande à Studio), tête 1,5 pt plus bas que sur les captures, bouche de la joie, bras du parapluie figé. Texte système agrandi limité à +20 % sur l'accueil. Rubik est légèrement resserrée (−0,8 %) pour retrouver la largeur des textes de la maquette. Les écrans de l'introduction de la première visite gardent les anciennes icônes d'onglets.
- **Non vérifié** : l'accueil dans l'app complète sur simulateur (il faut un compte connecté) ; à vérifier par Antoine sur son iPhone, avec la première visite. Les animations sur un vrai téléphone.
- `flutter test` : le test d'origine `widget_test.dart` échoue déjà sur `main` (il démarre l'app sans Firebase) ; les nouveaux tests passent.
- **Choix de la section 9** appliqués tels quels, en attente de confirmation par Antoine.
- **Attendu de Studio** : les quatre demandes ci-dessus. **Attendu d'Antoine** : le test sur l'iPhone.

### 23 décembre 2026, Studio, accueil livré
- Fait : accueil complet, cinq décors, cinq humeurs, stickers des douze missions, Phil' en calques, réglages d'animation.
- Validé par Antoine : l'écran d'accueil et l'humeur liée aux missions.
- Adapté par Studio : les captures reprennent les vraies missions de la 1.7.0, donc 4 par jour au lieu des 5 de la maquette.
- Attendu de Code : l'intégration, puis un compte rendu ici.

### 23 décembre 2026, Studio
- Fait : report dans Rive de la respiration, du calme, de la caresse, du saut de joie et de la tête penchée. Création de ce journal. Lecture du dépôt GitHub.
- Validé par Antoine dans l'aperçu : animations, sept expressions, passages d'humeur.
- Attendu de Code : les demandes ci-dessus.
