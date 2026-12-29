#version 440
// Пластинка из точек: обложка лежит на дорожках полутоном и крутится вместе с ними. Крайняя дорожка показывает, сколько сыграно.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float side;
    float pitch;
    float angle;      // радианы
    float art;        // 0..1: есть обложка
    float tint;       // сколько цвета взять с обложки
    float played;     // 0..1
    float hole;       // радиус середины, px
    float square;
    vec4 ink;
    vec4 accent;
    vec4 frame;       // карточка вокруг: где её угол и размер, px
    float corner;     // её скругление, меньше нуля: не обрезать
};
layout(binding = 1) uniform sampler2D cover;
const float TAU = 6.28318531;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
// Скруглённый край карточки: рисунок обрезает себя сам, чужая рамка с обрезкой рисовала бы по два кадра вместо одного
float card(vec2 p, vec2 s, float r) { vec2 q = abs(p - s * 0.5) - s * 0.5 + r; return clamp(0.5 - (length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r), 0.0, 1.0); }
void main() {
    vec2 p = (qt_TexCoord0 - 0.5) * side;
    float last = floor(side * 0.5 / pitch - 0.5), ring = floor(length(p) / pitch + 0.5);
    if (ring > last || ring * pitch < hole || abs(ring - last + 1.0) < 0.5) { fragColor = vec4(0.0); return; }
    bool rim = ring > last - 0.5;
    float n = max(1.0, floor(TAU * ring + 0.5)), st = TAU / n, turn = rim ? 0.0 : angle;
    float idx = floor((atan(p.y, p.x) - turn) / st + 0.5), a = idx * st;
    vec2 local = vec2(cos(a), sin(a)) * ring * pitch, at = vec2(cos(a + turn), sin(a + turn)) * ring * pitch;
    vec2 q = p - at; q = vec2(dot(q, normalize(at)), dot(q, vec2(-normalize(at).y, normalize(at).x)));
    float d = mix(length(q), max(abs(q.x), abs(q.y)), square), v; vec3 col = ink.rgb;
    if (rim) {
        float k = fract(a / TAU + 0.25 + 1.0), on = step(k, played), head = on * step(played - 1.6 / n, k);
        v = mix(0.16, 1.0, on); col = mix(ink.rgb, accent.rgb, head);
    } else {
        // Без обложки: блик винила стоит на месте, а царапины бегут
        float shine = pow(abs(cos(a + turn - 0.75)), 8.0), v0 = 0.10 + shine * 0.62 + step(0.93, hash(vec2(ring, mod(idx, n)))) * 0.35;
        vec3 c = texture(cover, 0.5 + local / side).rgb;
        float l = dot(c, vec3(0.30, 0.59, 0.11)), hi = max(max(c.r, c.g), max(c.b, 0.02));
        v = mix(v0, 0.14 + 0.86 * pow(l, 0.55) + shine * 0.14, art);
        col = mix(ink.rgb, mix(ink.rgb, c / hi, tint), art);
    }
    v = clamp(v, 0.0, 1.0);
    float r = pitch * 0.5 * mix(0.34, 0.86, v), al = (1.0 - smoothstep(r - 0.6, r + 0.6, d)) * mix(0.42, 1.0, v) * qt_Opacity;
    if (corner >= 0.0) al *= card(qt_TexCoord0 * side - frame.xy, frame.zw, corner);
    fragColor = vec4(col * al, al);
}
