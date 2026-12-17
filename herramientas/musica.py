# Música de SleepCrash: «Nana traviesa», un tema propio escrito nota a nota,
# con variaciones para el menú, la partida, el peligro (capa que entra cuando el
# Hombre del Saco está cerca), la final y los jingles de victoria y derrota.
# Todo sintetizado aquí: sin muestras ni melodías de nadie.
import numpy as np, os, sys, subprocess
from scipy.signal import lfilter, fftconvolve, butter

SR = 32000
OUT = sys.argv[1] if len(sys.argv) > 1 else "."
rng = np.random.default_rng(1234)

def f(m): return 440.0 * 2 ** ((m - 69) / 12)
def tt(d): return np.arange(int(d * SR)) / SR

# ------------------------------------------------------------ instrumentos
def env(n, a=0.005, r=0.05, d=None):
    t = np.arange(n) / SR
    e = np.minimum(t / max(a, 1e-4), 1.0)
    if d is not None:
        e *= np.exp(-t / d)
    rel = np.minimum((n / SR - t) / r, 1.0)
    return e * np.clip(rel, 0, 1)

def caja_musica(m, d, v=1.0):
    dur = max(d, 1.6); t = tt(dur); fr = f(m)
    x = np.sin(2*np.pi*fr*t) + 0.25*np.sin(2*np.pi*fr*3.01*t)*np.exp(-t*6) + 0.12*np.sin(2*np.pi*fr*5.2*t)*np.exp(-t*14)
    x += 0.3*rng.standard_normal(len(t))*np.exp(-t*400)  # golpecito de la púa
    return v * x * env(len(t), 0.002, 0.08, 0.9)

def celesta(m, d, v=1.0):
    dur = max(d, 1.2); t = tt(dur); fr = f(m)
    x = np.sin(2*np.pi*fr*t) + 0.3*np.sin(2*np.pi*fr*2*t)*np.exp(-t*3) + 0.08*np.sin(2*np.pi*fr*4.07*t)*np.exp(-t*8)
    return v * x * env(len(t), 0.003, 0.1, 0.7)

def glock(m, d, v=1.0):
    dur = 1.4; t = tt(dur); fr = f(m)
    x = np.sin(2*np.pi*fr*t) + 0.35*np.sin(2*np.pi*fr*2.76*t)*np.exp(-t*5) + 0.15*np.sin(2*np.pi*fr*5.4*t)*np.exp(-t*10)
    return v * x * env(len(t), 0.001, 0.1, 0.55)

def pizz(m, d, v=1.0, brillo=0.5):
    # Karplus-Strong con lfilter (cuerda punteada)
    fr = f(m); N = int(SR / fr); dur = max(0.35, min(d * 1.3, 0.9)); n = int(dur * SR)
    x = np.zeros(n); ruido = rng.uniform(-1, 1, N)
    ruido = lfilter([brillo, 1 - brillo], [1], ruido)
    x[:N] = ruido
    g = 0.996
    a = np.zeros(N + 2); a[0] = 1; a[N] = -g * 0.5; a[N + 1] = -g * 0.5
    y = lfilter([1], a, x)
    return v * y * env(n, 0.001, 0.06)

def sierra(fr, t, armonicos=30, impares=False):
    x = np.zeros_like(t)
    for k in range(1, armonicos + 1):
        if impares and k % 2 == 0: continue
        if fr * k > SR * 0.45: break
        x += np.sin(2*np.pi*fr*k*t) / k
    return x

def fagot(m, d, v=1.0):
    # Fagot cómico: sierra filtrada, nasal, con un poco de vibrato
    t = tt(d + 0.05); fr = f(m)
    vib = 1 + 0.004 * np.sin(2*np.pi*5.5*t) * np.minimum(t / 0.3, 1)
    fase = np.cumsum(fr * vib) / SR
    x = np.zeros_like(t)
    for k in range(1, 14):
        x += np.sin(2*np.pi*k*fase) / k * (1.4 if k in (2, 3) else 1.0)
    b, a = butter(2, min(1400 / (SR / 2), 0.95))
    x = lfilter(b, a, x)
    return v * x * env(len(t), 0.03, 0.06)

def clarinete(m, d, v=1.0):
    t = tt(d + 0.05); fr = f(m)
    vib = 1 + 0.003 * np.sin(2*np.pi*5*t) * np.minimum(t / 0.25, 1)
    fase = np.cumsum(fr * vib) / SR
    x = np.zeros_like(t)
    for k in range(1, 16, 2):
        x += np.sin(2*np.pi*k*fase) / k
    b, a = butter(2, min(2800 / (SR / 2), 0.95))
    return v * lfilter(b, a, x) * env(len(t), 0.025, 0.08)

def cuerdas(notas, d, v=1.0, oscuro=False):
    t = tt(d); x = np.zeros_like(t)
    for m in notas:
        for det in (-0.12, 0.0, 0.11):
            fr = f(m + det)
            x += sierra(fr, t + rng.uniform(0, 1), 12)
    corte = 1200 if oscuro else 2200
    b, a = butter(2, corte / (SR / 2))
    x = lfilter(b, a, x) / (len(notas) * 3)
    return v * x * env(len(t), 0.25, 0.35)

def metal(m, d, v=1.0):
    # Metales del final: sierra con filtro que se abre
    t = tt(d + 0.05); fr = f(m)
    x = sierra(fr, t, 24)
    corte = 600 + 2600 * np.minimum(t / 0.08, 1) * np.exp(-t * 1.5)
    y = np.zeros_like(x); acc = 0.0
    k = 2 * np.pi * corte / SR
    # filtro de un polo variable (vectorizado por bloques)
    for i0 in range(0, len(x), 256):
        a = min(k[i0] , 0.99)
        seg = lfilter([a], [1, -(1 - a)], x[i0:i0+256], zi=[acc * (1 - a)])
        y[i0:i0+256] = seg[0]; acc = y[min(i0+255, len(y)-1)]
    return v * y * env(len(t), 0.02, 0.08)

def bajo_pizz(m, d, v=1.0): return pizz(m, d, v, 0.8)

def bombo(v=1.0):
    t = tt(0.35); fr = 55 + 90 * np.exp(-t * 25)
    return v * np.sin(2*np.pi*np.cumsum(fr)/SR) * np.exp(-t * 9)

def tom(m, v=1.0):
    t = tt(0.5); fr = f(m) * (1 + 0.5 * np.exp(-t * 30))
    return v * (np.sin(2*np.pi*np.cumsum(fr)/SR) * np.exp(-t * 6) + 0.2*rng.standard_normal(len(t))*np.exp(-t*40))

def madera(v=1.0, alto=False):
    t = tt(0.08); fr = 1050 if alto else 780
    return v * (np.sin(2*np.pi*fr*t) + 0.5*np.sin(2*np.pi*fr*2.3*t)) * np.exp(-t * 70)

def maraca(v=1.0):
    t = tt(0.09); n = rng.standard_normal(len(t))
    b, a = butter(2, 5000 / (SR / 2), "high")
    return v * lfilter(b, a, n) * np.sin(np.pi * t / 0.09) ** 2

def latido(v=1.0):
    t = tt(0.5)
    x = np.sin(2*np.pi*48*t) * np.exp(-t*18)
    t2 = t - 0.16; x += 0.7 * np.where(t2 > 0, np.sin(2*np.pi*44*t2) * np.exp(-np.maximum(t2, 0)*18), 0)
    return v * x

def platillo(v=1.0, dur=1.5):
    t = tt(dur); n = rng.standard_normal(len(t))
    b, a = butter(2, 3500 / (SR / 2), "high")
    return v * lfilter(b, a, n) * np.exp(-t * 3)

# ------------------------------------------------------------ mezcla
class Pista:
    def __init__(self, dur):
        self.n = int(dur * SR); self.x = np.zeros(self.n)
    def poner(self, s, t0, bucle=True):
        i = int(t0 * SR)
        idx = np.arange(len(s)) + i
        if bucle:
            idx %= self.n            # las colas dan la vuelta: bucle perfecto
            np.add.at(self.x, idx, s)
        else:
            ok = idx < self.n
            self.x[idx[ok]] += s[ok]

def reverb(x, segundos=1.6, mezcla=0.22, bucle=True):
    n = int(segundos * SR); t = np.arange(n) / SR
    ir = rng.standard_normal(n) * np.exp(-t * 6.9 / segundos)
    b, a = butter(1, 5000 / (SR / 2)); ir = lfilter(b, a, ir)
    ir /= np.sqrt(np.sum(ir ** 2))
    if bucle:
        y = fftconvolve(np.concatenate([x, x]), ir)[len(x):2*len(x)]
    else:
        y = fftconvolve(x, ir)[:len(x)]
    return x * (1 - mezcla) + y * mezcla * 1.4

def masterizar(x, nivel=0.85):
    b, a = butter(2, 55 / (SR / 2), "high")      # fuera retumbes que el móvil no reproduce
    x = lfilter(b, a, x)
    x = x / (np.max(np.abs(x)) + 1e-9)
    x = np.tanh(x * 1.3) / np.tanh(1.3)       # compresión suave
    return x * nivel

def guardar(nombre, x, bucle=True):
    x = masterizar(x)
    tmp = os.path.join(OUT, nombre + ".wav")
    import wave
    with wave.open(tmp, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "5", os.path.join(OUT, nombre + ".ogg")], check=True)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libmp3lame", "-b:a", "160k", os.path.join(OUT, nombre + ".mp3")], check=True)
    os.remove(tmp)

# ------------------------------------------------------------ el tema
# Fa mayor, 6/8. Duraciones en corcheas (6 por compás).
F4, G4, A4, Bb4, C5, D5, E5, F5, Fs5, G5, Gs5, A5, E4, D4, C4 = 65, 67, 69, 70, 72, 74, 76, 77, 78, 79, 80, 81, 64, 62, 60
TEMA = [
    # A  «duérmete, duérmete...»
    [(C5, 3), (A4, 1), (Bb4, 1), (C5, 1)], [(F5, 3), (E5, 2), (D5, 1)],
    [(C5, 2), (A4, 1), (G4, 2), (F4, 1)], [(G4, 6)],
    # A'
    [(C5, 3), (A4, 1), (Bb4, 1), (C5, 1)], [(F5, 3), (G5, 2), (A5, 1)],
    [(G5, 2), (E5, 1), (C5, 2), (D5, 1)], [(F5, 6)],
    # B  la parte traviesa (cromatismos y saltitos)
    [(A5, 1), (Gs5, 1), (A5, 1), (F5, 3)], [(G5, 1), (Fs5, 1), (G5, 1), (E5, 3)],
    [(F5, 1), (E5, 1), (D5, 1), (C5, 1), (Bb4, 1), (A4, 1)], [(G4, 3), (C5, 3)],
    # A'' «...que viene el del saco»
    [(C5, 3), (A4, 1), (Bb4, 1), (C5, 1)], [(F5, 3), (E5, 2), (D5, 1)],
    [(C5, 2), (A4, 1), (G4, 2), (E4, 1)], [(F4, 6)],
]
# Acordes (raíz, tercera, quinta) por compás
Fm_, Bb_, C7_, Dm_, Gm_, C_ = [53, 57, 60], [58, 62, 65], [48, 52, 55, 58], [50, 53, 57], [55, 58, 62], [48, 52, 55]
ACORDES = [Fm_, Bb_, Fm_, C7_, Fm_, Bb_, C_, Fm_, Dm_, C_, Gm_, C7_, Fm_, Bb_, C7_, Fm_]

def menor(m):
    # Pasa la melodía a Fa menor (la y re bajan medio tono; mi se queda de sensible)
    g = (m - 65) % 12
    return m - 1 if g in (4, 9) else m

def acorde_menor(ac):
    return [menor(m + 12) - 12 if (m - 53) % 12 in (4, 9) else m for m in ac]

def melodia(pista, ins, corchea, t0, transp=0, vol=1.0, cambio=None, staccato=1.0):
    t = t0
    for c, compas in enumerate(TEMA):
        for nota, dur in compas:
            m = nota + transp
            if cambio: m = cambio(m)
            pista.poner(ins(m, dur * corchea * staccato, vol), t)
            t += dur * corchea
    return t

def menu():
    corchea = 60 / 168
    compas = 6 * corchea
    p = Pista(32 * compas)
    for vuelta in range(2):
        t0 = vuelta * 16 * compas
        melodia(p, caja_musica, corchea, t0, 12 if vuelta else 0, 0.55)
        if vuelta:
            melodia(p, celesta, corchea, t0, 0, 0.18)
        for c in range(16):
            ac = ACORDES[c]; tc = t0 + c * compas
            # arpegio suave de celesta (corcheas: raíz, quinta, décima...)
            figura = [ac[0] + 12, ac[2] + 12, ac[1] + 24, ac[2] + 12, ac[1] + 24, ac[2] + 12]
            for k, m in enumerate(figura):
                p.poner(celesta(m, corchea, 0.16), tc + k * corchea)
            p.poner(cuerdas([m + 12 for m in ac[:3]], compas + 0.3, 0.22), tc)
            p.poner(bajo_pizz(ac[0] - 12, compas, 0.35), tc)
    guardar("musica_menu", reverb(p.x, 2.2, 0.32))

def partida(peligro=False):
    corchea = 0.2           # giga en 6/8, negra con puntillo = 100
    compas = 6 * corchea
    p = Pista(32 * compas)
    cambio = menor if peligro else None
    for vuelta in range(2):
        t0 = vuelta * 16 * compas
        if not peligro:
            ins = pizz if vuelta == 0 else clarinete
            melodia(p, ins, corchea, t0, 12 if vuelta == 0 else 0, 0.7 if vuelta == 0 else 0.42, staccato=0.85)
            if vuelta:
                melodia(p, glock, corchea, t0, 12, 0.14)
        else:
            # Peligro: la melodía en menor, lenta y lejana en celesta; trémolo grave
            melodia(p, celesta, corchea, t0, 0, 0.32, cambio=cambio)
        for c in range(16):
            ac = ACORDES[c] if not peligro else acorde_menor(ACORDES[c])
            tc = t0 + c * compas
            if not peligro:
                # chunda-chunda: fagot en 1 y 4, acordes punteados en 3 y 6
                p.poner(fagot(ac[0] - 12, corchea * 1.6, 0.55), tc)
                p.poner(fagot(ac[2] - 12, corchea * 1.6, 0.45), tc + 3 * corchea)
                for k in (2, 5):
                    for m in ac[:3]:
                        p.poner(pizz(m + 12, corchea, 0.16, 0.7), tc + k * corchea)
                p.poner(madera(0.5), tc); p.poner(madera(0.35, True), tc + 3 * corchea)
                for k in range(6):
                    p.poner(maraca(0.12 if k % 3 else 0.2), tc + k * corchea)
            else:
                p.poner(cuerdas([m - 12 for m in ac[:3]], compas + 0.2, 0.5, True), tc)
                p.poner(latido(0.9), tc); p.poner(latido(0.6), tc + 3 * corchea)
                if c % 4 == 3:
                    p.poner(tom(41, 0.4), tc + 5 * corchea)
    guardar("musica_peligro" if peligro else "musica_partida", reverb(p.x, 1.3 if not peligro else 2.0, 0.18 if not peligro else 0.3))

def final():
    corchea = 0.16          # más deprisa
    compas = 6 * corchea
    p = Pista(32 * compas)
    for vuelta in range(2):
        t0 = vuelta * 16 * compas
        # 1.ª vuelta en menor (tensión); 2.ª en mayor (¡se puede ganar!)
        cambio = menor if vuelta == 0 else None
        melodia(p, metal, corchea, t0, 0, 0.5, cambio=cambio, staccato=0.9)
        melodia(p, clarinete, corchea, t0, 12, 0.18, cambio=cambio, staccato=0.8)
        for c in range(16):
            ac = ACORDES[c] if vuelta else acorde_menor(ACORDES[c])
            tc = t0 + c * compas
            for k in range(6):   # bajo en corcheas, galope
                p.poner(bajo_pizz(ac[0] - 12 + (12 if k in (2, 5) else 0), corchea, 0.45), tc + k * corchea)
            p.poner(bombo(0.8), tc); p.poner(bombo(0.6), tc + 3 * corchea)
            p.poner(tom(45, 0.35), tc + 2 * corchea); p.poner(tom(50, 0.35), tc + 5 * corchea)
            p.poner(cuerdas([m + 12 for m in ac[:3]], compas + 0.1, 0.3), tc)
            if c % 4 == 0:
                p.poner(platillo(0.25), tc)
    guardar("musica_final", reverb(p.x, 1.4, 0.2))

def jingles():
    corchea = 0.13
    # Victoria: el motivo, subiendo y acabando en un acorde brillante
    p = Pista(3.2)
    t = 0
    for m, d in [(C5, 2), (A4, 1), (Bb4, 1), (C5, 1), (F5, 1), (A5, 3)]:
        p.poner(clarinete(m, d * corchea, 0.6), t, False); p.poner(glock(m + 12, d * corchea, 0.3), t, False); t += d * corchea
    for m in [65, 69, 72, 77]:
        p.poner(cuerdas([m], 1.6, 0.4), t, False)
    p.poner(platillo(0.3, 2.0), t, False); p.poner(bombo(0.8), t, False)
    guardar("victoria", reverb(p.x, 1.5, 0.3, False), False)
    # Derrota: el motivo en menor, cada vez más despacio, y un «tuuu» de fagot
    p = Pista(4.2)
    t = 0
    for k, (m, d) in enumerate([(C5, 2), (Ab := 68, 1), (Bb4, 1), (G4, 2), (E4, 4)]):
        dd = d * corchea * (1 + k * 0.35)
        p.poner(fagot(m - 12, dd, 0.7), t, False); t += dd
    p.poner(fagot(41, 1.0, 0.6), t, False)
    guardar("derrota", reverb(p.x, 1.5, 0.3, False), False)

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    menu(); partida(); partida(True); final(); jingles()
    print("ok")
