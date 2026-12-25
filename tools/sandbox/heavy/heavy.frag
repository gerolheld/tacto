#version 440
// Нарочно тяжёлый рисунок: занимает видеокарту, как игра. work задаёт число шагов на точку
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float time; float work; };
void main() {
    vec2 z = vec2(0.0), c = qt_TexCoord0 * 0.02 + vec2(-0.7453, 0.1127); float a = time;
    for (int i = 0; i < int(work); i++) { z = vec2(z.x * z.x - z.y * z.y, 2.0 * z.x * z.y) + c; if (dot(z, z) > 4.0) z = fract(z * 0.37 + a) - 0.5; a = fract(sin(a * 12.9898 + z.x) * 43.7585); }
    fragColor = vec4(0.25 + 0.2 * z.x, 0.2 + 0.2 * a, 0.3 + 0.2 * z.y, 1.0) * qt_Opacity;
}
