from autres import *
from effets import *
from face import *
import face
import sys
CHIGF=c(380,318,56,'#a9b0c4',f'stroke="{KS}" stroke-width="13"')+l('M354 306Q380 324 408 302','#8f97ae',8)+sp('M178 476C206 350 554 350 582 476Q380 400 178 476Z','#a9b0c4')
CASQF=sp('M190 474C184 320 270 292 380 292C490 292 576 320 570 474Q380 410 190 474Z','#3f9a67')+sp('M206 456Q380 372 554 456Q600 498 560 506Q380 440 200 506Q160 498 206 456Z','#348a5a')+g(CRA.replace('translate(604 752) rotate(24)','translate(0 0) rotate(64)'),'translate(562 452) scale(.62)')
def marchand(nom,tn,brn,omb,mu,hab):
    import phil,vetements,anims
    sv=(face.TN,face.BRN,face.OMB,face.MU);face.TN,face.BRN,face.OMB,face.MU=tn,brn,omb,mu
    A=Art(nom,900,1100);base_face(A)
    for q,sg in hab.items():
        if q=='haut':
            A.shape('tabl','haut','M40 690L142 676Q250 800 380 802Q510 800 618 676L720 690V1120H40Z',sg,skin=SKIN,m=T7);A.shape('tabl2','haut','M142 676Q250 800 380 802Q510 800 618 676',None,KS,12,skin=SKIN,m=T7);A.clip('haut','corps_f')
            for b in('brasG','brasD'): A.n[b+'_m'].k['opacity']=1;A.n[b+'_mb'].k['opacity']=1;A.n[b+'_m.fill'].k['color']=col(sg)
        else: frag(A,q,g(sg,T7))
    objets_face(A);animations(Rec(A));machine(A,['content','joyeux','triste'],['coucou','joie','surpris','oui','caresse','non'],tenue=False)
    face.TN,face.BRN,face.OMB,face.MU=sv;return A
def tout():
    P=Art('Phil',900,1100);base(P);habille(P);objets(P);animations(P);tenues(P);machine(P)
    PF_=face_complet();TF=Art('PhilTeteFace',700,640);tete_face(TF);r_=RecT(TF);tete_anims(r_)
    T=Art('PhilTete',700,640);tete(T);tete_anims(T)
    C=Art('PhilCouche',1200,760);couche(C);couche_anims(C)
    N=Art('PhilNage',1200,820);couche(N,True);couche_anims(N,True)
    L=Art('PhilLit',900,1140);lit_anims(L,lit(L))
    MA=marchand('Marcelle','#ead9c2','#8f7272','#d3b99c','#b39a92',{'haut':'#8a6fd1','chapeau':CHIGF,'lunettes':LUF['rondes']})
    GU=marchand('Gus','#a9764f','#5b3a30','#8d5c3a','#7b5244',{'haut':'#4d86c9','chapeau':CASQF})
    F=Art('Flamme',400,520);flamme(F);G=Art('Cadeau',480,700);cadeau(G)
    print('phil.riv',compile_([P,PF_,T,TF,C,N,L],'phil.riv'));print('marchands.riv',compile_([MA,GU],'marchands.riv'));print('effets.riv',compile_([F,G],'effets.riv'))
if __name__=='__main__':
    tout()
    from voir import rendre
    rendre('phil.riv',[['PhilCouche','repos',0],['PhilCouche','dort+d_plaid',0],['PhilNage','nage',0],['PhilNage','nage',.4],['PhilNage','nage',.8],['PhilLit','dort',1],['PhilLit','eveille',1],['PhilLit','content',.3],['PhilLit','baille',1]],'/tmp/t/v.png',cols=9,w=200,h=250)
    rendre('effets.riv',[['Flamme','brule',.4],['Flamme','eteinte',0],['Flamme','allume',.28],['Flamme','allume',.46],['Flamme','allume',.9],['Cadeau','attend',1.55],['Cadeau','ouvre',.18],['Cadeau','ouvre',.4],['Cadeau','ouvert',0]],'/tmp/t/v2.png',cols=9,w=200,h=220)
