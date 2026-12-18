shader_type spatial;
uniform sampler2D wear : repeat_enable, filter_linear_mipmap;
uniform vec4 tint : source_color;
uniform float metal;
uniform float polish;
uniform bool backdrop;
varying vec3 p;
varying vec3 normal;
void vertex(){
	p=VERTEX;
	normal=NORMAL;
}
void fragment(){
	vec2 uv = abs(normal.y)>.6 ? p.xz : (abs(normal.x)>.72 ? p.zy : p.xy);
	float n=texture(wear,uv*.35).r;
	float dirt=texture(wear,uv*vec2(1.4,.37)).r;
	float scar=texture(wear,uv*vec2(.91,3.8)).r;
	float detail=texture(wear,uv*4.2).r;
	float age=n*.43+dirt*.23+scar*.17+detail*.17;
	float light=smoothstep(.24,.72,age);
	float wet=smoothstep(.32,.57,n+.11*scar)*max(normal.y,0.);
	vec3 color=tint.rgb*(.095+light*1.06);
	color=mix(color,vec3(.062,.031,.014)*light,metal*smoothstep(.55,.7,dirt)*.81);
	color*=mix(1.,.59,wet);
	float grit=texture(wear,uv*8.6).r;
	color*=.79+.36*grit;
	ALBEDO=color*(backdrop?vec3(.54,.68,.78):vec3(.73,.87,.98));
	METALLIC=metal*.84;
	ROUGHNESS=clamp(polish+.29*(1.-light)-.56*wet,.063,.94);
	SPECULAR=.66;
	vec3 a=dFdx(VERTEX), b=dFdy(VERTEX);
	vec3 u=cross(b,NORMAL), v=cross(NORMAL,a);
	float h=(scar*.52+detail*.48+.27*grit)*.009;
	NORMAL=normalize(max(abs(dot(a,u)),.0000001)*NORMAL-sign(dot(a,u))*(dFdx(h)*u+dFdy(h)*v));
}
