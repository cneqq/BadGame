shader_type canvas_item;
render_mode unshaded;

// The illustration is rendered separately at its own aspect ratio.
// This pass only fills spare display area with a soft reflection of its edge.
uniform vec2 image_origin;
uniform vec2 image_size;

void fragment() {
	vec2 raw=(UV-image_origin)/image_size;
	vec2 edge=clamp(raw,vec2(0.),vec2(1.));
	vec2 diff=raw-edge;
	float extension=max(abs(diff.x),abs(diff.y));
	if (extension<0.00001) {
		discard;
	}
	// Compress distant reflections so a wide screen never duplicates a character
	// or a button. Sample original colors at the seam, blur only outward.
	vec2 p=edge-sign(diff)*(1.0-exp(-abs(diff)*5.0))*.052;
	float blend=smoothstep(0.0,.085,extension);
	float spread=.024*blend;
	vec3 c=texture(TEXTURE,p).rgb*.42;
	c+=texture(TEXTURE,clamp(p+vec2(spread,0.),vec2(0.),vec2(1.))).rgb*.145;
	c+=texture(TEXTURE,clamp(p-vec2(spread,0.),vec2(0.),vec2(1.))).rgb*.145;
	c+=texture(TEXTURE,clamp(p+vec2(0.,spread),vec2(0.),vec2(1.))).rgb*.145;
	c+=texture(TEXTURE,clamp(p-vec2(0.,spread),vec2(0.),vec2(1.))).rgb*.145;
	COLOR=vec4(c*(1.0-.18*blend),1.);
}
