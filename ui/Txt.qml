import QtQuick
import qs.core

Text {
    property string kind: "ui"   // ui, mono, head, dot
    property bool strong: false
    property bool dim: false
    property bool faint: false
    color: faint ? Theme.text3 : dim ? Theme.text2 : Theme.text
    readonly property string _f: kind === "mono" ? Theme.fontMono : kind === "head" ? Theme.fontHead : kind === "dot" ? Theme.fontDot : Theme.fontUi
    font.family: _f
    font.pixelSize: Theme.tM
    readonly property int _w: strong ? Theme.bold : Theme.thin
    font.weight: Theme.heft(_f, _w)
    font.variableAxes: Theme.axes(_f, _w)
    font.capitalization: kind === "head" && Theme.caps ? Font.AllUppercase : Font.MixedCase
    elide: wrapMode === Text.NoWrap ? Text.ElideRight : Text.ElideNone
    textFormat: Text.PlainText
    verticalAlignment: Text.AlignVCenter
}
