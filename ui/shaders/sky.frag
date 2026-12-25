#version 440
// Погода на точечном поле. Курсор: от дождя зонт, снег и туман раздвигает, солнце тянется к нему, в грозу к нему бьёт молния.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;
    float kind;       // 0 ясно, 1 с прояснениями, 2 пасмурно, 3 туман, 4 дождь, 5 снег, 6 гроза
    float day;
    float push;       // 0..1: курсор над полем
    float flash;      // 0..1: молния
    float dotSize;
    float offSize;
    float square;
    vec2 grid;
    vec2 px;
    vec2 cursor;      // в клетках
    vec2 sun;         // где светило, в клетках
    vec4 hole;        // где стоит текст: x y w h, в клетках
    vec4 ink;
    vec4 accent;
    vec4 off;
};
float hash(float n) { return fract(sin(n * 127.1 + 3.7) * 43758.5453); }
vec2 v = vec2(0.0);   // яркость, краснота
void lit(float a, float red) { if (a > v.x) v = vec2(a, red); }
void body(vec2 c) {
    vec2 s = sun + (cursor - sun) * push * 0.22, q = c - s; float d = length(q), R = grid.y * 0.17;
    if (day > 0.5) {
        float a = atan(q.y, q.x) + t * 0.35, ray = step(0.45, cos(a * 8.0));
        lit(1.0 - smoothstep(R - 0.3, R + 0.6, d), 1.0);
        float len = R + 2.0 + (1.4 + 0.9 * sin(t * 1.3 + floor(a * 8.0 / 6.283) * 1.7)) + push * 1.5;
        lit(ray * step(R + 1.4, d) * (1.0 - smoothstep(len, len + 1.2, d)) * 0.95, 0.0);
    } else {
        lit((1.0 - smoothstep(R, R + 0.7, d)) * smoothstep(R * 0.95, R * 1.15, length(q - vec2(R * 0.62, -R * 0.45))), 0.0);
        float h = hash(c.x * 7.3 + c.y * 31.7), near = push * exp(-dot(c - cursor, c - cursor) / 14.0);
        lit(step(0.955 - near * 0.25, h) * (0.35 + 0.45 * abs(sin(t * 0.8 + h * 90.0)) + near), 0.0);
    }
}
void cloud(vec2 c, float y0, float amp) {
    float f = 0.0; float w = grid.x + 10.0;
    for (int i = 0; i < 6; i++) {
        float h = hash(float(i) * 3.1), r = 2.2 + h * 2.6;
        vec2 o = vec2(mod(float(i) * w / 6.0 + h * 3.0 + t * 0.55, w) - 5.0, y0 + (hash(float(i) * 9.7) - 0.5) * 2.4);
        vec2 q = (c - o) / vec2(1.55, 1.0); f += r * r / (dot(q, q) + 0.6);
    }
    f -= push * 5.0 * exp(-dot(c - cursor, c - cursor) / 9.0);
    lit(smoothstep(1.15, 2.6, f) * amp, 0.0);
}
void rain(vec2 c, float dens) {
    float h = hash(c.x), R = 5.5 * push, dx = (c.x - cursor.x) / max(R, 0.01), dome = abs(dx) < 1.0 && push > 0.05 ? cursor.y - 1.0 - sqrt(1.0 - dx * dx) * R * 0.62 : 999.0;
    float per = grid.y + 7.0, head = mod(t * (13.0 + 8.0 * h) + h * 97.0, per), k = head - c.y;
    float drop = step(hash(c.x * 5.3 + 1.0), dens) * step(0.0, k) * step(k, 3.6) * (1.0 - k / 4.4);
    if (c.y > dome + 0.5) drop = 0.0;
    lit(drop * 0.95, 0.0);
    if (abs(c.y - dome) <= 0.72) lit(1.0, 1.0);
    if (push > 0.05 && abs(c.x - floor(cursor.x)) < 0.5 && c.y > dome && c.y < cursor.y + 3.0) lit(0.5 * push, 0.0);
    if (c.y > grid.y - 1.5 && dome > 900.0) lit(step(0.62, hash(c.x + floor(t * 7.0 + h * 5.0) * 13.0)) * 0.6, 0.0);
}
void snow(vec2 c) {
    for (int j = 0; j < 2; j++) for (int i = -4; i <= 4; i++) {
        float x = c.x + float(i), h = hash(x * 1.7 + float(j) * 41.0); if (h > 0.62) continue;
        float y = mod(t * (1.8 + 2.4 * h) + h * 173.0, grid.y + 2.0) - 1.0, fx = x + sin(t * (0.5 + h) + h * 40.0) * 1.3;
        vec2 q = vec2(fx, y) - cursor; fx += push * sign(q.x + 0.01) * 4.2 * exp(-dot(q, q) / 12.0);
        if (abs(fx - c.x) < 0.5 && abs(y - c.y) < 0.5) lit(j == 0 ? 0.95 : 0.45, 0.0);
    }
    float g = 2.1 + 1.2 * sin(c.x * 0.42 + 1.0) + 0.7 * sin(c.x * 0.93), dx = c.x - cursor.x, deep = push * smoothstep(grid.y * 0.45, grid.y, cursor.y);
    g += deep * (1.6 * exp(-pow((abs(dx) - 4.5) / 1.8, 2.0)) - 4.0 * exp(-dx * dx / 8.0));
    lit(step(grid.y - 0.5 - g, c.y) * mix(0.95, 0.6, hash(c.x * 3.0 + c.y * 17.0)), 0.0);
}
void main() {
    vec2 g = qt_TexCoord0 * grid, cell = floor(g);
    float K = floor(kind + 0.5);
    if (K < 0.5) body(cell);
    else if (K < 1.5) { body(cell); cloud(cell, grid.y * 0.72, 0.85); }
    else if (K < 2.5) cloud(cell, grid.y * 0.40, 0.9);
    else if (K < 3.5) { float w = sin(cell.y * 1.15 + sin(cell.x * 0.23 + t * 0.7) * 1.7); lit(smoothstep(0.1, 0.9, w) * 0.75 * (1.0 - push * exp(-dot(cell - cursor, cell - cursor) / 16.0)), 0.0); }
    else if (K < 4.5) rain(cell, 0.6);
    else if (K < 5.5) snow(cell);
    else {
        rain(cell, 0.8); cloud(cell, 1.5, 0.75 + flash * 0.25);
        if (flash > 0.02 && cell.y < cursor.y) {
            float k = cell.y / max(1.0, cursor.y), x = mix(cursor.x + 5.0, cursor.x, k) + (hash(cell.y * 2.3 + floor(flash * 3.0)) - 0.5) * 3.4 * (1.0 - k);
            if (abs(cell.x - x) < 0.95) lit(flash, 1.0);
        }
    }
    vec2 e = max(hole.xy - cell - 1.0, cell - hole.xy - hole.zw); v.x *= smoothstep(-0.5, 1.5, max(e.x, e.y));
    vec2 q = abs(fract(g) - 0.5); float d = mix(length(q), max(q.x, q.y), square), aa = 0.75 * grid.x / max(px.x, 1.0);
    float r = 0.5 * mix(offSize, dotSize, v.x), m = 1.0 - smoothstep(r - aa, r + aa, d);
    vec4 col = mix(off, mix(ink, accent, v.y), clamp(v.x, 0.0, 1.0));
    float a = col.a * m * qt_Opacity; fragColor = vec4(col.rgb * a, a);
}
