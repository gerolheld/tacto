#!/usr/bin/env python3
"""Поддельная программа в трее с меню: StatusNotifierItem + com.canonical.dbusmenu. tray.py ИМЯ ИКОНКА"""
import os, sys, dbus, dbus.service
from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import GLib
if os.environ.get("TACTO_SANDBOX") != "1": raise SystemExit("только внутри песочницы")
name, icon = (sys.argv[1:] + ["Проба", "kitty"])[:2]
DBusGMainLoop(set_as_default=True); bus = dbus.SessionBus()
SNI, MENU, PROP = "org.kde.StatusNotifierItem", "com.canonical.dbusmenu", "org.freedesktop.DBus.Properties"
state = {"on": True}
def tree():
    def it(i, label, kids=(), **p): return (i, {"label": label, **p}, kids)
    return (0, {"children-display": "submenu"}, [it(1, f"Открыть {name}"), it(2, "Показывать подсказки", **{"toggle-type": "checkmark", "toggle-state": dbus.Int32(int(state["on"]))}),
        it(3, "Ещё", [it(31, "Первый пункт"), it(32, "Второй пункт")], **{"children-display": "submenu"}), (4, {"type": "separator"}, []), it(5, "Недоступно", enabled=False), it(6, "Выход")])
def pack(n): return dbus.Struct((dbus.Int32(n[0]), dbus.Dictionary(n[1], signature="sv"), dbus.Array([pack(k) for k in n[2]], signature="v", variant_level=0)), signature="ia{sv}av", variant_level=1)
def find(n, i):
    if n[0] == i: return n
    for k in n[2]:
        r = find(k, i)
        if r: return r
class Item(dbus.service.Object):
    def props(self): return {"Category": "ApplicationStatus", "Id": name, "Title": name, "Status": "Active", "IconName": icon, "ItemIsMenu": False, "Menu": dbus.ObjectPath("/Menu"), "ToolTip": dbus.Struct(("", dbus.Array([], signature="(iiay)"), name, "Проверочная программа"), signature="sa(iiay)ss")}
    @dbus.service.method(PROP, "ss", "v")
    def Get(self, i, p): return self.props()[p]
    @dbus.service.method(PROP, "s", "a{sv}")
    def GetAll(self, i): return self.props()
    @dbus.service.method(SNI, "ii")
    def Activate(self, x, y): print("Activate", flush=True)
    @dbus.service.method(SNI, "ii")
    def SecondaryActivate(self, x, y): print("Secondary", flush=True)
    @dbus.service.method(SNI, "is")
    def Scroll(self, d, o): print("Scroll", d, flush=True)
class Menu(dbus.service.Object):
    rev = 1
    @dbus.service.method(MENU, "iias", "u(ia{sv}av)")
    def GetLayout(self, parent, depth, names): print("GetLayout", parent, depth, flush=True); n = pack(find(tree(), parent)); return self.rev, dbus.Struct(tuple(n), signature="ia{sv}av")
    @dbus.service.method(MENU, "aias", "a(ia{sv})")
    def GetGroupProperties(self, ids, names): return dbus.Array([dbus.Struct((i, dbus.Dictionary(find(tree(), i)[1], signature="sv"))) for i in ids], signature="(ia{sv})")
    @dbus.service.method(MENU, "i", "b")
    def AboutToShow(self, i): return False
    @dbus.service.method(MENU, "isvu")
    def Event(self, i, ev, data, t):
        print("Event", i, ev, flush=True)
        if ev == "clicked" and i == 2: state["on"] = not state["on"]; self.rev += 1; self.LayoutUpdated(self.rev, 0)
        if ev == "clicked" and i == 6: loop.quit()
    @dbus.service.signal(MENU, "ui")
    def LayoutUpdated(self, r, p): pass
    @dbus.service.method(PROP, "ss", "v")
    def Get(self, i, p): return {"Version": dbus.UInt32(3), "Status": "normal", "TextDirection": "ltr"}.get(p, "")
    @dbus.service.method(PROP, "s", "a{sv}")
    def GetAll(self, i): return {"Version": dbus.UInt32(3), "Status": "normal", "TextDirection": "ltr"}
bn = f"org.kde.StatusNotifierItem-{os.getpid()}-1"; own = dbus.service.BusName(bn, bus)
Item(bus, "/StatusNotifierItem"); Menu(bus, "/Menu")
bus.get_object("org.kde.StatusNotifierWatcher", "/StatusNotifierWatcher").RegisterStatusNotifierItem(bn, dbus_interface="org.kde.StatusNotifierWatcher")
loop = GLib.MainLoop(); loop.run()
