#!/usr/bin/env python3
"""Замер оболочки: CPU за N секунд и память (Pss + SwapPss). measure.py PID [сек]"""
import os, sys, time
pid = int(sys.argv[1]); sec = float(sys.argv[2]) if len(sys.argv) > 2 else 5
def cpu(): f = open(f"/proc/{pid}/stat").read().rsplit(")", 1)[1].split(); return (int(f[11]) + int(f[12])) / os.sysconf("SC_CLK_TCK")
def mem():
    d = {l.split(":")[0]: int(l.split()[1]) for l in open(f"/proc/{pid}/smaps_rollup") if ":" in l and l.split()[1].isdigit()}
    return d["Pss"] / 1024, d["SwapPss"] / 1024
a, t = cpu(), time.time(); time.sleep(sec); b = cpu(); p, s = mem()
print(f"CPU {100 * (b - a) / (time.time() - t):.2f}%  память {p:.0f} МБ + своп {s:.0f} МБ = {p + s:.0f} МБ")
