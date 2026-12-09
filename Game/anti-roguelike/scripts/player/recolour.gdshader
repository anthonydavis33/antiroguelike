shader_type canvas_item;
// Recolours pale, low-saturation pixels (bones) toward `target`, keeping their light
// and shade; saturated pixels (rust, a sword) and dark outlines stay as drawn.
// Used by CharacterLook for options with "recolour" (wiki: modular-characters).

uniform vec4 target : source_color = vec4(1.0);
uniform float max_saturation = 0.42;
uniform float min_value = 0.4;
// Brightness of a lit bone in the original art: it maps to `target` itself.
uniform float reference = 0.88;

void fragment() {
	vec4 c = COLOR;
	float hi = max(c.r, max(c.g, c.b));
	float lo = min(c.r, min(c.g, c.b));
	float sat = hi > 0.0 ? (hi - lo) / hi : 0.0;
	if (hi >= min_value && sat <= max_saturation) {
		float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
		c.rgb = clamp(target.rgb * (l / reference), 0.0, 1.0);
	}
	COLOR = c;
}
