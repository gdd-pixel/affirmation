"""Compare l'écran d'essai Flutter (simulateur iOS) avec les images de reference.py.
python compare.py dossier_ref dossier_sortie [rendu=flutter|rive] [pages=0-28]
Il faut l'écran d'essai lancé par `flutter run -t lib/dev/rive_essai.dart`, avec ses
commandes lues dans le tube FIFO et sa sortie dans JOURNAL (variables d'environnement)."""
import sys, os, json, subprocess, time
from PIL import Image, ImageChops, ImageDraw
import numpy as np
ICI = os.path.dirname(os.path.abspath(__file__))
SIM = os.environ.get('SIM', 'booted'); FIFO = os.environ['FIFO']; JOURNAL = os.environ['JOURNAL']
APP = 'com.mycompany.affirmation'
ref, out = sys.argv[1], sys.argv[2]
rendu = next((a.split('=')[1] for a in sys.argv[3:] if a.startswith('rendu=')), 'flutter')
cas = json.load(open(os.path.join(ICI, 'cas.json')))
npages = -(-len(cas) // 12)
pg = next((a.split('=')[1] for a in sys.argv[3:] if a.startswith('pages=')), f'0-{npages-1}')
p0, p1 = (int(x) for x in pg.split('-'))
os.makedirs(out, exist_ok=True)
docs = subprocess.check_output(['xcrun', 'simctl', 'get_app_container', SIM, APP, 'data']).decode().strip() + '/Documents'
os.makedirs(docs, exist_ok=True)
def relance():
    n = open(JOURNAL).read().count('Restarted application')
    with open(FIFO, 'w') as f: f.write('R\n')
    for _ in range(80):
        if open(JOURNAL).read().count('Restarted application') > n: return
        time.sleep(.25)
    raise SystemExit('pas de redémarrage')
HAUT = 47 + 44   # zone sûre de l'iPhone 16e + barre de l'écran d'essai, en points
res = []
for p in range(p0, p1 + 1):
    open(docs + '/essai.txt', 'w').write(f'mode=planches\npage={p}\nrendu={rendu}\n')
    relance(); time.sleep(1.6)
    shot = f'{out}/page_{rendu}_{p:02d}.png'
    subprocess.run(['xcrun', 'simctl', 'io', SIM, 'screenshot', shot], capture_output=True)
    im = Image.open(shot).convert('RGB'); k = im.width / 390
    for j in range(12):
        i = p * 12 + j
        if i >= len(cas): break
        x, y = (j % 3) * 130, HAUT + (j // 3) * 159
        a = im.crop((round(x * k), round(y * k), round((x + 130) * k), round((y + 159) * k))).resize((390, 477))
        b = Image.open(f'{ref}/ref_{i:03d}.png').convert('RGB')
        d = np.asarray(ImageChops.difference(a, b)).astype(float).max(axis=2)
        moy = d.mean(); fort = (d > 60).mean() * 100
        res.append((i, cas[i]['ab'], cas[i]['lab'], round(moy, 2), round(fort, 2)))
        a.save(f'{out}/f_{rendu}_{i:03d}.png')
json.dump(res, open(f'{out}/resultat_{rendu}.json', 'w'), ensure_ascii=False)
res.sort(key=lambda r: -r[4])
print('écart moyen sur 255 | % de points très différents | planche | cas')
for i, ab, lab, moy, fort in res[:25]: print(f'{moy:6.2f} {fort:6.2f}  #{i:03d} {ab:13s} {lab}')
print('médiane des écarts moyens :', sorted(r[3] for r in res)[len(res) // 2], '| pire :', max(r[3] for r in res))
