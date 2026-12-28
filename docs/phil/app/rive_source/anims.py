from vetements import *
YEUX=['o_ouvert','o_grand','o_etoile','o_ferme','o_doux','o_rire','o_serre','o_triste','o_ronchon','o_endormi']
BOU=['b_neutre','b_sourire','b_rire','b_triste','b_ronchon','b_oh','b_souffle','b_baille','b_mache']
def visage(*ks):
    "ks : (t, oeil, bouche[, sourcil(o,x,y,r)])"
    T={}
    for k in ks:
        t,y,b=k[:3];s=k[3] if len(k)>3 else (0,0,0,0)
        if y: 
            for q in YEUX: T.setdefault((q,'o'),[]).append((t,float(q=='o_'+y),'hold'))
        if b:
            for q in BOU: T.setdefault((q,'o'),[]).append((t,float(q=='b_'+b),'hold'))
        for pr,v in zip(('o','x','y','r'),(s[0],366+s[1],466+s[2],s[3])): T.setdefault(('sourcil',pr),[]).append((t,v,'hold'))
    return T
SOU_T=(1,2,2,-16);SOU_R=(1,2,10,16);SOU_S=(1,0,-22,0);NOS=(0,0,0,0)
ORG,ORD=0,0
DR=-24                                   # bras droit au repos
def base_pose(t=0):
    P={('saut','y'):OY,('saut','x'):OX,('corps','x'):373,('corps','y'):1092,('corps','r'):0,('corps','sx'):1,('corps','sy'):1,('buste','r'):0,('buste','sx'):1,('buste','sy'):1,('buste','x'):0,('buste','y'):-192,
     ('tete','r'):0,('tete','x'):17,('tete','y'):-200,('oreilleG','r'):0,('oreilleD','r'):0,('brasG','x'):-23,('brasG','y'):-103,('brasG','r'):0,('brasG2','r'):0,('brasG','sx'):1,('brasG_t.trim','t0'):.115,('brasG_t.trim','t1'):.888,
     ('brasD','x'):245,('brasD','y'):-128,('brasD','r'):DR,('brasD2','r'):0,('brasD','sx'):-.80,('brasD_t.trim','t0'):0,('brasD_t.trim','t1'):1,
     ('pupille','x'):0,('pupille','y'):0,('oeil','sy'):1,('museau','sy'):1,('bouche','sx'):1,('bouche','sy'):1,('ombre','sx'):1,('ombre','o'):1,('piedG','r'):0,('piedD','r'):0,('larme','o'):0,('larme','y'):556,('joue','sx'):1,('joue','sy'):1,('nez','sy'):1,
     ('pasteque','o'):0,('carnet','o'):0,('crayon','o'):0,('jambeG','o'):0,('jambeD','o'):0,('piedG','o'):1,('piedD','o'):1}
    return {k:[(t,v)] for k,v in P.items()}
def mix(*ds):
    T={}
    for d in ds:
        for k,v in d.items(): T[k]=v
    return T
def respire(d,a=.016,n=1,sx=1,sy=1,av=0): # respiration : le bas reste au sol, le ventre s'élargit
    T={('corps','sy'):[],('corps','sx'):[]};per=d/n
    for i in range(n): 
        T[('corps','sy')]+=[(i*per,sy),((i+.42)*per,sy+a,'sine')];T[('corps','sx')]+=[(i*per,sx),((i+.42)*per,sx+a*.45,'sine')]
    T[('corps','sy')].append((d,sy));T[('corps','sx')].append((d,sx));return T
def ligne_(k,*v): return {k:list(v)}
def bras_leve_G(t0,t1,dr=0): # le bras se déplie par le bas puis monte : il ne traverse jamais le visage
    r0=226+dr
    return {('brasG','x'):[(t0,-23),(t1,-146,'os')],('brasG','y'):[(t0,-103),(t1,-104,'os')],('brasG','r'):[(t0,0),(t1,r0,'back')],('brasG','sx'):[(t0,1),(t1,1.0)],('brasG2','r'):[(t0,0),((t0+t1)/2,-26),(t1,8,'os')],('brasG_t.trim','t0'):[(t0,.115),(t1,.10)],('brasG_t.trim','t1'):[(t0,.888),(t1,.90)]}
def bras_leve_D(t0,t1,dr=0):
    r0=-226+dr
    return {('brasD','x'):[(t0,245),(t1,206,'os')],('brasD','y'):[(t0,-128),(t1,-104,'os')],('brasD','r'):[(t0,DR),(t1,r0,'back')],('brasD','sx'):[(t0,-.80),(t1,-.98)],('brasD2','r'):[(t0,0),((t0+t1)/2,26),(t1,-8,'os')],('brasD_t.trim','t0'):[(t0,0),(t0+.08,.10)],('brasD_t.trim','t1'):[(t0,1),(t0+.08,.90)]}
REPOS={k:v[0][1] for k,v in base_pose().items()}
def baisse(T,ta,tb): # ramène les pistes de bras à leur repos
    for k,ks in T.items():
        if k[0].startswith('bras'):
            v=REPOS[k]; last=ks[-1][1]
            if k[0].endswith('trim'): ks+=[(tb-.08,last),(tb,v)]
            else: ks+=[(ta,last),(tb,v,'io')]
    return T
def saute(t0,h,dur=.52,avant=.16,apres=.30): # anticipation, envol en parabole, réception
    t1=t0+avant;t2=t1+dur;m=(t1+t2)/2
    return {('saut','y'):[(t0,OY),(t1,OY),(m,OY-h,'grav_b2'),(t2,OY,'grav_h2')],
     ('corps','sy'):[(t0,1),(t1-.02,.90,'os'),(t1+.09,1.07,'os'),(m,1.0),(t2-.04,1.05),(t2+.08,.89,'os'),(t2+.2,1.035),(t2+apres,1)],
     ('corps','sx'):[(t0,1),(t1-.02,1.06,'os'),(t1+.09,.96,'os'),(m,1.0),(t2-.04,.97),(t2+.08,1.075,'os'),(t2+.2,.985),(t2+apres,1)],
     ('ombre','sx'):[(t0,1),(t1,1.04),(m,.72,'grav_b2'),(t2,1.04,'grav_h2'),(t2+apres,1)],('ombre','o'):[(t0,1),(t1,1),(m,.55,'grav_b2'),(t2,1,'grav_h2')],
     ('oreilleG','r'):[(t0,0),(t1,8),(m,-16),(t2,14),(t2+.18,-7),(t2+apres,0)],('oreilleD','r'):[(t0,0),(t1,-8),(m,14),(t2,-14),(t2+.18,7),(t2+apres,0)],
     ('piedG','r'):[(t1,0),(m,14),(t2,0)],('piedD','r'):[(t1,0),(m,12),(t2,0)]}
EASE['grav_b2']=(0.2,.42,.55,1);EASE['grav_h2']=(.45,0,.8,.58)
def enchaine(*ds):
    "colle des pistes qui se suivent dans le temps"
    T={}
    for d in ds:
        for k,v in d.items(): T.setdefault(k,[]);T[k]+=[q for q in v if not T[k] or q[0]>T[k][-1][0]+1e-6]
    return T
def animations(A):
    a=A.anim;B0=base_pose
    # ---------- humeurs (boucles)
    a('triste',5.,mix(B0(),respire(5,.012,1,1.018,.962),visage((0,'triste','triste',SOU_T)),{('tete','r'):[(0,7),(2.1,8.5,'sine'),(5,7,'sine')],('tete','y'):[(0,-190),(2.1,-187),(5,-190)],('tete','x'):[(0,24)],('buste','r'):[(0,2.5)],
      ('oreilleG','r'):[(0,-26),(2.4,-30),(5,-26)],('oreilleD','r'):[(0,26),(2.4,30),(5,26)],('pupille','x'):[(0,0)],('tpu','x'):[(0,0),(1.4,0),(1.7,5),(3.2,5),(3.5,0)],('tpu','y'):[(0,4)],
      ('larme','o'):[(0,0,'lin'),(3.3,0,'lin'),(3.5,1,'lin'),(4.35,1,'lin'),(4.6,0,'lin')],('larme','y'):[(3.3,556,'hold'),(3.5,556),(4.6,640,'i')],('brasG','r'):[(0,8)],('brasD','r'):[(0,-34)]}),1)
    a('ronchon',4.,mix(B0(),respire(4,.014,1,1.01,.985),visage((0,'ronchon','ronchon')),{('tete','r'):[(0,-3),(2.2,-3),(2.5,-5,'os'),(3.6,-5),(4,-3)],('tete','x'):[(0,13)],('oreilleG','r'):[(0,-12),(.5,-12),(.58,-20),(.7,-12)],('oreilleD','r'):[(0,12)],
      ('piedG','r'):[(0,0),(.12,-13,'os'),(.26,0,'i'),(.42,0),(.54,-13,'os'),(.68,0,'i'),(.84,0),(.96,-13,'os'),(1.1,0,'i')],('rpu','x'):[(0,0),(2.2,0),(2.4,-10,'os'),(3.6,-10),(3.8,0)],('joue','sx'):[(0,1.1)],('brasG','r'):[(0,-6)],('brasD','r'):[(0,-30)]}),1)
    a('content',6.,mix(B0(),respire(6,.016,2),visage((0,'ouvert','sourire')),{('tete','r'):[(0,0),(1.6,0),(2.1,-3.5),(3.3,-3.5),(3.9,1.5),(5.2,1.5),(6,0)],('pupille','x'):[(0,0),(1.5,0),(1.62,-6,'os'),(3.3,-6),(3.42,4,'os'),(5.0,4),(5.1,0)],('pupille','y'):[(0,0),(1.5,0),(1.62,-3),(3.3,-3),(3.42,0)],
      ('oreilleG','r'):[(0,0),(4.4,0),(4.48,-15),(4.58,5),(4.68,-9),(4.8,0)],('oreilleD','r'):[(0,0),(2.5,0),(2.58,13),(2.68,-4),(2.8,0)],('buste','r'):[(0,0),(3,.9),(6,0)]}),1)
    a('joyeux',2.4,mix(B0(),visage((0,'grand','sourire',(1,0,-20,-4))),{('corps','sy'):[(0,1),(.3,1.03),(.6,.985),(.9,1.03),(1.2,1),(1.5,1.03),(1.8,.985),(2.1,1.03),(2.4,1)],('corps','sx'):[(0,1),(.3,.99),(.6,1.012),(.9,.99),(1.2,1),(1.5,.99),(1.8,1.012),(2.1,.99),(2.4,1)],
      ('corps','r'):[(0,0),(.6,-2.6),(1.2,0),(1.8,2.6),(2.4,0)],('tete','r'):[(0,0),(.6,-4),(1.2,0),(1.8,4),(2.4,0)],('oreilleG','r'):[(0,4),(.3,-8),(.6,6),(.9,-8),(1.2,4),(1.5,-8),(1.8,6),(2.1,-8),(2.4,4)],('oreilleD','r'):[(0,-4),(.3,8),(.6,-6),(.9,8),(1.2,-4),(1.5,8),(1.8,-6),(2.1,8),(2.4,-4)],
      ('brasG','r'):[(0,0),(.6,-10),(1.2,0),(1.8,8),(2.4,0)],('brasD','r'):[(0,DR),(.6,DR-8),(1.2,DR),(1.8,DR+10),(2.4,DR)]}),1)
    # aux anges : il tape dans ses pattes et sautille
    cl=[];cl2=[]
    for i in range(6): cl+=[(i*.4,-10),(i*.4+.2,14,'os')];cl2+=[(i*.4,DR+10),(i*.4+.2,DR-20,'os')]
    a('aux_anges',2.4,mix(B0(),visage((0,'etoile','rire',(1,0,-26,-6)),(1.2,'rire','rire'),(2.0,'etoile','rire',(1,0,-26,-6))),{('corps','sy'):[(0,.985)]+[(i*.4+.2,1.035,'os') if j else ((i+1)*.4,.985,'i') for i in range(6) for j in(1,0)],('corps','sx'):[(0,1.012)]+[(i*.4+.2,.985,'os') if j else ((i+1)*.4,1.012,'i') for i in range(6) for j in(1,0)],
      ('tete','r'):[(0,-3),(1.2,3),(2.4,-3)],('brasG','r'):cl+[(2.4,-10)],('brasD','r'):cl2+[(2.4,DR+10)],('oreilleG','r'):[(0,-6)]+[(i*.4+.2,8) if j else ((i+1)*.4,-6) for i in range(6) for j in(1,0)],('oreilleD','r'):[(0,6)]+[(i*.4+.2,-8) if j else ((i+1)*.4,6) for i in range(6) for j in(1,0)],('joue','sx'):[(0,1.15)]}),1)
    a('calme',6.,mix(B0(),respire(6,.026,1),visage((0,'doux','sourire')),{('tete','r'):[(0,-1.5),(2.6,-3.5,'sine'),(6,-1.5,'sine')],('brasG','r'):[(0,0),(2.6,-4,'sine'),(6,0,'sine')]}),1)
    a('dort',5.,mix(B0(),respire(5,.032,1,1.012,.972),visage((0,'ferme','neutre')),{('tete','r'):[(0,9),(2.1,6,'sine'),(5,9,'sine')],('tete','y'):[(0,-186),(2.1,-192,'sine'),(5,-186,'sine')],('tete','x'):[(0,26)],('oreilleG','r'):[(0,-12),(3.2,-12),(3.3,-20),(3.45,-12)],('oreilleD','r'):[(0,12)],('buste','r'):[(0,2)],('brasG','r'):[(0,10)],('brasD','r'):[(0,-34)]}),1)
    a('fatigue',5.,mix(B0(),respire(5,.018,1,1.01,.98),visage((0,'endormi','neutre')),{('tete','r'):[(0,2),(2.8,9,'i'),(3.0,1,'os'),(5,2)],('tete','y'):[(0,-198),(2.8,-186,'i'),(3.0,-200,'os'),(5,-198)],('oreilleG','r'):[(0,-10),(3,0),(3.2,-10)],('oreilleD','r'):[(0,10)]}),1)
    # ---------- clignement (couche à part)
    a('cligne',4.6,{('oeil','sy'):[(0,1),(1.9,1),(1.97,.06,'i'),(2.02,.06),(2.12,1,'os'),(3.6,1),(3.67,.06,'i'),(3.71,.06),(3.8,1,'os'),(3.9,1),(3.97,.06,'i'),(4.01,.06),(4.12,1,'os')]},1)
    a('oeil_fixe',.1,{('oeil','sy'):[(0,1)]},1)
    # ---------- gestes
    bd=bras_leve_D(.10,.46,18);bd[('brasD','x')][-1]=(.46,214,'os')
    for i,v in enumerate((2,32,2,32,14)): bd[('brasD','r')].append((.62+i*.17,-226+v,'sine'))
    for i,v in enumerate((-12,14,-12,14,0)): bd[('brasD2','r')].append((.68+i*.17,v,'sine'))
    baisse(bd,1.5,1.95)
    a('coucou',2.1,mix(visage((0,'ouvert','sourire'),(.12,'grand','sourire',(1,0,-20,-4)),(.5,'rire','rire'),(1.55,'grand','sourire')),bd,{('tete','r'):[(0,0),(.4,-6,'back'),(.8,-3),(1.2,-7),(1.6,-4),(2.05,0)],('corps','sy'):[(0,1),(.1,.965),(.34,1.03,'os'),(.6,1),(1.7,1),(1.92,.985),(2.1,1)],('corps','sx'):[(0,1),(.1,1.02),(.34,.99,'os'),(.6,1),(2.1,1)],('oreilleG','r'):[(0,0),(.2,8),(.42,-10),(.6,4),(.8,0)],('corps','r'):[(0,0),(.4,-1.5),(1.5,-1.5),(2.0,0)]}))
    s=saute(0,150);bg=bras_leve_G(.10,.36);bd=bras_leve_D(.10,.36)
    for d,k,v in((bg,('brasG2','r'),(-14,12,-12,10)),(bd,('brasD2','r'),(14,-12,12,-10))): d[k]+=[(.5+i*.12,q) for i,q in enumerate(v)]
    baisse(bg,1.05,1.45);baisse(bd,1.05,1.45)
    a('joie',1.7,mix(s,bg,bd,visage((0,'grand','sourire',(1,0,-20,-4)),(.16,'rire','rire'),(1.3,'grand','sourire')),{('tete','r'):[(0,0),(.12,5),(.42,-7,'os'),(.72,4),(.95,-2),(1.3,0)]}))
    a('caresse',1.8,mix(visage((0,'doux','sourire'),(.9,'rire','sourire'),(1.65,'ouvert','sourire')),{('corps','sy'):[(0,1),(.14,.955,'os'),(.36,1.012),(.55,.975),(.78,1.008),(1.0,.98),(1.3,1.01),(1.8,1)],('corps','sx'):[(0,1),(.14,1.03,'os'),(.36,.994),(.55,1.016),(.78,.997),(1.0,1.012),(1.3,.995),(1.8,1)],
      ('tete','r'):[(0,0),(.2,-8,'os'),(.5,-3),(.8,-8),(1.1,-3),(1.4,-6),(1.8,0)],('tete','y'):[(0,-200),(.16,-190,'os'),(.5,-196),(.8,-191),(1.1,-196),(1.8,-200)],('oreilleG','r'):[(0,0),(.14,-28,'os'),(1.3,-24),(1.5,6),(1.7,0)],('oreilleD','r'):[(0,0),(.14,28,'os'),(1.3,24),(1.5,-6),(1.7,0)],('joue','sx'):[(0,1),(.3,1.3),(1.4,1.3),(1.8,1)],('joue','sy'):[(0,1),(.3,1.25),(1.4,1.25),(1.8,1)]}))
    a('surpris',1.3,mix(visage((0,'grand','oh',SOU_S),(1.1,'ouvert','sourire')),{('saut','y'):[(0,OY),(.08,OY),(.2,OY-46,'grav_b2'),(.32,OY,'grav_h2')],('ombre','sx'):[(0,1),(.08,1),(.2,.9),(.32,1)],('corps','sy'):[(0,1),(.07,.95),(.16,1.07,'os'),(.32,1.02),(.42,.95),(.56,1.02),(1.3,1)],('corps','sx'):[(0,1),(.07,1.03),(.16,.96,'os'),(.42,1.03),(.56,.99),(1.3,1)],('tete','r'):[(0,0),(.2,-8,'os'),(1,-5),(1.3,0)],('oreilleG','r'):[(0,0),(.16,14,'os'),(1,10),(1.3,0)],('oreilleD','r'):[(0,0),(.16,-14,'os'),(1,-10),(1.3,0)],('gpu','sx'):[(0,.6),(.14,1.1,'back'),(.3,1)],('gpu','sy'):[(0,.6),(.14,1.1,'back'),(.3,1)]}))
    a('baille',2.6,mix(visage((0,'endormi','neutre'),(.35,'serre','baille'),(1.75,'endormi','sourire'),(2.45,'ouvert','sourire')),{('tete','r'):[(0,0),(.9,-12,'sine'),(1.5,-12),(2.1,0)],('tete','y'):[(0,-200),(.9,-208),(1.5,-208),(2.1,-200)],('corps','sy'):[(0,1),(1.0,1.045,'sine'),(1.5,1.045),(2.0,.975),(2.6,1)],('corps','sx'):[(0,1),(1.0,.985),(1.5,.985),(2.0,1.015),(2.6,1)],('bouche','sy'):[(0,1),(.35,.35),(.8,1.15,'os'),(1.45,1.1),(1.74,.4),(1.76,1)],('bouche','sx'):[(0,1),(.35,.6),(.8,1.05),(1.74,.7),(1.76,1)],('oreilleG','r'):[(0,0),(.9,-18),(1.6,-16),(2.0,0)],('oreilleD','r'):[(0,0),(.9,18),(1.6,16),(2.0,0)]}))
    m=[];mb=[]
    for i in range(5): m+=[(1.0+i*.24,1),(1.12+i*.24,.72)]
    a('mange',2.8,mix(visage((0,'grand','sourire'),(.5,'ouvert','rire'),(.8,'doux','mache'),(2.3,'rire','sourire')),{('pasteque','o'):[(0,1,'hold')],('objet','y'):[(0,-900),(.35,-900),(.7,-968,'os'),(.86,-968),(1.1,-900)],('objet','x'):[(0,-373),(.35,-373),(.7,-368),(1.1,-373)],('brasG','y'):[(0,-103),(.35,-103),(.7,-170,'os'),(.86,-170),(1.1,-103)],('brasD','y'):[(0,-128),(.35,-128),(.7,-188,'os'),(.86,-188),(1.1,-128)],('tete','r'):[(0,0),(.35,-3),(.72,6,'os'),(.9,6),(1.15,0),(2.0,0),(2.4,-4),(2.8,0)],('bouche','sy'):[(0,1),(1.0,1)]+m[1:]+[(2.25,1)],('joue','sx'):[(0,1),(.9,1),(1.05,1.3),(2.1,1.3),(2.4,1)],('corps','sy'):[(0,1),(2.2,1),(2.35,.975),(2.55,1.012),(2.8,1)]}))
    a('ecrit',3.2,mix(visage((0,'ouvert','sourire')),{('carnet','o'):[(0,1,'hold')],('crayon','o'):[(0,1,'hold')],('tete','r'):[(0,5),(1.9,6),(2.1,-4,'os'),(2.8,-4),(3.2,5)],('tete','y'):[(0,-196)],('pupille','x'):[(0,5),(1.9,5),(2.05,2),(2.8,2),(3,5)],('pupille','y'):[(0,8),(1.9,8),(2.05,-8,'os'),(2.8,-8),(3,8)],
      ('crayon','x'):[(0,592)]+[(.12+i*.12,592+(i%2)*13-(i%4>1)*3) for i in range(14)]+[(1.9,592),(3.2,592)],('crayon','y'):[(0,748)]+[(.12+i*.12,748+((i+1)%2)*9) for i in range(14)]+[(1.9,748),(3.2,748)],('brasD','r'):[(0,DR)]+[(.12+i*.12,DR+(i%2)*4) for i in range(14)]+[(1.9,DR),(3.2,DR)],('corps','sy'):[(0,1),(1.6,1.012),(3.2,1)]}),1)
    a('oui',1.0,{('tete','r'):[(0,0),(.16,9,'os'),(.34,-3),(.52,8),(.72,-1),(1,0)],('tete','y'):[(0,-200),(.16,-191,'os'),(.34,-202),(.52,-192),(.72,-200)],('oreilleG','r'):[(0,0),(.2,-10),(.38,8),(.56,-8),(.8,0)]})
    a('non',1.2,mix(visage((0,'serre','ronchon'),(1.05,'ouvert','sourire')),{('visage','x'):[(0,-390),(.14,-408,'os'),(.32,-376),(.5,-406),(.68,-378),(.9,-390)],('tete','r'):[(0,0),(.14,-3),(.32,3),(.5,-3),(.68,2),(.9,0)],('oreilleG','r'):[(0,0),(.18,8),(.36,-8),(.54,8),(.72,-6),(.95,0)],('oreilleD','r'):[(0,0),(.18,8),(.36,-8),(.54,8),(.72,-6),(.95,0)]}))
    a('eternue',1.8,mix(visage((0,'endormi','oh'),(.75,'serre','rire'),(1.05,'ouvert','oh'),(1.6,'ouvert','sourire')),{('tete','r'):[(0,0),(.3,-6),(.42,-4),(.7,-13,'os'),(.8,13,'i'),(1.05,3),(1.3,0)],('corps','sy'):[(0,1),(.7,1.045),(.82,.92,'i'),(1.05,1.02),(1.3,1)],('corps','sx'):[(0,1),(.7,.985),(.82,1.05,'i'),(1.05,.99),(1.3,1)],('oreilleG','r'):[(0,0),(.7,-10),(.84,30,'os'),(1.1,-8),(1.3,0)],('oreilleD','r'):[(0,0),(.7,10),(.84,-26,'os'),(1.1,8),(1.3,0)],('nez','sy'):[(0,1),(.2,.7),(.35,1),(.5,.7),(.7,1.1),(.8,1)]}))
    s=saute(.55,46,.3,.1,.26)
    a('essaye',1.9,mix(s,visage((0,'ouvert','sourire'),(.5,'grand','oh',SOU_S),(.8,'etoile','rire'),(1.7,'ouvert','sourire')),{('tete','r'):[(0,0),(.22,9,'os'),(.48,9),(.68,-7,'os'),(1.3,-5),(1.9,0)],('pupille','y'):[(0,0),(.15,10),(.45,10),(.5,0)],('buste','r'):[(0,0),(.22,2),(.48,2),(.7,-2),(1.05,2.5),(1.4,-1.5),(1.9,0)],('brasG','r'):[(0,0),(.25,14),(.5,14),(.8,-8),(1.3,-8),(1.9,0)]}))
    a('refuse',1.4,mix(visage((0,'triste','triste',SOU_T),(1.25,'ouvert','sourire')),{('tete','r'):[(0,0),(.4,8),(1.0,8),(1.4,0)],('oreilleG','r'):[(0,0),(.3,-24),(1,-24),(1.4,0)],('oreilleD','r'):[(0,0),(.3,24),(1,24),(1.4,0)],('corps','sy'):[(0,1),(.4,.965),(1,.965),(1.4,1)]}))
    # danse
    bg=bras_leve_G(0,.01);bd=bras_leve_D(0,.01);T=B0()
    D=mix(T,visage((0,'rire','rire')),{('corps','r'):[(0,-5),(.4,5),(.8,-5),(1.2,5),(1.6,-5)],('corps','sy'):[(0,.965)]+[(i*.4+.2,1.045,'os') if j else ((i+1)*.4,.965,'i') for i in range(4) for j in(1,0)],('corps','sx'):[(0,1.03)]+[(i*.4+.2,.975,'os') if j else ((i+1)*.4,1.03,'i') for i in range(4) for j in(1,0)],('tete','r'):[(0,6),(.4,-6),(.8,6),(1.2,-6),(1.6,6)],('oreilleG','r'):[(0,-10),(.2,12),(.4,-10),(.6,12),(.8,-10),(1,12),(1.2,-10),(1.4,12),(1.6,-10)],('oreilleD','r'):[(0,10),(.2,-12),(.4,10),(.6,-12),(.8,10),(1,-12),(1.2,10),(1.4,-12),(1.6,10)]})
    for d in(bg,bd):
        for k,v in d.items(): D[k]=[(0,v[-1][1] if k[0][-1]!='2' else 0)]
    D[('brasG','r')]=[(0,214),(.4,238),(.8,214),(1.2,238),(1.6,214)];D[('brasD','r')]=[(0,-238),(.4,-214),(.8,-238),(1.2,-214),(1.6,-238)]
    a('danse',1.6,D,1)
    # debout, sur deux pattes
    H=-84
    def debout(): 
        d=B0()
        d.update({('buste','y'):[(0,-192)],('jambeG','o'):[(0,1)],('jambeD','o'):[(0,1)],('piedG','o'):[(0,0)],('piedD','o'):[(0,0)],('saut','y'):[(0,OY-88)],('ombre','sx'):[(0,.82)],('jambeG','y'):[(0,-16)],('jambeD','y'):[(0,-16)],('jambeG','x'):[(0,-87)],('jambeD','x'):[(0,83)],('jambeG','r'):[(0,0)],('jambeD','r'):[(0,0)]});return d
    a('debout',4.,mix(debout(),respire(4,.012,1),visage((0,'ouvert','sourire')),{('tete','r'):[(0,0),(2,-2),(4,0)],('brasG','r'):[(0,18)],('brasD','r'):[(0,-46)]}),1)
    # marche : dandinement, un pied porte pendant que l'autre avance
    w=1.0
    a('marche',w,mix(debout(),visage((0,'ouvert','sourire')),{('saut','y'):[(0,OY-88),(.25,OY-102,'os'),(.5,OY-88,'i'),(.75,OY-102,'os'),(1,OY-88,'i')],('corps','r'):[(0,0),(.25,3.4,'sine'),(.5,0,'sine'),(.75,-3.4,'sine'),(1,0,'sine')],('tete','r'):[(0,0),(.25,-3),(.5,0),(.75,3),(1,0)],
      ('jambeG','x'):[(0,-52),(.25,-87,'lin'),(.5,-122,'lin'),(.75,-87),(1,-52)],('jambeG','y'):[(0,-16),(.25,-2),(.5,-16),(.75,-40,'os'),(1,-16,'i')],('jambeG','r'):[(0,-8),(.5,10),(.75,14),(1,-8)],
      ('jambeD','x'):[(0,48),(.25,83),(.5,118),(.75,83,'lin'),(1,48,'lin')],('jambeD','y'):[(0,-16),(.25,-40,'os'),(.5,-16,'i'),(.75,-2),(1,-16)],('jambeD','r'):[(0,10),(.25,14),(.5,-8),(1,10)],
      ('brasG','r'):[(0,34),(.5,2),(1,34)],('brasD','r'):[(0,-30),(.5,-58),(1,-30)],('oreilleG','r'):[(0,-6),(.25,6),(.5,-6),(.75,6),(1,-6)],('oreilleD','r'):[(0,6),(.25,-6),(.5,6),(.75,-6),(1,6)],('ombre','sx'):[(0,.82),(.25,.78),(.5,.82),(.75,.78),(1,.82)]}),1)

    # regard : il suit le doigt
    a('regard_g',.1,{('oeil','x'):[(0,361)]});a('regard_c',.1,{('oeil','x'):[(0,370)]});a('regard_d',.1,{('oeil','x'):[(0,381)]})
    a('regard_h',.1,{('oeil','y'):[(0,510)]});a('regard_m',.1,{('oeil','y'):[(0,519)]});a('regard_b',.1,{('oeil','y'):[(0,528)]})
    a('parle',.5,{('bouche','sy'):[(0,1),(.12,.72),(.25,1.08),(.38,.8),(.5,1)]},1)
    a('sommeil_assis',.1,{})
LISTE={'chapeau':list(CHAP),'lunettes':list(LUN),'cou':list(COUX),'dos':list(DOS),'haut':list(HAUTS)}
HUM=['triste','ronchon','content','joyeux','aux_anges','calme','dort','fatigue','ecrit','danse','debout','marche']
GES=['coucou','joie','caresse','surpris','baille','mange','oui','non','eternue','essaye','refuse']
def tenues(A):
    for cat,L in LISTE.items():
        for v in [None]+L:
            T={}
            if cat!='haut':
                for q in L: T[(q,'o')]=[(0,float(q==v),'hold')]
                if cat=='dos': T[('sangle','o')]=[(0,float(v=='sac'),'hold')]
            else:
                for q in L: T[('h_'+q,'o')]=[(0,float(q==v),'hold')]
                for b in('brasG','brasD'):
                    T[(b+'_m','o')]=[(0,float(bool(v)),'hold')];T[(b+'_mb','o')]=[(0,float(bool(v)),'hold')]
                    if v: T[(b+'_m.fill','c')]=[(0,HAUTS[v][2])]
            A.anim(f't_{cat}_{v or "rien"}',.1,T)
def machine(A,hum=HUM,ges=GES,tenue=True,regard=True):
    A.anim('vide',.1,{})
    E=[('humeur','nombre',2)]+[(q,'trigger',0) for q in ges]+[('parle','bool',False)]
    C=[dict(nom='Humeur',debut='content' if 'content' in hum else hum[0],etats=[dict(n=q,a=q) for q in hum],trans=[('*',q,[('humeur',0,HUM.index(q) if q in HUM else i)],260) for i,q in enumerate(hum)]),
       dict(nom='Clignement',debut='c',etats=[dict(n='c',a='cligne')],trans=[]),
       dict(nom='Geste',debut='v',etats=[dict(n='v',a='vide')]+[dict(n=q,a=q) for q in ges],trans=[('*',q,[(q,)],110) for q in ges]+[(q,'v',[],200,100) for q in ges]),
       dict(nom='Parole',debut='v',etats=[dict(n='v',a='vide'),dict(n='p',a='parle')],trans=[('v','p',[('parle',True)],80),('p','v',[('parle',False)],120)])]
    if regard:
        E+=[('regardX','nombre',0),('regardY','nombre',0)]
        C+=[dict(nom='RegardX',debut='m',etats=[dict(n='m',mix=('regardX',[(-100,'regard_g'),(0,'regard_c'),(100,'regard_d')]))],trans=[]),dict(nom='RegardY',debut='m',etats=[dict(n='m',mix=('regardY',[(-100,'regard_h'),(0,'regard_m'),(100,'regard_b')]))],trans=[])]
    if tenue:
        for cat,L in LISTE.items():
            E.append((cat,'nombre',0));N=['rien']+L
            C.append(dict(nom='Tenue_'+cat,debut='rien',etats=[dict(n=q,a=f't_{cat}_{q}') for q in N],trans=[('*',q,[(cat,0,i)],0) for i,q in enumerate(N)]))
    A.sm=SM('Phil',E,C)
