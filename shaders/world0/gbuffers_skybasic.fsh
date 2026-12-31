#version 410 compatibility

#include "/settings.glsl"

uniform mat4 gbufferProjectionInverse;
uniform mat4 gbufferModelViewInverse;
uniform vec3 sunPosition;
uniform vec3 moonPosition;
uniform vec3 fogColor;
uniform vec3 cameraPosition;
uniform float viewWidth;
uniform float viewHeight;
uniform float rainStrength;
uniform float thunderStrength;
uniform float wetness;
uniform float frameTimeCounter;
uniform int moonPhase;

in vec4 vStarData;

/* RENDERTARGETS: 0,2,3 */
layout(location = 0) out vec4 color;
layout(location = 1) out vec4 auxOut;
layout(location = 2) out vec4 envOut;

float hash31(vec3 p) {
    p = fract(p * vec3(443.897, 441.423, 437.195));
    p += dot(p, p.yzx + 19.19);
    return fract((p.x + p.y) * p.z);
}

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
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

float fbm(vec2 p) {
    float val = 0.0;
    float amp = 0.5;
    mat2 rot = mat2(0.80, -0.60, 0.60, 0.80);
    for (int i = 0; i < 4; i++) {
        val += amp * valueNoise(p);
        p = rot * p * 2.05 + vec2(17.1, 31.7);
        amp *= 0.5;
    }
    return val;
}

vec3 rainbowSpectrum(float t) {
    vec3 c = 0.5 + 0.5 * cos(6.28318 * (vec3(0.0, 0.33, 0.67) + (1.0 - t) * 0.78));
    return clamp(c, 0.0, 1.0);
}

#ifdef ENABLE_MILKY_WAY
vec3 computeMilkyWay(vec3 worldDir, float nightFactor, float overcast, float bloodMoon, float moonLight) {
    if (nightFactor < 0.05 || overcast > 0.85 || worldDir.y < 0.02) {
        return vec3(0.0);
    }

    vec3 mwNormal = normalize(vec3(0.56, 0.44, -0.70));
    vec3 mwU = normalize(cross(vec3(0.0, 1.0, 0.0), mwNormal));
    vec3 mwV = cross(mwNormal, mwU);

    float lat = dot(worldDir, mwNormal);
    float band = exp(-pow(lat / 0.24, 2.0));
    if (band < 0.02) return vec3(0.0);

    float lon = atan(dot(worldDir, mwV), dot(worldDir, mwU));
    vec2 mwUV = vec2(lon * 2.6, lat * 6.5);

    float cloud1 = fbm(mwUV);
    float cloud2 = fbm(mwUV * 2.3 + vec2(4.2, -2.7));
    float dustLane = smoothstep(0.32, 0.68, fbm(mwUV * 1.9 + vec2(11.0, 3.5))) * exp(-pow(lat / 0.08, 2.0));

    float density = clamp(smoothstep(0.30, 0.82, cloud1 * 0.65 + cloud2 * 0.35) - dustLane * 0.65, 0.0, 1.0);

    vec3 coreCol = mix(vec3(0.24, 0.32, 0.56), vec3(0.45, 0.28, 0.52), cloud2);
    coreCol = mix(coreCol, vec3(0.55, 0.48, 0.40), smoothstep(0.62, 0.90, cloud1) * 0.35);
    coreCol = mix(coreCol, vec3(0.42, 0.14, 0.18), bloodMoon * 0.65);

    vec3 microCell = floor(worldDir * 420.0);
    float microRnd = hash31(microCell);
    float microStars = smoothstep(0.986, 1.0, microRnd) * density * 0.55;

    float horizonFade = smoothstep(0.02, 0.26, worldDir.y);
    float moonDim = mix(1.35, 0.55, moonLight);
    float vis = band * horizonFade * nightFactor * (1.0 - overcast) * moonDim;
    return (coreCol * density * 0.36 + vec3(0.80, 0.88, 1.00) * microStars) * vis;
}
#endif

vec3 computeAurora(vec3 worldDir, float nightFactor, float overcast) {
    bool isAuroraNight = (moonPhase == 2 || moonPhase == 4 || moonPhase == 6);
    if (!isAuroraNight || nightFactor < 0.05 || worldDir.y < 0.06 || overcast > 0.85) {
        return vec3(0.0);
    }

    vec2 uv = worldDir.xz / (worldDir.y + 0.28);
    float t = frameTimeCounter * 0.06;

    float wave = sin(uv.x * 1.4 + t * 2.0) * 0.45 + cos(uv.y * 1.1 - t * 1.5) * 0.35;
    float curtain = fbm(vec2(uv.x * 1.3 + wave, uv.y * 0.55 - t));
    float streaks = valueNoise(vec2(uv.x * 9.0 + wave * 2.0, uv.y * 1.4 - t * 2.5));

    float band = smoothstep(0.46, 0.78, curtain) * (0.45 + 0.55 * streaks);
    float vertMask = smoothstep(0.06, 0.30, worldDir.y) * smoothstep(0.95, 0.35, worldDir.y);

    vec3 greenCol = vec3(0.12, 0.95, 0.55);
    vec3 cyanCol  = vec3(0.15, 0.72, 0.98);
    vec3 purpleCol = vec3(0.68, 0.24, 0.95);

    vec3 auroraCol = mix(greenCol, cyanCol, smoothstep(0.25, 0.55, worldDir.y));
    auroraCol = mix(auroraCol, purpleCol, smoothstep(0.48, 0.82, worldDir.y));

    return auroraCol * band * vertMask * nightFactor * (1.0 - overcast) * 0.58;
}

#ifdef ENABLE_PLANET_SKY
vec3 applyPlanetAndMeteors(vec3 skyCol, vec3 worldDir, vec3 sunDir, float nightFactor, float overcast) {
    vec3 planetDir = normalize(vec3(-0.46, 0.44, -0.77));
    float R = 0.23;
    float b = dot(worldDir, planetDir);
    bool hitPlanet = false;
    float tSphere = 100.0;
    vec3 planetCol = vec3(0.0);
    float planetAlpha = 0.0;

    if (b > 0.0) {
        float d2 = 1.0 - b * b;
        if (d2 < R * R) {
            hitPlanet = true;
            tSphere = b - sqrt(R * R - d2);
            vec3 hitPos = worldDir * tSphere - planetDir;
            vec3 N = normalize(hitPos);

            float lat = N.y * 9.0 + sin(N.x * 5.0 + N.z * 5.0) * 0.45;
            float band = sin(lat) * 0.5 + 0.5;
            vec3 surfCol = mix(vec3(0.76, 0.62, 0.48), vec3(0.46, 0.54, 0.78), band);
            surfCol = mix(surfCol, vec3(0.92, 0.84, 0.70), smoothstep(0.7, 0.95, sin(lat * 2.1)));

            float sunLit = smoothstep(-0.08, 0.26, dot(N, sunDir));
            float rim = pow(1.0 - max(dot(N, -worldDir), 0.0), 3.0);
            planetCol = surfCol * (0.04 + 0.96 * sunLit) + vec3(0.45, 0.68, 1.0) * rim * sunLit * 0.35;
            planetAlpha = mix(clamp(sunLit * 0.85, 0.0, 0.85), 0.96, nightFactor) * (1.0 - overcast * 0.95);
        }
    }

    vec3 ringN = normalize(vec3(0.32, 0.86, 0.39));
    float denom = dot(worldDir, ringN);
    bool hitRing = false;
    float tRing = 100.0;
    vec3 ringCol = vec3(0.0);
    float ringAlpha = 0.0;

    if (abs(denom) > 0.001) {
        tRing = dot(planetDir, ringN) / denom;
        if (tRing > 0.0) {
            vec3 hitR = worldDir * tRing - planetDir;
            float rDist = length(hitR);
            if (rDist > R * 1.28 && rDist < R * 2.48) {
                hitRing = true;
                float ringPattern = 0.55 + 0.45 * sin(rDist * 115.0);
                float gap = smoothstep(0.02, 0.055, abs(rDist - R * 1.92));
                float edgeFade = smoothstep(R * 1.28, R * 1.42, rDist) * smoothstep(R * 2.48, R * 2.25, rDist);

                float sProj = dot(-hitR, sunDir);
                float sPerp2 = dot(hitR, hitR) - sProj * sProj;
                float planetShadow = (sProj > 0.0 && sPerp2 < R * R) ? 0.14 : 1.0;

                ringCol = mix(vec3(0.75, 0.72, 0.66), vec3(0.95, 0.86, 0.74), ringPattern) * planetShadow;
                ringAlpha = edgeFade * gap * ringPattern * mix(0.45, 0.82, nightFactor) * (1.0 - overcast * 0.95);
            }
        }
    }

    if (hitPlanet && hitRing) {
        if (tRing < tSphere) {
            skyCol = mix(skyCol, planetCol, planetAlpha);
            skyCol = mix(skyCol, ringCol, ringAlpha);
        } else {
            skyCol = mix(skyCol, ringCol, ringAlpha);
            skyCol = mix(skyCol, planetCol, planetAlpha);
        }
    } else if (hitPlanet) {
        skyCol = mix(skyCol, planetCol, planetAlpha);
    } else if (hitRing) {
        skyCol = mix(skyCol, ringCol, ringAlpha);
    }

    if (nightFactor > 0.1 && overcast < 0.75 && worldDir.y > 0.10) {
        float cycle = floor(frameTimeCounter / 4.2);
        float localT = fract(frameTimeCounter / 4.2);
        if (localT < 0.24) {
            float progress = localT / 0.24;
            float r1 = hash21(vec2(cycle, 1.7));
            float r2 = hash21(vec2(cycle, 5.3));
            float az = r1 * 6.28318;
            float el = 0.28 + r2 * 0.48;

            vec3 startDir = normalize(vec3(cos(az) * cos(el), sin(el), sin(az) * cos(el)));
            vec3 moveDir  = normalize(vec3(-sin(az), -0.35, cos(az)));

            vec3 headDir = normalize(startDir + moveDir * (progress * 0.36));
            vec3 tailDir = normalize(startDir + moveDir * (max(progress - 0.18, 0.0) * 0.36));

            vec3 seg = headDir - tailDir;
            float segLen2 = max(dot(seg, seg), 0.00001);
            float h = clamp(dot(worldDir - tailDir, seg) / segLen2, 0.0, 1.0);
            float dist = length((worldDir - tailDir) - seg * h);

            float fade = sin(progress * 3.14159);
            float streak = exp(-dist * 420.0) * pow(h, 2.2) * fade * nightFactor * (1.0 - overcast);
            skyCol += vec3(0.85, 0.94, 1.00) * streak * 2.4;
        }
    }

    return skyCol;
}
#endif

vec4 computeClouds(vec3 worldDir, vec3 sunDir, vec3 moonDir, float dayFactor, float nightFactor, float sunsetFactor, float bloodMoon, float overcast, float moonLight) {
    if (worldDir.y <= 0.015 || (CLOUD_AMOUNT == 0 && overcast < 0.01)) {
        return vec4(0.0);
    }

    vec2 cloudUV = worldDir.xz / (worldDir.y + 0.14);
    vec2 wind = vec2(frameTimeCounter * 0.012, frameTimeCounter * 0.005);
    vec2 p = cloudUV * 1.35 + cameraPosition.xz * 0.0008 + wind;

    float baseNoise = fbm(p);
    float detailNoise = fbm(p * 2.2 - wind * 1.4);
    float density = baseNoise * 0.72 + detailNoise * 0.28;

    float clearCoverage = mix(0.66, 0.28, float(CLOUD_AMOUNT) / 10.0);
    float coverage = mix(clearCoverage, 0.08, overcast);
    float feather  = mix(0.34, 0.22, overcast);
    float cloudMask = smoothstep(coverage, coverage + feather, density);
    if (cloudMask <= 0.001) return vec4(0.0);

    vec2 sunHoriz = length(sunDir.xz) > 0.001 ? normalize(sunDir.xz) : vec2(1.0, 0.0);
    float lightSample = fbm(p + sunHoriz * 0.18);
    float cloudLight = clamp((density - lightSample) * 2.4 + 0.55, 0.0, 1.0);

    vec3 dayLit      = vec3(0.98, 0.99, 1.00);
    vec3 dayShade    = vec3(0.60, 0.70, 0.85);
    vec3 sunsetLit   = vec3(1.00, 0.62, 0.28);
    vec3 sunsetShade = vec3(0.44, 0.23, 0.38);
    vec3 nightLit    = mix(vec3(0.14, 0.20, 0.34), vec3(0.32, 0.09, 0.10), bloodMoon) * mix(0.55, 1.18, moonLight);
    vec3 nightShade  = mix(vec3(0.025, 0.045, 0.095), vec3(0.08, 0.02, 0.03), bloodMoon);

    vec3 litCol   = mix(nightLit, dayLit, dayFactor);
    vec3 shadeCol = mix(nightShade, dayShade, dayFactor);
    litCol   = mix(litCol, sunsetLit, sunsetFactor * 0.92);
    shadeCol = mix(shadeCol, sunsetShade, sunsetFactor * 0.88);

    vec3 cloudCol = mix(shadeCol, litCol, cloudLight);

    float sunDot = max(dot(worldDir, sunDir), 0.0);
    vec3 scatterCol = mix(vec3(1.0, 0.95, 0.85), vec3(1.0, 0.52, 0.16), sunsetFactor);
    cloudCol += scatterCol * pow(sunDot, 6.0) * (1.0 - cloudMask * 0.45) * (1.0 - nightFactor * 0.9) * (1.0 - overcast * 0.95) * 0.45;

    float moonDot = max(dot(worldDir, moonDir), 0.0);
    vec3 moonCloudGlow = mix(vec3(0.32, 0.48, 0.78), vec3(0.85, 0.16, 0.12), bloodMoon);
    cloudCol += moonCloudGlow * pow(moonDot, 8.0) * nightFactor * mix(0.45, 1.25, moonLight) * (1.0 - overcast * 0.95) * 0.48;

    float stormDark = mix(1.0, 0.44, thunderStrength);
    vec3 rainLit   = mix(vec3(0.05, 0.06, 0.09), vec3(0.30, 0.34, 0.40), dayFactor) * stormDark;
    vec3 rainShade = mix(vec3(0.015, 0.02, 0.04), vec3(0.13, 0.16, 0.21), dayFactor) * stormDark;
    cloudCol = mix(cloudCol, mix(rainShade, rainLit, cloudLight), overcast * 0.96);

    float horizonFade = smoothstep(0.015, 0.22, worldDir.y);
    float alpha = clamp(cloudMask * horizonFade * mix(0.86, 0.98, overcast), 0.0, 0.98);

    return vec4(cloudCol, alpha);
}

vec3 computeSky(vec3 worldDir, vec3 sunDir, vec3 moonDir, out float outCloudGap) {
    float up = clamp(worldDir.y, 0.0, 1.0);
    float sunHeight = sunDir.y;

    float dayFactor = smoothstep(-0.12, 0.28, sunHeight);
    float nightFactor = smoothstep(0.08, -0.18, sunHeight);
    float sunsetFactor = exp(-pow((sunHeight - 0.04) / 0.22, 2.0));
    float bloodMoon = (moonPhase == 0) ? nightFactor : 0.0;
    float overcast = smoothstep(0.0, 0.35, max(rainStrength, thunderStrength));
    float moonPhaseDist = abs(float(moonPhase) - 4.0) / 4.0;
    float moonLight = 0.22 + 0.78 * (moonPhaseDist * moonPhaseDist);

    outCloudGap = 1.0 - overcast * 0.85;

    vec3 dayZenith     = vec3(0.14, 0.40, 0.86);
    vec3 dayHorizon    = vec3(0.62, 0.82, 0.98);
    vec3 sunsetZenith  = vec3(0.28, 0.16, 0.38);
    vec3 sunsetMid     = vec3(0.88, 0.34, 0.20);
    vec3 sunsetHorizon = vec3(1.00, 0.52, 0.14);
    vec3 nightZenith   = mix(vec3(0.012, 0.022, 0.060), vec3(0.055, 0.010, 0.015), bloodMoon) * mix(0.65, 1.15, moonLight);
    vec3 nightHorizon  = mix(vec3(0.035, 0.068, 0.145), vec3(0.19, 0.032, 0.030), bloodMoon) * mix(0.65, 1.15, moonLight);

    vec3 baseZenith  = mix(nightZenith, dayZenith, dayFactor);
    vec3 baseHorizon = mix(nightHorizon, dayHorizon, dayFactor);
    vec3 baseSky = mix(baseHorizon, baseZenith, pow(up, 0.62));

    vec3 sunsetSky = mix(sunsetHorizon, sunsetMid, smoothstep(0.0, 0.32, up));
    sunsetSky = mix(sunsetSky, sunsetZenith, smoothstep(0.22, 0.85, up));

    vec3 skyCol = mix(baseSky, sunsetSky, clamp(sunsetFactor * 0.95, 0.0, 1.0));

    float sunDot = max(dot(worldDir, sunDir), 0.0);
    float horizonGlow = pow(1.0 - up, 1.8);
    skyCol += vec3(1.0, 0.46, 0.10) * sunsetFactor * (0.28 + 0.72 * pow(sunDot, 1.5)) * (0.35 + 0.65 * horizonGlow) * 0.65 * (1.0 - overcast * 0.85);
    skyCol += vec3(1.0, 0.88, 0.65) * pow(sunDot, 20.0) * (1.0 - nightFactor * 0.8) * 0.45 * (1.0 - overcast * 0.92);

    float moonDot = max(dot(worldDir, moonDir), 0.0);
    vec3 moonHaloCol = mix(vec3(0.38, 0.54, 0.85), vec3(0.95, 0.14, 0.10), bloodMoon);
    skyCol += moonHaloCol * pow(moonDot, mix(18.0, 12.0, bloodMoon)) * nightFactor * mix(0.25, 1.25, moonLight) * (1.0 - overcast * 0.9);

    if (nightFactor > 0.05 && moonDir.y > 0.02) {
        float moonAngle = acos(clamp(moonDot, -1.0, 1.0));
        float humidity = clamp(0.30 + wetness * 0.65 + rainStrength * 0.25, 0.0, 1.0);
        float ringOuter = exp(-pow((moonAngle - 0.235) / 0.028, 2.0));
        float ringInner = exp(-pow((moonAngle - 0.215) / 0.022, 2.0));
        vec3 ringCol = mix(vec3(0.68, 0.82, 1.00) * ringOuter + vec3(0.95, 0.76, 0.58) * ringInner * 0.35,
                           vec3(0.98, 0.24, 0.18) * (ringOuter + ringInner * 0.3), bloodMoon);
        float haloVis = nightFactor * humidity * mix(0.35, 1.25, moonLight) * (1.0 - overcast * 0.72) * smoothstep(0.02, 0.15, moonDir.y);
        skyCol += ringCol * haloVis * 0.26;
    }

    #ifdef ENABLE_MILKY_WAY
    skyCol += computeMilkyWay(worldDir, nightFactor, overcast, bloodMoon, moonLight);
    #endif

    float starVis = nightFactor * (1.0 - overcast) * smoothstep(0.05, 0.30, worldDir.y);
    if (starVis > 0.01) {
        vec3 starCell = floor(worldDir * 240.0);
        float rnd = hash31(starCell);
        if (rnd > 0.9960) {
            float twinkle = 0.65 + 0.35 * sin(frameTimeCounter * 2.6 + rnd * 100.0);
            float brightness = smoothstep(0.9960, 1.0, rnd) * twinkle * starVis;
            vec3 starTint = mix(vec3(0.75, 0.88, 1.0), vec3(1.0, 0.92, 0.78), fract(rnd * 37.0));
            skyCol += starTint * brightness * 1.1;
        }
    }

    #ifdef ENABLE_PLANET_SKY
    skyCol = applyPlanetAndMeteors(skyCol, worldDir, sunDir, nightFactor, overcast);
    #endif

    skyCol += computeAurora(worldDir, nightFactor, overcast);

    float stormDark = mix(1.0, 0.42, thunderStrength);
    vec3 rainZenith  = mix(vec3(0.020, 0.026, 0.044), vec3(0.16, 0.20, 0.26), dayFactor) * stormDark;
    vec3 rainHorizon = mix(vec3(0.036, 0.044, 0.068), vec3(0.32, 0.36, 0.43), dayFactor) * stormDark;
    vec3 rainSky = mix(rainHorizon, rainZenith, pow(up, 0.6));
    skyCol = mix(skyCol, rainSky, overcast * 0.97);

    #ifdef ENABLE_CLOUDS
    vec4 clouds = computeClouds(worldDir, sunDir, moonDir, dayFactor, nightFactor, sunsetFactor, bloodMoon, overcast, moonLight);
    skyCol = mix(skyCol, clouds.rgb, clouds.a);
    outCloudGap *= clamp(1.0 - clouds.a * 0.94, 0.0, 1.0);
    #endif

    float rainbowVis = smoothstep(0.08, 0.35, wetness)
                     * (1.0 - smoothstep(0.0, 0.35, rainStrength))
                     * (1.0 - smoothstep(0.0, 0.15, thunderStrength))
                     * smoothstep(0.02, 0.18, sunDir.y)
                     * smoothstep(-0.02, 0.06, worldDir.y);

    if (rainbowVis > 0.01) {
        vec2 horiz = length(sunDir.xz) > 0.001 ? normalize(-sunDir.xz) : vec2(0.0, 1.0);
        float antiY = max(-sunDir.y, -0.22);
        vec3 antiSun = normalize(vec3(horiz.x * sqrt(max(1.0 - antiY * antiY, 0.01)), antiY, horiz.y * sqrt(max(1.0 - antiY * antiY, 0.01))));
        float antiAngle = acos(clamp(dot(worldDir, antiSun), -1.0, 1.0));

        float t1 = (antiAngle - 0.675) / 0.100;
        if (t1 > 0.0 && t1 < 1.0) {
            float m1 = sin(t1 * 3.14159);
            skyCol += rainbowSpectrum(t1) * m1 * rainbowVis * 0.55;
        }

        float t2 = (antiAngle - 0.825) / 0.115;
        if (t2 > 0.0 && t2 < 1.0) {
            float m2 = sin(t2 * 3.14159);
            skyCol += rainbowSpectrum(1.0 - t2) * m2 * rainbowVis * 0.24;
        }
    }

    float belowHorizon = smoothstep(0.0, -0.15, worldDir.y);
    skyCol = mix(skyCol, fogColor, belowHorizon * 0.75);

    return skyCol;
}

void main() {
    vec2 screenUV = gl_FragCoord.xy / vec2(max(viewWidth, 1.0), max(viewHeight, 1.0));
    vec4 clipPos = vec4(screenUV * 2.0 - 1.0, 1.0, 1.0);
    vec4 viewPos = gbufferProjectionInverse * clipPos;
    vec3 viewDir = normalize(viewPos.xyz / viewPos.w);
    vec3 worldDir = normalize((gbufferModelViewInverse * vec4(viewDir, 0.0)).xyz);

    vec3 sunDir = length(sunPosition) > 0.001
        ? normalize((gbufferModelViewInverse * vec4(sunPosition, 0.0)).xyz)
        : vec3(0.0, 1.0, 0.0);
    vec3 moonDir = length(moonPosition) > 0.001
        ? normalize((gbufferModelViewInverse * vec4(moonPosition, 0.0)).xyz)
        : -sunDir;

    float cloudGap = 1.0;
    vec3 skyCol = computeSky(worldDir, sunDir, moonDir, cloudGap);
    color = vec4(skyCol, 1.0);
    auxOut = vec4(0.0, 0.0, clamp(cloudGap, 0.0, 1.0), 1.0);
    envOut = vec4(0.0, 0.0, 0.0, 1.0);
}