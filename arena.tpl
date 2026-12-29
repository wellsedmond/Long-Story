// FBX mesh pairs: opaque/glass for gates, close/distant for each seat module.
const drawArena=(()=>{
 const bytes=Uint8Array.from(atob('ARENA_MODELS'),c=>c.charCodeAt(0))
 let offset=0
 const models=Array.from({length:10},(_,id)=>{
  const [nv,ni]=new Uint32Array(bytes.buffer,offset,2)
  offset+=8
  const verts=new Float32Array(bytes.buffer,offset,nv*14)
  let indices=new Uint32Array(bytes.buffer,offset+nv*56,ni)
  // The distant FBX consists of boxes. Keep just the front of each backrest
  // and the top of each cushion, with the original colour and normal.
  if(id>1&&id%2){
   const keep=[]
   for(let j=0;j<ni;j+=3){
    const q=14*indices[j]
    if(verts[q+4]<-.9||verts[q+5]>.9&&verts[q+2]<.7)
     keep.push(indices[j],indices[j+1],indices[j+2])
   }
   indices=Uint32Array.from(keep)
  }
  const mesh=vao(verts,indices,
   [[3,F,false,56,0],[3,F,false,56,12],[3,F,false,56,24],[3,F,false,56,36],[2,F,false,56,48]])
  offset+=nv*56+ni*4
  const buffer=g.createBuffer()
  g.bindBuffer(g.ARRAY_BUFFER,buffer)
  for(let i=0;i<2;i++){
   g.enableVertexAttribArray(i+5)
   g.vertexAttribPointer(i+5,4,F,false,32,i*16)
   g.vertexAttribDivisor(i+5,1)
  }
  return {mesh,buffer,ni:indices.length,instances:[]}
 })
 const canvas=document.createElement('canvas')
 canvas.width=2048;canvas.height=1024
 const ctx=canvas.getContext('2d')
 ctx.fillStyle='#f8edd2';ctx.fillRect(0,0,2048,1024)
 ctx.font='bold 48px Arial';ctx.textAlign='center';ctx.fillStyle='#09152d'
 for(let i=0;i<256;i++)ctx.fillText(String(i+1),64+128*(i%16),49+64*(i>>4),108)
 g.activeTexture(g.TEXTURE13)
 g.bindTexture(g.TEXTURE_2D,g.createTexture())
 g.texImage2D(g.TEXTURE_2D,0,g.RGBA,g.RGBA,g.UNSIGNED_BYTE,canvas)
 g.generateMipmap(g.TEXTURE_2D)
 g.activeTexture(g.TEXTURE0)
 const shader=program(`
 layout(location=0) in vec3 p;
 layout(location=1) in vec3 normal;
 layout(location=2) in vec3 color;
 layout(location=3) in vec3 badge;
 layout(location=4) in vec2 part;
 layout(location=5) in vec4 origin;
 layout(location=6) in vec4 params;
 uniform vec3 eye,front,rightV,upV;
 uniform vec2 scale;
 uniform bool gate;
 out vec3 tint,N,V;
 out vec2 uv;
 flat out float numbered;
 void main(){
  vec3 q=p,n=normal;
  vec2 tangent=vec2(origin.w,params.x);
  vec2 depth=vec2(tangent.y,-tangent.x);
  tint=color;
  if(gate){
   depth*=vec2(-1.22,-1.);
   if(abs(q.x)>1.225)q.x=sign(q.x)*(1.225+(abs(q.x)-1.225)*(params.y-1.225)/1.24);
   if(part.x!=0.){
    float angle=(abs(part.x)>.57?sign(-part.x):sign(part.x))*(part.x<0.?params.z:params.w)*1.570796;
    mat2 rot=mat2(cos(angle),sin(angle),-sin(angle),cos(angle));
    q.xy=rot*(q.xy-vec2(part.x,0.))+vec2(part.x,0.);
    n.xy=rot*n.xy;
   }
   if(part.y!=0.){
    float state=part.y==2.?max(params.z,params.w):part.y<0.?params.z:params.w;
    tint=state>0.?vec3(.04,1.55,.48):vec3(1.38,.06,.025);
   }
  }else q.x*=params.y;
  numbered=badge.x;
  float index=params.z+badge.x-2.;
  uv=(vec2(mod(index,16.),floor(index/16.))+badge.yz)/16.;
  N=vec3(tangent*n.x+depth*n.y,n.z).xzy;
  vec3 d=origin.xyz+vec3(tangent*q.x+depth*q.y,q.z).xzy-eye;
  V=-d;
  float z=dot(d,front);
  gl_Position=vec4(scale*vec2(dot(d,rightV),dot(d,upV)),z*1.00045-.14003,z);
 }`,`
 uniform sampler2D numbers;
 uniform bool glass;
 in vec3 tint,N,V;
 in vec2 uv;
 flat in float numbered;
 out vec4 result;
 void main(){
  vec3 n=normalize(N),v=normalize(V);
  float edge=1.-abs(dot(n,v));
  vec3 c=tint*(.73+.24*n.y+.12*n.z+.09*n.x)+.08*edge*edge;
  float rim=pow(edge,3.);
  c+=vec3(.11,.10,.08)*rim+vec3(.1)*pow(max(0.,dot(n,normalize(v+vec3(.3,1.,.2)))),32.);
  if(numbered>0.)c=texture(numbers,uv).rgb;
  result=glass?vec4(.48,.84,.97,.23+.42*edge):vec4(c,1.);
 }`)
 return (eye,front,right,up,scale)=>{
  if(!entered&&!indoors())return
  for(const m of models)m.instances.length=0
  for(const s of allSectors){
   const pose=[...s.point(0,48.14),Math.cos(s.angle),Math.sin(s.angle),s.half,
    s.exitPass||s.lane===-1?s.open:0,s.exitPass||s.lane===1?s.open:0]
   models[0].instances.push(...pose);models[1].instances.push(...pose)
  }
  for(const {pose,model} of ((!indoors()&&!inFoyer()&&Z<78)||locker()||inFoyer()&&!tunnelAt(sectors,X,Z,1)?[]:scene.seatGroups)){
   const x=pose[0]-eye[0],y=pose[1]-eye[1],z=pose[2]-eye[2]
   const depth=x*front[0]+y*front[1]+z*front[2]
   if(depth< -2||Math.abs(x*right[0]+y*right[1]+z*right[2])*scale[0]>depth+4||
      Math.abs(x*up[0]+y*up[1]+z*up[2])*scale[1]>depth+4)continue
   models[model+(x*x+y*y+z*z>[36,81,121,225][quality]?1:0)].instances.push(...pose)
  }
  g.useProgram(shader)
  for(const [name,v] of Object.entries({eye,front,rightV:right,upV:up}))g.uniform3fv(loc(name,shader),v)
  g.uniform2fv(loc('scale',shader),scale)
  g.uniform1i(loc('numbers',shader),13)
  for(const i of [2,3,4,5,6,7,8,9,0,1]){
   const {mesh,buffer,ni,instances}=models[i]
   if(!instances.length)continue
   g.uniform1i(loc('gate',shader),i<2)
   g.uniform1i(loc('glass',shader),i===1)
   if(i===1){g.enable(g.BLEND);g.blendFunc(g.SRC_ALPHA,g.ONE_MINUS_SRC_ALPHA);g.depthMask(false)}
   g.bindVertexArray(mesh);g.bindBuffer(g.ARRAY_BUFFER,buffer)
   g.bufferData(g.ARRAY_BUFFER,new Float32Array(instances),g.STREAM_DRAW)
   g.drawElementsInstanced(g.TRIANGLES,ni,g.UNSIGNED_INT,0,instances.length/8)
  }
  g.depthMask(true);g.disable(g.BLEND);g.useProgram(main)
 }
})()
