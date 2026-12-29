"""Rend chaque cas de cas.json avec le lecteur officiel de Rive (celui du prototype),
pas à pas, exactement comme l'écran d'essai Flutter.
python reference.py dossier_de_sortie   (demande playwright et Chrome)"""
import sys, os, json, base64
from playwright.sync_api import sync_playwright
ICI = os.path.dirname(os.path.abspath(__file__))
RACINE = os.path.abspath(os.path.join(ICI, '..', '..', '..', '..'))
W, H = 390, 477  # 130 × 159 points, en triple densité
JS = r"""
async function prepare(fichiers){
  window.RV = await rive.RuntimeLoader.awaitInstance();
  window.F = {};
  for (const [k, s] of Object.entries(fichiers)) {
    const u = Uint8Array.from(atob(s), c => c.charCodeAt(0));
    F[k] = await RV.load(u);
  }
  return Object.keys(RV).filter(k => /Fit|Alignment|Instance|makeRenderer/.test(k));
}
function rend(c, W, H){
  const cv = document.createElement('canvas'); cv.width = W; cv.height = H;
  const R = RV.makeRenderer(cv, true);
  const ab = F[c.f].artboardByName(c.ab);
  if (!ab) return {err: 'planche absente'};
  let err = null, sm = null;
  for (const [n, t] of (c.anims || [])) {
    const a = ab.animationByName(n);
    if (!a) { err = 'animation ' + n; continue; }
    const i = new RV.LinearAnimationInstance(a, ab); i.time = t; i.apply(1); i.delete();
  }
  if (c.sm) {
    sm = new RV.StateMachineInstance(ab.stateMachineByName(c.sm), ab);
    const E = {};
    for (let i = 0; i < sm.inputCount(); i++) { const x = sm.input(i); E[x.name] = x; }
    for (const [n, v] of Object.entries(c.set || {})) {
      const x = E[n]; if (!x) { err = 'entrée ' + n; continue; }
      if (typeof v === 'boolean') x.asBool().value = v; else x.asNumber().value = v;
    }
    const total = Math.round(c.t * 60), tir = Math.round((c.at || 0) * 60);
    for (let i = 0; i <= total; i++) {
      if (i === tir) for (const g of (c.fire || [])) { const x = E[g]; if (!x) { err = 'geste ' + g; continue; } x.asTrigger().fire(); }
      const dt = i === 0 ? 0 : 1 / 60;
      if (sm.advanceAndApply) sm.advanceAndApply(dt); else { sm.advance(dt); ab.advance(dt); }
    }
  } else ab.advance(0);
  const ctx = cv.getContext('2d');
  R.clear(); R.save();
  R.align(RV.Fit.contain, RV.Alignment.center, {minX: 0, minY: 0, maxX: W, maxY: H}, ab.bounds);
  ab.draw(R); R.restore(); R.flush && R.flush();
  RV.resolveAnimationFrame && RV.resolveAnimationFrame();
  // fond uni dessous
  const f = document.createElement('canvas'); f.width = W; f.height = H; const g = f.getContext('2d');
  g.fillStyle = '#cfe0ff'; g.fillRect(0, 0, W, H); g.drawImage(cv, 0, 0);
  if (sm) sm.delete(); ab.delete();
  return {err, png: f.toDataURL('image/png').split(',')[1], adv: !!(sm && sm.advanceAndApply)};
}
"""
def main(sortie):
    os.makedirs(sortie, exist_ok=True)
    cas = json.load(open(os.path.join(ICI, 'cas.json')))
    lecteur = open(os.path.join(ICI, '..', 'prototype', 'rive.js')).read()
    fichiers = {f: base64.b64encode(open(os.path.join(RACINE, 'assets/rive_animations', f + '.riv'), 'rb').read()).decode() for f in ('phil', 'marchands', 'effets')}
    with sync_playwright() as pw:
        b = pw.chromium.launch(channel='chrome'); pg = b.new_page()
        soucis = []
        pg.on('pageerror', lambda e: soucis.append(str(e)[:300]))
        pg.set_content('<script>' + lecteur + '</script><script>' + JS + '</script>')
        print('lecteur :', pg.evaluate('f=>prepare(f)', fichiers))
        for i, c in enumerate(cas):
            r = pg.evaluate('([c,w,h])=>rend(c,w,h)', [c, W, H])
            if r.get('err'): print(i, c['lab'], 'SOUCI', r['err'])
            if r.get('png'): open(os.path.join(sortie, f'ref_{i:03d}.png'), 'wb').write(base64.b64decode(r['png']))
            if i == 0: print('advanceAndApply :', r.get('adv'))
        print('erreurs de page :', soucis[:5])
        b.close()
    print(len(cas), 'images dans', sortie)
if __name__ == '__main__':
    main(sys.argv[1])
