import os
exec(open('/home/claude/chambre/gen/phil_poil.py').read())
from playwright.sync_api import sync_playwright
from PIL import Image,ImageDraw,ImageFont
css=open('/tmp/rt/a1.py').read().split("css='")[1].split("'\nwith")[0]
_v=str(int(os.path.getmtime('tete_joie.png')))
im=lambda n:f'<image href="file:///home/claude/capy/{n}.png?{_v}" x="0" y="0" width="768" height="1344"/>'
KS,BRN,TN='#2a1410','#885a4b','#d9aa7f'
sp=lambda d,k,w=13:p(d,k,f'stroke="{KS}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"')
def bras_l(d,w=100): # bras levé, patte foncée au bout
    x0,y0,x1,y1,x2,y2=map(float,re.findall(r'-?[\d.]+',d));h=w/2;G=[];D=[]
    B=lambda t:((1-t)**2*x0+2*t*(1-t)*x1+t*t*x2,(1-t)**2*y0+2*t*(1-t)*y1+t*t*y2)
    for q in range(31):
        t=q/30;x,y=B(t);dx=2*(1-t)*(x1-x0)+2*t*(x2-x1);dy=2*(1-t)*(y1-y0)+2*t*(y2-y1);n=math.hypot(dx,dy);k=h*(1-.12*t);G.append((x+dy/n*k,y-dx/n*k));D.append((x-dy/n*k,y+dx/n*k));u=(dx/n,dy/n)
    ux,uy=u;nx,ny=uy,-ux;k=h*.88;T=[]
    # bout de patte : trois doigts ronds
    for q in(1,0,-1): T.append((x2+nx*k*.62*q+ux*(18 if q else 26),y2+ny*k*.62*q+uy*(18 if q else 26)))
    r_=k*.44;bout='L'+'L'.join(f'{G[-1][0]:.1f} {G[-1][1]:.1f}' for _ in(0,))+''.join(f'L{X+nx*r_:.1f} {Y+ny*r_:.1f}A{r_:.1f} {r_:.1f} 0 0 1 {X-nx*r_:.1f} {Y-ny*r_:.1f}' for X,Y in T)
    sd=('M'+'L'.join(f'{X:.1f} {Y:.1f}' for X,Y in G[5:])+bout+'L'+'L'.join(f'{X:.1f} {Y:.1f}' for X,Y in D[::-1][:-8]))
    mx,my=B(.52);pat=f'M{mx+nx*90:.0f} {my+ny*90:.0f}Q{mx+ux*22:.0f} {my+uy*22:.0f} {mx-nx*90:.0f} {my-ny*90:.0f}L{mx-nx*90+ux*200:.0f} {my-ny*90+uy*200:.0f}L{mx+nx*90+ux*200:.0f} {my+ny*90+uy*200:.0f}Z'
    return p(sd+'Z',TN)+l(d,TN,w-10)+clip(sd+'Z',p(pat,BRN))+l(sd,KS,13)
PAS=g(p('M-92 -28H92Q80 68 0 72T-92 -28Z','#3fa861',f'stroke="{KS}" stroke-width="13" stroke-linejoin="round"')+p('M-78 -24H78Q66 52 0 56T-78 -24Z','#fff3e0')+p('M-68 -24H68Q56 40 0 44T-68 -24Z','#ff6672')+''.join(e_(x,y,5,8,KS) for x,y in((-32,-4),(0,-8),(32,-4),(-16,18),(16,18)))+l('M-92 -28H92',KS,13),'translate(514 822) rotate(-6) scale(1.42)')
CAR=g(r(-92,-64,184,128,'#3f6fd8',14,f'stroke="{KS}" stroke-width="13"')+p('M-78 -52H78V52H-78Z','#fff8ea')+l('M0 -56V56',KS,8)+l('M18 -26h42M18 0h42M18 26h24',"#b9a58f",7)+p('M-40 20C-66 2 -62 -22 -48 -22C-43 -22 -40 -18 -40 -15C-40 -18 -37 -22 -32 -22C-18 -22 -14 2 -40 20Z','#f0525c'),'translate(512 850) rotate(-8)')
CRA=g(p('M-9 -78H11V36L1 62L-9 36Z','#ffc53d',f'stroke="{KS}" stroke-width="10" stroke-linejoin="round"')+p('M-9 -78V-94Q1 -106 11 -94V-78Z','#ff8d7a',f'stroke="{KS}" stroke-width="10"'),'translate(604 752) rotate(24)')
def ca(yeux='ligne',bras='normal',sous='',sur=''):
    A_={'normal':im('bras'),'g':im('bras_g'),'aucun':'',
     'salue':im('bras_g')+bras_l('M570 834Q654 816 684 730'),
     'joie':bras_l('M262 806Q186 788 156 704')+bras_l('M570 834Q654 816 684 730'),
     'carnet':CAR+im('bras')+CRA,'pasteque':PAS+im('bras')}[bras]
    return sous+im('nu_'+yeux)+A_+sur
def pl(b,cx,pied,z,om=None,o_=.28): return (e_(cx,pied-2,300*z,42*z,om,f'opacity="{o_}"') if om else '')+g(b,f'translate({cx-373*z:.1f} {pied-1100*z:.1f}) scale({z})')
SOU=l('M330 474Q362 452 400 450',KS,12)
def tc(yeux='ligne',sur=''): return im('tete_'+yeux)+(SOU if yeux=='triste' else '')+sur
VB='108 340 560 460'
rond=lambda y,z=52,sur='':f'<div style="width:{z}px;height:{z}px;border-radius:50%;background:#fff;display:flex;align-items:center;justify-content:center;overflow:hidden;flex:none">{svg(tc(y,sur),z*.86,z*.74,VB)}</div>'
# accessoires, dans le repère de ton image
SERVC=g(r(-74,-34,148,54,'#fff',12,f'stroke="{KS}" stroke-width="11"')+r(-46,-29,24,44,'#ff7d6b')+r(22,-29,24,44,'#ff7d6b'),'translate(366 372) rotate(2)')
BONC=sp('M242 470C246 306 520 296 560 466Q400 420 242 470Z','#3f8fd0')+c(398,322,30,'#ffd45c',f'stroke="{KS}" stroke-width="12"')+sp('M228 452Q396 398 566 450Q580 456 578 474L574 492Q398 446 238 496L228 478Q222 460 228 452Z','#ffd45c')
ECHC=sp('M150 676Q340 806 606 708L616 764Q350 872 128 738Z','#f0525c')+sp('M300 800L380 812L372 948L288 934Z','#d63f4c')+p('M296 900L374 912L372 940L290 928Z','#ffd45c')
CHAC=sp('M176 452Q390 372 616 446Q632 468 604 474Q392 428 190 482Q160 474 176 452Z','#f3c663')+sp('M272 430C278 296 500 284 528 418Q400 396 272 430Z','#ffdc85')+p('M272 420Q400 384 527 408L528 380Q400 356 276 390Z','#f0525c')
LUNC=l('M330 512L232 470',KS,14)+sp('M326 488H430Q438 560 380 562Q324 560 326 488Z','#2b3550')+l('M430 496Q458 482 486 490',KS,14)+l('M346 504L368 536','#7f8fb8',10)
COLC=''.join(MARG for MARG in())
CAPC=sp('M168 660C70 820 10 980 -10 1070Q160 1130 300 1096L560 760L604 712Z','#e0404e');NOEC=sp('M150 670Q350 796 606 706L612 744Q352 844 136 716Z','#f0525c')+c(480,778,24,'#ffd45c',f'stroke="{KS}" stroke-width="11"')
MASC=sp('M262 478Q380 446 500 474Q520 560 470 566Q420 566 396 556Q340 580 290 560Q252 540 262 478Z','#3f56b8',11)+e_(372,518,24,21,'#fff')+c(378,519,12,KS)
COU=sp('M276 392L258 290L326 336L372 268L420 330L484 280L476 380Q380 356 276 392Z','#ffb42e')+c(374,338,12,'#f0525c')
LUNM=l('M328 512L240 474','#e0404e',13)+c(370,519,46,'none','stroke="#e0404e" stroke-width="13"')+l('M414 506Q438 490 466 498','#e0404e',13)
CHIG=c(350,352,54,'#a9b0c4',f'stroke="{KS}" stroke-width="13"')+l('M326 340Q350 356 376 336','#8f97ae',8)+sp('M236 470C262 366 470 350 560 440Q390 392 236 470Z','#a9b0c4')
TABL=p('M160 800Q380 872 612 792L650 1140H96Z','#8a6fd1')+l('M160 800Q380 872 612 792',KS,12)
# pièce avec la tête du capybara
TP='<circle cx="25" cy="25" r="5.200"/><circle cx="46" cy="22.500" r="4.600"/><path d="M19 41C19 29 26 23.500 36 23.500C47 23.500 54 31 54 40C54 49 47 53 37 53C26 53 19 50 19 41Z"/><rect x="38.500" y="31.500" width="13" height="16" rx="6.200" fill="#ffcf4d" opacity=".6"/>'
_p=X['piece'];i=_p.index('<g data-dc-tpl="133"');j=_p.index('</g>',i);X['piece']=_p[:i]+'<g fill="#c47f17">'+TP+_p[j:]
JP="()=>{document.querySelectorAll('g[fill=\"#c47f17\"]').forEach(g=>g.innerHTML=`"+TP+"`)}"
plein='style="position:absolute;left:0;top:0"'
CIEL=lambda P:SJour(P)
def m1(): return svg(SJour(PJ)+pl(ca('content','salue'),195,452,.36,'#1d3b2a'),e=plein)+bulle(195,122,'Coucou ! Moi, c’est Phil’.')+tx(24,500,342,'Prends soin de Phil’,<br>il prendra soin de toi',27,b=700)+tx(40,582,310,'Quelques minutes par jour<br>pour te sentir mieux, à deux.',16,b=500,lh=1.35)+btn(684,'Commencer')+tx(0,765,390,'J’ai déjà un compte',15,b=500,e='text-decoration:underline')
def scene_aff():
    S=r(0,0,390,844,'#c4ecf2')+c(306,346,60,'#dff3e6')+c(306,346,40,'#ffd968')+e_(74,330,48,15,'#e9f9fa')+e_(100,318,28,16,'#e9f9fa')+e_(206,378,34,10,'#e9f9fa')
    for x,y,h in((24,474,76),(56,478,54),(338,474,84),(370,478,60)): S+=pin(x,y,h,'#93d6d2','#93d6d2')
    S+=buisson(440,'#7fd08a','#efe48c',4)+buisson(500,'#5cbd74','#a9e08a',9)
    return S+p('M0 578Q110 548 214 562T390 556V844H0Z','#43a566')+p('M0 578Q110 548 214 562T390 556V565Q290 572 210 571T0 588Z','#62bf7f')+fleur(56,612,'#fff',1.2,'#348a53')+fleur(332,602,'#ffd84f',1.2,'#348a53')+fleur(356,634,'#ff9fb0',1.1,'#348a53')+herbe(92,650,'#62bf7f',1.1)+herbe(300,652,'#62bf7f',1.1)+herbe(30,712,'#62bf7f',1.2)+herbe(352,716,'#62bf7f',1.2)
def m4():
    gh=X['haut'];return svg(scene_aff()+pl(ca('ligne'),195,652,.24,'#1d3b2a'),e=plein)+rondb(16,22,gh[0])+rondb(326,22,gh[-1])+bx(84,24,222,46,'rgba(20,70,60,.13)',17)+bx(88,28,107,38,'#fff',14)+tx(88,37,107,'Pour toi',15.5,'#40241c')+tx(195,37,107,'Favoris',15.5,'#17452f')+bx(121,118,148,32,'rgba(255,255,255,.65)',16)+tx(121,125,148,'Trouver le calme',14,'#17452f')+tx(28,166,334,'Je suis en paix<br>avec moi-même.',33,'#17452f',700)+bx(157,682,76,72,'#d9d6cf',24)+bx(157,682,76,66,'#fff',24,X['coeur'],'display:flex;align-items:center;justify-content:center')+nav(1,'#348a53')
def m7():
    src=e3();  # écran « Se calmer » : même décor, nouvelle mascotte
    a=src.index('<clipPath id="eau">');b=src.index('</g></g>',a)
    S0=src[:a];fin=src[src.index("<path d=\"M62 426"):]
    ph='<clipPath id="eau"><path d="M-10 -10H400V424Q330 446 195 446T-10 424Z"/></clipPath><g clip-path="url(#eau)">'+pl(ca('ligne','aucun',sur=SERVC),195,520,.40)+'</g>'
    s=S0+ph+fin
    # vignettes
    k=s.index('Commencer</div>');t0=s.index('<div style="position:absolute;left:24px;top:664px');t1=s.index('<div style="position:absolute;left:0px;top:733px')
    BA=l('M236 462Q392 408 566 462','#fff',46)+l('M236 462Q392 408 566 462','#5fa8f0',24);BN=sp('M238 470C230 300 420 250 560 330Q640 380 640 470Q600 420 556 452Q400 404 238 470Z','#6d62d6')+c(640,486,26,'#fff',f'stroke="{KS}" stroke-width="10"')+l('M238 470Q400 414 560 458','#fff',36)
    SO=LUNC.replace('#2b3550','#ffb63d').replace('#7f8fb8','#ffe08a')
    v=''
    for x,y,z,kk,q in((24,664,50,'#ffc9a3',tc('rire',BA)),(84,658,58,'#ffe39b',tc('ligne',SO)),(248,658,58,'#4a4fb5',tc('ligne',BN)),(316,664,50,'#a9e0cf',tc('triste'))): v+=bx(x,y,z,z,kk,16,svg(q,z-4,z-8,'100 270 580 520'),'overflow:hidden;display:flex;align-items:center;justify-content:center')
    v+=bx(151,638,88,88,'#fff',28)+bx(155,642,80,80,'#cdf0f3',24,svg(tc('ligne',SERVC),74,66,'100 320 570 480'),'overflow:hidden;display:flex;align-items:center;justify-content:center')
    return s[:t0]+v+s[t1:]
def m8():
    s=e4();a=s.index('<g transform="translate(75 236) scale(1)"');b=s.index('</svg>',a)
    return s[:a]+g(tc('ligne',SERVC),'translate(43 132) scale(.395)')+s[b:]
def m10():
    S=SJour(PJ)
    for x,y,a,k in((60,214,30,'#5cbd74'),(108,168,-40,'#ffb545'),(262,150,60,'#5cbd74'),(330,250,-20,'#ff8d7a'),(322,150,20,'#ffb545'),(92,110,75,'#7fd08a'),(200,92,10,'#ff8d7a')): S+=g(p('M0 11C-8 5 -8 -6 0 -12C8 -6 8 5 0 11Z',k),f'translate({x} {y}) rotate({a})')
    S+=p('M0 456Q0 424 34 424H356Q390 424 390 456V844H0Z','#ffffff')+pl(ca('joie','joie'),195,452,.34,'#d9d3c8',1)
    return svg(S,e=plein)+tx(0,476,390,'Mission accomplie !',28,'#40241c',700)+tx(0,516,390,'Exercice de respiration',16,'#7c7067',500)+f'<div style="position:absolute;left:131px;top:556px">{coin(54)}</div>'+tx(196,560,80,'+20',34,'#40241c',700,al='left')+bx(24,636,342,80,'#efece5',26)+f'<div style="position:absolute;left:36px;top:650px">{rond("joie")}</div>'+tx(100,648,200,'Humeur de Phil’',14,'#40241c',600,al='left')+bx(100,672,250,22,'#fff',11)+bx(103,675,158,16,'#ffb42e',8)+bx(232,675,29,16,'#ff8d5c',8,e='border-radius:0 8px 8px 0')+btn(746,'Voir Phil’')
def m11():
    P=dict(s='#43a566',c='#348a53');s=e6().replace('#45a868',P['s']).replace('#358a55',P['c'])
    a=s.index('<g transform="translate(24 100) scale(.6)"');b=s.index('<rect x="0" y="226"',a)
    mar=g(CHIG.replace('M236','M236')+im('marcelle')+sp('M236 470C262 366 470 350 560 440Q390 392 236 470Z','#a9b0c4')+bras_l('M570 834Q654 816 684 730').replace(TN,'#e4d8c6').replace(BRN,'#8f7272')+TABL+LUNM+im('marcelle_bras'),'translate(8 6) scale(.25)')
    s=s[:a]+'<clipPath id="cpt"><rect x="0" y="0" width="390" height="232"/></clipPath><g clip-path="url(#cpt)">'+mar+'</g>'+s[b:]
    # bandeau premium
    a=s.index('<div style="position:absolute;left:226px;top:276px');b=s.index('<div style="position:absolute;left:326px;top:300px',a)
    s=s[:a]+f'<div style="position:absolute;left:226px;top:270px;width:90px;height:80px;overflow:hidden">{svg(ca("rire",sur=COU),90,96,"60 250 630 672")}</div>'+s[b:]
    ph=lambda q:svg(e_(373,1096,300,40,'#c9c4b8')+q,100,112,'-20 250 780 874')
    L_T=[ph(ca('rire','aucun',sur=ECHC+BONC+im('bras'))),ph(ca('ligne','pasteque',sur=LUNC+CHAC)),ph(ca('ligne',sous=CAPC,sur=NOEC+im('bras')+MASC))]
    for n,(q,x) in enumerate(zip(L_T,(16,139,262))):
        a=s.index(f'<div style="position:absolute;left:{x}px;top:408px');b=s.index('</svg></div>',a)+12
        s=s[:a]+f'<div style="position:absolute;left:{x}px;top:408px;width:112px;display:flex;justify-content:center">{q}</div>'+s[b:]
    return s
def scene_bravo():
    S=r(0,0,390,844,'#aee6f7')+''.join(p(d,'#ffffff','opacity=".28"') for d in('M250 -10H318L150 330H96Z','M352 -10H384L236 330H210Z'))+e_(66,150,44,13,'#eefafd')+e_(88,140,25,14,'#eefafd')+e_(334,130,36,10,'#eefafd')+e_(316,122,20,11,'#eefafd')
    for x,y,h in((24,252,76),(58,256,54),(334,252,80),(368,256,60)): S+=pin(x,y,h,'#8fd3dc','#8fd3dc')
    return S+buisson(216,'#7fd08a','#efe48c',4)+buisson(262,'#5cbd74','#a9e08a',9)+p('M0 312Q90 294 200 302T390 298V844H0Z','#4a86c5')+p('M0 312Q90 294 200 302T390 298V306Q290 311 200 310T0 321Z','#6fa5dc')
def m6(): return None
SC=[('1. Bienvenue',m1),('2. Question','OnbQuestion'),('3. Accueil','A_AccueilVivant'),('4. Affirmations',m4),('5. Catégories','CatD'),('6. Manifester','CahierFin'),('7. Respirer',m7),('8. L’exercice',m8),('9. Après l’exercice','AppBravo'),('10. Mission accomplie',m10),('11. Boutique',m11),('12. Réglages','AppReglages')]
def ajoute(pg,html): pg.evaluate("h=>{const d=document.createElement('div');d.style.cssText='position:absolute;left:0;top:0;width:390px;height:0;z-index:50';d.innerHTML=h;document.body.appendChild(d)}",html)
JS=open('/tmp/rt/dc.py').read().split("JS='''")[1].split("'''")[0]
if __name__=='__main__':
    with sync_playwright() as pw:
        b=pw.chromium.launch(args=['--allow-file-access-from-files'])
        for i,(t,f) in enumerate(SC):
            pg=b.new_page(viewport={'width':390,'height':844},device_scale_factor=2)
            if callable(f):
                open(f'/tmp/rt/t_{i}.html','w').write('<!DOCTYPE html><meta charset="utf-8">'+css+'<style>*{box-sizing:border-box}body{margin:0;width:390px;height:844px;position:relative;overflow:hidden}svg{flex:none;display:block}</style>'+f());pg.goto(f'file:///tmp/rt/t_{i}.html');pg.wait_for_timeout(900)
            else:
                pg.goto('file:///tmp/rt/'+(f if f.startswith('A_') else 'A_'+f)+'.html');pg.wait_for_timeout(1300);pg.evaluate(JP)
                img="([h])=>{const m=document.querySelector('img');const r=m.getBoundingClientRect();const d=document.createElement('div');d.style.cssText=`position:absolute;left:0;top:0;width:390px;height:844px;pointer-events:none`;d.innerHTML=h;m.style.display='none';m.parentElement.style.zIndex=1;document.body.appendChild(d)}"
                if f=='A_AccueilVivant':
                    pg.evaluate(JS,[svg(SJour(PJ)+pl(ca('content','pasteque'),195,414,.26,'#1d3b2a')),PJ,'On goûte ensemble ?',84,rond('content',50)]);pg.evaluate("[...document.querySelectorAll('div')].find(e=>e.style.top=='213px').style.top='168px'")
                if f=='OnbQuestion': pg.evaluate("document.querySelector('img').style.display='none'");ajoute(pg,svg(pl(ca('content'),66,228,.165,'#1d3b2a'),e=plein));pg.evaluate("document.body.querySelector('div>div>div').style.background='#43a566'")
                if f=='AppBravo':
                    pg.evaluate("h=>{document.querySelector('svg').outerHTML=h}",svg(scene_bravo(),e=plein))
                    pg.evaluate("document.querySelector('img').style.display='none'");ajoute(pg,svg(pl(ca('joie','joie'),195,326,.27,'#23415f'),e=plein))
                    for y,q in((494,'joie'),(574,'content'),(654,'triste')): ajoute(pg,f'<div style="position:absolute;left:24px;top:{y-3}px">{rond(q,54)}</div>')
                if f=='CatD': ajoute(pg,f'<div style="position:absolute;left:290px;top:36px;width:84px;height:58px;overflow:hidden">{svg(tc("content",COU),84,78,"90 256 600 557")}</div>')
                if f=='CahierFin':
                    pg.evaluate("h=>{const s=[...document.querySelectorAll('svg')].find(s=>s.innerHTML.includes('M50 16C76 16'));s.innerHTML=h}",'<g fill="#ffd95e"><circle cx="22" cy="26" r="11"/><circle cx="66" cy="18" r="9"/><path d="M8 58C8 32 24 18 48 18C74 18 92 34 92 56C92 78 76 88 50 88C24 88 8 80 8 58Z"/></g><path d="M31 46h13" stroke="#2b45d4" stroke-width="5" stroke-linecap="round"/><rect x="58" y="36" width="29" height="38" rx="13" fill="#2b45d4" opacity=".9"/><path d="M67 48h1M78 47h1M73 54V63M68 67L73 63L78 67" stroke="#ffd95e" stroke-width="4" stroke-linecap="round" stroke-linejoin="round" fill="none"/>')
                    ajoute(pg,svg(pl(ca('content','carnet'),54,758,.135,'#8a2a55',.25),e=plein))
                if f=='AppReglages': ajoute(pg,f'<div style="position:absolute;left:272px;top:30px;width:92px;height:62px;overflow:hidden">{svg(tc("ligne"),92,84,"90 330 600 548")}</div>');pg.evaluate("document.body.querySelector('div>div>div').style.background='#43a566'")
                if f=='CatD': pg.evaluate("document.body.querySelector('div>div>div').style.background='#43a566'")
                pg.wait_for_timeout(500)
            pg.screenshot(path=f'/tmp/rt/t_{i}.png');pg.close()
        b.close()
    Fo=ImageFont.truetype('/usr/share/fonts/truetype/google-fonts/Poppins-Bold.ttf',44)
    for n in range(4):
        o_=Image.new('RGB',(3*780+200,1858),'#f6f2ec');d=ImageDraw.Draw(o_)
        for j in range(3):
            m=Image.open(f'/tmp/rt/t_{n*3+j}.png').convert('RGB');k=Image.new('L',m.size,0);ImageDraw.Draw(k).rounded_rectangle((0,0,779,1687),60,fill=255);x=50+j*830;o_.paste(m,(x,120),k);d.text((x+390,62),SC[n*3+j][0],font=Fo,fill='#40241c',anchor='mm')
        o_.save(f'/home/claude/chambre/ecrans_cles_{n+1}.jpg',quality=92)
    q=[Image.open(f'/home/claude/chambre/ecrans_cles_{n}.jpg').resize((1270,929)) for n in(1,2,3,4)]
    for a in(0,1):
        v=Image.new('RGB',(1270,1858));v.paste(q[a*2],(0,0));v.paste(q[a*2+1],(0,929));v.save(f'/tmp/rt/v{a}.png')
