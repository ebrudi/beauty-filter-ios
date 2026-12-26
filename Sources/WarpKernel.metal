#include <metal_stdlib>
#include <CoreImage/CoreImage.h>
using namespace metal;

static float2 warpPinchBulge(float2 pos, float2 center, float radius, float amount) {
    float2 delta = pos - center;
    float dist = length(delta);
    if (dist >= radius || radius <= 0.0001f) {
        return pos;
    }

    float t = 1.0f - (dist / radius);
    float falloff = t * t * (3.0f - 2.0f * t);
    float factor = clamp(1.0f - amount * falloff, 0.25f, 2.2f);
    return center + delta * factor;
}

static float2 applyCircleAspect(float2 p, float2 center, float radius, float amount, float aspect) {
    float2 cAspect = float2(center.x * aspect, center.y);
    float2 pAspect = float2(p.x * aspect, p.y);
    float2 warped = warpPinchBulge(pAspect, cAspect, radius, amount);
    return float2(warped.x / aspect, warped.y);
}

namespace coreimage {

float2 beautyFaceWarp(
    sampler src,
    float4 params,
    float4 eyes,
    float4 mouthJaw,
    float2 extentSize,
    destination dest
) {
    float2 size = max(extentSize, float2(1.0f));
    float2 uv = dest.coord() / size;
    float aspect = size.x / max(size.y, 1.0f);

    float2 p = uv;

    float eyeScale = params.x;
    float lipScale = params.y;
    float noseSlim = params.z;
    float faceSlim = params.w;

    float2 leftEye  = eyes.xy;
    float2 rightEye = eyes.zw;
    float2 mouth    = mouthJaw.xy;
    float2 jaw      = mouthJaw.zw;

    if (fabs(eyeScale) > 0.001f) {
        p = applyCircleAspect(p, leftEye,  0.075f, eyeScale * 0.65f, aspect);
        p = applyCircleAspect(p, rightEye, 0.075f, eyeScale * 0.65f, aspect);
    }

    if (fabs(lipScale) > 0.001f) {
        p = applyCircleAspect(p, mouth, 0.085f, lipScale * 0.70f, aspect);
    }

    if (fabs(noseSlim) > 0.001f) {
        float2 noseCenter = mix((leftEye + rightEye) * 0.5f, mouth, 0.45f);
        float2 delta = p - noseCenter;
        float distX = fabs(delta.x) * aspect;
        float distY = fabs(delta.y);
        if (distX < 0.08f && distY < 0.09f) {
            float wx = 1.0f - (distX / 0.08f);
            float wy = 1.0f - (distY / 0.09f);
            float w = wx * wx * wy * wy;
            p.x += delta.x * (noseSlim * 0.55f * w);
        }
    }

    if (fabs(faceSlim) > 0.001f) {
        float2 delta = p - jaw;
        float distX = fabs(delta.x) * aspect;
        float distY = fabs(delta.y);
        if (distX < 0.24f && distY < 0.16f) {
            float wx = 1.0f - (distX / 0.24f);
            float wy = 1.0f - (distY / 0.16f);
            float w = wx * wx * wy;
            p.x += delta.x * (faceSlim * 0.35f * w);
        }
    }

    return p * size;
}

} // namespace coreimage
