shader_type sky;
float hash(vec2 p) {
	return fract(sin(dot(p,vec2(41.1,289.7)))*43758.54);
}
float noise(vec2 p) {
	vec2 b=floor(p),t=fract(p);
	t=t*t*(3.0-2.0*t);
	return mix(mix(hash(b),hash(b+vec2(1,0)),t.x),mix(hash(b+vec2(0,1)),hash(b+1.),t.x),t.y);
}
void sky(){
	vec2 uv=EYEDIR.xy/max(.001,-EYEDIR.z);
	vec2 p=uv*vec2(8.,28.);
	float fog=.55*noise(p)+.29*noise(p*2.2)+.14*noise(p*6.)+.055*noise(p*16.);
	float d=length(uv-vec2(.137,.184));
	vec3 col=mix(vec3(.021,.041,.077),vec3(.26,.47,.52),clamp(.83-uv.y,0.,1.));
	col*=.56+fog*.97;
	col+=vec3(.55,.72,.68)*exp(-13.*d)*fog;
	col+=vec3(2.,1.92,1.36)*(1.-smoothstep(.042,.043,d))*(1.-.96*fog);
	COLOR=col;
}
