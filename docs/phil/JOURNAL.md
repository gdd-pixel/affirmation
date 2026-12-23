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

## Objectif : V1 inspirée de Catzy

Phil'O est un compagnon dont on prend soin pour sa santé mentale. Pas de suivi ni de notation d'humeur de l'utilisateur.

| Partie | Contenu | Visuel |
|---|---|---|
| Accueil | Phil' vit dans son décor, son humeur suit les missions | **Validé**, voir `accueil/FICHE.md` |
| Boutique, onglet vêtements | Vêtements et accessoires à acheter et essayer | À valider |
| Boutique, onglet meubles | Meubles à acheter, puis à placer dans la chambre. Seul endroit où le décor change | À valider |
| Missions | Moteur existant de l'app, rapportent des pièces et font monter l'humeur | **Validé** sur l'accueil |
| Respiration | Phil' guide inspire, retiens, expire | Animations validées dans l'aperçu |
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

Respiration : 3 cycles de `breathe_in`, `breathe_hold`, `breathe_out`, puis `ask_happy`.

## À savoir pour l'intégration

- Planche à utiliser : `Phil_nu`. Les planches `Phil_expressions` et `Phil_expressions_v2` vont être supprimées.
- La machine à états n'est pas câblée. Elle contient un déclencheur `do_wave` et un état `wave` inutilisés. Pour l'instant, lancer les animations par leur nom.
- Toutes les animations ne définissent pas toutes les propriétés. En passant de l'une à l'autre, vérifier que rien ne reste affiché de la précédente (yeux fermés, bouche ouverte). Si c'est le cas, le noter dans « Demandes ouvertes ».
- Phil' est nu pour l'instant. Les vêtements viendront en calques par-dessus.
- Le fichier `.riv` n'est pas encore exporté.

## Fichiers du dossier

| Fichier | Rôle |
|---|---|
| `accueil/FICHE.md` | Mesures, couleurs, comportements et critères de fin de l'accueil |
| `accueil/reference/` | Captures à reproduire, en ×2 |
| `accueil/animations.json` | Pivots, clés et durées de toutes les animations |
| `accueil/pluie.json` | Gouttes de la forêt |
| `accueil/sources_svg/` | Sources vectorielles des images |
| `../../assets/images/accueil_v2/` | Images à utiliser dans l'app : `decors/`, `stickers/`, `phil/` |
| `apercu_animations.html` | Aperçu des animations, à ouvrir dans un navigateur. Prototype, à ne pas intégrer |
| `Phil_nu.svg`, `Phil_expressions.svg` | Dessins d'origine |

## Constat sur le dépôt (lu par Studio le 23 décembre 2026)

Branche `main`, commit `0766333`, version 1.7.0+473.

- Le moteur des missions existe déjà (`daily_missions.dart`) : 4 par jour, 50 points, programme sur 7 jours.
- L'accueil actuel est `DailyGoalsHome`, avec une météo à trois états. La nouvelle humeur en a cinq.
- Pas encore de pièces ni de boutique.
- Le paquet `rive` n'est pas installé.
- Sécurité à vérifier : le 21 octobre, `firebase/firestore.rules` laissait n'importe qui créer des documents dans `affirmation`, `category`, `tags`, `themes` et `notification_jobs`.

## Demandes ouvertes

**Pour Code**
- [x] **Priorité : intégrer le nouvel accueil** en suivant `accueil/FICHE.md`, sur la branche `accueil-v2`. Fait, à valider par Antoine (voir Historique, 23 décembre, Code).
- [x] Préparer une version de test pour le téléphone d'Antoine.
- [x] Noter ici ce qui n'a pas pu être fait à l'identique (voir Historique).
- [x] Compatibilité Rive : l'app vise iOS 14 et Android API 24 (Flutter 3.38). Compatible, rien à changer. Rive n'est pas installé.
- [ ] Quand Antoine aura validé : retirer l'ancien accueil (`daily_goals_home.dart`, météo, anciens paysages) et l'écran d'essai `lib/dev/`.

**Pour Studio**
- [ ] **Décors plus hauts** : sur un vrai iPhone, la barre d'état (heure, batterie) ajoute 47 à 62 pt au-dessus des mesures de la fiche. Les cinq décors s'arrêtent à y = 0 ; Code montre provisoirement le haut du décor en miroir dans cette bande (visible sur la cabane : deux triangles de toit). Demande : chaque décor prolongé de 70 pt vers le haut (toile 390 × 914, en ×3 : 1170 × 2742), le reste à la même place. Code décalera simplement l'image.
- [ ] **Bouche « sourire » de l'expression joie** (`m-smile` de l'aperçu) : pas livrée en PNG. Code utilise `bouche_contente` à la place. Livrer `phil/bouche_sourire.png` si la différence compte.
- [ ] **Hauteur de la tête dans les captures** : à l'image 60 du repos, le corps et les bras de Code se superposent aux captures au pixel près, mais la tête est 1,5 pt plus bas (12 unités). Dans l'aperçu HTML la tête n'est pas un enfant du corps ; dans la maquette, elle semble suivre l'étirement du corps. Dire laquelle fait foi.
- [ ] **Bras droit dans la forêt** : il tient le parapluie (−72°). Code ne lui applique que le repos, pas `wave`, `joy_jump` ni `pet_happy`, sinon il lâche le parapluie. Pas de coucou dans la forêt. Confirmer, ou fournir une variante des animations avec parapluie.
- [ ] Dessiner la boutique : onglet vêtements, onglet meubles.
- [ ] Ajouter ronchon et joyeux dans Rive, et finir `look_up`, `peek_in`, `try_on` et `ask_happy`.
- [ ] Renommer `Timeline 1` en `idle`, câbler la machine à états, exporter le `.riv`.

**Pour Antoine**
- [ ] Tester l'accueil dans l'app (version de test installée sur l'iPhone, voir Historique).
- [ ] Confirmer les choix de la section 9 de la fiche : décor affiché, pièces, onglets, bouton plus.

## Historique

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
