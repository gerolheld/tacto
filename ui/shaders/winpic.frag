#version 440
// Копия окна: скругление и рамка считаются в точках экрана, поэтому не зависят от масштаба копии.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 o;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 px;        // размер на экране
    float radius;
    float rim;      // толщина рамки
    vec4 line;      // цвет рамки
    float fade;     // 0 как есть, 1 приглушено
};
layout(binding = 1) uniform sampler2D src;
void main() {
    vec2 p = (qt_TexCoord0 - .5) * px, h = px * .5; float r = min(radius, min(h.x, h.y));
    vec2 q = abs(p) - h + r; float d = length(max(q, 0.)) + min(max(q.x, q.y), 0.) - r;
    vec4 c = texture(src, qt_TexCoord0); c.rgb *= 1. - fade * .55;
    float edge = rim > 0. ? clamp(d + rim + .5, 0., 1.) : 0.;
    c = mix(c, vec4(line.rgb * line.a, line.a) + c * (1. - line.a), edge);
    o = c * clamp(.5 - d, 0., 1.) * qt_Opacity;
}
