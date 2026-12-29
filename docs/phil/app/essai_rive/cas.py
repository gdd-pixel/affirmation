"""Fabrique la liste des images à comparer entre Flutter et le lecteur officiel.
python3 cas.py  ->  cas.json  et  lib/dev/rive_essai_cas.dart"""
import json, os
ICI = os.path.dirname(os.path.abspath(__file__))
RACINE = os.path.abspath(os.path.join(ICI, '..', '..', '..', '..'))
C = []
def anim(ab, f, *a, lab=None):
    C.append({'ab': ab, 'f': f, 'anims': [list(x) for x in a], 'lab': lab or '+'.join(x[0] for x in a)})
def sm(ab, f, m, t=1.0, fire=(), at=0.5, lab=None, **v):
    C.append({'ab': ab, 'f': f, 'sm': m, 'set': v, 'fire': list(fire), 'at': at, 't': t,
              'lab': lab or ' '.join([f'{k}={x}' for k, x in v.items()] + list(fire))})

TENUES = {'chapeau': ['bonnet', 'paille', 'serviette', 'couronne', 'nuit', 'bandeau', 'beret', 'fleur', 'feuille', 'casque'],
          'lunettes': ['soleil', 'jaunes', 'coeur', 'rondes', 'masque'], 'cou': ['echarpe', 'noeud'],
          'dos': ['cape', 'sac'], 'haut': ['raye', 'mariniere', 'pyjama', 'hoodie', 'tricot']}
HUM = ['triste', 'ronchon', 'content', 'joyeux', 'aux_anges', 'calme', 'dort', 'fatigue']
GESTES = ['coucou', 'joie', 'caresse', 'surpris', 'baille', 'mange', 'oui', 'non', 'eternue', 'essaye', 'refuse']

for ab in ('PhilFace', 'Phil'):
    # animations seules, à un instant donné
    for h in HUM + ['danse', 'debout', 'marche', 'ecrit', 'sommeil_assis']:
        anim(ab, 'phil', (h, .5))
    for g in GESTES:
        anim(ab, 'phil', ('content', .5), (g, .4))
    for r in ['cligne', 'regard_g', 'regard_d', 'regard_h', 'regard_b', 'parle']:
        anim(ab, 'phil', ('content', .5), (r, .1))
    for k, L in TENUES.items():
        for n in L:
            anim(ab, 'phil', ('content', .5), (f't_{k}_{n}', 0))
    # machine à états, pas à pas
    for h in range(12):
        sm(ab, 'phil', 'Phil', humeur=h)
    for g in GESTES:
        sm(ab, 'phil', 'Phil', humeur=2, fire=[g], at=.5, t=.9)
    sm(ab, 'phil', 'Phil', humeur=2, parle=True, t=.3)
    sm(ab, 'phil', 'Phil', humeur=2, regardX=100, regardY=-100, t=.6)
    sm(ab, 'phil', 'Phil', humeur=2, regardX=-100, regardY=100, t=.6)
    sm(ab, 'phil', 'Phil', humeur=3, chapeau=1, lunettes=1, cou=1, dos=1, haut=1)
    sm(ab, 'phil', 'Phil', humeur=4, chapeau=4, lunettes=3, cou=2, dos=2, haut=4)
    sm(ab, 'phil', 'Phil', humeur=9, chapeau=2, lunettes=2, haut=2, t=1.4)
    sm(ab, 'phil', 'Phil', humeur=6, chapeau=5, haut=3, t=1.4)
    sm(ab, 'phil', 'Phil', humeur=2, chapeau=7, haut=5, fire=['joie'], at=.5, t=.8)
for ab in ('PhilTeteFace', 'PhilTete'):
    for a in ['repos', 'ferme', 'bloque', 'bas', 'joyeux', 'triste', 'tendu', 'surpris', 'dort', 'ronchon', 'etoile', 'content']:
        anim(ab, 'phil', (a, .5))
    for t in (0, 1, 2, 3, 4):
        anim(ab, 'phil', ('inspire', t))
    for t in (1, 2, 3, 4):
        anim(ab, 'phil', ('expire', t))
    for a in ['serviette', 'bandeau', 'nuit', 'jaunes', 'feuille']:
        anim(ab, 'phil', ('repos', .5), ('acc_' + a, 0))
    for e in range(14):
        sm(ab, 'phil', 'Tete', etat=e)
    for a in range(1, 6):
        sm(ab, 'phil', 'Tete', etat=0, accessoire=a, t=.5)
for a in ['dort', 'repos', 'reveil', 'caresse']:
    anim('PhilCouche', 'phil', (a, .5))
for d in ['coussin', 'plaid', 'coussin_plaid']:
    anim('PhilCouche', 'phil', ('repos', .5), ('d_' + d, 0))
anim('PhilCouche', 'phil', ('dort', .5), ('n_nuit', 0))
for e in (0, 1):
    sm('PhilCouche', 'phil', 'Couche', etat=e)
sm('PhilCouche', 'phil', 'Couche', etat=0, bonnet=1, decor=3)
sm('PhilCouche', 'phil', 'Couche', etat=1, decor=1, fire=['caresse'], at=.5, t=.9)
sm('PhilCouche', 'phil', 'Couche', etat=0, decor=2, fire=['reveil'], at=.5, t=1.0)
for a in ['dort', 'repos', 'reveil', 'caresse', 'nage']:
    anim('PhilNage', 'phil', (a, .5))
for e in (0, 1, 2):
    sm('PhilNage', 'phil', 'Couche', etat=e)
sm('PhilNage', 'phil', 'Couche', etat=2, bonnet=1, t=1.6)
for a in ['dort', 'eveille', 'content', 'baille']:
    anim('PhilLit', 'phil', (a, .5))
for e in (0, 1, 2):
    sm('PhilLit', 'phil', 'Lit', etat=e)
sm('PhilLit', 'phil', 'Lit', etat=1, fire=['baille'], at=.5, t=1.0)
for ab in ('Marcelle', 'Gus'):
    for a in ['content', 'joyeux', 'triste']:
        anim(ab, 'marchands', (a, .5))
    for g in ['coucou', 'joie', 'surpris', 'oui', 'caresse', 'non', 'parle']:
        anim(ab, 'marchands', ('content', .5), (g, .3))
    for h in (0, 1, 2):
        sm(ab, 'marchands', 'Phil', humeur=h)
    for g in ['coucou', 'joie', 'surpris', 'oui', 'caresse', 'non']:
        sm(ab, 'marchands', 'Phil', humeur=0, fire=[g], at=.5, t=.9)
    sm(ab, 'marchands', 'Phil', humeur=0, parle=True, regardX=80, regardY=40, t=.4)
for a, t in [('brule', .2), ('brule', .6), ('eteinte', .2), ('allume', .2), ('allume', .5)]:
    anim('Flamme', 'effets', (a, t), lab=f'{a}@{t}')
sm('Flamme', 'effets', 'Flamme', allumee=True)
sm('Flamme', 'effets', 'Flamme', allumee=False)
sm('Flamme', 'effets', 'Flamme', allumee=False, fire=['allume'], at=.3, t=.6)
for a, t in [('attend', .3), ('ouvre', .2), ('ouvre', .5), ('ouvre', .9), ('ouvert', .3)]:
    anim('Cadeau', 'effets', (a, t), lab=f'{a}@{t}')
sm('Cadeau', 'effets', 'Cadeau', t=.6)
sm('Cadeau', 'effets', 'Cadeau', fire=['ouvre'], at=.3, t=.7)
sm('Cadeau', 'effets', 'Cadeau', fire=['ouvre'], at=.3, t=2.0)

json.dump(C, open(os.path.join(ICI, 'cas.json'), 'w'), ensure_ascii=False)
s = json.dumps(C, ensure_ascii=False)
assert "'''" not in s
open(os.path.join(RACINE, 'lib/dev/rive_essai_cas.dart'), 'w').write(
    "// Fabriqué par docs/phil/app/essai_rive/cas.py : ne pas modifier à la main.\n"
    "const kEssaiCasJson = r'''" + s + "''';\n")
print(len(C), 'cas,', -(-len(C) // 12), 'pages')
