#!/usr/bin/env python3
"""Spotify в островке, пока открыт, и микшер в карточке. tools/box run python3 tools/sandbox/spotify_isle_test.py [номера]"""
from kit import *
from game_test import sound, mix
def player(**e): p = subprocess.Popen([sys.executable, "tools/sandbox/player.py", ROOT + "/tools/sandbox/cover.png"], env={**os.environ, **e}, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL); procs.append(p); time.sleep(1.2); return p
def do(name, m): subprocess.run(["busctl", "--user", "call", "org.mpris.MediaPlayer2." + name, "/org/mpris/MediaPlayer2", "org.mpris.MediaPlayer2.Player", m], stdout=subprocess.DEVNULL)
def isle(): return I("isle")
def main(): return isle().split(" ")[1]
def bud(): return isle().split("| ")[1]
def t_1():
    "1. Spotify открыт без трека, играет, на паузе, закрыт"
    go(8); s = player(FAKE="spotify", EMPTY="1"); time.sleep(.6); ok("открыт без трека: в островке", main(), "spotify"); grab("isle-empty"); s.kill(); time.sleep(1.2); ok("закрыли: пропал", "spotify" in isle(), False)
    s = player(FAKE="spotify"); ok("играет", main(), "spotify"); time.sleep(2.6); do("spotify", "Pause"); time.sleep(1); ok("на паузе видно трек", ("small spotify" in isle(), "Ночной поезд" in texts("island")), (True, True)); grab("isle-pause"); time.sleep(22); ok("пауза дольше обычного срока: на месте", main(), "spotify"); s.kill(); time.sleep(1.2); ok("закрыли: пропал", "spotify" in isle(), False)
def t_2():
    "2. Вместе с другим плеером, уведомление и громкость сверху"
    go(8); I("set", "island.paused", 1); s = player(FAKE="spotify"); do("spotify", "Pause"); p = player(); time.sleep(3); ok("играет другой: он главный, Spotify кружком", (main(), bud()), ("music", "spotify")); do("tactotest", "Pause"); time.sleep(3); ok("другой ушёл через свой срок, Spotify остался", (main(), "music" in isle()), ("spotify", False))
    note("Проба", "Привет", "текст"); time.sleep(.7); ok("уведомление перебило", main(), "notif"); time.sleep(.2); I("set", "island.spotify", "false"); time.sleep(6); ok("выключено в настройках: ведёт себя как раньше", "spotify" in isle(), False); I("reset", "island.spotify"); time.sleep(.6); ok("включили: вернулся", "spotify" in isle()); I("reset", "island.paused")
def t_3():
    "3. Микшер в раскрытой карточке: строка появилась и ушла"
    go(8); s = player(FAKE="spotify"); time.sleep(2.4); I("island"); time.sleep(.9); ok("карточка", isle().startswith("card spotify")); M("move", 960, 120, "wait", 300); h = seen("island", "Mixer")[0]["h"]; ok("никто не звучит: пусто", h, 0); a = sound("Альфа"); ok("строка появилась", wait(lambda: "Альфа" in texts("island"), 6)); time.sleep(.8); ok("и место под неё", seen("island", "Mixer")[0]["h"] > 40); grab("isle-mix")
    f = seen("island", "fader")[0]; M("click", f["x"] + f["w"] * .3, f["y"] + f["h"] / 2, "wait", 500); ok("ползунок меняет", mix()["Альфа"]["v"] < .5); M("move", 960, 120, "wait", 200); a.kill(); time.sleep(1.4); ok("ушла и место сложилось", ("Альфа" in texts("island"), seen("island", "Mixer")[0]["h"]), (False, 0)); ok("островок не закрылся", isle().startswith("card"))
if __name__ == "__main__": one(); I("close"); run(t_1, t_2, t_3)
