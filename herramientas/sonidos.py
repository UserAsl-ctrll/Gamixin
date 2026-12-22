"""Crea los sonidos del juego (solo biblioteca estandar)."""
import math, random, struct, wave
R = 22050
def guarda(n, x):
    m = max(abs(v) for v in x) or 1
    with wave.open(f"assets/sonidos/{n}.wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
        w.writeframes(b"".join(struct.pack("<h", int(v / m * 23000)) for v in x))
def tono(f, d, caida=5, arm=((1, 1), (2, .35), (3, .12)), ini=0.0):
    x = [0.0] * int(R * (ini + d))
    for i in range(int(R * d)):
        t = i / R; e = min(1, t / .006) * math.exp(-caida * t) * min(1, (d - t) / .03)
        x[int(R * ini) + i] = e * sum(a * math.sin(2 * math.pi * f * k * t) for k, a in arm)
    return x
def suma(*xs):
    return [sum(x[i] for x in xs if i < len(x)) for i in range(max(map(len, xs)))]
for i, f in enumerate([523.25, 392.0, 440.0, 329.63, 587.33]):        # una nota por personaje
    guarda(f"nota{i}", tono(f, .5, 8))
guarda("carta", tono(196, .22, 18, ((1, 1), (2.7, .5), (5.1, .2))))
guarda("peligro", suma(tono(62, .3, 14, ((1, 1), (2, .5))), tono(55, .4, 12, ((1, 1), (2, .5)), .2)))
guarda("encaja", suma(*[tono(f, .9, 4, ini=i * .09) for i, f in enumerate([329.63, 440, 523.25, 659.25])]))
guarda("campana", suma(tono(220, 2.2, 2, ((1, 1), (2.4, .6), (3.9, .4), (5.4, .2)))))
guarda("salvada", suma(*[tono(f, 1.4, 2.6, ini=i * .12) for i, f in enumerate([392, 523.25, 659.25, 783.99, 1046.5])]))
