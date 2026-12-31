#version 410 compatibility

uniform sampler2D lightmap;
uniform sampler2D gtexture;
uniform vec4 entityColor;
uniform float frameTimeCounter;
uniform float rainStrength;
uniform float thunderStrength;
uniform int heldItemId;
uniform int heldBlockLightValue;
uniform int heldItemId2;
uniform int heldBlockLightValue2;

in vec2 vTexCoord;
in vec2 vLmCoord;
in vec4 vColor;
in vec3 vPlayerPos;
in vec3 vWorldNormal;

/* RENDERTARGETS: 0,2,3 */
layout(location = 0) out vec4 color;
layout(location = 1) out vec4 auxOut;
layout(location = 2) out vec4 envOut;

vec3 getHeldLightColor(int itemId, float flicker) {
    if (itemId == 101) return vec3(0.28, 0.78, 1.00) * (0.95 + 0.05 * flicker);
    if (itemId == 102) return vec3(0.75, 0.96, 1.00);
    if (itemId == 103) return vec3(1.00, 0.22, 0.14) * (0.94 + 0.06 * flicker);
    return vec3(1.00, 0.62, 0.24) * (0.94 + 0.06 * flicker);
}

vec3 computeSingleHandLight(vec3 playerPos, vec3 worldNormal, int lightVal, int itemId) {
    if (lightVal <= 0) return vec3(0.0);

    float level = clamp(float(lightVal) / 15.0, 0.0, 1.0);
    vec3 toLight = vec3(0.0, -0.22, 0.0) - playerPos;
    float dist = length(toLight);
    float radius = 2.5 + float(lightVal) * 0.95;
    if (dist >= radius) return vec3(0.0);

    vec3 lightDir = toLight / max(dist, 0.001);
    float atten = pow(clamp(1.0 - dist / radius, 0.0, 1.0), 1.75);
    float flicker = sin(frameTimeCounter * 6.5) * 0.55 + sin(frameTimeCounter * 14.3) * 0.45;
    float diffuse = clamp(dot(worldNormal, lightDir) * 0.55 + 0.45, 0.25, 1.0);

    return getHeldLightColor(itemId, flicker) * atten * diffuse * mix(0.45, 1.35, level);
}

vec3 getDynamicHandLight(vec3 playerPos, vec3 worldNormal) {
    vec3 mainHand = computeSingleHandLight(playerPos, worldNormal, heldBlockLightValue, heldItemId);
    vec3 offHand  = computeSingleHandLight(playerPos, worldNormal, heldBlockLightValue2, heldItemId2);
    return max(mainHand, offHand);
}

void main() {
    vec4 albedo = texture(gtexture, vTexCoord) * vColor;
    if (albedo.a < 0.01) {
        discard;
    }

    albedo.rgb = mix(albedo.rgb, entityColor.rgb, entityColor.a);

    float weatherDim = mix(1.0, 0.72, rainStrength) * mix(1.0, 0.72, thunderStrength);
    float skyOnlyWeight = smoothstep(0.15, 0.95, vLmCoord.y) * (1.0 - smoothstep(0.35, 0.90, vLmCoord.x));
    vec3 vanillaLight = texture(lightmap, vLmCoord).rgb * mix(1.0, weatherDim, skyOnlyWeight);

    float torchGlow = pow(clamp(vLmCoord.x, 0.0, 1.0), 3.0);
    vec3 finalLight = vanillaLight + vec3(0.42, 0.20, 0.04) * torchGlow;

    vec3 worldNormal = normalize(vWorldNormal);
    vec3 handLight = getDynamicHandLight(vPlayerPos, worldNormal);
    float existingLuma = dot(finalLight, vec3(0.2126, 0.7152, 0.0722));
    float darkBoost = mix(1.0, 0.30, smoothstep(0.45, 1.15, existingLuma));
    finalLight += handLight * darkBoost;

    color = vec4(albedo.rgb * finalLight, albedo.a);
    auxOut = vec4(0.88, 0.0, clamp(vLmCoord.y, 0.0, 1.0), albedo.a);
    envOut = vec4(0.0, 0.0, 0.0, albedo.a);
}