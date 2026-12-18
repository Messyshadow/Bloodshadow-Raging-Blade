shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform vec4 pigment : source_color;
void fragment(){
	vec2 uv=clamp(UV,vec2(0.),vec2(1.));
	float edge=pow(uv.x,7.);
	float streak=pow(.5+.5*sin(uv.x*90.+uv.y*4.),12.);
	float fade=pow(max(0.,1.-uv.y),1.47)*smoothstep(0.,.29,uv.x);
	ALBEDO=mix(pigment.rgb,vec3(1.64,1.67,1.6),smoothstep(.94,1.,uv.x));
	ALPHA=clamp(fade*(.23*uv.x+.68*edge+.18*streak*uv.x+smoothstep(.981,1.,uv.x)),0.,.84);
}
