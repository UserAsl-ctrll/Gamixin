"""Generador + verificador de casos. Uso: python3 generador.py [n_casos] [semilla]
Reglas: 4 personas, 4 salas, 3 horas. Nadie repite sala. Solo UNA vez en la noche
quedan dos personas a solas: ese es el crimen. Solo el asesino miente."""
import itertools as it, random, sys, time, json
import numpy as np
P=["Ana","Bruno","Clara","Darío"]; R=["Cocina","Salón","Jardín","Biblioteca"]; H=["21h","22h","23h"]
EN=["en la Cocina","en el Salón","en el Jardín","en la Biblioteca"]
rutas=list(it.permutations(range(4),3))
W=np.array(list(it.product(rutas,repeat=4)),dtype=np.int8)          # [mundo,persona,hora]
occ=np.stack([(W==r).sum(1) for r in range(4)],2)                    # [mundo,hora,sala]
W=W[(occ==2).sum((1,2))==1]; occ=np.stack([(W==r).sum(1) for r in range(4)],2)
N=len(W); _,HC,RC=np.nonzero(occ==2); ix=np.arange(N)
dentro=W[ix,:,HC]==RC[:,None]                                        # pareja del crimen

def frases():
    """(autor|None, texto, vector de verdad). autor None = prueba, siempre cierta."""
    out=[]
    for h in range(3):
        for r in range(4):
            for k in (0,1,3): out.append((None,f"A las {H[h]} había {k} persona{'s'*(k!=1)} {EN[r]}.",occ[:,h,r]==k))
        for p in range(4):
            solo=occ[ix,h,W[:,p,h]]==1
            out.append((p,f"A las {H[h]} yo estaba completamente a solas.",solo))
            for r in range(4):
                v=W[:,p,h]==r
                out.append((p,f"A las {H[h]} yo estaba {EN[r]}.",v))
                out.append((None,f"{P[p]} no estuvo {EN[r]} a las {H[h]}.",~v))
            for q in range(4):
                if q!=p: out.append((p,f"A las {H[h]} yo estaba con {P[q]}.",W[:,p,h]==W[:,q,h]))
    return out
F=frases(); PRUEBAS=[f for f in F if f[0] is None]; DICHOS=[[f for f in F if f[0]==p] for p in range(4)]

def candidatos(dichos,pruebas):
    """Matriz [mundo,asesino] compatible con todo."""
    ok=dentro.copy()
    for p in range(4):
        v=dichos[p][2]
        for k in range(4): ok[:,k]&= (~v if k==p else v)
    for f in pruebas: ok&=f[2][:,None]
    return ok

def simula(w,plan):
    s=[list(x) for x in w]
    for c,a,h in sorted(plan,key=lambda x:x[2]):
        if c=="llamada": s[a][h]=0                    # teléfono en la Cocina
        elif c=="cerrojo":
            for p in range(4):
                if s[p][h]==a: s[p][h]=s[p][h-1]      # se queda donde estaba
        elif c=="retraso": s[a]=s[a][:h]+[s[a][h-1]]+s[a][h:2]
    return s
def gana(w,k,v,plan):
    s=simula(w,plan); pillado=False
    for h in range(3):
        if s[k][h]==s[v][h]:
            if sum(s[p][h]==s[k][h] for p in range(4))==2: return False
            pillado=True
    return pillado
CARTAS={"llamada":[("llamada",p,h) for p in range(4) for h in range(3)],
        "cerrojo":[("cerrojo",r,h) for r in range(4) for h in (1,2)],
        "retraso":[("retraso",p,h) for p in range(4) for h in (1,2)]}

def genera(rng):
    while True:
        i=rng.randrange(N); par=np.nonzero(dentro[i])[0]; k=int(rng.choice(par)); v=int(par.sum()-k)
        w=W[i].tolist(); mano=rng.sample(list(CARTAS),2)
        if any(gana(w,k,v,[c]) for m in mano for c in CARTAS[m]): continue   # 1 carta no basta
        planes=list(it.product(*[CARTAS[m] for m in mano])); buenos=[x for x in planes if gana(w,k,v,x)]
        if not 1<=len(buenos)<=4: continue
        d=[rng.choice([f for f in DICHOS[p] if bool(f[2][i])!=(p==k)]) for p in range(4)]
        pr=[]; ok=candidatos(d,pr)
        while ok.sum()>1 and len(pr)<8:
            ops=[f for f in rng.sample(PRUEBAS,25) if f[2][i]]
            f=min(ops,key=lambda f:(ok&f[2][:,None]).sum()); pr.append(f); ok&=f[2][:,None]
        if ok.sum()!=1 or len(pr)>5: continue
        for f in list(pr):                              # quita pruebas redundantes
            q=[x for x in pr if x is not f]
            if candidatos(d,q).sum()==1: pr=q
        return dict(ruta=w,asesino=k,victima=v,hora=int(HC[i]),sala=int(RC[i]),dichos=[x[1] for x in d],
                    pruebas=[x[1] for x in pr],mano=mano,buenos=buenos,total=len(planes))
if __name__=="__main__":
    n=int(sys.argv[1]) if len(sys.argv)>1 else 1; rng=random.Random(int(sys.argv[2]) if len(sys.argv)>2 else 7)
    t=time.time(); C=[genera(rng) for _ in range(n)]; dt=time.time()-t
    print(f"mundos posibles: {N} | {n} casos en {dt:.1f}s | pruebas por caso: {np.mean([len(c['pruebas']) for c in C]):.1f}"
          f" | acertar el plan al azar: {100*np.mean([len(c['buenos'])/c['total'] for c in C]):.1f}%")
    json.dump(C,open(sys.argv[3] if len(sys.argv)>3 else "casos.json","w"),ensure_ascii=False,indent=1)
    for c in sorted(C,key=lambda c:(len(c['pruebas']),len(c['buenos'])))[:3]:
        print("\nDICEN:",*[f"  {P[p]}: {t}" for p,t in enumerate(c['dichos'])],"PRUEBAS:",*["  "+x for x in c['pruebas']],sep="\n")
        print("CARTAS:",c['mano'],"\nSOLUCIÓN:",P[c['asesino']],"mató a",P[c['victima']],H[c['hora']],R[c['sala']])
        for p in range(4): print("  ",P[p],[R[x] for x in c['ruta'][p]])
        print("PLANES:",c['buenos'],"de",c['total'])
