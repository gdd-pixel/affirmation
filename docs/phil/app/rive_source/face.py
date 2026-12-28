"""Phil' de face : mêmes noms d'os et d'animations que le modèle de trois quarts"""
from anims import *
import anims
D7=-7
CFP='M380 372C492 372 572 430 602 520C620 590 612 650 618 700C654 770 684 850 682 940C678 1060 570 1094 380 1094C190 1094 82 1060 78 940C76 850 106 770 142 700C148 650 140 590 158 520C188 430 268 372 380 372Z'
CFO='M360 372C268 374 188 430 158 520C146 566 142 606 142 640M142 706C106 770 76 850 78 940C82 1060 190 1094 380 1094C570 1094 678 1060 682 940C684 850 654 770 618 700C612 650 620 590 602 520C572 430 492 372 404 372'
T7='translate(-7 0)'
MUPF='M0 -108C62 -108 92 -62 96 6C100 78 62 110 0 110C-62 110 -100 78 -96 6C-92 -62 -62 -108 0 -108Z'
def oreilles2(A,W):
    A.node('oreilleG','tete',*W(206-7,430));A.node('oreilleD','tete',*W(554-7,430))
    for n,q in(('oreilleG',1),('oreilleD',-1)):
        A.node(n+'m',n,scaleX=q);e='M-27 40C-66 16 -70 -26 -46 -46C-20 -64 16 -50 32 -15C16 -5 -14 16 -27 40Z'
        A.shape(n+'_f',n+'m',e,BRN);A.shape(n+'_t',n+'m','M-32 33C-66 14 -70 -26 -46 -46C-20 -64 16 -50 26 -19',None,KS,14);A.shape(n+'_l',n+'m','M-24 -18L-6 -4',None,KS,10)
def face2_(A,W):
    # --- visage
    A.node('visage','tete',*W(0,0));A.shape('museau','visage',MUPF,MU,x=373,y=592)
    A.node('nez','visage',373,548);A.ell('n1','nez',-30,0,14,9,KS,rotation=.38);A.ell('n2','nez',30,0,14,9,KS,rotation=-.38)
    A.node('joue','visage',373,602);
    for q in(-1,1): A.ell(f'jo{q}','joue',q*156,0,38,19,'#ef8f78',fa=.6)
    A.node('bouche','visage',373,612)
    M=lambda n,o=0:A.node(n,'bouche',0,0,opacity=o)
    M('b_neutre');A.shape('bn','b_neutre','M0 -40V16M-30 42L0 16L30 42',None,KS,12)
    M('b_sourire',1);A.shape('bs','b_sourire','M0 -40V-2M-50 -6Q-28 36 0 0Q28 36 50 -6',None,KS,12)
    M('b_rire');A.shape('br0','b_rire','M0 -40V-16',None,KS,12);A.shape('br1','b_rire','M-52 -16H52C52 34 28 58 0 58C-28 58 -52 34 -52 -16Z','#8c2a34',KS,12);A.shape('br2','b_rire','M-28 40Q0 12 28 40Q16 51 0 51Q-16 51 -28 40Z','#fa8c8c')
    M('b_triste');A.shape('bt','b_triste','M0 -40V10M-38 42Q0 6 38 42',None,KS,12)
    M('b_ronchon');A.shape('bg','b_ronchon','M0 -40V10M-40 34Q-22 14 -4 26T40 26',None,KS,12)
    M('b_oh');A.shape('bo0','b_oh','M0 -40V-20',None,KS,12);A.ell('bo1','b_oh',0,16,19,25,'#8c2a34',KS,12)
    M('b_souffle');A.shape('bw0','b_souffle','M0 -40V-14',None,KS,12);A.ell('bw1','b_souffle',0,12,12,12,'#8c2a34',KS,11)
    M('b_baille');A.shape('bb0','b_baille','M0 -40V-26',None,KS,12);A.ell('bb1','b_baille',0,20,34,40,'#8c2a34',KS,12);A.shape('bb2','b_baille','M-23 42Q0 18 23 42Q12 53 0 53Q-12 53 -23 42Z','#fa8c8c')
    M('b_mache');A.shape('bm','b_mache','M0 -40V4M-32 8Q0 32 32 8',None,KS,12)
    # --- yeux : deux
    X=138;A.node('oeil','visage',373,546)
    E=lambda n,o=0:A.node(n,'oeil',0,0,opacity=o)
    def deux(n,par,f):
        for q in(-1,1): f(f'{n}{"g" if q<0 else "d"}',par,q*X,q)
    E('o_ouvert',1);A.node('pupille','o_ouvert')
    def o(n,p,x,q): A.ell(n,p,x,0,20,25,KS);A.ell(n+'1',p,x+7,-9,8,8,'#ffffff');A.ell(n+'2',p,x-7,10,3.8,3.8,'#ffffff')
    deux('pu','pupille',o)
    E('o_grand');A.node('gpu','o_grand')
    def o(n,p,x,q): A.ell(n,p,x,0,27,34,KS);A.ell(n+'1',p,x+9,-13,11,11,'#ffffff');A.ell(n+'2',p,x-9,11,5.5,5.5,'#ffffff');A.ell(n+'3',p,x+10,15,3.2,3.2,'#ffffff')
    deux('gu','gpu',o)
    E('o_etoile');A.node('etp','o_etoile')
    def o(n,p,x,q): A.ell(n,p,x,0,30,37,KS);A.shape(n+'1',p,'M4 -26Q7 -9 23 -6Q7 -3 4 14Q1 -3 -15 -6Q1 -9 4 -26Z','#ffffff',x=x);A.ell(n+'2',p,x-11,19,5,5,'#ffffff')
    deux('et','etp',o)
    E('o_ferme');deux('fe','o_ferme',lambda n,p,x,q:A.shape(n,p,f'M-24 {q*3}L24 {-q*3}',None,KS,14,x=x))
    E('o_doux');deux('do','o_doux',lambda n,p,x,q:A.shape(n,p,'M-27 -6Q0 22 27 -6',None,KS,13,x=x))
    E('o_rire');deux('ri','o_rire',lambda n,p,x,q:A.shape(n,p,'M-29 11C-21 -22 21 -22 29 11',None,KS,13,x=x))
    E('o_serre');deux('se','o_serre',lambda n,p,x,q:A.shape(n,p,f'M{q*20} -18L{-q*16} 0L{q*20} 18',None,KS,13,x=x))
    E('o_triste');A.node('tpu','o_triste')
    def o(n,p,x,q): A.ell(n,p,x,2,23,28,KS);A.ell(n+'1',p,x+8,-9,10,10,'#ffffff');A.ell(n+'2',p,x-8,13,5.5,5.5,'#ffffff');A.ell(n+'3',p,x+8,16,3,3,'#ffffff')
    deux('tr','tpu',o)
    E('o_ronchon');A.node('rpu','o_ronchon');deux('rp','rpu',lambda n,p,x,q:(A.ell(n,p,x,7,20,21,KS),A.ell(n+'1',p,x+6,10,6,6,'#ffffff')))
    deux('rl','o_ronchon',lambda n,p,x,q:(A.shape(n,p,f'M{-36} -36H36V{-16 if q>0 else 6}L-36 {6 if q>0 else -16}Z',TN,x=x),A.shape(n+'1',p,f'M-34 {4 if q>0 else -18}L34 {-18 if q>0 else 4}',None,KS,13,x=x)))
    E('o_endormi');deux('en','o_endormi',lambda n,p,x,q:(A.ell(n,p,x,5,20,20,KS),A.ell(n+'1',p,x+6,10,5,5,'#ffffff'),A.shape(n+'2',p,'M-36 -36H36V3H-36Z',TN,x=x),A.shape(n+'3',p,'M-27 3H27',None,KS,13,x=x)))
    A.node('sourcil','visage',373,486,opacity=0)
    for q,n in((-1,'scG'),(1,'scD')): A.node(n,'sourcil',q*X,0);A.shape(n+'_','%s'%n,'M-27 5Q0 -10 27 5',None,KS,11)
    A.shape('larme','visage','M0 -16C10 0 14 8 14 16A14 14 0 0 1 -14 16C-14 8 -10 0 0 -16Z','#7cc4f4',KS,8,x=226,y=580,opacity=0)
    for n in('cou','lunettes','chapeau'): A.node(n,'tete',*W(0,0))
def base_face(A):
    A.ell('ombre','scene',373+OX,1092+OY,262,24,'#1d2b2a',fa=.20);A.node('saut','scene',OX,OY);A.bone('corps','saut',373,1092)
    for n,x in(('jambeG',286),('jambeD',460)):
        A.node(n,'corps',x-373,-92,opacity=0);q=-1 if n=='jambeG' else 1
        A.shape(n+'_t',n,'M-50 -40H50V70H-50Z',TN);A.shape(n+'_c',n,'M-50 -30V56M50 -30V56',None,KS,13)
        A.shape(n+'_p',n,'M-66 98C-70 60 -44 40 0 40C44 40 70 60 66 98C66 104 58 106 50 106H-50C-58 106 -66 104 -66 98Z',BRN,KS,13);A.shape(n+'_o',n,'M-18 104V86M18 104V86',None,KS,9)
    A.bone('buste','corps',0,-192);A.node('dos','buste',-373,-900);A.bone('tete','buste',0,-200);W=lambda x,y:(x-373,y-700)
    corps=lambda n,d,*a,**k:A.shape(n,'tete',d,*a,skin=SKIN,m=T7,**k)
    corps('corps_f',CFP,TN)
    corps('ventre','M84 985Q230 1056 380 1058Q530 1056 676 985C650 1070 552 1094 380 1094C208 1094 110 1070 84 985Z',OMB,fa=.62)
    corps('poils',['M180 720l-5 19','M560 724l5 19','M584 726l5 19','M150 930v16','M612 900v16','M352 985v14','M404 985v14'],None,OMB,10)
    A.node('haut','tete',*W(0,0))
    corps('corps_t1',CFO,None,KS,14);corps('touffes',['M150 648l-14 21','M142 676l-14 21'],None,KS,13);corps('houppe',['M352 372l-13 -12','M379 369l-6 -16','M406 372l2 -15'],None,KS,10)
    oreilles2(A,W)
    face2_(A,W)
    A.node('objet','buste',-373,-900)
    for n,x,sx,r0 in(('brasD',581,-1,-28),('brasG',165,1,28)):
        A.bone(n,'buste',x-373,-100);A.n[n].k.update(scaleX=sx,rotation=math.radians(r0));A.bone(n+'2',n,60,0)
        sk=([n,n+'2'],lambda X_,Y:[1-sm((X_-36)/50),sm((X_-36)/50)],n);d=cr(ARM,True,coins=(9,));A.shape(n+'_f',n,d,TN,skin=sk)
        A.node(n+'_mm',n);A.shape(n+'_m',n+'_mm','M-34 -70H54Q64 0 50 70H-34Z','#ffffff',None,10,opacity=0);A.shape(n+'_mb',n+'_mm','M56 -60Q66 0 50 60',None,KS,11,opacity=0);A.clip(n+'_mm',n+'_f')
        A.shape(n+'_p',n,cr(PAW,True,coins=(0,6,10)),BRN,skin=sk);A.shape(n+'_t',n,d,None,KS,14,skin=sk,trim=(.115,.888))
    A.node('devant','buste',-373,-900)
    PF='M-58 18C-62 -26 -30 -44 8 -40C48 -36 66 -8 60 14C54 34 32 32 26 18C24 38 0 42 -8 22C-20 40 -54 40 -58 18Z'
    for n,x,q in(('piedD',500,1),('piedG',246,-1)): A.node(n,'corps',x-373,1080-1092);A.node(n+'q',n,scaleX=q);A.shape(n+'_f',n+'q',PF,BRN,KS,14)
# ---------- vêtements, vus de face (repère centré sur 380)
MI=lambda s:s+g(s,'translate(760 0) scale(-1 1)')
CHF={'bonnet':sp('M188 474C182 296 578 296 572 474Q380 420 188 474Z','#3f8fd0')+c(380,300,32,'#ffd45c',f'stroke="{KS}" stroke-width="12"')+sp('M180 454Q380 394 580 454Q592 460 591 478L587 500Q380 444 173 500L169 478Q168 460 180 454Z','#ffd45c'),
'paille':sp('M112 456Q380 372 648 456Q662 474 636 484Q380 420 124 484Q98 474 112 456Z','#f3c663')+sp('M236 430C238 286 522 286 524 430Q380 396 236 430Z','#ffdc85')+p('M237 424Q380 388 523 424L522 392Q380 358 240 392Z','#f0525c'),
'serviette':g(r(-82,-38,164,60,'#ffffff',13,f'stroke="{KS}" stroke-width="11"')+r(-50,-32,26,49,'#ff7d6b')+r(24,-32,26,49,'#ff7d6b'),'translate(380 368)'),
'couronne':sp('M284 396L264 284L332 338L380 262L428 338L496 284L476 396Q380 366 284 396Z','#ffb42e')+c(380,346,13,'#f0525c')+c(322,358,8,'#5fa8f0')+c(438,358,8,'#5fa8f0'),
'nuit':sp('M184 478C186 300 430 232 566 326Q664 398 652 516Q616 442 572 478Q380 414 184 478Z','#6d62d6')+c(652,528,28,'#ffffff',f'stroke="{KS}" stroke-width="10"')+l('M186 474Q380 412 574 474',KS,50)+l('M186 474Q380 412 574 474','#ffffff',30),
'bandeau':l('M176 478Q380 400 584 478',KS,48)+l('M176 478Q380 400 584 478','#5fa8f0',28)+l('M310 436Q380 424 450 436','#cfe6ff',8),
'beret':sp('M178 476C150 366 280 296 424 314C574 332 634 410 590 476Q380 410 178 476Z','#e8564f')+l('M400 312Q404 288 422 280',KS,13),
'fleur':''.join(g(sp('M0 0C-17 -10 -15 -36 0 -36C15 -36 17 -10 0 0Z',k,8),f'translate({x} {y}) rotate({a})') for x,y,k in((286,412,'#ff9fc0'),(380,384,'#ffd45c'),(474,412,'#a99bf2')) for a in range(0,360,72))+''.join(c(x,y,10,'#fff3d6',f'stroke="{KS}" stroke-width="6"') for x,y in((286,412),(380,384),(474,412))),
'feuille':g(sp('M0 0C-46 -14 -58 -58 -34 -92C6 -78 22 -36 0 0Z','#5cbd74',10)+l('M-4 -10Q-18 -46 -30 -76','#2f8a55',7),'translate(384 378) rotate(20)'),
'casque':l('M178 540C150 290 610 290 582 540',KS,40)+l('M178 540C150 290 610 290 582 540','#ff8d7a',20)+MI(sp('M196 492Q148 488 142 548Q142 608 196 604Q218 600 216 548Q216 496 196 492Z','#ff8d7a'))}
VER=lambda d,k,ref:MI(sp(d,k)+(l('M218 528L240 566',ref,10) if ref else '')+l('M194 526L166 508',KS,13))+l('M292 528Q380 498 468 528',KS,13)
LUF={'soleil':VER('M192 512H294Q300 586 244 590Q186 586 192 512Z','#2b3550','#7f8fb8'),'jaunes':VER('M192 512H294Q300 586 244 590Q186 586 192 512Z','#ffb63d','#ffe08a'),
'coeur':MI(sp('M242 600C180 560 188 504 216 504C234 504 242 518 242 530C242 518 250 504 268 504C296 504 304 560 242 600Z','#ff6b8a')+l('M212 522Q204 536 212 550','#ffc2d0',8)+l('M194 526L166 508',KS,13))+l('M294 530Q380 498 466 530',KS,13),
'rondes':MI(c(242,546,50,'none','stroke="#e0404e" stroke-width="13"')+l('M192 540L164 520','#e0404e',13))+l('M291 536Q380 500 469 536','#e0404e',13),
'masque':sp('M160 512Q380 446 600 512Q618 600 546 610Q452 612 424 556Q380 530 336 556Q308 612 214 610Q142 600 160 512Z','#3f56b8',12)+MI(e_(242,548,33,36,'#ffffff')+c(245,550,17,KS)+c(250,543,5.5,'#ffffff'))}
COF={'echarpe':sp('M136 690Q380 806 624 690L632 752Q380 868 128 752Z','#f0525c')+sp('M196 776L284 802L268 950L180 928Z','#d63f4c')+p('M187 890L275 912L270 942L182 920Z','#ffd45c'),
'noeud':sp('M380 752L300 712Q276 754 300 798Z','#8a6fd1')+sp('M380 752L460 712Q484 754 460 798Z','#8a6fd1')+c(380,754,20,'#6f55b8',f'stroke="{KS}" stroke-width="11"')}
DOF={'cape':sp('M150 690C60 850 10 980 0 1084Q380 1140 760 1084C750 980 700 850 610 690Z','#e0404e'),'sac':MI(sp('M130 760Q40 790 44 900Q46 960 110 960Z','#ff9b54'))}
HEMF='M40 690L142 676Q250 800 380 802Q510 800 618 676L720 690V944Q560 1010 380 1012Q200 1010 40 944Z'
raf=lambda k,n=5,y0=790,pas=46,w=22:[(f'M40 {y0+i*pas-40}Q210 {y0+i*pas+14} 380 {y0+i*pas+16}T720 {y0+i*pas-40}',k,w) for i in range(n)]
etf=lambda k:[(f'M{x-9} {y}H{x+9}M{x} {y-9}V{y+9}',k,8) for x,y in((160,820),(250,880),(150,920),(380,860),(510,880),(610,820),(610,920),(300,960),(460,960),(210,770),(550,770))]
HAF={'raye':('#fff1d6',raf('#f0525c'),'#fff1d6'),'mariniere':('#ffffff',raf('#3f6fd8',5,790,46,16),'#ffffff'),'pyjama':('#7f8fdc',etf('#fff1b8'),'#7f8fdc'),'hoodie':('#5cbd74',[('M290 896H470L494 966H266Z','#4aa862',0)],'#5cbd74'),'tricot':('#ff9b54',raf('#ffcf8f',3,820,70,14),'#ff9b54')}
def habille_face(A):
    for cat,D in(('chapeau',CHF),('lunettes',LUF),('cou',COF),('dos',DOF)):
        for n,s in D.items(): A.node(n,cat,opacity=0);frag(A,n,g(s,T7))
    A.node('sangle','cou',opacity=0)
    for i,d in enumerate(('M212 690Q176 800 200 930','M548 690Q584 800 560 930')): A.shape(f'sa{i}','sangle',d,None,KS,40,skin=SKIN,m=T7);A.shape(f'sb{i}','sangle',d,None,'#ff9b54',17,skin=SKIN,m=T7)
    # attache de la cape, devant
    A.shape('cape_n','cape','M0 0H1','#e0404e')
    for n,(k,mot,_) in HAF.items():
        A.node('h_'+n,'haut',opacity=0);A.shape('hf_'+n,'h_'+n,HEMF,k,skin=SKIN,m=T7)
        for i,(d,kk,w) in enumerate(mot): A.shape(f'hm_{n}{i}','h_'+n,d,None if w else kk,kk if w else None,w or 1,skin=SKIN,cap=0,m=T7)
        A.shape('hh_'+n,'h_'+n,['M40 944Q200 1010 380 1012Q560 1010 720 944','M142 676Q250 800 380 802Q510 800 618 676'],None,KS,12,skin=SKIN,m=T7)
    A.clip('haut','corps_f')
def objets_face(A):
    A.node('pasteque','objet',opacity=0);frag(A,'pasteque',PAS.replace('translate(514 822) rotate(-6) scale(1.42)','translate(373 858) scale(1.55)'))
    A.node('carnet','objet',opacity=0);A.node('crayon','devant',604,752,opacity=0)
# ---------- les mêmes animations, adaptées à la vue de face
def adapte(T):
    R={}
    for (n,p_),ks in T.items():
        f=None
        if n=='tete' and p_=='x': f=lambda v:(v-17)*.2
        elif n=='tete' and p_=='r': f=lambda v:v*.75
        elif n=='visage' and p_=='x': f=lambda v:v+17
        elif n=='brasG' and p_=='x': f=lambda v:-208+(v+23)*.122
        elif n=='brasG' and p_=='y': f=lambda v:-100 if v==-104 else v+3
        elif n=='brasG' and p_=='r': f=lambda v:v+28*(1-max(0,min(1,v/226)))
        elif n=='brasD' and p_=='x': f=lambda v:208-(v-245)*.385
        elif n=='brasD' and p_=='y': f=lambda v:-100 if v==-104 else v+28
        elif n=='brasD' and p_=='r': f=lambda v:v-4*(1-max(0,min(1,(-v-24)/202)))
        elif n=='brasD' and p_=='sx': f=lambda v:-1
        elif n=='brasD_t.trim' and p_=='t0': f=lambda v:.115 if v==0 else v
        elif n=='brasD_t.trim' and p_=='t1': f=lambda v:.888 if v==1 else v
        elif n in('oreilleG','oreilleD') and p_=='r': f=lambda v:v*.62
        elif n=='joue': f=lambda v:1+(v-1)*(.25 if p_=='sx' else 1)
        elif n=='larme' and p_=='y': f=lambda v:v+26
        elif n=='oeil' and p_=='x': f=lambda v:v+3
        elif n=='oeil' and p_=='y': f=lambda v:v+27
        elif n=='sourcil' and p_=='x': f=lambda v:373
        elif n=='sourcil' and p_=='y': f=lambda v:v+20
        elif n in('piedD',) and p_=='r': f=lambda v:-v
        elif n=='sourcil' and p_=='r':
            R[('scG','r')]=[(k[0],k[1],*k[2:]) for k in ks];R[('scD','r')]=[(k[0],-k[1],*k[2:]) for k in ks];continue
        elif n=='jambeD' and p_=='x': f=lambda v:v+4
        R[(n,p_)]=[(k[0],f(k[1]),*k[2:]) if f else k for k in ks]
    return R
class Rec: # intercepte animations(A) pour adapter les pistes
    def __init__(s,A): s.A=A
    def anim(s,n,d,T,loop=0,speed=1.):
        T=dict(T)
        if n=='oui': T={('visage','y'):[(0,-700),(.16,-682,'os'),(.34,-704),(.52,-684),(.72,-702),(1,-700)],('tete','y'):T[('tete','y')],('oreilleG','r'):T[('oreilleG','r')],('oreilleD','r'):[(k[0],-k[1],*k[2:]) for k in T[('oreilleG','r')]]}
        if n in('ecrit','marche'): return
        T=adapte(T)
        if n=='aux_anges': # il tape dans ses pattes, bien au centre
            T[('brasG','r')]=[(k[0],k[1]-14,*k[2:]) for k in T[('brasG','r')]];T[('brasD','r')]=[(k[0],k[1]+14,*k[2:]) for k in T[('brasD','r')]]
        s.A.anim(n,d,T,loop,speed)
def face_complet(nom='PhilFace'):
    A=Art(nom,900,1100);base_face(A);habille_face(A);objets_face(A);animations(Rec(A))
    # marche vue de face : dandinement
    T=adapte(mix(base_pose(),visage((0,'ouvert','sourire'))));w=1.
    T.update({('jambeG','o'):[(0,1)],('jambeD','o'):[(0,1)],('piedG','o'):[(0,0)],('piedD','o'):[(0,0)],('saut','y'):[(0,OY-88),(.25,OY-100,'os'),(.5,OY-88,'i'),(.75,OY-100,'os'),(1,OY-88,'i')],('corps','r'):[(0,0),(.25,4.5,'sine'),(.5,0,'sine'),(.75,-4.5,'sine'),(1,0,'sine')],('tete','r'):[(0,0),(.25,-4),(.5,0),(.75,4),(1,0)],('jambeG','x'):[(0,-87)],('jambeD','x'):[(0,87)],('jambeG','r'):[(0,0)],('jambeD','r'):[(0,0)],
      ('jambeG','y'):[(0,-14),(.25,-44,'os'),(.5,-14,'i'),(1,-14)],('jambeD','y'):[(0,-14),(.5,-14),(.75,-44,'os'),(1,-14,'i')],('brasG','r'):[(0,28),(.25,50),(.5,28),(.75,14),(1,28)],('brasD','r'):[(0,-28),(.25,-14),(.5,-28),(.75,-50),(1,-28)],('oreilleG','r'):[(0,-6),(.25,6),(.5,-6),(.75,6),(1,-6)],('oreilleD','r'):[(0,6),(.25,-6),(.5,6),(.75,-6),(1,6)],('ombre','sx'):[(0,.82)]})
    A.anim('marche',1.,T,1);A.anim('ecrit',.5,T,1)
    H=anims.HAUTS;anims.HAUTS=HAF;tenues(A);anims.HAUTS=H;machine(A);return A
def tete_face(A):
    "tête seule, de face, pour la respiration et les pastilles d'humeur"
    A.node('zoom','scene',A.w/2,A.h/2);A.bone('tete','zoom',0,120);W=lambda x,y:(x-373,y-580-120)
    HF='M380 372C492 372 572 430 602 520C620 590 616 644 606 686C588 762 482 790 380 790C278 790 172 762 154 686C144 644 140 590 158 520C188 430 268 372 380 372Z'
    A.node('crane','tete',*W(0,0));A.shape('crane_f','crane',HF,TN,m=T7);A.shape('crane_o','crane','M160 704Q250 762 380 764Q510 762 600 704C580 768 480 790 380 790C280 790 180 768 160 704Z',OMB,fa=.5,m=T7)
    A.shape('crane_t','crane',HF,None,KS,14,m=T7);A.shape('crane_p','crane',['M352 372l-13 -12','M379 369l-6 -16','M406 372l2 -15'],None,KS,10,m=T7)
    oreilles2(A,W);face2_(A,W)
    for n in('serviette','bandeau','nuit','jaunes','feuille'): A.node(n,'chapeau',opacity=0);frag(A,n,g({**CHF,**LUF}[n],T7))
class RecT:
    def __init__(s,A): s.A=A
    def anim(s,n,d,T,loop=0,speed=1.):
        T=dict(T)
        if n not in('non',) and ('tete','x') in T: T={k:v for k,v in T.items() if k!=('tete','x')}
        T=adapte(T)
        if n in('inspire','bloque','expire','bas'): # de face : la tête ne penche pas, elle monte et descend
            T[('tete','r')]=[(0,0)]
        s.A.anim(n,d,T,loop,speed)
    def __setattr__(s,k,v): 
        object.__setattr__(s,k,v)
        if k=='sm': s.A.sm=v
if __name__=='__main__':
    import sys
    A=face_complet();print(compile_([A],'/tmp/t/essai.riv'))
    from voir import rendre
    c1=[('content',0),('triste',1),('triste',3.8),('ronchon',.12),('joyeux',.6),('aux_anges',0),('aux_anges',.2),('aux_anges',1.4),('calme',2),('dort',2),('fatigue',2.8),('baille',1),('surpris',.2),('coucou',.62),('coucou',.79),('joie',.12),('joie',.42),('caresse',.2),('mange',.2),('mange',.75),('eternue',.83),('essaye',.9),('refuse',.6),('non',.32),('oui',.16),('debout',0),('marche',.25),('danse',0),('danse',.4)]
    rendre('/tmp/t/essai.riv',[['PhilFace',('content+'+a) if a not in HUM else a,t,a+' '+str(t)] for a,t in c1],'/tmp/t/v.png',cols=10,w=200,h=245)
    rendre('/tmp/t/essai.riv',[['PhilFace','content+t_%s_%s'%(c_,k),0,k] for c_,L in LISTE.items() for k in L],'/tmp/t/v2.png',cols=10,w=200,h=245)
