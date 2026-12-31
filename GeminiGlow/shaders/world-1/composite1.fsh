#version 410 compatibility

#include "/settings.glsl"

uniform sampler2D colortex1;
uniform float viewWidth;
uniform float viewHeight;

in vec2 vTexCoord;

/* RENDERTARGETS: 1 */
layout(location = 0) out vec4 color;

void main() {
    #ifdef ENABLE_BLOOM
    float scale = max(viewHeight / 720.0, 1.0);
    float stepX = (2.8 * scale) / max(viewWidth, 1.0);

    vec3 sum = vec3(0.0);
    float weightSum = 0.0;

    for (int i = -6; i <= 6; i++) {
        float w = exp(-float(i * i) / 14.0);
        vec2 uv = clamp(vTexCoord + vec2(float(i) * stepX, 0.0), vec2(0.001), vec2(0.999));
        sum += texture(colortex1, uv).rgb * w;
        weightSum += w;
    }

    color = vec4(sum / weightSum, 1.0);
    #else
    color = vec4(0.0, 0.0, 0.0, 1.0);
    #endif
}