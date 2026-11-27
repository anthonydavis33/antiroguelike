shader_type canvas_item;
// Repaints the pixels marked in `region_mask` (e.g. a character's hands) with a
// 3-tone ramp, keeping the original light and shadow. Used for gloves: no extra
// sprite frames are needed, because the mask follows whatever frame is shown.

uniform sampler2D region_mask : filter_nearest;
uniform bool recolor_on = false;
// Show only the masked pixels (used for the hand drawn over a held item's handle).
uniform bool mask_only = false;
uniform vec3 tone_dark : source_color = vec3(0.30, 0.18, 0.10);
uniform vec3 tone_mid : source_color = vec3(0.48, 0.30, 0.16);
uniform vec3 tone_light : source_color = vec3(0.65, 0.45, 0.25);
// Luminance cut-offs between the dark/mid/light tones of the original pixels.
uniform float dark_below = 0.575;
uniform float light_above = 0.763;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	bool in_mask = texture(region_mask, UV).a > 0.5;
	if (mask_only && !in_mask) {
		c.a = 0.0;
	}
	if (recolor_on && in_mask) {
		float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
		c.rgb = l < dark_below ? tone_dark : (l > light_above ? tone_light : tone_mid);
	}
	COLOR = c;
}
