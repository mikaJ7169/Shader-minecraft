#version 120

#include "/settings.glsl"
#include "/lib/common.glsl"

// final : bloom + etalonnage + DoF + motion blur + aberration chromatique + lens flare + halo lunaire + tonemap
uniform sampler2D colortex0;
uniform sampler2D colortex3;
uniform sampler2D depthtex0;
uniform mat4 gbufferProjection;
uniform mat4 gbufferProjectionInverse;
uniform mat4 gbufferModelViewInverse;
uniform mat4 gbufferPreviousProjection;
uniform mat4 gbufferPreviousModelView;
uniform vec3 sunPosition;
uniform vec3 moonPosition;
uniform vec3 cameraPosition;
uniform vec3 previousCameraPosition;
uniform float viewWidth;
uniform float viewHeight;

varying vec2 texcoord;

vec3 screenToView(vec2 uv, float depth){
    vec4 ndc = vec4(uv * 2.0 - 1.0, depth * 2.0 - 1.0, 1.0);
    vec4 view = gbufferProjectionInverse * ndc;
    return view.xyz / view.w;
}

void main(){
    float depth = texture2D(depthtex0, texcoord).r;

    vec3 motionBlurColor = vec3(0.0);
    bool hasMotionBlur = false;
    // ---- motion blur tres leger : reprojection de la position precedente ----
    vec2 sampleUV = texcoord;
#if MOTION_BLUR == 1
    {
        vec3 viewPosNow = screenToView(texcoord, depth);
        vec3 worldOffset = cameraPosition - previousCameraPosition;
        vec3 feetNow = (gbufferModelViewInverse * vec4(viewPosNow, 1.0)).xyz;
        vec4 prevView = gbufferPreviousModelView * vec4(feetNow - worldOffset, 1.0);
        vec4 pc = gbufferPreviousProjection * prevView;
        vec2 prevUV = pc.xy / pc.w * 0.5 + 0.5;
        vec2 vel = (texcoord - prevUV);
        float speed = length(vel);
        if (speed > 0.002 && speed < 0.15 && depth < 1.0) {
            vec3 acc = vec3(0.0);
            float w = 0.0;
            for (int i = 0; i < 4; i++) {
                vec2 uvOff = texcoord - vel * (float(i) / 4.0 * MOTION_BLUR_STRENGTH);
                acc += texture2D(colortex0, clamp(uvOff, 0.001, 0.999)).rgb;
                w += 1.0;
            }
            motionBlurColor = acc / w; // stocke, applique plus bas
            hasMotionBlur = true;
        }
    }
#endif

    vec3 color = hasMotionBlur ? motionBlurColor : texture2D(colortex0, sampleUV).rgb;

    // ---- aberration chromatique a peine perceptible ----
#if CHROMATIC_ABERRATION == 1
    {
        vec2 fromCenter = texcoord - 0.5;
        float d2 = dot(fromCenter, fromCenter);
        float amount = 0.0015 * d2;
        color.r = texture2D(colortex0, sampleUV - fromCenter * amount).r;
        color.b = texture2D(colortex0, sampleUV + fromCenter * amount).b;
    }
#endif

    // ---- profondeur de champ tres legere (hors objects proches) ----
#if DOF == 1
    if (depth > 0.30 && depth < 0.98) {
        vec3 viewPos = screenToView(sampleUV, depth);
        float dist = length(viewPos);
        float coc = clamp((dist - 40.0) / 120.0, 0.0, 1.0) * DOF_STRENGTH;
        if (coc > 0.01) {
            vec3 acc = vec3(0.0);
            float wsum = 0.0;
            for (int i = 0; i < 6; i++) {
                float a = float(i) / 6.0 * 2.0 * PI;
                vec2 offs = vec2(cos(a), sin(a)) * coc * 6.0 / vec2(viewWidth, viewHeight);
                acc += texture2D(colortex0, sampleUV + offs).rgb;
                wsum += 1.0;
            }
            color = mix(color, acc / wsum, 0.5);
        }
    }
#endif

    // ---- bloom subtil ----
#if BLOOM == 1
    vec3 bloom = texture2D(colortex3, sampleUV).rgb;
    color += bloom * 0.25 * BLOOM_STRENGTH;
#endif

    // ---- lens flare discret vers le soleil ----
#if LENS_FLARE == 1
    {
        vec3 sunClip = gbufferProjection * vec4(normalize(sunPosition), 1.0);
        if (sunClip.w > 0.0) {
            vec2 sunUV = sunClip.xy / sunClip.w * 0.5 + 0.5;
            vec2 d = texcoord - sunUV;
            float sunVisible = step(0.0, dot(normalize(sunPosition), vec3(0.0, 0.0, 1.0))) * (1.0 - rainStrength);
            float flare = 0.0;
            for (int i = 1; i <= 3; i++) {
                vec2 ghostUV = mix(sunUV, 0.5 + (0.5 - sunUV), float(i) / 3.0);
                float dd = length(texcoord - ghostUV);
                flare += smoothstep(0.05, 0.0, dd) / float(i);
            }
            color += vec3(1.0, 0.85, 0.6) * flare * 0.15 * sunVisible * dayFactor();
        }
    }
#endif

    // ---- halo lunaire ----
#if MOON_HALO == 1
    {
        vec3 moonClip = gbufferProjection * vec4(normalize(moonPosition), 1.0);
        if (moonClip.w > 0.0) {
            vec2 moonUV = moonClip.xy / moonClip.w * 0.5 + 0.5;
            float d = length(texcoord - moonUV);
            float halo = smoothstep(0.08, 0.01, d) * (1.0 - dayFactor() * 4.0) * (1.0 - rainStrength);
            color += vec3(0.5, 0.6, 0.9) * halo * 0.10;
        }
    }
#endif

    // ---- etalonnage colorimetrique : chaud au crepuscule, froid a midi ----
#if COLOR_GRADING == 1
    {
        float day = dayFactor();
        float sunset = sunsetFactor();
        vec3 warm = vec3(1.08, 0.96, 0.85);
        vec3 cold = vec3(0.95, 0.99, 1.06);
        vec3 grade = mix(cold, warm, sunset * (1.0 - rainStrength));
        grade = mix(vec3(0.95, 0.97, 1.02), grade, day);
        color *= grade;
        // courbe S douce pour le contraste naturel
        color = clamp(color, 0.0, 1.0);
        color = color * color * (3.0 - 2.0 * color) * 0.5 + color * 0.5;
    }
#endif

    // ---- vignettage doux ----
#if VIGNETTE == 1
    {
        vec2 fromCenter = texcoord - 0.5;
        float vig = 1.0 - dot(fromCenter, fromCenter) * 0.55;
        color *= clamp(vig, 0.0, 1.0);
    }
#endif

    // tonemap final
    color = tonemapACES(color * 1.05);

    gl_FragColor = vec4(color, 1.0);
}
