#version 120

#include "/settings.glsl"
#include "/lib/common.glsl"

// composite2 : eau (reflexions SSR, refraction, caustiques) + heat haze
uniform sampler2D colortex0;
uniform sampler2D depthtex0;
uniform sampler2D depthtex1;
uniform mat4 gbufferProjection;
uniform mat4 gbufferProjectionInverse;
uniform mat4 gbufferModelViewInverse;
uniform vec3 sunPosition;
uniform vec3 shadowLightPosition;
uniform vec3 cameraPosition;
uniform float viewWidth;
uniform float viewHeight;

varying vec2 texcoord;

vec3 screenToView(vec2 uv, float depth){
    vec4 ndc = vec4(uv * 2.0 - 1.0, depth * 2.0 - 1.0, 1.0);
    vec4 view = gbufferProjectionInverse * ndc;
    return view.xyz / view.w;
}
vec2 viewToScreen(vec3 v){
    vec4 clip = gbufferProjection * vec4(v, 1.0);
    return clip.xy / clip.w * 0.5 + 0.5;
}

// reflexions dynamiques en espace ecran
vec3 ssr(vec3 viewPos, vec3 normal){
#if WATER_REFLECT == 1
    vec3 reflected = reflect(normalize(viewPos), normal);
    if (reflected.z < 0.0) return vec3(0.0); // vers la camera : ciel gere autre part
    vec3 rayPos = viewPos + reflected * 0.25;
    vec3 rayDir = normalize(reflected);
    float stepLen = 0.35;
    for (int i = 0; i < 16; i++) {
        rayPos += rayDir * stepLen;
        vec2 sUV = viewToScreen(rayPos);
        if (any(lessThan(sUV, vec2(0.0))) || any(greaterThan(sUV, vec2(1.0)))) break;
        float sceneDepth = texture2D(depthtex1, sUV).r;
        vec3 scenePos = screenToView(sUV, sceneDepth);
        if (rayPos.z > scenePos.z - 0.15 && rayPos.z < scenePos.z + 0.05) {
            return texture2D(colortex0, sUV).rgb;
        }
        stepLen *= 1.12;
    }
#endif
    return vec3(0.0);
}

void main(){
    vec2 uv = texcoord;
    float depth0 = texture2D(depthtex0, uv).r;
    float depth1 = texture2D(depthtex1, uv).r;
    vec3 color = texture2D(colortex0, uv).rgb;

    // ---- heat haze : distorsion de l'air au-dessus de la lave/feu ----
#if HEAT_HAZE == 1
    {
        vec3 base = texture2D(colortex0, uv + vec2(0.0, 2.0 / viewHeight)).rgb;
        float lavaLikeness = clamp((base.r - base.g) * 3.0 * luminance(base), 0.0, 1.0);
        if (lavaLikeness > 0.3 && depth0 < 1.0) {
            vec2 wob = vec2(noise2D(uv * 60.0 + frameTimeCounter * 1.5),
                            noise2D(uv * 60.0 - frameTimeCounter * 1.2)) - 0.5;
            vec2 hazeUV = uv + wob * 0.004 * lavaLikeness;
            color = mix(color, texture2D(colortex0, hazeUV).rgb, 0.55);
        }
    }
#endif

    // ---- eau : depth0 < depth1 => surface d'eau devant ----
    bool isWater = depth0 < depth1 - 0.00001;
    if (isWater) {
        vec3 waterView = screenToView(uv, depth0);
        vec3 behindView = screenToView(uv, depth1);

        // normale d'eau animee
        float t = frameTimeCounter * WATER_SPEED;
        vec3 wpos = cameraPosition + mat3(gbufferModelViewInverse) * waterView;
        float nx = noise2D(wpos.xz * 1.2 + vec2(t * 0.8, t * 0.4)) - 0.5;
        float nz = noise2D(wpos.xz * 1.2 - vec2(t * 0.5, t * 0.9)) - 0.5;
        float ripple = 0.12 + rainStrength * 0.18;
        vec3 normal = normalize(vec3(nx * ripple, 1.0, nz * ripple));

        // refraction : voir le fond, transparence selon la profondeur
#if WATER_REFRACT == 1
        vec2 refrUV = uv + normal.xz * 0.012;
        vec3 floorColor = texture2D(colortex0, refrUV).rgb;
        float waterDepth = distance(waterView, behindView);
        float absorb = clamp(waterDepth * 0.25, 0.0, 0.85);
        vec3 waterTint = vec3(0.1, 0.35, 0.45) * dayFactor();
        color = mix(floorColor, waterTint, absorb);

        // caustiques : motifs ondulants projetes au fond
#if CAUSTICS == 1
        {
            vec3 floorWorld = cameraPosition + mat3(gbufferModelViewInverse) * behindView;
            float c1 = noise2D(floorWorld.xz * 1.5 + vec2(t * 1.2, -t * 0.7));
            float c2 = noise2D(floorWorld.xz * 1.5 + vec2(-t * 0.9, t * 1.3));
            float caustic = pow(clamp(c1 * c2 * 3.2 - 0.35, 0.0, 1.0), 2.0);
            color += vec3(1.0, 0.98, 0.9) * caustic * dayFactor() * (1.0 - absorb) * 0.8;
        }
#endif
#endif

        // reflexions dynamiques + reflet du ciel
#if WATER_REFLECT == 1
        vec3 refl = ssr(waterView, normal);
        vec3 reflDirWorld = mat3(gbufferModelViewInverse) * reflect(normalize(waterView), normal);
        vec3 sky = skyColor(reflDirWorld, rainStrength);
        float fres = pow(1.0 - clamp(dot(normal, normalize(-waterView)), 0.0, 1.0), 3.0);
        float fres2 = clamp(0.04 + fres, 0.04, 1.0);
        vec3 reflCol = mix(sky, refl, step(0.001, luminance(refl)));
        // scintillement solaire
        vec3 sunDir = normalize(shadowLightPosition);
        vec3 h = normalize(sunDir + normalize(-waterView));
        float spec = pow(clamp(dot(normal, h), 0.0, 1.0), 240.0);
        reflCol += lightColor() * spec * 3.0;
        color = mix(color, reflCol, fres2 * 0.9);
#endif
    }

    gl_FragData[0] = vec4(color, 1.0);
    /* DRAWBUFFERS:0 */
}
