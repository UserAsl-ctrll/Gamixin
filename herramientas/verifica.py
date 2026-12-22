"""Verificación independiente (sin numpy ni el generador): relee casos.json y recuenta soluciones."""
import json,re,itertools as it
P=["Ana","Bruno","Clara","Darío"];R=["Cocina","Salón","Jardín","Biblioteca"];H=["21h","22h","23h"]
M=[]
for w in it.product(list(it.permutations(range(4),3)),repeat=4):
    ps=[(h,r,[p for p in range(4) if w[p][h]==r]) for h in range(3) for r in range(4) if sum(w[p][h]==r for p in range(4))==2]
    if len(ps)==1:M.append((w,ps[0]))
def comp(t,yo=None):
    h=H.index(re.search(r"\d\dh",t)[0]); r=next((i for i,x in enumerate(R) if x in t),None)
    if "había" in t:
        n=int(re.search(r"había (\d)",t)[1]); return lambda w:sum(w[p][h]==r for p in range(4))==n
    if "no estuvo" in t:
        p=P.index(t.split()[0]); return lambda w:w[p][h]!=r
    if "a solas" in t: return lambda w:sum(w[p][h]==w[yo][h] for p in range(4))==1
    if "con " in t:
        q=next(i for i,x in enumerate(P) if x in t); return lambda w:w[yo][h]==w[q][h]
    return lambda w:w[yo][h]==r
C=json.load(open("casos.json")); bien=0
for c in C:
    pr=[comp(t) for t in c["pruebas"]]; di=[comp(t,p) for p,t in enumerate(c["dichos"])]; s=[]
    for w,(h,r,par) in M:
        if all(f(w) for f in pr):
            m=[p for p in range(4) if not di[p](w)]
            if len(m)==1 and m[0] in par: s.append((m[0],sum(par)-m[0],h,r,[list(x) for x in w]))
    bien+= s==[(c["asesino"],c["victima"],c["hora"],c["sala"],c["ruta"])]
print(f"casos con solución única confirmada: {bien}/{len(C)}  (mundos: {len(M)})")
