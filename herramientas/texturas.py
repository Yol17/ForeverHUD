# Dibuja las texturas propias de ForeverHUD (ForeverHUD/Media). Uso: python3 herramientas/texturas.py
#   Ring.tga    aro dorado para el retrato redondo (con brillo arriba y sombra abajo)
#   RingBg.tga  disco oscuro que va detras del retrato
#   Arrow.tga   flecha dorada que apunta hacia arriba (se gira para señalar a cada integrante)
#   Beam.tga, BeamRing.tga  rayo de luz y aro (v1.69, ver abajo)
# 128x128, RGBA sin comprimir (lo que lee el cliente 3.3.5a).
import math, os
from PIL import Image
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'ForeverHUD', 'Media')
N, SS = 128, 4  # tamaño y sobremuestreo para bordes suaves
C = N / 2

def render(fn):
    big = Image.new('RGBA', (N * SS, N * SS))
    px = big.load()
    for y in range(N * SS):
        for x in range(N * SS):
            px[x, y] = fn((x + 0.5) / SS - C, (y + 0.5) / SS - C)
    return big.resize((N, N), Image.LANCZOS)

R_OUT, R_IN = 63.0, 53.0
def ring(dx, dy):
    r = math.hypot(dx, dy)
    if r > R_OUT or r < R_IN: return (0, 0, 0, 0)
    t = (r - R_IN) / (R_OUT - R_IN)          # 0 adentro, 1 afuera
    light = 0.5 - dy / (2 * R_OUT)            # 1 arriba, 0 abajo
    bevel = 1 - abs(t - 0.45) * 1.6           # canto central mas claro
    k = max(0.25, min(1.25, 0.55 + 0.45 * light + 0.35 * bevel))
    if t < 0.12 or t > 0.9: k *= 0.45         # filetes oscuros adentro y afuera
    r_, g_, b_ = 242 * k, 196 * k, 84 * k
    return (int(min(255, r_)), int(min(255, g_)), int(min(255, b_)), 255)

def disk(dx, dy):
    r = math.hypot(dx, dy)
    if r > R_IN + 2: return (0, 0, 0, 0)
    k = 0.6 + 0.4 * (r / (R_IN + 2))
    return (int(10 * k), int(10 * k), int(16 * k), 235)

os.makedirs(OUT, exist_ok=True)
render(ring).save(os.path.join(OUT, 'Ring.tga'))
render(disk).save(os.path.join(OUT, 'RingBg.tga'))
# Flecha: punta de flecha dorada con borde oscuro, dentro de un circulo de radio 0.4
# (asi al girarla nunca toca los bordes de la imagen)
def arrow_shape(dx, dy, grow=0.0):
    # triangulo con muesca: punta arriba (dy negativo), base abajo
    s = N / 128.0
    tip, base, half, notch = -44 * s, 36 * s, 34 * s, 18 * s
    y = dy
    if y < tip - grow or y > base + grow: return False
    w = (y - tip) / (base - tip) * half + grow   # ancho a esa altura
    if abs(dx) > w: return False
    # muesca de la base (en V)
    cut = base - notch * (1 - min(1, abs(dx) / half)) + grow
    return y <= cut

def arrow(dx, dy):
    if arrow_shape(dx, dy):
        light = 0.5 - dy / 90.0 + (0.12 if dx < 0 else -0.05)
        k = max(0.45, min(1.2, 0.6 + 0.5 * light))
        return (int(min(255, 242 * k)), int(min(255, 196 * k)), int(min(255, 84 * k)), 255)
    if arrow_shape(dx, dy, 5 * N / 128.0):
        return (12, 8, 2, 235)
    return (0, 0, 0, 0)

render(arrow).save(os.path.join(OUT, 'Arrow.tga'))
# (v1.69) Rayos de luz (UI\Beams.lua): blancos, se tiñen con SetVertexColor y se
# dibujan con mezcla ADD.
#   Beam.tga      64x256, columna de luz: fuerte abajo y se apaga hacia arriba,
#                 centro brillante con un halo suave a los costados
#   BeamRing.tga  128x128, aro de luz suave para el suelo (se aplasta al dibujarlo)
def render_wh(fn, w, h):
    big = Image.new('RGBA', (w * SS, h * SS))
    px = big.load()
    for y in range(h * SS):
        for x in range(w * SS):
            px[x, y] = fn((x + 0.5) / SS, (y + 0.5) / SS)
    return big.resize((w, h), Image.LANCZOS)

BW, BH = 64, 256
def beam(x, y):
    dx = (x - BW / 2) / (BW / 2)          # -1 a 1
    v = 1 - y / BH                        # 0 abajo, 1 arriba
    core = math.exp(-(dx / 0.16) ** 2)
    halo = math.exp(-(dx / 0.5) ** 2) * 0.45
    k = min(1.0, core + halo)
    vert = (1 - v) ** 1.35
    if v < 0.03: vert *= v / 0.03         # sin borde duro abajo
    a = k * vert
    return (255, 255, 255, int(255 * max(0, min(1, a))))

def beamring(x, y):
    r = math.hypot(x - 64, y - 64)
    k = math.exp(-((r - 50) / 5.5) ** 2) + (0.18 * (1 - r / 50) if r < 50 else 0)
    return (255, 255, 255, int(255 * max(0, min(1, k))))

render_wh(beam, BW, BH).save(os.path.join(OUT, 'Beam.tga'))
render_wh(beamring, 128, 128).save(os.path.join(OUT, 'BeamRing.tga'))
print('listo')
