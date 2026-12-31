#version 410 compatibility

#include "/settings.glsl"

uniform sampler2D colortex0;
uniform sampler2D colortex2;
uniform sampler2D colortex5;
uniform mat4 gbufferProjection;
uniform vec3 cameraPosition;
uniform vec3 previousCameraPosition;
uniform float frameTime;
uniform float frameTimeCounter;
uniform float playerMood;
uniform float rainStrength;
uniform float thunderStrength;
uniform float viewWidth;
uniform float viewHeight;
uniform ivec2 eyeBrightnessSmooth;
uniform int heldItemId;
uniform int heldItemId2;
uniform int heldBlockLightValue;
uniform int heldBlockLightValue2;

in vec2 vTexCoord;

/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 color;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

vec3 srgbToLinearSafe(vec3 c) {
    vec3 base = pow(clamp(c, 0.0, 1.0), vec3(2.2));
    vec3 hdr  = max(c - 1.0, vec3(0.0));
    return base + hdr * 1.10;
}

vec3 acesToneMap(vec3 x) {
    const float a = 2.51;
    const float b = 0.03;
    const float c = 2.43;
    const float d = 0.59;
    const float e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), 0.0, 1.0);
}

vec3 sampleRadialBlur(vec2 uv, vec2 dir, float amt) {
    vec3 acc = vec3(0.0);
    const float weights[6] = float[6](0.28, 0.23, 0.18, 0.14, 0.10, 0.07);
    for (int i = 0; i < 6; i++) {
        vec2 sUV = clamp(uv - dir * amt * (float(i) * 0.42), vec2(0.001), vec2(0.999));
        acc += texture(colortex0, sUV).rgb * weights[i];
    }
    return acc;
}

void main() {
    vec2 centered = vTexCoord - 0.5;
    float radialDist = length(centered);
    vec2 radialDir = centered / max(radialDist, 0.0001);

    float speedFactor = 0.0;
    #ifdef ENABLE_SPEED_LINES
    float moveSpeed = length(cameraPosition - previousCameraPosition) / max(frameTime, 0.001);
    if (moveSpeed > 80.0) moveSpeed = 0.0;
    speedFactor = smoothstep(5.8, 20.0, moveSpeed);
    #endif

    float caAmt = 0.0;
    #ifdef ENABLE_CHROMATIC_ABERRATION
    float portalNear = texture(colortex2, vTexCoord).g;
    float edgeMask = smoothstep(0.28, 0.72, radialDist);
    caAmt = (edgeMask * speedFactor * 0.0045) + (portalNear * (0.35 + 0.65 * edgeMask) * 0.0032);
    #endif

    vec3 col;
    if (caAmt > 0.0001) {
        vec2 rUV = clamp(vTexCoord + radialDir * caAmt, vec2(0.001), vec2(0.999));
        vec2 bUV = clamp(vTexCoord - radialDir * caAmt, vec2(0.001), vec2(0.999));
        float r = (speedFactor > 0.01) ? sampleRadialBlur(rUV, radialDir, speedFactor * 0.022).r : texture(colortex0, rUV).r;
        float g = (speedFactor > 0.01) ? sampleRadialBlur(vTexCoord, radialDir, speedFactor * 0.022).g : texture(colortex0, vTexCoord).g;
        float b = (speedFactor > 0.01) ? sampleRadialBlur(bUV, radialDir, speedFactor * 0.022).b : texture(colortex0, bUV).b;
        col = vec3(r, g, b);
    } else if (speedFactor > 0.01) {
        col = sampleRadialBlur(vTexCoord, radialDir, speedFactor * 0.022);
    } else {
        col = texture(colortex0, vTexCoord).rgb;
    }

    col = srgbToLinearSafe(max(col, vec3(0.0)));

    #ifdef ENABLE_BLOOM
    float scale = max(viewHeight / 720.0, 1.0);
    vec2 wide = vec2(15.0 * scale / max(viewWidth, 1.0), 15.0 * scale / max(viewHeight, 1.0));

    vec3 centerBloom = texture(colortex5, vTexCoord).rgb;
    vec3 haloBloom = (
        texture(colortex5, clamp(vTexCoord + vec2( wide.x,  wide.y), vec2(0.001), vec2(0.999))).rgb +
        texture(colortex5, clamp(vTexCoord + vec2(-wide.x,  wide.y), vec2(0.001), vec2(0.999))).rgb +
        texture(colortex5, clamp(vTexCoord + vec2( wide.x, -wide.y), vec2(0.001), vec2(0.999))).rgb +
        texture(colortex5, clamp(vTexCoord + vec2(-wide.x, -wide.y), vec2(0.001), vec2(0.999))).rgb
    ) * 0.25;

    vec3 bloom = centerBloom * 0.62 + haloBloom * 0.38;
    col += max(bloom, vec3(0.0)) * float(BLOOM_STRENGTH) * 0.25;
    #endif

    // 天気連動の露出調整（屋外のみ雨・雷雨で自然に落ち着かせる）
    float outdoorAmt = smoothstep(24.0, 210.0, float(eyeBrightnessSmooth.y));
    float weatherExposure = mix(1.0, 0.90, rainStrength * outdoorAmt)
                          * mix(1.0, 0.84, thunderStrength * outdoorAmt);

    float exposure = 1.18;
    #ifdef ENABLE_AUTO_EXPOSURE
    float indoorLight = smoothstep(16.0, 140.0, float(eyeBrightnessSmooth.x));
    float indoorExposure = mix(1.36, 1.24, indoorLight);
    exposure = mix(indoorExposure, 1.16, outdoorAmt);
    #endif

    col *= exposure * weatherExposure;
    col = acesToneMap(col);

    // 雨・雷雨時は彩度もわずかに落ち着かせてしっとりした空気感に
    float weatherSat = mix(1.15, 1.03, rainStrength * outdoorAmt);
    weatherSat = mix(weatherSat, 0.94, thunderStrength * outdoorAmt);
    float luma = dot(col, vec3(0.2126, 0.7152, 0.0722));
    col = mix(vec3(luma), col, weatherSat);

    float vignette = 1.0 - dot(centered, centered) * 0.45;
    col *= clamp(vignette, 0.7, 1.0);

    #ifdef ENABLE_CAVE_HEARTBEAT
    {
        float darkCave = (1.0 - smoothstep(8.0, 80.0, float(eyeBrightnessSmooth.y)))
                       * (1.0 - smoothstep(18.0, 110.0, float(eyeBrightnessSmooth.x)));
        float hasTorch = (heldBlockLightValue > 0 || heldBlockLightValue2 > 0) ? 0.25 : 1.0;
        float horror = clamp((playerMood * 1.15 + darkCave * 0.45) * hasTorch, 0.0, 1.0);

        if (horror > 0.03) {
            float cycle = fract(frameTimeCounter * mix(0.85, 1.45, horror));
            float beat1 = exp(-pow((cycle - 0.12) / 0.055, 2.0));
            float beat2 = exp(-pow((cycle - 0.28) / 0.065, 2.0)) * 0.65;
            float beat = beat1 + beat2;

            float hLuma = dot(col, vec3(0.2126, 0.7152, 0.0722));
            col = mix(col, vec3(hLuma), horror * 0.48);

            float grain = (hash21(vTexCoord * 450.0 + fract(frameTimeCounter * 17.0)) - 0.5) * 0.08 * horror;
            col += vec3(grain);

            float edge = smoothstep(0.26, 0.72, radialDist);
            col *= 1.0 - edge * horror * (0.28 + 0.26 * beat);
            col += vec3(0.14, 0.01, 0.01) * edge * horror * beat * 0.75;
        }
    }
    #endif

    #ifdef ENABLE_THERMO
    bool isZooming = (gbufferProjection[1][1] > 4.2);
    bool thermoTrigger = (heldItemId2 == 104) || (heldItemId == 104 && heldItemId2 == 103);
    if (isZooming && thermoTrigger) {
        float scanline = 0.92 + 0.08 * sin(vTexCoord.y * viewHeight * 1.6);
        col *= scanline;
    }
    #endif

    col = pow(max(col, vec3(0.0)), vec3(1.0 / 2.2));

    color = vec4(col, 1.0);
}