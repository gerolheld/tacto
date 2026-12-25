#!/usr/bin/env python3
"""Синтезирует тихие щелчки интерфейса. Все звуки свои."""
import math, os, random, struct, wave
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/sounds"); SR = 48000; random.seed(7)
def save(name, ms, fn, gain):
    n = int(SR * ms / 1000); d = [fn(i / SR, i / n) for i in range(n)]; pk = max(abs(x) for x in d) or 1
    fade = int(SR * .002)
    for i in range(fade): d[-1 - i] *= i / fade
    with wave.open(os.path.join(out, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(b"".join(struct.pack("<h", int(x / pk * gain * 32767)) for x in d))
noise = lambda: random.uniform(-1, 1)
def click(f, dec, nz, f2=0): return lambda t, k: (math.sin(2 * math.pi * f * t) + .5 * math.sin(2 * math.pi * (f2 or f * 2.7) * t)) * math.exp(-t * dec) + nz * noise() * math.exp(-t * dec * 4)
save("press", 26, click(1150, 260, .7), .32)     # палец вниз: сухой
save("release", 22, click(1750, 330, .45), .20)  # палец вверх: выше и тише
save("tick", 12, click(2600, 620, .5), .22)      # деление ползунка
save("stop", 45, click(210, 95, .5, 340), .42)   # упор в край
save("on", 70, lambda t, k: math.sin(2 * math.pi * (880 if t < .028 else 1320) * t) * math.exp(-(t if t < .028 else t - .028) * 85) + .3 * noise() * math.exp(-t * 900), .26)
save("off", 70, lambda t, k: math.sin(2 * math.pi * (1175 if t < .028 else 784) * t) * math.exp(-(t if t < .028 else t - .028) * 85) + .3 * noise() * math.exp(-t * 900), .24)
save("lift", 60, lambda t, k: math.sin(2 * math.pi * (320 + 2600 * t) * t) * math.exp(-t * 55), .26)
save("drop", 70, lambda t, k: math.sin(2 * math.pi * (520 - 2400 * t) * t) * math.exp(-t * 60) + .5 * noise() * math.exp(-t * 700), .34)
save("open", 90, lambda t, k: (noise() * .25 + math.sin(2 * math.pi * (240 + 900 * k) * t)) * math.sin(math.pi * k) ** 2, .16)
save("notify", 260, lambda t, k: sum(math.sin(2 * math.pi * f * max(0, t - s)) * math.exp(-max(0, t - s) * 22) * (t >= s) for f, s in ((1046, 0), (1568, .085))), .30)
save("error", 180, lambda t, k: math.sin(2 * math.pi * (196 if t < .07 else 165) * t) * math.exp(-(t if t < .07 else t - .07) * 34), .40)
print(sorted(os.listdir(out)))
