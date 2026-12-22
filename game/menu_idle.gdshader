shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
uniform int layer_kind = 0;
uniform float phase = 0.0;
uniform vec2 crop_size;
uniform vec2 crop_origin;
float radial(vec2 p,vec2 origin,vec2 radii) {
	vec2 n=(p-origin)/radii;
	return exp(-dot(n,n));
}

void fragment() {
	vec2 p=crop_origin+UV*crop_size;
	float t=phase;
	vec2 d=vec2(0.0);
	vec3 added=vec3(0.0);
	if (layer_kind == 0) {
		// Arms, shoulders, blades and head breathe as one rig. Feet are planted.
		float upper=1.0-smoothstep(345.0,519.0,p.y);
		float tab=smoothstep(398.0,478.0,p.y)*(1.0-smoothstep(514.0,534.0,p.y))*exp(-((p.x-309.0)*(p.x-309.0))/(57.0*57.0));
		d.x=upper*(12.0*sin(t+.45)+.036*(p.y-345.0)*sin(t+.9))+tab*(15.0*sin(2.0*t+p.y*.032)+5.0*sin(t));
		d.y=upper*(12.0*sin(t+.45)+.039*(p.x-310.0)*sin(t+.8))+tab*3.5*sin(t+p.x*.020);
	} else if (layer_kind == 1) {
		float upper=1.0-smoothstep(340.0,531.0,p.y);
		float cape=smoothstep(1295.0,1490.0,p.x)*smoothstep(298.0,382.0,p.y)*(1.0-smoothstep(508.0,539.0,p.y))*(1.0-smoothstep(1510.0,1543.0,p.x));
		d.x=upper*(11.0*sin(t+1.6)+.030*(p.y-345.0)*sin(t+2.1))+cape*(17.0*sin(2.0*t+p.y*.025)+5.0*sin(t+1.0));
		d.y=upper*(11.0*sin(t+1.6)-.045*(p.x-1220.0)*sin(t+2.0))+cape*(23.0*sin(2.0*t-p.x*.009)+5.0*sin(t+2.0));
	} else if (layer_kind == 2) {
		// Very limited refraction from a clean crop of the stone directly above the flame.
		// The larger surrounding region receives color only, so the arch never sways.
		float active=radial(p,vec2(89.0,176.0),vec2(39.0,68.0))*(1.0-smoothstep(202.0,239.0,p.y));
		d.x=active*(1.3*sin(3.0*t+p.y*.111)+.65*cos(4.0*t-p.x*.087));
		d.y=active*.98*sin(3.0*t+p.x*.125);
		float glow=radial(p,vec2(83.0,252.0),vec2(58.0,66.0));
		float pulse=.49+.32*sin(2.0*t+.45)+.19*sin(3.0*t+p.y*.030);
		added=vec3(32.0,11.0,0.0)/255.0*glow*pulse;
	} else {
		// Height and bend start exactly at the bowl lip; no translation of the bowl.
		float rise=pow(clamp((274.0-p.y)/80.0,0.0,1.35),1.25);
		d.x=rise*(11.0*sin(2.0*t+p.y*.042)+5.0*sin(3.0*t+p.y*.073));
		d.y=rise*(18.0*cos(2.0*t+p.y*.022)+7.0*sin(3.0*t+p.y*.028));
	}
	vec2 warped=UV-d/crop_size;
	vec4 moved=texture(TEXTURE,clamp(warped,vec2(0.0),vec2(1.0)));
	float inside=step(0.0,warped.x)*step(warped.x,1.0)*step(0.0,warped.y)*step(warped.y,1.0);
	if (layer_kind == 2) {
		// Its alpha stays at the original location, independent of the tiny displacement.
		float a=texture(TEXTURE,UV).a;
		COLOR=vec4(clamp(moved.rgb+added,vec3(0.0),vec3(1.0))*a,a);
	} else {
		// Imported as premultiplied; prior to interpolation, not after.
		COLOR=moved*inside;
	}
}
