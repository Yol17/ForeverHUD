# Dibuja las texturas propias de ForeverHUD (ForeverHUD/Media). Uso: python3 herramientas/texturas.py
#   Ring.tga    aro dorado para el retrato redondo (con brillo arriba y sombra abajo)
#   RingBg.tga  disco oscuro que va detras del retrato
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
print('listo')
