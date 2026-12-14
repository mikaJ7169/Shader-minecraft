// ============================================================
//  Post-traitement : tonemapping ACES (fit de Narkowicz).
// ============================================================

vec3 acesFilmic(vec3 x) {
    x *= 0.6;
    return clamp((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0);
}

// ============================================================
//  FXAA reduit (version console) : anti-aliasing sur la passe
//  finale. Le pipeline classique OptiFine ne possede pas de
//  tampon temporel persistant, donc pas de TAA ; FXAA est le
//  choix le plus sur pour lisser les aretes.
// ============================================================

vec3 fxaa(sampler2D tex, vec2 uv, vec2 rcpFrame) {
    vec3 rgbNW = texture2D(tex, uv + vec2(-1.0, -1.0) * rcpFrame).rgb;
    vec3 rgbNE = texture2D(tex, uv + vec2( 1.0, -1.0) * rcpFrame).rgb;
    vec3 rgbSW = texture2D(tex, uv + vec2(-1.0,  1.0) * rcpFrame).rgb;
    vec3 rgbSE = texture2D(tex, uv + vec2( 1.0,  1.0) * rcpFrame).rgb;
    vec3 rgbM  = texture2D(tex, uv).rgb;
    float lNW = luminance(rgbNW), lNE = luminance(rgbNE);
    float lSW = luminance(rgbSW), lSE = luminance(rgbSE), lM = luminance(rgbM);
    float lMin = min(lM, min(min(lNW, lNE), min(lSW, lSE)));
    float lMax = max(lM, max(max(lNW, lNE), max(lSW, lSE)));
    vec2 dir = vec2(-(lNW + lNE - lSW - lSE), (lNW + lSW - lNE - lSE));
    float dirReduce = max((lNW + lNE + lSW + lSE) * 0.25 * 0.5, 0.0001);
    float rcpDirMin = 1.0 / (min(abs(dir.x), abs(dir.y)) + dirReduce);
    dir = clamp(dir * rcpDirMin, -8.0, 8.0) * rcpFrame;
    vec3 rgbA = 0.5 * (texture2D(tex, uv + dir * (1.0 / 3.0 - 0.5)).rgb + texture2D(tex, uv + dir * (2.0 / 3.0 - 0.5)).rgb);
    vec3 rgbB = rgbA * 0.5 + 0.25 * (texture2D(tex, uv + dir * 0.5).rgb + texture2D(tex, uv - dir * 0.5).rgb);
    float lB = luminance(rgbB);
    if (lB < lMin || lB > lMax) {
        return rgbA;
    }
    return rgbB;
}
