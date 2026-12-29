import QtQuick

// Ровный ход для того, что движется само: музыка, пластинка. Не чаще шестидесяти кадров в секунду, какой бы быстрый ни был экран:
// на 100 Гц берёт каждый второй кадр, на 240 каждый четвёртый. Для ответа на руку не годится, там нужны все кадры экрана.
FrameAnimation {
    id: root
    signal step(real dt)
    property real _sum: 0
    property int _n: 0
    running: false
    onRunningChanged: { _sum = 0; _n = 0; }
    onTriggered: { _sum += frameTime; if (++_n < Math.max(1, Math.round(0.0167 / Math.max(0.004, smoothFrameTime)))) return; const dt = Math.min(0.05, _sum); _sum = 0; _n = 0; if (dt > 0) step(dt); }
}
