#version 410 compatibility

#include "/settings.glsl"

uniform sampler2D colortex0;
uniform sampler2D depthtex0;
uniform float viewWidth;
uniform float viewHeight;
uniform int isEyeInWater;

in vec2 vTexCoord;

/* RENDERTARGETS: 5 */
layout(location = 0) out vec4 color;

vec3 extractBloomSample(vec2 uv) {
    vec3 s = texture(colortex0, uv).rgb;
    float d = texture(depthtex0, uv).r;
    float peak = max(s.r, max(s.g, s.b));
    float threshold = (d >= 0.9999) ? 1.45 : 1.35;
    float excess = max(peak - threshold, 0.0);
    float extractScale = excess / max(peak, 0.0001);
    return min(s * extractScale * 0.90, vec3(3.5));
}

void main() {
    if (isEyeInWater == 2 || isEyeInWater == 3) {
        color = vec4(0.0, 0.0, 0.0, 1.0);
        return;
    }

    vec2 px = vec2(1.0 / max(viewWidth, 1.0), 1.0 / max(viewHeight, 1.0));
    vec3 sum = extractBloomSample(clamp(vTexCoord + vec2(-1.0, -1.0) * px, vec2(0.001), vec2(0.999)))
             + extractBloomSample(clamp(vTexCoord + vec2( 1.0, -1.0) * px, vec2(0.001), vec2(0.999)))
             + extractBloomSample(clamp(vTexCoord + vec2(-1.0,  1.0) * px, vec2(0.001), vec2(0.999)))
             + extractBloomSample(clamp(vTexCoord + vec2( 1.0,  1.0) * px, vec2(0.001), vec2(0.999)));

    color = vec4(sum * 0.25, 1.0);
}