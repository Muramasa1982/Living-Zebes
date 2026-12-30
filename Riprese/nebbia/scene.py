import sys; sys.path.insert(0,'/root/studio'); from reg import scrivi
P='/root/neb/mp'
own=['varia_suit','gravity_suit','morph_ball','bombs','hi_jump_boots','charge_beam','ice_beam','wave_beam']
def m(d): # corre, salta, atterra, spara
    k=[["",20],["Z",4],["",30],["Z",4],["",26]]
    for i in range(6): k+=[[d,46],[d+"Z",4],[d,12],[d+"X",22],[d,14],[d+"Z",4],[d,26],["Z",4],["",16]]
    return k
S={'nb1':('brinstar/dachora','ToGreenBrinstarMainShaft','R'),'nb2':('brinstar/spore_spawn_kihunters','ToBigPink','R'),'nb3':('norfair/crocomire_speedway','ToCrumbleShaft','R'),'nb4':('crateria/lower_mushrooms','ToGreenBrinstarElevator','L'),'nb5':('brinstar/green_hill_zone','ToMorphBall','L'),'nb6':('crateria/statues_hallway','ToGreenPiratesShaft','R')}
for n,(r,e,d) in S.items():
    for s,p in(('a',P),('b',None)):
        u=scrivi(n+s,r,e,['zebes_awake'],m(d),own,99,mod=p); f=f'/root/film/{n+s}.rec'; t=open(f).read().replace('\\"italian\\"','\\"english\\"'); open(f,'w').write(t)
print(u)
