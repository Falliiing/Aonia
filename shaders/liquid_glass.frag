#include <flutter/runtime_effect.glsl>

uniform vec2 uLens;
uniform vec2 uBar;
uniform vec2 uOrigin;
uniform float uPad;
uniform float uDark;
uniform float uRail;
uniform sampler2D uScene;
out vec4 fragColor;

vec3 scene(vec2 pixel) {
  vec2 texel = .5 / (uBar + 2.0 * uPad);
  vec2 uv = clamp((pixel + uPad) / (uBar + 2.0 * uPad), texel, 1.0 - texel);
  vec4 sampleColor = texture(uScene, uv);
  return sampleColor.rgb + (1.0 - sampleColor.a) * mix(vec3(.965), vec3(.09), uDark);
}

void main() {
  vec2 point = FlutterFragCoord().xy;
  vec2 halfSize = .5 * uLens;
  float radius = min(halfSize.x, halfSize.y);
  vec2 local = point - halfSize;
  vec2 spine = clamp(local, -(halfSize - radius), halfSize - radius);
  vec2 edge = (local - spine) / max(radius, 1.0);
  float depth = clamp(dot(edge, edge), 0.0, 1.0);
  float rim = smoothstep(.32, .98, depth);
  vec3 normal = normalize(vec3(edge, sqrt(max(.028, 1.0 - depth))));
  vec3 ray = refract(vec3(0.0, 0.0, -1.0), normal, 1.0 / 1.42);
  vec2 bend = mix(16.0, 12.0, uRail) * ray.xy / max(.35, -ray.z);
  vec2 at = uOrigin + point + bend;
  vec3 light = scene(at);
  vec3 tint = mix(vec3(.96, .975, 1.0), vec3(.095, .11, .135), uDark);
  vec3 glass = mix(light, tint, mix(.115, .055, uRail) + .035 * uDark);
  float reflection = pow(max(0.0, dot(normal, normalize(vec3(-.48, -.73, .48)))), 10.0);
  glass = mix(glass, vec3(1.0), (.21 * reflection + .065 * rim) * mix(1.0, .64, uRail));
  float alpha = mix(.34 + .56 * smoothstep(.20, .87, depth), .27 + .56 * rim, uRail);
  fragColor = vec4(glass * alpha, alpha);
}
