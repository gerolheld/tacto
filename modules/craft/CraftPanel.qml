import QtQuick
import qs.core
import qs.ui

// Окно сборки своего виджета. Открывается на номере виджета со стола или пустым, для нового. Закрыли: выгружается целиком.
Overlay {
    id: root
    name: "craft"; shade: 0.96; firm: true
    content: Component { Page { k: root.k; open: root.open } }
}
