import QtQuick
import qs.core
import qs.ui

Column {
    id: root
    property var family
    // Капли и волна есть не в каждом стиле, это видно по его style.json
    readonly property var out: [family && family.raw.round > 0.5 && family.raw.surface === "" ? "" : "look.drops", family?.raw.press.ripple > 0 ? "" : "motion.ripple"].filter(k => k)
    width: parent ? parent.width : 600; spacing: Theme.l
    MotionTry {}
    AutoPage { page: "motion"; drop: root.out }
    Fold { keys: ["motion.bounce", "motion.magnet", "motion.ripple"]; AutoPage { page: "motion"; rare: true; drop: root.out } }
}
