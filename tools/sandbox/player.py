#!/usr/bin/env python3
"""Поддельный плеер MPRIS для песочницы: обложка, прогресс, кнопки."""
import os, sys, time
from gi.repository import Gio, GLib
if os.environ.get("TACTO_SANDBOX") != "1": raise SystemExit("только внутри песочницы")
XML = """<node><interface name="org.mpris.MediaPlayer2"><method name="Raise"/><method name="Quit"/>
<property name="Identity" type="s" access="read"/><property name="DesktopEntry" type="s" access="read"/><property name="CanQuit" type="b" access="read"/><property name="CanRaise" type="b" access="read"/><property name="HasTrackList" type="b" access="read"/><property name="SupportedUriSchemes" type="as" access="read"/><property name="SupportedMimeTypes" type="as" access="read"/></interface>
<interface name="org.mpris.MediaPlayer2.Player"><method name="Next"/><method name="Previous"/><method name="Pause"/><method name="PlayPause"/><method name="Stop"/><method name="Play"/><method name="Seek"><arg type="x" direction="in"/></method><method name="SetPosition"><arg type="o" direction="in"/><arg type="x" direction="in"/></method><signal name="Seeked"><arg type="x"/></signal>
<property name="PlaybackStatus" type="s" access="read"/><property name="LoopStatus" type="s" access="readwrite"/><property name="Rate" type="d" access="readwrite"/><property name="Shuffle" type="b" access="readwrite"/><property name="Metadata" type="a{sv}" access="read"/><property name="Volume" type="d" access="readwrite"/><property name="Position" type="x" access="read"/><property name="MinimumRate" type="d" access="read"/><property name="MaximumRate" type="d" access="read"/><property name="CanGoNext" type="b" access="read"/><property name="CanGoPrevious" type="b" access="read"/><property name="CanPlay" type="b" access="read"/><property name="CanPause" type="b" access="read"/><property name="CanSeek" type="b" access="read"/><property name="CanControl" type="b" access="read"/></interface></node>"""
SP = os.environ.get("FAKE") == "spotify"
WALL = os.environ.get("FAKE") == "wall"   # веб-обои: встроенный Chromium тоже объявляет себя плеером
T = [("Ночной поезд", "Город точек", 214), ("Очень длинное название композиции, которое не помещается", "Оркестр механических клавиш", 187), ("Signal", "Matrix Unit", 251)]
if os.environ.get("DEMO") == "en": T[0] = ("Night train", "City of dots", 214)   # для английских снимков README
if os.environ.get("EMPTY"): T = [("", "", 0)]      # Spotify открыт, а трека ещё нет
st = {"i": 0, "play": not os.environ.get("EMPTY"), "pos": 61.0, "t": time.monotonic(), "shuffle": False, "loop": "None", "vol": 0.8}
art = sys.argv[1] if len(sys.argv) > 1 else os.environ.get("ART", "")
def pos(): return st["pos"] + (time.monotonic() - st["t"] if st["play"] else 0)
def meta():
    n, a, d = T[st["i"]]
    m = {"mpris:trackid": GLib.Variant("o", f"/com/spotify/track/{'4uLU6hMCjMI75M1A2tKUQ' + 'CDE'[st['i']]}" if SP else f"/t/{st['i']}"), "xesam:title": GLib.Variant("s", n), "xesam:artist": GLib.Variant("as", [a]), "xesam:album": GLib.Variant("s", "Альбом"), "mpris:length": GLib.Variant("x", d * 1000000)}
    if art: m["mpris:artUrl"] = GLib.Variant("s", "file://" + art)
    return GLib.Variant("a{sv}", m)
def get(c, snd, path, iface, p):
    v = {"Identity": ("s", "Spotify" if SP else "Chromium" if WALL else "Пробный плеер"), "DesktopEntry": ("s", "spotify" if SP else "mpv"), "CanQuit": ("b", False), "CanRaise": ("b", False), "HasTrackList": ("b", False), "SupportedUriSchemes": ("as", []), "SupportedMimeTypes": ("as", []),
         "PlaybackStatus": ("s", "Playing" if st["play"] else "Paused"), "LoopStatus": ("s", st["loop"]), "Rate": ("d", 1.0), "Shuffle": ("b", st["shuffle"]), "Volume": ("d", st["vol"]), "Position": ("x", int(pos() * 1e6)), "MinimumRate": ("d", 1.0), "MaximumRate": ("d", 1.0)}
    if p == "Metadata": return meta()
    return GLib.Variant(*v[p]) if p in v else GLib.Variant("b", True)
def emit(*ps):
    con.emit_signal(None, "/org/mpris/MediaPlayer2", "org.freedesktop.DBus.Properties", "PropertiesChanged", GLib.Variant("(sa{sv}as)", ("org.mpris.MediaPlayer2.Player", {p: get(0, 0, 0, 0, p) for p in ps}, [])))
def call(c, snd, path, iface, m, args, inv):
    p = pos()
    if m in ("PlayPause", "Play", "Pause"): st["play"] = not st["play"] if m == "PlayPause" else m == "Play"; st["pos"] = p
    elif m in ("Next", "Previous"): st["i"] = (st["i"] + (1 if m == "Next" else -1)) % len(T); st["pos"] = 0
    elif m == "Seek": st["pos"] = max(0, p + args[0] / 1e6)
    elif m == "SetPosition": st["pos"] = args[1] / 1e6
    st["t"] = time.monotonic(); print(m, args, flush=True); inv.return_value(None); emit("PlaybackStatus", "Metadata")
    if m in ("Seek", "SetPosition"): con.emit_signal(None, "/org/mpris/MediaPlayer2", "org.mpris.MediaPlayer2.Player", "Seeked", GLib.Variant("(x)", (int(pos() * 1e6),)))
def setp(c, snd, path, iface, p, v):
    if p == "Shuffle": st["shuffle"] = v.unpack()
    if p == "LoopStatus": st["loop"] = v.unpack()
    if p == "Volume": st["vol"] = v.unpack()
    print("set", p, v.unpack(), flush=True); emit(p); return True
con = Gio.bus_get_sync(Gio.BusType.SESSION)
for i in Gio.DBusNodeInfo.new_for_xml(XML).interfaces: con.register_object("/org/mpris/MediaPlayer2", i, call, get, setp)
NAME = "spotify" if SP else f"chromium.instance{os.getpid()}" if WALL else "tactotest"
Gio.bus_own_name_on_connection(con, "org.mpris.MediaPlayer2." + NAME, 0, None, None)
GLib.MainLoop().run()
