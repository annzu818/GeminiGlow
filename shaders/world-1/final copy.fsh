#version 410 compatibility

#include "/settings.glsl"

uniform sampler2D colortex0;
uniform sampler2D colortex1;
uniform float viewWidth;
uniform float viewHeight;

in vec2 vTexCoord;

/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 color;

vec3 acesToneMap(vec3 x) {
    const float a = 2.51;
    const float b = 0.03;
    const float c = 2.43;
    const float d = 0.59;
    const float e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), 0.0, 1.0);
}

void main() {
    vec3 col = texture(colortex0, vTexCoord).rgb;
    col = pow(max(col, vec3(0.0)), vec3(2.2));

    #ifdef ENABLE_BLOOM
    float scale = max(viewHeight / 720.0, 1.0);
    vec2 px = vec2(scale / max(viewWidth, 1.0), scale / max(viewHeight, 1.0));

    // 1) 中心の芯のにじみ
    vec3 centerBloom = texture(colortex1, vTexCoord).rgb;

    // 2) 内側リング（半径 10px）
    vec3 innerRing = (
        texture(colortex1, clamp(vTexCoord + vec2( 7.0,  7.0) * px, vec2(0.001), vec2(0.999))).rgb +
        texture(colortex1, clamp(vTexCoord + vec2(-7.0,  7.0) * px, vec2(0.001), vec2(0.999))).rgb +
        texture(colortex1, clamp(vTexCoord + vec2( 7.0, -7.0) * px, vec2(0.001), vec2(0.999))).rgb +
        texture(colortex1, clamp(vTexCoord + vec2(-7.0, -7.0) * px, vec2(0.001), vec2(0.999))).rgb
    ) * 0.25;

    // 3) 外側リング（半径 22px）
    vec3 outerRing = (
        texture(colortex1, clamp(vTexCoord + vec2( 22.0,   0.0) * px, vec2(0.001), vec2(0.999))).rgb +
        texture(colortex1, clamp(vTexCoord + vec2(-22.0,   0.0) * px, vec2(0.001), vec2(0.999))).rgb +
        texture(colortex1, clamp(vTexCoord + vec2(  0.0,  22.0) * px, vec2(0.001), vec2(0.999))).rgb +
        texture(colortex1, clamp(vTexCoord + vec2(  0.0, -22.0) * px, vec2(0.001), vec2(0.999))).rgb +
        texture(colortex1, clamp(vTexCoord + vec2( 15.5,  15.5) * px, vec2(0.001), vec2(0.999))).rgb +
        texture(colortex1, clamp(vTexCoord + vec2(-15.5,  15.5) * px, vec2(0.001), vec2(0.999))).rgb +
        texture(colortex1, clamp(vTexCoord + vec2( 15.5, -15.5) * px, vec2(0.001), vec2(0.999))).rgb +
        texture(colortex1, clamp(vTexCoord + vec2(-15.5, -15.5) * px, vec2(0.001), vec2(0.999))).rgb
    ) * 0.125;

    vec3 bloom = centerBloom * 0.50 + innerRing * 0.45 + outerRing * 0.40;
    col += max(bloom, vec3(0.0)) * float(BLOOM_STRENGTH) * 0.72;
    #endif

    col *= 1.25;
    col = acesToneMap(col);

    float luma = dot(col, vec3(0.2126, 0.7152, 0.0722));
    col = mix(vec3(luma), col, 1.15);

    vec2 centered = vTexCoord - 0.5;
    float vignette = 1.0 - dot(centered, centered) * 0.45;
    col *= clamp(vignette, 0.7, 1.0);

    col = pow(max(col, vec3(0.0)), vec3(1.0 / 2.2));

    color = vec4(col, 1.0);
}