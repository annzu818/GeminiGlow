#version 410 compatibility

#include "/settings.glsl"

/*
const int colortex0Format = RGBA16F;
const int colortex2Format = RGBA8;
const int colortex3Format = RGBA8;
const int colortex4Format = RGBA16F;
const int colortex5Format = RGBA16F;
*/

uniform sampler2D colortex0;
uniform sampler2D colortex2;
uniform sampler2D colortex3;
uniform sampler2D colortex4;
uniform sampler2D depthtex0;
uniform mat4 gbufferProjection;
uniform mat4 gbufferProjectionInverse;
uniform mat4 gbufferModelViewInverse;
uniform vec3 sunPosition;
uniform vec3 fogColor;
uniform vec3 cameraPosition;
uniform float far;
uniform float rainStrength;
uniform float frameTimeCounter;
uniform float viewWidth;
uniform float viewHeight;
uniform ivec2 eyeBrightnessSmooth;
uniform ivec2 eyeBrightness;
uniform int isEyeInWater;
uniform int moonPhase;
uniform int heldItemId;
uniform int heldItemId2;

in vec2 vTexCoord;

/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 color;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

vec3 hash33(vec3 p) {
    p = fract(p * vec3(443.897, 441.423, 437.195));
    p += dot(p, p.yxz + 19.19);
    return fract((p.xxy + p.yxx) * p.zyx);
}

float valueNoise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash21(i);
    float b = hash21(i + vec2(1.0, 0.0));
    float c = hash21(i + vec2(0.0, 1.0));
    float d = hash21(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

vec3 thermoPalette(float t) {
    t = clamp(t, 0.0, 1.0);
    vec3 c0 = vec3(0.02, 0.05, 0.22);
    vec3 c1 = vec3(0.16, 0.12, 0.62);
    vec3 c2 = vec3(0.82, 0.12, 0.35);
    vec3 c3 = vec3(1.00, 0.52, 0.06);
    vec3 c4 = vec3(1.45, 1.38, 0.95);

    if (t < 0.25) return mix(c0, c1, t / 0.25);
    if (t < 0.55) return mix(c1, c2, (t - 0.25) / 0.30);
    if (t < 0.82) return mix(c2, c3, (t - 0.55) / 0.27);
    return mix(c3, c4, (t - 0.82) / 0.18);
}

vec3 computeCaveMistParticles(vec3 worldDir, float sceneDist, float caveFactor) {
    if (caveFactor < 0.05 || isEyeInWater != 0) return vec3(0.0);

    vec3 totalMist = vec3(0.0);
    float cellSize = 2.4;

    for (int s = 0; s < 5; s++) {
        float stepDist = 1.6 + float(s) * 2.1;
        if (stepDist > sceneDist) break;

        vec3 sampleWorld = cameraPosition + worldDir * stepDist;
        vec3 cell = floor(sampleWorld / cellSize);
        vec3 rnd = hash33(cell);
        if (rnd.x < 0.52) continue;

        vec3 drift = vec3(
            sin(frameTimeCounter * 0.45 + rnd.y * 18.0),
            -fract(frameTimeCounter * 0.08 + rnd.z) * 0.5 + 0.25,
            cos(frameTimeCounter * 0.40 + rnd.x * 18.0)
        ) * 0.28;

        vec3 pPos = (cell + clamp(rnd + drift, vec3(0.15), vec3(0.85))) * cellSize;
        vec3 toP = pPos - cameraPosition;
        float proj = dot(toP, worldDir);

        if (proj > 1.0 && proj < sceneDist - 0.2) {
            float dRay = length(toP - worldDir * proj);
            float fade = smoothstep(13.0, 6.0, proj) * smoothstep(1.0, 2.2, proj);
            float speck = exp(-pow(dRay / 0.026, 2.0)) * fade;
            totalMist += vec3(0.55, 0.72, 0.85) * speck * 0.34;
        }
    }

    return totalMist * caveFactor;
}

#ifdef ENABLE_BIOLUM_FIREFLIES
vec3 compute3DFireflies(vec3 worldDir, float sceneDist, float nightVis, float playerOutdoors, float pixelOutdoors) {
    if (nightVis < 0.05 || rainStrength > 0.6 || isEyeInWater != 0 || cameraPosition.y < 40.0 || pixelOutdoors < 0.01) {
        return vec3(0.0);
    }

    vec3 totalGlow = vec3(0.0);
    float cellSize = 4.0;

    for (int s = 0; s < 8; s++) {
        float stepDist = 2.6 + float(s) * 2.7;
        if (stepDist > sceneDist) break;

        vec3 sampleWorld = cameraPosition + worldDir * stepDist;
        if (sampleWorld.y < max(50.0, cameraPosition.y - 6.0) || sampleWorld.y > cameraPosition.y + 10.0) continue;

        vec3 cell = floor(sampleWorld / cellSize);
        vec3 rnd = hash33(cell);
        if (rnd.x < 0.56) continue;

        vec3 drift = vec3(
            sin(frameTimeCounter * (0.9 + rnd.y) + rnd.z * 20.0),
            cos(frameTimeCounter * (0.7 + rnd.z) + rnd.x * 20.0) * 0.6,
            cos(frameTimeCounter * (0.8 + rnd.x) + rnd.y * 20.0)
        ) * 0.32;

        vec3 bugPos = (cell + clamp(rnd + drift, vec3(0.12), vec3(0.88))) * cellSize;
        vec3 toBug = bugPos - cameraPosition;
        float proj = dot(toBug, worldDir);

        if (proj > 1.8 && proj < sceneDist - 0.25) {
            float indoorGate = mix(playerOutdoors, 1.0, smoothstep(8.0, 15.0, proj)) * pixelOutdoors;
            if (indoorGate < 0.01) continue;

            float distToRay = length(toBug - worldDir * proj);
            float blink = 0.15 + 0.85 * pow(sin(frameTimeCounter * (1.6 + rnd.y * 2.0) + rnd.z * 30.0) * 0.5 + 0.5, 2.0);
            float distFade = smoothstep(24.0, 12.0, proj) * smoothstep(1.8, 4.2, proj);

            float core = exp(-pow(distToRay / 0.020, 2.0)) * 1.95;
            float halo = exp(-pow(distToRay / 0.062, 2.0)) * 0.20;
            vec3 bugCol = mix(vec3(0.68, 1.00, 0.26), vec3(1.00, 0.90, 0.28), rnd.y);
            totalGlow += bugCol * (core + halo) * blink * distFade * indoorGate;
        }
    }

    return totalGlow * nightVis * (1.0 - rainStrength);
}
#endif

#ifdef ENABLE_RAIN_LENS
vec2 computeRainLensOffset(vec2 uv, float skyExposure, out float dropHighlight) {
    dropHighlight = 0.0;
    // 頭上に直接空があるとき（スカイライト15=240）だけ雨粒を出し、屋根の下は除外
    float openSky = smoothstep(226.0, 239.0, float(eyeBrightness.y));
    if (rainStrength < 0.15 || openSky < 0.01 || isEyeInWater != 0) {
        return vec2(0.0);
    }

    // カメラの仰角（-1.0=真下, 0.0=水平, +1.0=真上）
    float lookUp = normalize((gbufferModelViewInverse * vec4(0.0, 0.0, -1.0, 0.0)).xyz).y;
    float pitchFactor = smoothstep(-0.35, 0.55, lookUp);
    float pitchGain = mix(0.20, 1.25, pitchFactor);

    float aspect = viewWidth / max(viewHeight, 1.0);
    vec2 p = vec2(uv.x * aspect, uv.y) * 11.5;
    vec2 cell = floor(p);
    vec2 f = fract(p) - 0.5;

    float rnd = hash21(cell);
    if (rnd < 0.62) return vec2(0.0);

    // 視線を上げた時だけ粒が滑らかに増え、下を向くとスッと減る
    float spawnThreshold = mix(0.86, 0.62, pitchFactor);
    float dropVis = smoothstep(spawnThreshold, spawnThreshold + 0.10, rnd);
    if (dropVis < 0.001) return vec2(0.0);

    float phase = fract(frameTimeCounter * (0.28 + rnd * 0.35) + rnd * 13.0);
    float slide = 0.27 - phase * 0.55;
    float lifeFade = sin(phase * 3.14159) * dropVis;

    vec2 center = vec2((rnd - 0.5) * 0.35, slide);
    vec2 diff = f - center;
    float d = length(diff);
    float radius = mix(0.11, 0.21, fract(rnd * 29.3));

    if (d < radius) {
        float rim = smoothstep(radius, radius * 0.35, d) * lifeFade;
        vec2 normal2D = diff / max(d, 0.001);
        dropHighlight = pow(max(dot(normal2D, normalize(vec2(-0.6, 0.8))), 0.0), 3.0) * rim * pitchGain * openSky;
        float strength = rainStrength * openSky * 0.018 * pitchGain;
        return -normal2D * rim * strength;
    }

    return vec2(0.0);
}
#endif

void main() {
    vec2 sampleUV = vTexCoord;

    if (isEyeInWater == 1) {
        float t = frameTimeCounter * 2.2;
        vec2 waveOffset = vec2(
            sin(vTexCoord.y * 24.0 + t) * 0.0028,
            cos(vTexCoord.x * 18.0 + t * 0.85) * 0.0022
        );
        sampleUV = clamp(vTexCoord + waveOffset, vec2(0.001), vec2(0.999));
    }

    float portalAura = 0.0;
    #ifdef ENABLE_GRAVITY_LENS
    if (isEyeInWater != 2 && isEyeInWater != 3) {
        vec2 px = vec2(1.0 / max(viewWidth, 1.0), 1.0 / max(viewHeight, 1.0));
        float r = 4.5 * max(viewHeight / 720.0, 1.0);
        float pC = texture(colortex2, sampleUV).g;
        float pR = texture(colortex2, clamp(sampleUV + vec2( r,  0.0) * px, vec2(0.001), vec2(0.999))).g;
        float pL = texture(colortex2, clamp(sampleUV + vec2(-r,  0.0) * px, vec2(0.001), vec2(0.999))).g;
        float pU = texture(colortex2, clamp(sampleUV + vec2( 0.0,  r) * px, vec2(0.001), vec2(0.999))).g;
        float pD = texture(colortex2, clamp(sampleUV + vec2( 0.0, -r) * px, vec2(0.001), vec2(0.999))).g;

        float nearby = max(pC, max(max(pR, pL), max(pU, pD)));
        if (nearby > 0.05) {
            vec2 grad = vec2(pR - pL, pU - pD);
            float swirl = sin(frameTimeCounter * 2.4 + sampleUV.x * 22.0 + sampleUV.y * 18.0);
            vec2 warp = grad * 0.0045 + vec2(-grad.y, grad.x) * swirl * 0.0018
                      + vec2(sin(frameTimeCounter * 3.0 + sampleUV.y * 32.0), cos(frameTimeCounter * 2.7 + sampleUV.x * 32.0)) * pC * 0.0012;
            sampleUV = clamp(sampleUV + warp, vec2(0.001), vec2(0.999));
            portalAura = length(grad) * (0.45 + 0.55 * (swirl * 0.5 + 0.5));
        }
    }
    #endif

    float dropHighlight = 0.0;
    #ifdef ENABLE_RAIN_LENS
    float skyExp = clamp(float(eyeBrightnessSmooth.y) / 240.0, 0.0, 1.0);
    vec2 lensOff = computeRainLensOffset(sampleUV, skyExp, dropHighlight);
    sampleUV = clamp(sampleUV + lensOff, vec2(0.001), vec2(0.999));
    #endif

    vec3 sceneColor = texture(colortex0, sampleUV).rgb;
    float depth = texture(depthtex0, sampleUV).r;
    vec4 auxData = texture(colortex2, sampleUV);
    vec4 envData = texture(colortex3, sampleUV);
    vec4 fxData  = texture(colortex4, sampleUV);

    #ifdef ENABLE_SSAO
    if (depth < 0.9999 && isEyeInWater == 0) {
        sceneColor *= fxData.a;
    }
    #endif

    sceneColor += vec3(0.55, 0.25, 0.95) * portalAura * 0.12;

    vec3 ndcPos = vec3(sampleUV, depth) * 2.0 - 1.0;
    vec4 viewPos = gbufferProjectionInverse * vec4(ndcPos, 1.0);
    viewPos.xyz /= viewPos.w;

    float sceneDist = (depth < 1.0) ? length(viewPos.xyz) : far * 2.0;
    vec3 worldDir = normalize((gbufferModelViewInverse * vec4(normalize(viewPos.xyz), 0.0)).xyz);
    vec3 worldPos = (gbufferModelViewInverse * vec4(viewPos.xyz, 1.0)).xyz + cameraPosition;

    vec3 sunDir = length(sunPosition) > 0.001
        ? normalize((gbufferModelViewInverse * vec4(sunPosition, 0.0)).xyz)
        : vec3(0.0, 1.0, 0.0);

    float dayFactor = smoothstep(-0.12, 0.28, sunDir.y);
    float nightFactor = smoothstep(0.08, -0.18, sunDir.y);
    float sunsetFactor = exp(-pow((sunDir.y - 0.04) / 0.22, 2.0));
    float bloodMoon = (moonPhase == 0) ? nightFactor : 0.0;
    float sunsetVis = sunsetFactor * (1.0 - rainStrength * 0.8);

    if (isEyeInWater == 1) {
        sceneColor *= mix(vec3(0.72, 0.92, 1.00), vec3(0.55, 0.72, 0.95), nightFactor);

        vec3 uwFogCol = mix(vec3(0.012, 0.048, 0.115), vec3(0.045, 0.30, 0.44), dayFactor);
        uwFogCol = mix(uwFogCol, vec3(0.16, 0.24, 0.30), sunsetVis * 0.55);

        if (depth < 1.0) {
            float uwFog = 1.0 - exp(-sceneDist * 0.048);
            sceneColor = mix(sceneColor, uwFogCol, clamp(uwFog, 0.0, 0.94));
        } else {
            sceneColor = mix(sceneColor, uwFogCol, 0.45);
        }

        float upGlow = smoothstep(0.15, 0.92, worldDir.y) * dayFactor * (1.0 - rainStrength * 0.7);
        sceneColor += vec3(0.12, 0.38, 0.48) * upGlow * 0.35;
    } else if (isEyeInWater == 2) {
        float heatWave = valueNoise(sampleUV * 12.0 + vec2(0.0, -frameTimeCounter * 1.4));
        vec3 lavaCol = mix(vec3(0.82, 0.18, 0.02), vec3(1.00, 0.44, 0.06), heatWave * 0.55);
        float lavaFog = (depth < 1.0) ? clamp(smoothstep(0.05, 1.65, sceneDist) * 0.88 + 0.12, 0.0, 1.0) : 1.0;
        sceneColor = mix(sceneColor, lavaCol, lavaFog);
    } else if (isEyeInWater == 3) {
        float skyBright = clamp(float(eyeBrightnessSmooth.y) / 240.0, 0.0, 1.0);
        float blkBright = clamp(float(eyeBrightnessSmooth.x) / 240.0, 0.0, 1.0);
        float lightLevel = clamp(max(skyBright * mix(0.32, 1.0, dayFactor), blkBright * 0.85), 0.22, 1.0);

        vec3 snowCol = mix(vec3(0.68, 0.78, 0.90), vec3(0.82, 0.88, 0.95), dayFactor);
        snowCol = mix(snowCol, vec3(0.84, 0.76, 0.74), sunsetVis * 0.45);
        snowCol *= lightLevel;

        float grain = valueNoise(sampleUV * 28.0 + vec2(frameTimeCounter * 0.15, -frameTimeCounter * 0.25)) * 0.07;
        snowCol += vec3(grain * lightLevel);

        float snowFog = (depth < 1.0) ? clamp(smoothstep(0.08, 1.95, sceneDist) * 0.90 + 0.10, 0.0, 1.0) : 1.0;
        sceneColor = mix(sceneColor, snowCol, snowFog);
    } else {
        vec2 envStep = vec2(32.0 / max(viewWidth, 1.0), 32.0 / max(viewHeight, 1.0));
        vec2 envNearby = (
            envData.rg +
            texture(colortex3, clamp(sampleUV + vec2( envStep.x, 0.0), vec2(0.001), vec2(0.999))).rg +
            texture(colortex3, clamp(sampleUV + vec2(-envStep.x, 0.0), vec2(0.001), vec2(0.999))).rg +
            texture(colortex3, clamp(sampleUV + vec2(0.0,  envStep.y), vec2(0.001), vec2(0.999))).rg +
            texture(colortex3, clamp(sampleUV + vec2(0.0, -envStep.y), vec2(0.001), vec2(0.999))).rg
        ) * 0.20;

        float sculkNearby = max(envData.r, envNearby.r);
        float swampNearby = max(envData.g, envNearby.g);

        float caveFactor = (1.0 - smoothstep(16.0, 110.0, float(eyeBrightnessSmooth.y)))
                         * smoothstep(64.0, 44.0, cameraPosition.y);

        if (depth < 1.0) {
            vec3 warmFog = mix(fogColor, vec3(0.95, 0.48, 0.22), sunsetVis * 0.72);
            warmFog = mix(warmFog, vec3(0.24, 0.04, 0.04), bloodMoon * 0.65);

            float deepFactor = smoothstep(10.0, -14.0, min(cameraPosition.y, worldPos.y));
            float humidCave = max(deepFactor, caveFactor * 0.65);
            vec3 deepFogCol = mix(vec3(0.055, 0.075, 0.105), vec3(0.032, 0.052, 0.095), deepFactor);
            vec3 finalFogCol = mix(warmFog, deepFogCol, humidCave * 0.85);

            float fogDensity = mix(0.60, 0.92, humidCave);
            float fogFactor = clamp(pow(sceneDist / max(far, 1.0), mix(2.2, 1.25, humidCave)) * fogDensity, 0.0, 0.86);
            sceneColor = mix(sceneColor, finalFogCol, fogFactor);

            if (caveFactor > 0.05) {
                float mistNoise = valueNoise(worldPos.xz * 0.08 + vec2(frameTimeCounter * 0.05, -frameTimeCounter * 0.03));
                float humidLayer = (1.0 - exp(-sceneDist * 0.024)) * caveFactor * (0.45 + 0.55 * mistNoise);
                sceneColor = mix(sceneColor, vec3(0.07, 0.10, 0.13), clamp(humidLayer * 0.34, 0.0, 0.34));
            }

            if (sculkNearby > 0.04) {
                float lowBand = smoothstep(6.0, -1.5, worldPos.y - cameraPosition.y);
                float eerieNoise = valueNoise(worldPos.xz * 0.14 + vec2(frameTimeCounter * 0.10, frameTimeCounter * 0.06)) * 0.65
                                 + valueNoise(worldPos.xz * 0.32 - vec2(frameTimeCounter * 0.08, 0.0)) * 0.35;
                float sculkFog = smoothstep(0.04, 0.55, sculkNearby) * (0.35 + 0.65 * lowBand)
                               * smoothstep(1.5, 16.0, sceneDist) * (0.45 + 0.55 * eerieNoise);
                sceneColor = mix(sceneColor, vec3(0.02, 0.24, 0.28), clamp(sculkFog * 0.68, 0.0, 0.68));
            }

            if (swampNearby > 0.04 && nightFactor > 0.05) {
                float groundBand = smoothstep(70.0, 63.0, worldPos.y) * smoothstep(57.0, 62.5, worldPos.y);
                float g1 = valueNoise(worldPos.xz * 0.18 + vec2(frameTimeCounter * 0.10, -frameTimeCounter * 0.06));
                float g2 = valueNoise(worldPos.xz * 0.48 - vec2(frameTimeCounter * 0.14, frameTimeCounter * 0.11));
                float gasMist = smoothstep(0.42, 0.85, g1 * 0.6 + g2 * 0.4) * groundBand * swampNearby * nightFactor;
                float wisp = pow(smoothstep(0.68, 0.94, g2), 3.0) * groundBand * swampNearby * nightFactor;
                float distMask = smoothstep(2.0, 12.0, sceneDist) * smoothstep(55.0, 22.0, sceneDist);
                sceneColor += vec3(0.14, 0.62, 0.72) * gasMist * distMask * 0.42;
                sceneColor += vec3(0.45, 0.96, 1.00) * wisp * distMask * 1.15;
            }
        }

        float highAlt = smoothstep(88.0, 112.0, cameraPosition.y);
        if (highAlt > 0.01 && worldDir.y < 0.05) {
            float seaLevel = 84.0;
            float tHit = (seaLevel - cameraPosition.y) / min(worldDir.y, -0.02);
            if (tHit > 0.0 && tHit < sceneDist) {
                vec3 cloudHit = cameraPosition + worldDir * tHit;
                float cn = valueNoise(cloudHit.xz * 0.022 + vec2(frameTimeCounter * 0.04, 0.0)) * 0.65
                         + valueNoise(cloudHit.xz * 0.055 - vec2(0.0, frameTimeCounter * 0.03)) * 0.35;
                float depthInSea = clamp((sceneDist - tHit) / 38.0, 0.0, 1.0);
                float distFade = smoothstep(14.0, 65.0, tHit);
                float seaMask = highAlt * depthInSea * distFade * smoothstep(0.28, 0.78, cn);

                vec3 seaCol = mix(vec3(0.06, 0.09, 0.17), vec3(0.92, 0.96, 1.00), dayFactor);
                seaCol = mix(seaCol, vec3(1.00, 0.64, 0.42), sunsetVis * 0.85);
                seaCol = mix(seaCol, vec3(0.32, 0.08, 0.09), bloodMoon * 0.65);

                sceneColor = mix(sceneColor, seaCol, clamp(seaMask * 0.88, 0.0, 0.88));
            }
        }

        sceneColor += computeCaveMistParticles(worldDir, sceneDist, caveFactor);

        #ifdef ENABLE_BIOLUM_FIREFLIES
        float playerOutdoors = smoothstep(48.0, 144.0, float(eyeBrightnessSmooth.y));
        float pixelOutdoors  = (depth >= 0.9999) ? 1.0 : smoothstep(0.28, 0.58, auxData.b);
        sceneColor += compute3DFireflies(worldDir, sceneDist, nightFactor, playerOutdoors, pixelOutdoors);
        #endif
    }

    #if defined(ENABLE_GODRAYS) || defined(ENABLE_INDIRECT_LIGHT)
    if (isEyeInWater != 2 && isEyeInWater != 3) {
        sceneColor += fxData.rgb;
    }
    #endif

    #ifdef ENABLE_RAIN_LENS
    sceneColor += vec3(0.85, 0.93, 1.00) * dropHighlight * rainStrength * 0.35;
    #endif

    #ifdef ENABLE_THERMO
    bool isZooming = (gbufferProjection[1][1] > 4.2);
    bool thermoTrigger = (heldItemId2 == 104) || (heldItemId == 104 && heldItemId2 == 103);
    if (isZooming && thermoTrigger && isEyeInWater != 2 && isEyeInWater != 3) {
        float luma = dot(sceneColor, vec3(0.2126, 0.7152, 0.0722));
        float distCool = exp(-sceneDist * 0.018);
        float baseTemp = clamp(luma * 0.24 * distCool + 0.05, 0.0, 0.36);
        if (depth >= 0.9999) {
            baseTemp = 0.04;
        }
        float heat = max(baseTemp, auxData.r);
        sceneColor = thermoPalette(heat);
    }
    #endif

    color = vec4(sceneColor, 1.0);
}