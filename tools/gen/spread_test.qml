import QtQuick
import "../../services/spread.js" as S
QtObject { Component.onCompleted: {
    let bad = 0, worst = 1; const a = { x: 260, y: 90, w: 1620, h: 930 }, rnd = (p, q) => p + Math.random() * (q - p);
    for (let t = 0; t < 3000; t++) {
        const n = 1 + Math.floor(Math.random() * 20), w = [];
        for (let i = 0; i < n; i++) w.push({ id: "w" + i, x: rnd(0, 1500), y: rnd(0, 800), w: Math.random() < .1 ? rnd(20, 90) : rnd(200, 1920), h: Math.random() < .1 ? rnd(20, 90) : rnd(150, 1080) });
        const o = S.spread(w, a, 26, 34, 0.8), l = Object.values(o), say = m => { if (bad++ < 5) console.log("✗", m, n, JSON.stringify(w)); };
        if (l.length !== n) say("потеряно окно");
        l.forEach((p, i) => { if (p.x < a.x - 1 || p.y < a.y - 1 || p.x + p.w > a.x + a.w + 1 || p.y + p.h + 34 > a.y + a.h + 1) say("вылезло"); const r = w[i] && o["w" + i]; if (Math.abs(r.w / r.h - Math.max(40, w[i].w) / Math.max(40, w[i].h)) > .01 * r.w / r.h) say("пропорции"); worst = Math.min(worst, r.w * r.h / (a.w * a.h) * n);
            for (let j = 0; j < i; j++) { const q = l[j]; if (p.x < q.x + q.w - .5 && q.x < p.x + p.w - .5 && p.y < q.y + q.h - .5 && q.y < p.y + p.h - .5) say("наложение"); } });
    }
    const two = S.spread([{ id: "л", x: 0, y: 0, w: 950, h: 1050 }, { id: "п", x: 960, y: 0, w: 950, h: 1050 }], a, 26, 34, .8); if (two["л"].x > two["п"].x) { bad++; console.log("✗ левое ушло вправо"); }
    if (S.toward(two, "л", 1, 0) !== "п" || S.toward(two, "п", 1, 0) !== "") { bad++; console.log("✗ стрелки"); }
    console.log(bad ? "ошибок " + bad : "✓ 3000 раскладок без наложений"); Qt.exit(bad ? 1 : 0);
} }
