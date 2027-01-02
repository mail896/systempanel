#version 440
// Helles Design: kehrt Hell und Dunkel um, der Farbton bleibt. Übersetzen: qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o plasmoid/contents/code/umkehr.frag.qsb umkehr.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; };
layout(binding = 1) uniform sampler2D source;
void main() {
    vec4 c = texture(source, qt_TexCoord0); vec3 r = c.a - c.rgb;
    r = vec3(dot(r, vec3(-0.574, 1.430, 0.144)), dot(r, vec3(0.426, 0.430, 0.144)), dot(r, vec3(0.426, 1.430, -0.856)));
    fragColor = vec4(clamp(r, 0.0, c.a), c.a) * qt_Opacity;
}
