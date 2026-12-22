"""Verificador independiente (no usa el código del juego).
Comprueba en assets/casos.json: solución única, plan que gana y que con menos cartas no se puede."""
import json, sys, itertools as it
from collections import Counter

def cumple(t, n):
    k, a, b, c = t; junto = lambda h, s: sum(r[h] == s for r in n)
    return {"en": lambda: n[a][b] == c, "noen": lambda: n[a][b] != c, "solo": lambda: junto(b, n[a][b]) == 1,
            "con": lambda: n[a][c] == n[b][c], "sin": lambda: n[a][c] != n[b][c], "pasa": lambda: b in n[a],
            "nunca": lambda: b not in n[a], "cuantos": lambda: junto(a, b) == c}[k]()

UNARIAS = {"en", "noen", "pasa", "nunca"}
def soluciones(c):
    G, H = len(c["n"]), len(c["n"][0]); R = list(it.permutations(range(c["s"]), H)); out = []
    for k in range(G):                                   # hipótesis: miente k
        op = []
        for p in range(G):
            r = R
            for q, t in [(q, t) for q, t in enumerate(c["d"]) if t[0] in UNARIAS and t[1] == p]:
                r = [x for x in r if cumple(t, {p: x}) != (q == k)]
            for t in c["e"]:
                if t[0] in UNARIAS and t[1] == p: r = [x for x in r if cumple(t, {p: x})]
            op.append(r)
        for n in it.product(*op):
            par = [(h, s) for h in range(H) for s, m in Counter(r[h] for r in n).items() if m == 2]
            if len(par) != 1: continue
            h, s = par[0]
            if n[k][h] != s: continue
            if all(cumple(t, n) for t in c["e"]) and all(cumple(t, n) != (q == k) for q, t in enumerate(c["d"])):
                out.append((k, next(p for p in range(G) if p != k and n[p][h] == s), [list(r) for r in n]))
    return out

def salva(n, k, v, plan):
    n = [list(r) for r in n]; H = len(n[0])
    for h in range(H):
        for t, o, x in sorted(plan, key=lambda j: ["llamada", "retraso", "cerrojo", "apagon"].index(j[0])):
            if x != h: continue
            if t == "llamada": n[o][h] = 0
            elif t == "retraso": n[o] = n[o][:h] + [n[o][h-1]] + n[o][h:-1]
            else:
                for r in n:
                    if t == "apagon" or r[h] == o: r[h] = r[h-1]
        if h == H-1: n[k][h] = n[v][h]
        if n[k][h] == n[v][h] and sum(r[h] == n[v][h] for r in n) == 2: return False
    return True

def opciones(t, c):
    G, H = len(c["n"]), len(c["n"][0])
    return [(t, o, h) for h in range(t != "llamada", H) for o in range({"cerrojo": c["s"], "apagon": 1}.get(t, G))]

J = json.load(open(sys.argv[1] if len(sys.argv) > 1 else "assets/casos.json")); parte = [int(x) for x in sys.argv[2:4]] or [0, 1]
casos = (J["historia"] + J["diarios"])[parte[0]::parte[1]]; bien = 0
for c in casos:
    unica = soluciones(c) == [(c["k"], c["v"], c["n"])]
    gana = [t for t, _, _ in c["g"]] == c["m"] and salva(c["n"], c["k"], c["v"], c["g"])
    menos = any(salva(c["n"], c["k"], c["v"], p) for m in range(len(c["m"])) for q in it.combinations(c["m"], m)
                for p in it.product(*[opciones(t, c) for t in q]))
    if unica and gana and not menos: bien += 1
    else: print("MAL", c["c"], unica, gana, menos)
print(f"{bien}/{len(casos)} casos correctos"); sys.exit(bien != len(casos))
