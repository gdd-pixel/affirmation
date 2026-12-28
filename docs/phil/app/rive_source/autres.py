from anims import *
import importlib.util,sys,os
# ---------------- TÊTE SEULE (respiration)
HEAD=BODY[:iC+1]+[(562,744),(486,770),(384,776),(276,762),(196,718),(157,664)]+BODY[iB:]
iH=HEAD.index((157,664));iH2=HEAD.index((184,585))
def tete(A):
    A.node('zoom','scene',A.w/2,A.h/2)
    A.bone('tete','zoom',0,120);W=lambda x,y:(x-396,y-580-120)
    A.node('oreilleD','tete',*W(478,416));A.shape('oreilleD_f','oreilleD','M-42 6C-42 -24 -24 -44 -4 -44C22 -44 36 -24 33 14Z',BRN,KS,14)
    A.node('crane','tete',*W(0,0))
    A.shape('crane_f','crane',cr(HEAD,True,coins=(iC,)),TN)
    A.shape('crane_o','crane',cr([(196,712),(276,742),(384,754),(486,748),(575,716)])+'L'+cr([(562,744),(486,770),(384,776),(276,762),(196,718)])[1:]+'Z',OMB,fa=.5)
    A.shape('crane_t1','crane',cr(HEAD[:iH+1],coins=(iC,)),None,KS,14);A.shape('crane_t2','crane',cr(HEAD[iH2:]),None,KS,14)
    A.shape('crane_p','crane',['M188 598Q180 612 166 620','M176 634Q170 644 159 649','M185 588L178 591','M566 470L580 474','M344 398L336 396','M364 392L355 389','M384 389L375 387'],None,KS,12)
    face_(A,W)
    for n in('serviette','bandeau','nuit','jaunes','feuille'): A.node(n,'chapeau',opacity=0);frag(A,n,{**CHAP,**LUN}[n])
def tete_anims(A):
    R={('tete','r'):0,('tete','x'):0,('tete','y'):120,('tete','sx'):1,('tete','sy'):1,('oreilleG','r'):0,('oreilleD','r'):0,('joue','sx'):1,('joue','sy'):1,('museau','sx'):1,('museau','sy'):1,('nez','sx'):1,('nez','sy'):1,('bouche','sx'):1,('bouche','sy'):1,('pupille','x'):0,('pupille','y'):0,('larme','o'):0,('oeil','sy'):1}
    B0=lambda:{k:[(0,v)] for k,v in R.items()}
    a=A.anim
    a('repos',5.,mix(B0(),visage((0,'ouvert','sourire')),{('tete','sy'):[(0,1),(2.1,1.018,'sine'),(5,1,'sine')],('tete','sx'):[(0,1),(2.1,1.008,'sine'),(5,1,'sine')],('tete','r'):[(0,0),(2.5,-2),(5,0)],('oreilleG','r'):[(0,0),(3.4,0),(3.48,-14),(3.6,5),(3.72,0)]}),1)
    a('ferme',5.,mix(B0(),visage((0,'ferme','neutre')),{('tete','sy'):[(0,1),(2.1,1.02,'sine'),(5,1,'sine')],('tete','sx'):[(0,1),(2.1,1.009,'sine'),(5,1,'sine')]}),1)
    # inspirer / retenir / expirer : durée 1 s, à étirer à la durée voulue (vitesse)
    a('inspire',4.,mix(B0(),visage((0,'doux','neutre')),{('tete','sy'):[(0,.965),(4,1.055,'sine')],('tete','sx'):[(0,.985),(4,1.045,'sine')],('tete','r'):[(0,4),(4,-6,'sine')],('tete','y'):[(0,128),(4,106,'sine')],('nez','sy'):[(0,1),(.5,1.45,'os'),(3.4,1.35),(4,1)],('nez','sx'):[(0,1),(.5,1.22,'os'),(3.4,1.18),(4,1)],('joue','sx'):[(0,.95),(4,1.25,'sine')],('joue','sy'):[(0,.95),(4,1.2,'sine')],('oreilleG','r'):[(0,-8),(4,10,'sine')],('oreilleD','r'):[(0,8),(4,-10,'sine')],('museau','sx'):[(0,1)]}))
    a('bloque',2.,mix(B0(),visage((0,'doux','sourire')),{('tete','sy'):[(0,1.055),(1,1.047,'sine'),(2,1.055,'sine')],('tete','sx'):[(0,1.045),(1,1.05,'sine'),(2,1.045,'sine')],('tete','r'):[(0,-6)],('tete','y'):[(0,106)],('joue','sx'):[(0,1.3)],('joue','sy'):[(0,1.25)],('oreilleG','r'):[(0,10)],('oreilleD','r'):[(0,-10)]}),1)
    a('expire',4.,mix(B0(),visage((0,'ferme','souffle')),{('tete','sy'):[(0,1.055),(4,.965,'sine')],('tete','sx'):[(0,1.045),(4,.985,'sine')],('tete','r'):[(0,-6),(4,4,'sine')],('tete','y'):[(0,106),(4,128,'sine')],('bouche','sx'):[(0,.7),(.4,1.1,'os'),(3.5,.95),(4,.6)],('bouche','sy'):[(0,.7),(.4,1.1,'os'),(3.5,.95),(4,.6)],('joue','sx'):[(0,1.25),(4,.92,'sine')],('joue','sy'):[(0,1.2),(4,.92,'sine')],('oreilleG','r'):[(0,10),(4,-8,'sine')],('oreilleD','r'):[(0,-10),(4,8,'sine')]}))
    a('bas',2.,mix(B0(),visage((0,'doux','neutre')),{('tete','sy'):[(0,.965),(1,.97,'sine'),(2,.965,'sine')],('tete','sx'):[(0,.985)],('tete','r'):[(0,4)],('tete','y'):[(0,128)],('oreilleG','r'):[(0,-8)],('oreilleD','r'):[(0,8)]}),1)
    for n,(y,b,s,tr) in {'joyeux':('rire','rire',(0,0,0,0),0),'triste':('triste','triste',SOU_T,7),'tendu':('serre','ronchon',(0,0,0,0),0),'surpris':('grand','oh',SOU_S,-3),'dort':('ferme','neutre',NOS,6),'ronchon':('ronchon','ronchon',NOS,-3),'etoile':('etoile','rire',(1,0,-26,-6),-3),'content':('grand','sourire',(1,0,-20,-4),0)}.items():
        D={('tete','sy'):[(0,1),(1.6,1.02,'sine'),(4,1,'sine')],('tete','r'):[(0,tr)]}
        if n=='tendu': D={('tete','x'):[(0,0)]+[(i*.06+.06,(-3,3)[i%2],'lin') for i in range(20)]+[(1.4,0),(4,0)],('tete','r'):[(0,-2)]}
        if n in('joyeux','etoile'): D={('tete','r'):[(0,-5),(.5,5),(1,-5),(1.5,5),(2,-5)],('tete','y'):[(0,120),(.25,108,'os'),(.5,120,'i'),(.75,108,'os'),(1,120,'i'),(1.25,108,'os'),(1.5,120,'i'),(1.75,108,'os'),(2,120,'i')]}
        a(n,2. if n in('joyeux','etoile') else 4.,mix(B0(),visage((0,y,b,s)),D),1)
    a('cligne',4.6,{('oeil','sy'):[(0,1),(1.9,1),(1.97,.06,'i'),(2.02,.06),(2.12,1,'os'),(4.6,1)]},1)
    AC=['rien','serviette','bandeau','nuit','jaunes','feuille']
    for v in AC: a('acc_'+v,.1,{(q,'o'):[(0,float(q==v),'hold')] for q in AC[1:]})
    E=['repos','ferme','inspire','bloque','expire','bas','joyeux','triste','tendu','surpris','dort','ronchon','etoile','content']
    A.sm=SM('Tete',[('etat','nombre',0),('accessoire','nombre',0)],[dict(nom='Etat',debut='repos',etats=[dict(n=q,a=q) for q in E],trans=[('*',q,[('etat',0,i)],220) for i,q in enumerate(E)]),dict(nom='Clignement',debut='c',etats=[dict(n='c',a='cligne')],trans=[]),dict(nom='Accessoire',debut='rien',etats=[dict(n=q,a='acc_'+q) for q in AC],trans=[('*',q,[('accessoire',0,i)],0) for i,q in enumerate(AC)])]);return E
# ---------------- COUCHÉ
def pattes_(A,nage):
    P='M-58 18C-62 -26 -30 -44 8 -40C48 -36 66 -8 60 14C54 34 32 32 26 18C24 38 0 42 -8 22C-20 40 -54 40 -58 18Z'
    for n,x in(('patteA',150),('patteV',520)):
        A.node(n,'sol',x,1086)
        if nage: A.shape(n+'_j',n,'M-34 -90V6H34V-90Z',TN);A.shape(n+'_k',n,'M-34 -40V8M34 -40V8',None,KS,13)
        A.shape(n+'_f',n,P,BRN,KS,13)
def couche(A,nage=False):
    ox,oy=230,-420
    if not nage: A.ell('ombre','scene',290+ox,1104+oy,470,30,'#1d2b2a',fa=.18)
    A.node('sol','scene',ox,oy)
    if not nage: A.node('coussin','sol',opacity=0);frag(A,'coussin',open('coussin.txt').read())
    if nage: pattes_(A,True)
    A.bone('corps','sol',250,1096)
    d='M352 776C270 716 120 706 0 760C-128 826 -170 970 -128 1064Q-120 1096 -84 1096H650Q716 1092 742 1022L640 900Z'
    A.node('c0','corps',-250,-1096)
    A.shape('co_f','c0',d,TN);A.shape('co_o','c0','M-150 1040Q260 1092 742 1026Q716 1092 650 1096H-84Q-120 1096 -128 1064Z',OMB,fa=.62)
    A.shape('co_p','c0',['M-60 850l-5 18','M-36 846l-5 18','M80 800l-5 18','M104 798l-5 18','M-90 980l-5 18','M190 910l-5 18'],None,OMB,10)
    A.shape('co_t','c0','M362 780C276 714 120 706 0 760C-128 826 -170 970 -128 1064Q-120 1096 -84 1096H650Q716 1092 741 1008',None,KS,14)
    A.shape('cuisse','c0','M-84 1088Q-76 950 40 944Q150 950 166 1084',None,KS,13)
    A.bone('tete','sol',470,900);W=lambda x,y:(x+130-470,y+314-900)
    H=BODY[:iC+1]+[(560,740),(470,768),(330,772),(228,730),(200,640),(214,560)]+[(232,495),(256,464)]
    A.node('oreilleD','tete',*W(478,416));A.shape('oreilleD_f','oreilleD','M-42 6C-42 -24 -24 -44 -4 -44C22 -44 36 -24 33 14Z',BRN,KS,14)
    A.node('crane','tete',*W(0,0));A.shape('crane_f','crane',cr(H,True,coins=(iC,)),TN)
    A.shape('crane_t1','crane',cr(BODY[:iC-1]+[(613,690),(604,702)]),None,KS,14);A.shape('crane_t2','crane','M222 524Q236 492 256 464',None,KS,14)
    A.shape('crane_p','crane',['M566 470L580 474','M344 398L336 396','M364 392L355 389','M384 389L375 387'],None,KS,12)
    face_(A,W)
    A.node('nuit','chapeau',opacity=0);frag(A,'nuit',NUIT)
    if not nage: pattes_(A,False)
    if not nage:
        A.node('plaid','sol',opacity=0);frag(A,'plaid',open('plaid.txt').read())
def couche_anims(A,nage=False):
    R={('corps','sx'):1,('corps','sy'):1,('tete','r'):0,('tete','x'):470,('tete','y'):900,('oreilleG','r'):0,('oreilleD','r'):0,('joue','sx'):1,('bouche','sy'):1,('bouche','sx'):1,('nez','sy'):1,('larme','o'):0,('pupille','x'):0,('pupille','y'):0,('patteA','r'):0,('patteV','r'):0,('patteA','x'):150,('patteV','x'):520,('patteA','y'):1086,('patteV','y'):1086,('sol','y'):-420}
    B0=lambda:{k:[(0,v)] for k,v in R.items()};a=A.anim
    a('dort',5.,mix(B0(),visage((0,'ferme','neutre')),{('corps','sy'):[(0,.985),(2.1,1.035,'sine'),(5,.985,'sine')],('corps','sx'):[(0,1),(2.1,1.008,'sine'),(5,1,'sine')],('tete','y'):[(0,906),(2.3,897,'sine'),(5,906,'sine')],('tete','r'):[(0,2),(2.3,0,'sine'),(5,2,'sine')],('oreilleG','r'):[(0,-8),(3.5,-8),(3.58,-22),(3.7,-2),(3.85,-8)],('nez','sy'):[(0,1),(1,1.25),(2.4,1),(5,1)]}),1)
    a('repos',6.,mix(B0(),visage((0,'ouvert','sourire')),{('corps','sy'):[(0,1),(1.3,1.02,'sine'),(3,1,'sine'),(4.3,1.02,'sine'),(6,1,'sine')],('tete','r'):[(0,0),(1.8,0),(2.3,-6),(4,-6),(4.6,0)],('pupille','x'):[(0,3),(1.7,3),(1.85,7,'os'),(4,7),(4.15,3)],('pupille','y'):[(0,0),(1.7,0),(1.85,-6,'os'),(4,-6),(4.15,0)],('oreilleG','r'):[(0,0),(2.2,0),(2.3,-14),(2.42,4),(2.55,0)],('patteV','r'):[(0,0),(4.6,0),(4.75,-12,'os'),(4.9,0,'i'),(5.05,-12,'os'),(5.2,0,'i'),(6,0)]}),1)
    a('reveil',2.2,mix(visage((0,'ferme','neutre'),(.35,'endormi','neutre'),(.8,'serre','baille'),(1.7,'ouvert','sourire')),{('tete','r'):[(0,2),(.8,0),(1.2,-12),(1.6,-10),(2.1,0)],('corps','sy'):[(0,1),(1.2,1.05),(1.7,.98),(2.2,1)],('bouche','sy'):[(0,1),(.8,.4),(1.1,1.1),(1.55,1.05),(1.69,.4),(1.71,1)]}))
    a('caresse',1.6,mix(visage((0,'doux','sourire'),(.8,'rire','sourire'),(1.5,'ouvert','sourire')),{('tete','r'):[(0,0),(.2,5,'os'),(.5,1),(.8,5),(1.1,1),(1.6,0)],('tete','y'):[(0,900),(.2,910),(.5,903),(.8,910),(1.6,900)],('oreilleG','r'):[(0,0),(.14,-28,'os'),(1.2,-22),(1.6,0)],('joue','sx'):[(0,1),(.3,1.3),(1.3,1.3),(1.6,1)]}))
    if nage: # il avance en pédalant sous l'eau, le corps ondule
        a('nage',1.6,mix(B0(),visage((0,'grand','sourire')),{('sol','y'):[(0,-420),(.4,-432,'sine'),(.8,-420,'sine'),(1.2,-432,'sine'),(1.6,-420,'sine')],('tete','r'):[(0,-4),(.8,-1),(1.6,-4)],('tete','y'):[(0,880),(.8,886),(1.6,880)],
          ('patteA','x'):[(0,150)],('patteA','y'):[(0,1146),(.4,1134),(.8,1146),(1.2,1152),(1.6,1146)],('patteA','r'):[(0,-34,'sine'),(.8,38,'sine'),(1.6,-34,'sine')],
          ('patteV','x'):[(0,520)],('patteV','y'):[(0,1146),(.4,1152),(.8,1146),(1.2,1134),(1.6,1146)],('patteV','r'):[(0,38,'sine'),(.8,-34,'sine'),(1.6,38,'sine')]}),1)
    a('cligne',4.6,{('oeil','sy'):[(0,1),(2.9,1),(2.97,.06,'i'),(3.02,.06),(3.12,1,'os'),(4.6,1)]},1);a('vide',.1,{})
    E=['dort','repos']+(['nage'] if nage else []);L=[] if nage else ['rien','coussin','plaid','coussin_plaid'];N=['rien','nuit']
    for v in L: a('d_'+v,.1,{('coussin','o'):[(0,float('coussin' in v),'hold')],('plaid','o'):[(0,float('plaid' in v),'hold')]})
    for v in N: a('n_'+v,.1,{('nuit','o'):[(0,float(v=='nuit'),'hold')]})
    C=[dict(nom='Etat',debut='nage' if nage else 'dort',etats=[dict(n=q,a=q) for q in E],trans=[('*',q,[('etat',0,i)],350) for i,q in enumerate(E)]),dict(nom='Clignement',debut='c',etats=[dict(n='c',a='cligne')],trans=[]),
       dict(nom='Geste',debut='v',etats=[dict(n='v',a='vide')]+[dict(n=q,a=q) for q in('reveil','caresse')],trans=[('*',q,[(q,)],120) for q in('reveil','caresse')]+[(q,'v',[],200,100) for q in('reveil','caresse')]),
       dict(nom='Bonnet',debut='rien',etats=[dict(n=q,a='n_'+q) for q in N],trans=[('*',q,[('bonnet',0,i)],0) for i,q in enumerate(N)])]
    I=[('etat','nombre',2 if nage else 0),('reveil','trigger',0),('caresse','trigger',0),('bonnet','nombre',0)]
    if L: C.append(dict(nom='Decor',debut='rien',etats=[dict(n=q,a='d_'+q) for q in L],trans=[('*',q,[('decor',0,i)],0) for i,q in enumerate(L)]));I.append(('decor','nombre',0))
    A.sm=SM('Couche',I,C)

# pattes de nage dessinées derrière le corps : ordre géré dans couche()
# ---------------- AU LIT, VU DU DESSUS
def lit(A):
    import json
    R=json.load(open('lit.json'));ox,oy=70,-100
    A.node('sol','scene',ox,oy);A.node('fond','sol');frag(A,'fond',R['fond'])
    A.node('phil','sol',380,900);A.node('p0','phil',-380,-900);A.node('pc','p0');frag(A,'pc',R['corps'])
    for n,s in R['faces'].items(): A.node('f_'+n,'p0',opacity=float(n=='ligne_sourire'));frag(A,'f_'+n,s)
    A.node('couv','sol',380,1165);A.node('cv0','couv',-380,-1165);frag(A,'cv0',R['couverture'])
    A.node('pattes','sol');frag(A,'pattes',R['pattes']);return list(R['faces'])
def lit_anims(A,FA):
    a=A.anim
    def f(*ks):
        T={}
        for t,v in ks:
            for n in FA: T.setdefault(('f_'+n,'o'),[]).append((t,float(n==v),'hold'))
        return T
    B0=lambda:{('phil','y'):[(0,900)],('phil','r'):[(0,0)],('phil','sy'):[(0,1)],('couv','sy'):[(0,1)],('pattes','y'):[(0,0)]}
    a('dort',5.,mix(B0(),f((0,'ligne_sourire')),{('couv','sy'):[(0,1),(2.1,1.022,'sine'),(5,1,'sine')],('pattes','y'):[(0,0),(2.1,-9,'sine'),(5,0,'sine')],('phil','y'):[(0,900),(2.1,894,'sine'),(5,900,'sine')],('phil','r'):[(0,0),(2.5,1.2,'sine'),(5,0,'sine')]}),1)
    a('eveille',4.,mix(B0(),f((0,'ouvert_sourire'),(1.9,'ligne_sourire'),(2.02,'ouvert_sourire'),(3.2,'ligne_sourire'),(3.32,'ouvert_sourire')),{('phil','r'):[(0,0),(1,-3),(2,-3),(2.6,3),(3.4,3),(4,0)],('couv','sy'):[(0,1),(2,1.012),(4,1)],('pattes','y'):[(0,0),(2,-5),(4,0)]}),1)
    a('content',2.,mix(B0(),f((0,'joie_sourire')),{('phil','r'):[(0,-3),(.5,3),(1,-3),(1.5,3),(2,-3)],('phil','y'):[(0,900),(.25,888,'os'),(.5,900,'i'),(.75,888,'os'),(1,900,'i'),(1.25,888,'os'),(1.5,900,'i'),(1.75,888,'os'),(2,900,'i')]}),1)
    a('baille',2.2,mix(f((0,'ligne_sourire'),(.4,'doux_baille'),(1.6,'ouvert_sourire')),{('phil','r'):[(0,0),(.9,-5),(1.5,-4),(2.1,0)],('phil','y'):[(0,900),(1,882),(1.6,900)]}));a('vide',.1,{})
    E=['dort','eveille','content']
    A.sm=SM('Lit',[('etat','nombre',0),('baille','trigger',0)],[dict(nom='Etat',debut='dort',etats=[dict(n=q,a=q) for q in E],trans=[('*',q,[('etat',0,i)],250) for i,q in enumerate(E)]),dict(nom='Geste',debut='v',etats=[dict(n='v',a='vide'),dict(n='b',a='baille')],trans=[('*','b',[('baille',)],120),('b','v',[],200,100)])])
