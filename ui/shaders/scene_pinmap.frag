#version 440
#extension GL_GOOGLE_include_directive : require
// Высоты игл картинкой 64 на 64: клетка это игла, красный и зелёный вместе дают высоту
#include "scene_buf.glsl"
#include "pins.glsl"
void main() { float h = tall(floor(qt_TexCoord0 * 64.) - AT) * 255.; fragColor = vec4(floor(h) / 255., fract(h), 0., 1.); }
