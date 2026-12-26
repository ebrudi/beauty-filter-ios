#include <metal_stdlib>
#include <CoreImage/CoreImage.h>
using namespace metal;

extern "C" {

// Tek bir lokal büzme/büyütme etkisi (göz, dudak, burun, çene)
float2 warpPinchBulge(float2 pos, float2 center, float radius, float amount) {
    float2 delta = pos - center;
    float dist = length(delta);
    if (dist >= radius || radius <= 0.0001) return pos;

    float t = 1.0 - (dist / radius);
    float falloff = t * t * (3.0 - 2.0 * t); // smoothstep
    float factor = 1.0 - amount * falloff;
    factor = clamp(factor, 0.25, 2.2);
    return center + delta * factor;
}

// Çek-bırak (liquify) fırça darbesi
float2 warpPush(float2 pos, float2 p0, float2 p1, float radius, float strength) {
    float2 seg = p1 - p0;
    float segLenSq = dot(seg, seg);
    float h = segLenSq > 0.00001 ? clamp(dot(pos - p0, seg) / segLenSq, 0.0, 1.0) : 0.0;
    float2 closest = p0 + seg * h;
    float dist = length(pos - closest);
    if (dist >= radius || radius <= 0.0001) return pos;

    float t = 1.0 - (dist / radius);
    float weight = t * t * (3.0 - 2.0 * t);
    return pos - seg * (weight * strength);
}

// CoreImage warp sampler girişi:
// uParams: (eyeScale, lipScale, noseSlim, faceSlim)
// uCenters: xy = leftEye, zw = rightEye (0..1 normalize, alt-sol veya uyumlu uzay)
// uMouthJaw: xy = mouth, zw = jaw
kernel float2 beautyFaceWarp(
    sampler src,
    float4 params,
    float4 eyes,
    float4 mouthJaw
) {
    float2 size = src.size();
    float2 uv = src.coord() / max(size, float2(1.0));

    float2 p = uv;
    float aspect = size.x / max(size.y, 1.0);

    // En-boy oranını dengeleyerek dairesel etki üret
    auto applyCircle = [&](float2 center, float radius, float amount) {
        float2 cAspect = float2(center.x * aspect, center.y);
        float2 pAspect = float2(p.x * aspect, p.y);
        float2 warped = warpPinchBulge(pAspect, cAspect, radius, amount);
        p = float2(warped.x / aspect, warped.y);
    };

    float eyeScale = params.x;
    float lipScale = params.y;
    float noseSlim = params.z;
    float faceSlim = params.w;

    float2 leftEye  = eyes.xy;
    float2 rightEye = eyes.zw;
    float2 mouth    = mouthJaw.xy;
    float2 jaw      = mouthJaw.zw;

    // Göz büyütme (pozitif amount dışa doğru büyütür)
    if (abs(eyeScale) > 0.001) {
        applyCircle(leftEye,  0.075, eyeScale * 0.65);
        applyCircle(rightEye, 0.075, eyeScale * 0.65);
    }

    // Dudak büyütme
    if (abs(lipScale) > 0.001) {
        applyCircle(mouth, 0.085, lipScale * 0.70);
    }

    // Burun inceltme (gözlerle ağız arası merkez, yatayda hafif büzme)
    if (abs(noseSlim) > 0.001) {
        float2 noseCenter = mix((leftEye + rightEye) * 0.5, mouth, 0.45);
        float2 delta = p - noseCenter;
        float distX = abs(delta.x) * aspect;
        float distY = abs(delta.y);
        if (distX < 0.08 && distY < 0.09) {
            float wx = 1.0 - (distX / 0.08);
            float wy = 1.0 - (distY / 0.09);
            float w = wx * wx * wy * wy;
            p.x += delta.x * (noseSlim * 0.55 * w);
        }
    }

    // Yüz/çene inceltme (iki yana doğru içe çekme)
    if (abs(faceSlim) > 0.001) {
        float2 delta = p - jaw;
        float distX = abs(delta.x) * aspect;
        float distY = abs(delta.y);
        if (distX < 0.24 && distY < 0.16) {
            float wx = 1.0 - (distX / 0.24);
            float wy = 1.0 - (distY / 0.16);
            float w = wx * wx * wy;
            p.x += delta.x * (faceSlim * 0.35 * w);
        }
    }

    return p * size;
}

}
