#version 460 core
// Equirectangular 360° → perspective view. Used by PanoramaShaderSurface.
#include <flutter/runtime_effect.glsl>

uniform vec2 uOrigin;  // top-left of the eye viewport (logical px)
uniform vec2 uSize;    // eye viewport size
uniform float uYaw;    // radians, + = look right
uniform float uPitch;  // radians, + = look up
uniform float uFov;    // vertical field of view, radians
uniform vec4 uRect;    // sub-rect of the texture for this eye (x, y, w, h)
uniform sampler2D uTex;

out vec4 fragColor;

const float PI = 3.14159265359;

void main() {
  vec2 p = (FlutterFragCoord().xy - uOrigin) / uSize;
  vec2 ndc = vec2(p.x * 2.0 - 1.0, 1.0 - p.y * 2.0);
  float t = tan(uFov * 0.5);
  vec3 d = normalize(vec3(ndc.x * t * (uSize.x / uSize.y), ndc.y * t, -1.0));
  float cp = cos(uPitch);
  float sp = sin(uPitch);
  d = vec3(d.x, d.y * cp - d.z * sp, d.y * sp + d.z * cp);
  float cy = cos(uYaw);
  float sy = sin(uYaw);
  d = vec3(d.x * cy - d.z * sy, d.y, d.x * sy + d.z * cy);
  vec2 uv = vec2(atan(d.x, -d.z) / (2.0 * PI) + 0.5, 0.5 - asin(clamp(d.y, -1.0, 1.0)) / PI);
  fragColor = texture(uTex, uRect.xy + uv * uRect.zw);
}
