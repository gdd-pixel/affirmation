"""joue l'app comme une personne : onboarding, missions, boutique, carnet, respiration… et relève toute erreur"""
import sys,json
from playwright.sync_api import sync_playwright
ER=[];LO=[]
def test(W,H,mob=True):
    er=ER;log=LO;er.clear();log.clear()
    with sync_playwright() as pw:
        b=pw.chromium.launch(args=['--allow-file-access-from-files']);cx=b.new_context(viewport={'width':W,'height':H},has_touch=mob,is_mobile=mob,device_scale_factor=1);g=cx.new_page()
        g.on('pageerror',lambda e:er.append(str(e)[:400]));g.on('console',lambda m:er.append('console '+m.text[:300]) if m.type=='error' else None)
        g.goto('file:///home/claude/philo/app/index.html');g.wait_for_timeout(1700)
        g.set_default_timeout(7000)
        def nom(): return g.evaluate("ici.nom")
        def clic(s,t=450):
            q=g.locator(s).last;q.click(timeout=6000);g.wait_for_timeout(t)
        def att(n,ms=9000):
            g.wait_for_function("n=>ici.nom===n",arg=n,timeout=ms);g.wait_for_timeout(420)
        def verif(quand): # boutons visibles hors de l'écran ou recouverts
            r=g.evaluate("""()=>{const o=[];const top=dessus.lastElementChild&&dessus.lastElementChild.querySelector('button')?dessus.lastElementChild:ici.el;for(const b of top.querySelectorAll('button,input')){if(b.closest('.defile'))continue;const r=b.getBoundingClientRect(),s=getComputedStyle(b);if(r.width<2||s.visibility==='hidden'||s.pointerEvents==='none'||s.opacity==='0')continue;const x=r.left+r.width/2,y=r.top+r.height/2;if(x<0||y<0||x>innerWidth||y>innerHeight){o.push('hors écran '+(b.textContent||b.ariaLabel||b.outerHTML).slice(0,40));continue}const e=document.elementFromPoint(x,y);if(e&&!b.contains(e)&&!e.contains(b)&&e!==b)o.push('recouvert '+(b.ariaLabel||b.textContent).slice(0,30)+' par '+e.outerHTML.slice(0,80))}return o}""")
            for x in r: er.append(f'[{quand}] {x}')
        # --- onboarding
        clic('[data-ok]');att('onb');n=0
        while nom()!='paywall' and n<70:
            n+=1
            if nom()=='seance':
                g.evaluate("()=>{const t=ici;}");g.wait_for_function("()=>ici.nom!=='seance'",timeout=40000);g.wait_for_timeout(600);continue
            k=g.evaluate("ET[S.etape]&&ET[S.etape].k");ty=g.evaluate("ET[S.etape]&&(ET[S.etape].ty||(ET[S.etape].m?'multi':'choix'))");verif('onb '+k);log.append(k)
            c='.ecran:last-child [data-c] '
            if k=='firstName': g.locator(c+'[data-n]').fill('Camille');clic(c+'[data-s]')
            elif ty=='choix': g.locator(c+'[data-o]').first.click();g.wait_for_timeout(1000)
            elif ty=='multi': g.locator(c+'[data-o]').first.click();clic(c+'[data-s]')
            elif ty in('soucis','sujets'): g.locator(c+'[data-w]').first.click();g.locator(c+'[data-w]').nth(2).click();clic(c+'[data-s]')
            elif ty=='zodiaque': g.locator(c+'[data-o]').nth(3).click();g.wait_for_timeout(950)
            elif ty=='plan': g.wait_for_timeout(6200)
            elif ty=='promesse':
                q=g.locator(c+'canvas').bounding_box();m=g.mouse;m.move(q['x']+60,q['y']+90);m.down();[m.move(q['x']+60+i*12,q['y']+90+(i%3)*20) for i in range(14)];m.up();g.wait_for_timeout(200);clic(c+'[data-s]')
            elif ty=='offre': clic(c+'[data-g]',1000);clic(c+'[data-s]')
            elif ty=='permis': clic(c+'[data-s]',1200)
            elif ty=='compare': g.locator(c+'[data-k]').first.click();g.wait_for_timeout(300);clic(c+'[data-s]')
            else: clic(c+'[data-s]')
        assert nom()=='paywall',nom();log.append(f'{n} étapes');g.wait_for_timeout(2500);verif('paywall');clic('[data-x]',700)
        clic('.boite [data-f=""]',700);att('entree');att('maison',12000);g.wait_for_timeout(900);verif('visite')
        for _ in range(3): clic('#dessus button',350)
        verif('maison');assert g.evaluate("S.onb&&S.prenom==='Camille'")
        # --- mission likes
        def passe(): # ferme les annonces
            for _ in range(9):
                g.wait_for_timeout(700)
                t=g.evaluate("()=>{const d=dessus.lastElementChild;if(!d||d.classList.contains('toast'))return '';if(d.querySelector('[data-c]')&&d.textContent.includes('Touche le cadeau'))return 'coffre';return d.querySelector('[data-ok]')?'ok':d.querySelector('[data-f]')?'f':'?'}")
                if t=='': break
                verif('annonce')
                if t=='coffre': clic('#dessus [data-c]',1400);clic('#dessus [data-ok]',900)
                elif t=='ok': g.wait_for_timeout(2600);clic('#dessus [data-ok]',900)
                elif t=='f': clic('#dessus [data-f]',500)
        a0=g.evaluate("S.pieces");clic('[data-m=likes]');att('affirmations');g.wait_for_timeout(500);verif('affirmations');z=g.locator('.ecran:last-child [data-z]').bounding_box()
        for i in range(5):
            clic('.ecran:last-child [data-coeur]',300);cx_,cy=z['x']+z['width']/2,z['y']+z['height']*.42;m=g.mouse;m.move(cx_,cy);m.down();m.move(cx_,cy-60,steps=4);m.move(cx_,cy-130,steps=4);m.up();g.wait_for_timeout(500)
        passe();log.append(('likes',g.evaluate("[S.mfait.likes,S.serie,S.pieces]")));assert g.evaluate("S.mfait.likes&&S.serie===1")
        clic('.ecran:last-child [data-v=fav]');verif('favoris');clic('.ecran:last-child [data-cat]');att('categories');verif('categories');clic('[data-c=calme]',900);att('paywall');clic('[data-x]',900);g.wait_for_timeout(300)
        if g.evaluate("!!dessus.querySelector('.boite')"): clic('.boite [data-f=""]',700)
        log.append(('après paywall',nom()));
        if nom()=='categories': clic('.ecran:last-child [data-x]',700)
        clic('.ecran:last-child [data-th]');att('themes');verif('themes');clic('[data-m=nuit]');clic('[data-t=mer]',600);verif('aperçu');clic('#dessus [data-x]',500);clic('.ecran:last-child [data-x]',800)
        # --- respiration (temps accéléré)
        clic('[data-nav=maison]');att('maison');g.wait_for_timeout(700);passe();clic('[data-m=breathing]');att('respirer');g.wait_for_timeout(700);verif('respirer')
        for _ in range(5): g.locator('.ecran:last-child [data-r][data-d="1"]').click();g.wait_for_timeout(950)
        verif('respirer 2');g.evaluate("RY.coherence.ph=[['in',1],['ex',1]];S.minutes=1/15");g.evaluate("va('respirer',{mission:'breathing'},'f')");g.wait_for_timeout(700);g.locator('.ecran:last-child [data-go]').click();att('seance');g.wait_for_timeout(4200);verif('seance');clic('[data-pa]',500);clic('[data-pa]',300);att('bravoresp',15000);g.wait_for_timeout(700);verif('bravo');clic('[data-r="0"]');clic('.ecran:last-child [data-ok]');att('maison');passe();assert g.evaluate("S.mfait.breathing"),'breathing'
        g.evaluate("S.minutes=1")
        # --- carnet : trois pages
        clic('[data-m=manifestations]');att('sommaire',6000);verif('sommaire')
        for i,k in enumerate(('manifestation','gratitude','affirmation')):
            clic(f'.ecran:last-child [data-k={k}]');att('page');g.wait_for_timeout(500);g.locator('.ecran:last-child [data-t="0"]').fill('je vis près de la mer, au calme, et je suis heureuse');verif('page '+k)
            if i==0:
                clic('[data-out=stickers]',500);verif('pochette');clic('#dessus [data-a^="ph:mer"]',700);clic('[data-out=stickers]',500);clic('#dessus [data-a^="im:c_herbier_lav"]',700);clic('[data-out=ruban]',500);clic('#dessus .feuille [data-f]',700);clic('[data-out=papier]',500);g.locator('#dessus [data-f^="d:"]').first.click();g.wait_for_timeout(900);g.locator('#dessus textarea').fill('bientôt');clic('#dessus [data-f=ok]',700)
                q=g.locator('.ecran:last-child .it').first.bounding_box();m=g.mouse;m.move(q['x']+q['width']/2,q['y']+q['height']/2);m.down();m.move(q['x']+q['width']/2-30,q['y']+q['height']/2+40,steps=5);m.up();g.wait_for_timeout(300)
                q=g.locator('.poi[data-p=r]').bounding_box();m.move(q['x']+16,q['y']+16);m.down();m.move(q['x']-10,q['y']+30,steps=5);m.up();g.wait_for_timeout(300)
            clic('.ecran:last-child [data-ok]',900);passe();verif('page gardée');clic('.ecran:last-child [data-x]',700);
            if nom()!='sommaire': g.evaluate("va('sommaire',{},'f')");g.wait_for_timeout(600)
        assert g.evaluate("S.pages.length")==3,g.evaluate("S.pages.length");assert g.evaluate("S.mfait.manifestations"),'manif'
        clic('.ecran:last-child [data-pages]');att('mespages');verif('mes pages');g.locator('[data-id]').last.click();att('page');clic('[data-out=arr]',2600);clic('#dessus [data-f=ok]',600);clic('[data-out=mar]',500);assert g.evaluate("S.pages.some(p=>p.arr)&&S.pages.some(p=>p.mark)")
        clic('.ecran:last-child [data-x]',600);clic('.ecran:last-child [data-x]',600);clic('.ecran:last-child [data-x]',700);att('manifester');verif('couverture');clic('[data-perso]',500);verif('perso');clic('[data-g=c][data-v=vert]',300);clic('[data-g=f][data-v=menthe]',300);clic('[data-x]',700)
        # --- widget : dernière mission, donc coffre
        clic('[data-nav=maison]');att('maison');g.wait_for_timeout(700);clic('[data-m=widget]');att('widgets');verif('widgets');clic('[data-tu]');att('tutow')
        for _ in range(6):
            if nom()!='tutow': break
            verif('tuto');clic('.ecran:last-child [data-ok]',500)
        att('maison');passe();passe();log.append(('fin de journée',g.evaluate("[M.faites(),S.coffre,S.pieces,S.serie]")));assert g.evaluate("S.coffre&&M.faites()===4")
        # --- soins
        for s_ in('mange','danse','sieste','balade'): clic('[data-plus]',500);verif('soins');clic(f'#dessus [data-f={s_}]',1500)
        # --- boutique
        g.evaluate("S.pieces=900;garde()");clic('[data-nav=boutique]');att('boutique');g.wait_for_timeout(600);verif('boutique');g.locator('[data-a="t:hiver"]').click();att('essayage');g.wait_for_timeout(1800);verif('essayage');clic('[data-ok]',900);assert g.evaluate("S.tenue.chapeau")=='bonnet';clic('[data-ok]',500);clic('[data-fin]',700)
        if nom()!='boutique': g.evaluate("va('boutique',{},'f')");g.wait_for_timeout(700)
        clic('[data-o=m]',600);verif('boutique maison');g.locator('[data-a="l:plage"]').scroll_into_view_if_needed();clic('[data-a="l:plage"]',800);verif('lieu');clic('#dessus [data-ok]',900);att('maison');assert g.evaluate("S.lieu")=='plage'
        g.evaluate("va('essayage',{a:'m:monstera'},'f')");g.wait_for_timeout(800);clic('[data-c=rose]',400);clic('[data-ok]',900);att('maison');assert g.evaluate("S.meubles.coin[0]")=='monstera';g.evaluate("S.pieces=5");g.evaluate("va('essayage',{a:'v:chapeau:couronne'},'f')");g.wait_for_timeout(900);clic('[data-ok]',400);assert g.evaluate("S.tenue.chapeau")!='couronne'
        # --- série et jours
        for d in range(2,8):
            g.evaluate("S.decal++;M.jour();va('maison',{},'f')");g.wait_for_timeout(700);g.evaluate("()=>{const m=M.ajd()[0];S.mprog[m]=99;S.mfait[m]=true;FILE.push(m);annonce()}");g.wait_for_timeout(600);passe();assert g.evaluate("S.serie")==d,(d,g.evaluate("[S.serie,S.dernier,jour0()]"))
        log.append(('7 jours',g.evaluate("[S.serie,S.paliers,S.acquis,S.jours]")));assert 7 in g.evaluate("S.paliers")
        g.evaluate("S.decal+=2;M.jour();va('maison',{},'f')");g.wait_for_timeout(600);g.evaluate("()=>{const m=M.ajd()[0];S.mfait[m]=true;FILE.push(m);annonce()}");g.wait_for_timeout(600);passe();log.append(('jour raté, repos',g.evaluate("[S.serie,S.gels]")));assert g.evaluate("S.serie")==8 and g.evaluate("S.gels")==0
        g.evaluate("S.decal+=3;M.jour();va('maison',{},'f')");g.wait_for_timeout(600);g.evaluate("()=>{const m=M.ajd()[0];S.mfait[m]=true;FILE.push(m);annonce()}");g.wait_for_timeout(600);passe();assert g.evaluate("S.serie")==1
        clic('[data-pil=s]',800);att('serie');verif('serie');clic('[data-mo="-1"]',300);clic('[data-gel]',500);verif('repos');clic('#dessus [data-f=""]',500);clic('.ecran:last-child [data-x]',700)
        # --- réglages
        clic('[data-reg]');att('reglages');verif('reglages')
        for l in('profil','notifs','widgets','pratique','cgu','conf','themes'):
            g.locator(f'.ecran:last-child [data-l={l}]').click();att(l);verif(l);clic('.ecran:last-child [data-x]',650)
            if nom()!='reglages': g.evaluate("va('reglages',{},'f')");g.wait_for_timeout(600)
        g.locator('.ecran:last-child [data-l=avis]').click();g.wait_for_timeout(600);verif('avis');clic('#dessus [data-n]',400);g.locator('#dessus textarea').fill('test');clic('#dessus [data-e]',600);clic('#dessus [data-f=ok]',500)
        g.evaluate("va('finessai',{},'f')");g.wait_for_timeout(600);verif('fin essai');clic('[data-ok]',900);clic('[data-ok]',1800);att('merciprem');verif('merci');clic('[data-ok]',800);att('maison');assert g.evaluate("S.premium")
        g.evaluate("va('connexion',{},'f')");g.wait_for_timeout(500);verif('connexion')
        # changements d'écran très rapides : rien ne doit rester
        for i in range(14): g.evaluate("i=>va(['maison','affirmations','manifester','respirer','boutique'][i%5],{},'f')",i);g.wait_for_timeout(90)
        g.wait_for_timeout(900);log.append(('écrans ouverts',g.evaluate("[pile.children.length,vivants.size]")));g.reload();g.wait_for_timeout(1800);log.append(('après relance',g.evaluate("[ici.nom,S.prenom,S.pages.length]")))
        b.close()
    return er,log
if __name__=='__main__':
    for W,H in([(390,844)] if len(sys.argv)<2 else [tuple(map(int,a.split('x'))) for a in sys.argv[1:]]):
        try: e,l=test(W,H)
        except Exception as x: print('ARRÊT',str(x)[:700]);e,l=ER,LO;import traceback;print([f'{q.lineno} {q.line[:160]}' for q in traceback.extract_tb(x.__traceback__) if 'parcours' in q.filename])
        print('==',W,H);[print('  ',x) for x in l[-14:]];print('ERREURS',len(e));[print('  !',x) for x in dict.fromkeys(e)]
