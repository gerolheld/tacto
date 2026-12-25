#version 440
// Горы из звука: впереди то, что играет сейчас, дальше уходят прошлые секунды. Ближний хребет закрывает дальние.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float pitch;
    float square;
    float big;
    float push;
    float rows;       // строк в картинке
    float head;       // строка с тем, что играет сейчас
    float shift;      // 0..1: на сколько хребты уехали к следующей строке
    vec2 px;
    vec2 cursor;
    vec4 ink;
    vec4 accent;
};
layout(binding = 1) uniform sampler2D wave;
float tx(float i, float y) { return texture(wave, vec2((min(i, 31.0) + 0.5) / 32.0, y)).r; }
float at(float x, float y) { float f = clamp(x, 0.0, 1.0) * 31.0, i = floor(f); return mix(tx(i, y), tx(i + 1.0, y), smoothstep(0.0, 1.0, f - i)); }
// Высота хребта i в столбике cx, без холма под курсором
float ridge(float f, float cx) { float t = pow(abs(cx - 0.5) * 2.0, 0.85); return at(t, (mod(head - f + rows * 2.0, rows) + 0.5) / rows) * (1.0 - smoothstep(0.72, 1.0, t)); }
float deep(float f) { return f < 0.5 ? 0.0 : (f - 1.0 + shift + 0.35) / (rows - 1.0); }
float line(float f, float X) {
    float z = deep(f), y0 = mix(px.y - pitch, px.y * 0.42, pow(z, 0.80)), cx = (X - px.x * 0.5) / (px.x * (1.0 - 0.30 * z)) + 0.5, dx = (X - cursor.x) / 54.0, dy = (y0 - cursor.y) / (px.y * 0.30);
    return y0 - max(ridge(f, cx), push * 0.8 * exp(-dx * dx - dy * dy)) * px.y * 0.40 * (1.0 - 0.35 * z);
}
void main() {
    vec2 p = qt_TexCoord0 * px; float n = floor(px.x / pitch);
    fragColor = vec4(0.0);
    for (int i = 0; i < 32; i++) {
        float f = float(i); if (f > rows - 1.5) return;
        float z = deep(f), s = 1.0 - 0.30 * z, x = (p.x - px.x * 0.5) / (px.x * s) + 0.5;
        if (x < 0.0 || x >= 1.0) return;                      // дальние хребты уже: за ними искать нечего
        float cx = (floor(x * n) + 0.5) / n, X = (cx - 0.5) * px.x * s + px.x * 0.5;
        float y = line(f, X), r = pitch * 0.5 * mix(big, big * 0.62, z);
        vec2 q = p - vec2(X, y); float d = mix(length(q), max(abs(q.x), abs(q.y)), square);
        if (d < r + 0.6) {
            for (int j = 0; j < i; j++) if (line(float(j), X) < y - 0.5) return;     // точка целиком за ближним хребтом
            vec3 col = i == 0 ? mix(ink.rgb, accent.rgb, smoothstep(0.42, 0.62, (px.y - pitch - y) / (px.y * 0.40))) : ink.rgb;
            float al = (1.0 - smoothstep(r - 0.6, r + 0.6, d)) * mix(1.0, 0.16, pow(z, 0.7)) * ink.a * qt_Opacity * (1.0 - smoothstep(0.92, 1.0, z));
            fragColor = vec4(col * al, al); return;
        }
        if (p.y > y + pitch * 1.5) return;                    // глубоко под хребтом: всё, что дальше, закрыто
    }
}
