#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uPadding;
uniform float uDropX;
uniform float uStretch;
uniform sampler2D uScene;
out vec4 fragColor;

void main() {
  vec2 point = FlutterFragCoord().xy;
  vec2 halfSize = uSize * 0.5;
  float radius = halfSize.y;
  vec2 centered = point - halfSize;
  vec2 axis = vec2(clamp(centered.x, radius-halfSize.x, halfSize.x-radius), 0.0);
  vec2 edge = (centered-axis) / radius;
  float rim = smoothstep(0.52,1.0,length(edge));
  vec2 drop = (point-vec2(uDropX,23.0)) / vec2(19.0+uStretch,19.0-0.22*uStretch);
  float distance = dot(drop,drop);
  float aperture = 1.0-smoothstep(0.86,1.03,distance);
  vec3 normal = normalize(vec3(drop, sqrt(max(0.03,1.0-distance))));
  vec3 ray = refract(vec3(0.0,0.0,-1.0),normal,1.0/1.333);
  vec2 offset = -edge * rim * 6.0 + aperture * 12.0 * ray.xy / max(0.25,-ray.z);
  vec2 uv = (point + uPadding + offset) / (uSize + 2.0*uPadding);
  vec4 sampled = texture(uScene, clamp(uv,0.0,1.0));
  vec3 base = sampled.rgb + (1.0-sampled.a) * vec3(.973,.977,.966);
  base = mix(base,vec3(.94,.98,.97),.065 + .08*rim);
  base = mix(base,vec3(.50,.77,.69),aperture*.16);
  float shine = pow(max(dot(normal,normalize(vec3(-.48,-.72,.55))),0.0),13.0);
  base = mix(base,vec3(1.0),aperture * shine*.67);
  fragColor = vec4(base,1.0);
}
