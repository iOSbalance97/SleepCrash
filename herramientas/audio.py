# Genera la música y los efectos de SleepCrash (todo sintetizado, sin derechos de nadie).
import numpy as np, wave, sys, os
SR = 22050
OUT = sys.argv[1]
rng = np.random.default_rng(7)

def guardar(nombre, x, vol=0.9):
    x = np.asarray(x, dtype=np.float64)
    m = np.max(np.abs(x)) or 1.0
    x = np.clip(x / m * vol, -1, 1)
    with wave.open(os.path.join(OUT, nombre + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())

def f(m): return 440.0 * 2 ** ((m - 69) / 12)
def t_(d): return np.arange(int(d * SR)) / SR

def campana(m, d, v=1.0):
    t = t_(d); fr = f(m)
    return v * (np.sin(2*np.pi*fr*t) + 0.35*np.sin(2*np.pi*fr*2.76*t)*np.exp(-t*6) + 0.2*np.sin(2*np.pi*fr*5.4*t)*np.exp(-t*12)) * np.exp(-t*3.2) * np.minimum(t*400, 1)

def pizz(m, d, v=1.0):
    t = t_(d); fr = f(m)
    tri = 2*np.abs(2*((fr*t) % 1) - 1) - 1
    return v * (0.7*tri + 0.5*np.sin(2*np.pi*fr*t)) * np.exp(-t*9) * np.minimum(t*600, 1)

def bajo(m, d, v=1.0):
    t = t_(d); fr = f(m)
    return v * (np.sin(2*np.pi*fr*t) + 0.3*np.sin(4*np.pi*fr*t)) * np.exp(-t*3.5) * np.minimum(t*300, 1)

def pad(ms, d, v=1.0):
    t = t_(d); x = 0
    for m in ms:
        fr = f(m)
        x = x + np.sin(2*np.pi*fr*t + 0.3*np.sin(2*np.pi*5*t)) + 0.2*np.sin(2*np.pi*fr*2*t)
    env = np.minimum(t/0.4, 1) * np.minimum((d - t)/0.4, 1)
    return v * x / len(ms) * env

def bombo(d=0.3, v=1.0):
    t = t_(d); fr = 110*np.exp(-t*18) + 45
    return v * np.sin(2*np.pi*np.cumsum(fr)/SR) * np.exp(-t*10)

def chas(d=0.08, v=1.0):
    t = t_(d); n = rng.standard_normal(len(t))
    n = np.diff(n, prepend=0)  # agudo
    return v * n * np.exp(-t*60)

def caja(d=0.18, v=1.0):
    t = t_(d); n = rng.standard_normal(len(t))
    return v * (0.7*n*np.exp(-t*22) + 0.5*np.sin(2*np.pi*190*t)*np.exp(-t*30))

def mezclar(pista, x, inicio):
    i = int(inicio * SR); n = len(pista)
    idx = (np.arange(len(x)) + i) % n   # las colas dan la vuelta: bucle perfecto
    np.add.at(pista, idx, x)

def cancion(nombre, bpm, compases, acordes, escala, raiz, estilo, vol=0.8):
    negra = 60 / bpm
    dur = compases * 4 * negra
    pista = np.zeros(int(dur * SR))
    r = np.random.default_rng(hash(nombre) % 2**32)
    nota = raiz + 12
    for c in range(compases):
        ac = acordes[c % len(acordes)]
        t0 = c * 4 * negra
        # Bajo
        if estilo == "nana":
            mezclar(pista, bajo(ac[0] - 12, negra * 2, 0.55), t0)
            mezclar(pista, bajo(ac[0] - 5, negra * 2, 0.4), t0 + 2 * negra)
            mezclar(pista, pad([a for a in ac], 4 * negra, 0.18), t0)
        elif estilo == "juego":
            for k, g in enumerate([0, 7, 12, 7]):
                mezclar(pista, bajo(ac[0] - 12 + g, negra * 0.9, 0.5), t0 + k * negra)
            for k in range(4):
                mezclar(pista, bombo(0.3, 0.5 if k % 2 == 0 else 0.0), t0 + k * negra)
                mezclar(pista, caja(0.18, 0.22 if k % 2 == 1 else 0.0), t0 + k * negra)
                mezclar(pista, chas(0.06, 0.12), t0 + k * negra + negra * 0.62)
            # acordes en pizzicato a contratiempo
            for k in range(4):
                for a in ac:
                    mezclar(pista, pizz(a, negra * 0.4, 0.14), t0 + k * negra + negra * 0.62)
        else:  # final: ostinato tenso
            for k in range(8):
                mezclar(pista, bajo(ac[0] - 12 + (12 if k % 2 else 0), negra * 0.45, 0.5), t0 + k * negra * 0.5)
                mezclar(pista, chas(0.05, 0.1), t0 + k * negra * 0.5 + negra * 0.25)
            for k in range(4):
                mezclar(pista, bombo(0.3, 0.6), t0 + k * negra)
                if k % 2:
                    mezclar(pista, caja(0.2, 0.3), t0 + k * negra)
            mezclar(pista, pad(ac, 4 * negra, 0.16), t0)
        # Melodía: paseo por la escala que cae en notas del acorde en los tiempos fuertes
        pasos = 8 if estilo != "nana" else 6
        dur_nota = 4 * negra / pasos
        for k in range(pasos):
            if r.random() < (0.18 if estilo != "final" else 0.1) and k % 2:
                continue
            if k % (pasos // 2) == 0:
                cand = [a + 12 * o for a in ac for o in (0, 1)]
                nota = min(cand, key=lambda x: abs(x - nota) + r.random() * 3)
            else:
                grados = [raiz + g + 12 * o for g in escala for o in (0, 1, 2)]
                pos = min(range(len(grados)), key=lambda i: abs(grados[i] - nota))
                pos = max(0, min(len(grados) - 1, pos + int(r.choice([-2, -1, -1, 1, 1, 2]))))
                nota = grados[pos]
            nota = max(raiz + 7, min(raiz + 26, nota))
            ins = campana if estilo == "nana" else pizz if estilo == "juego" else campana
            vv = 0.42 if estilo == "nana" else 0.34
            mezclar(pista, ins(nota, dur_nota * (2.2 if estilo == "nana" else 1.4), vv), t0 + k * dur_nota + (0.03 if estilo == "juego" and k % 2 else 0))
    guardar(nombre, pista, vol)

MAY = [0, 2, 4, 5, 7, 9, 11]
MEN = [0, 2, 3, 5, 7, 8, 11]
C = 60
# La música está en musica.py
# cancion("musica_menu", 92, 16, [[60,64,67],[57,60,64],[53,57,60],[55,59,62]], MAY, 60, "nana", 0.7)
# cancion("musica_partida", 124, 16, [[65,69,72],[62,65,69],[70,74,77],[72,76,79]], MAY, 65, "juego", 0.7)
# cancion("musica_final", 138, 16, [[57,60,64],[53,57,60],[52,56,59],[57,60,64]], MEN, 57, "final", 0.75)

# ---------------- efectos
def ruido(d): return rng.standard_normal(int(d*SR))
def paso_bajo(x, a):
    a = np.broadcast_to(np.asarray(a, dtype=float), x.shape)
    y = np.zeros_like(x); acc = 0.0
    for i in range(len(x)):
        acc += a[i] * (x[i] - acc); y[i] = acc
    return y

t = t_(0.22)
guardar("golpe", paso_bajo(ruido(0.22), 0.25) * np.exp(-t*20) + 0.8*np.sin(2*np.pi*(140*np.exp(-t*12)+60)*t)*np.exp(-t*16))
t = t_(0.25)
guardar("zas", paso_bajo(ruido(0.25), 0.15 + 0.5*t/0.25) * np.sin(np.pi*t/0.25)**2, 0.6)
t = t_(1.0)
ronq = np.sin(2*np.pi*(70 + 8*np.sin(2*np.pi*30*t))*t) * (0.6 + 0.4*np.sin(2*np.pi*31*t)) + 0.4*paso_bajo(ruido(1.0), 0.05)
guardar("ronquido", ronq * np.sin(np.pi*t)**1.5)
t = t_(0.7)
guardar("buu", np.sin(2*np.pi*np.cumsum(260 - 120*t/0.7 + 15*np.sin(2*np.pi*6*t))/SR) * np.sin(np.pi*t/0.7) + 0.2*np.sin(2*np.pi*np.cumsum(390 - 180*t/0.7)/SR)*np.sin(np.pi*t/0.7))
x = np.zeros(int(0.8*SR))
for k, m in enumerate([84, 88, 91, 96, 91, 96]):
    c = campana(m, 0.4, 0.6); i = int(k*0.09*SR); x[i:i+len(c)] += c[:len(x)-i]
guardar("grogui", x, 0.6)
t = t_(0.6)
guardar("saco", paso_bajo(ruido(0.6), 0.08 + 0.3*(1 - t/0.6)) * np.exp(-t*4) + 0.6*np.sin(2*np.pi*np.cumsum(300*np.exp(-t*5)+80)/SR)*np.exp(-t*5))
t = t_(1.0)
guardar("arena", paso_bajo(ruido(1.0), 0.3) * np.sin(np.pi*t)**2 + 0.15*sum(campana(m, 1.0, 1)[:len(t)] for m in (96, 100, 103)), 0.55)
x = np.zeros(int(1.4*SR))
for k in range(3):
    c = campana(76, 1.2, 1.0) + campana(83, 1.2, 0.6); i = int(k*0.0*SR)
x = campana(76, 1.4, 1.0) + campana(83, 1.4, 0.5) + campana(88, 1.4, 0.3)
guardar("campana", x, 0.7)
t = t_(1.6)
guardar("despertador", np.sign(np.sin(2*np.pi*1900*t)) * (np.sin(2*np.pi*22*t) > 0) * np.minimum((1.6 - t)*4, 1) * 0.6, 0.45)
t = t_(0.9)
guardar("apagon", np.sin(2*np.pi*np.cumsum(220*np.exp(-t*2.5)+40)/SR) * np.exp(-t*2) + 0.3*paso_bajo(ruido(0.9), 0.05), 0.6)
t = t_(0.08)
guardar("boton", np.sin(2*np.pi*880*t)*np.exp(-t*50) + 0.5*np.sin(2*np.pi*1320*t)*np.exp(-t*60), 0.5)
t = t_(0.5)
x = np.zeros(int(1.0*SR))
for k in range(3):
    tt = t_(0.22); fr = 120 - 10*k
    v = (np.sin(2*np.pi*fr*tt) + 0.5*np.sin(2*np.pi*fr*2*tt) + 0.3*np.sin(2*np.pi*fr*3*tt)) * np.sin(np.pi*tt/0.22) * (1 + 0.5*paso_bajo(ruido(0.22), 0.1))
    i = int(k*0.28*SR); x[i:i+len(v)] += v
guardar("jojojo", x, 0.7)
x = np.zeros(int(1.6*SR))
for k, m in enumerate([72, 76, 79, 84, 88]):
    c = campana(m, 1.0, 1.0); i = int(k*0.12*SR); x[i:i+len(c)] += c
# victoria y derrota: musica.py
x = np.zeros(int(1.6*SR))
for k, m in enumerate([67, 63, 60, 55]):
    c = pizz(m, 0.6, 1.0) + bajo(m - 12, 0.6, 0.6); i = int(k*0.25*SR); x[i:i+len(c)] += c
pass
t = t_(0.45)
guardar("boing", np.sin(2*np.pi*np.cumsum(180 + 260*np.sin(np.pi*t/0.45)*np.exp(-t*3))/SR) * np.exp(-t*5) * (1 + 0.3*np.sin(2*np.pi*14*t)), 0.7)
t = t_(0.6)
guardar("resbalon", np.sin(2*np.pi*np.cumsum(900*np.exp(-t*4) + 120)/SR) * np.exp(-t*3) * 0.7 + 0.3*paso_bajo(ruido(0.6), 0.2)*np.exp(-t*6), 0.6)
x = np.zeros(int(0.6*SR))
for k, m in enumerate([79, 84, 88]):
    c = campana(m, 0.4, 0.8); i = int(k*0.07*SR); x[i:i+len(c)] += c[:len(x)-i]
guardar("cafe", x, 0.55)
print("ok")
