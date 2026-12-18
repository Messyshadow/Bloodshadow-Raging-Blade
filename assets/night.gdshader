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
	vec2 uv=EYEDIR.xy/max(.01,-EYEDIR.z);
	vec2 p=uv*vec2(13.,22.);
	float cloud=.55*noise(p)+.29*noise(p*2.2)+.14*noise(p*6.)+.055*noise(p*16.);
	float d=length(uv-vec2(.022,.161));
	vec3 light=vec3(.32,.45,.64);
	vec3 col=mix(vec3(.014,.019,.025),vec3(.154,.23,.34),smoothstep(.315,-.08,uv.y+.17*(cloud-.5)));
	col+=light*(.64*exp(-12.*d)+.071*exp(-2.*d));
	col+=vec3(1.35,1.59,1.88)*(1.-smoothstep(.036,.0369,d))*(.87-.77*noise(uv*138.)+.57*noise(uv*69.)+.22*noise(uv*349.));
	col*=clamp(1.48-1.43*cloud,.31,1.);
	for(int i=0;i<4;i++){
		float z=float(i);
		float x=uv.x*4.3+4.76*z;
		float h=noise(vec2(x,5.8))*0.114+.046*noise(vec2(x*3.2,1.1))+.015*noise(vec2(x*14.,2.))+.008*noise(vec2(x*57.,1.));
		h-=z*.051+.04+.096*exp(-32.*abs(uv.x-.193));
		col=mix(col,vec3(.048,.082,.145)*(.96-.18*z)+light*.081*cloud,smoothstep(h+.0025,h-.002,uv.y));
	}
	COLOR=col;
}
