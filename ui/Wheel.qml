import QtQuick

// Колесо по щелчкам. Qt 6.12 часто считает колесо тачпадом, поэтому слушаем обоих, а мелкие шажки тачпада складываем в целые.
WheelHandler {
    id: root
    signal turned(int n)             // 1 от себя, -1 к себе
    property real _sum: 0
    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    onWheel: e => {
        const d = e.angleDelta.y || -e.angleDelta.x; if (!d) return;
        if (d * _sum < 0) _sum = 0; _sum += d; if (Math.abs(_sum) < 120) return;
        const n = _sum > 0 ? 1 : -1; _sum = 0; root.turned(n);
    }
}
