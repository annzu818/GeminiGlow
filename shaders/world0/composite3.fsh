#version 410 compatibility

#include "/settings.glsl"

uniform sampler2D colortex5;
uniform float viewWidth;
uniform float viewHeight;

in vec2 vTexCoord;

/* RENDERTARGETS: 5 */
layout(location = 0) out vec4 color;

void main() {
    float scale = max(viewHeight / 720.0, 1.0);
    float stepX = (4.5 * scale) / max(viewWidth, 1.0);

    vec3 sum = vec3(0.0);
    float weightSum = 0.0;

    for (int i = -4; i <= 4; i++) {
        float w = exp(-float(i * i) / 8.5);
        vec2 uv = clamp(vTexCoord + vec2(float(i) * stepX, 0.0), vec2(0.001), vec2(0.999));
        sum += texture(colortex5, uv).rgb * w;
        weightSum += w;
    }

    color = vec4(sum / weightSum, 1.0);
}