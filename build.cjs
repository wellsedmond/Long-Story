const fs=require('fs');let page=fs.readFileSync('web.tpl','utf8')+fs.readFileSync('spray.tpl','utf8')+fs.readFileSync('mascot.tpl','utf8')+fs.readFileSync('terminal.tpl','utf8')+fs.readFileSync('merch.tpl','utf8')+fs.readFileSync('play.tpl','utf8');let src=fs.readFileSync('people-data.js','utf8')+fs.readFileSync('food.js','utf8')+'\n'+fs.readFileSync('geo.js','utf8').replaceAll('DRAGON_ROWS',fs.readFileSync('logo.json','utf8'));
// Four angular midpoints on the elliptical concourse. Both clients use the same poses.
const merchSites=Array.from({length:4},(_,i)=>{
 const a=i*Math.PI/2+Math.PI/4-.148
 const nx=Math.sin(a)/1.22,nz=-Math.cos(a),r=Math.hypot(nx,nz)
 // Fit both rear corners to the inside of the window frames (56.67 m,
 // 6 cm half-post plus a small allowance for the polygonal wall).
 const x=54.5*1.22*Math.sin(a),z=-54.5*Math.cos(a)
 const normalX=nx/r,normalZ=nz/r
 const reach=u=>{
  const px=(x+u*normalZ)/1.22,pz=z-u*normalX
  const dx=normalX/1.22,dz=normalZ
  const A=dx*dx+dz*dz,B=px*dx+pz*dz,C=px*px+pz*pz-56.60**2
  return (-B+Math.sqrt(B*B-A*C))/A
 }
 const shift=Math.min(reach(-1.518),reach(1.518))-1.65
 return [x+shift*normalX,144+z+shift*normalZ,normalX,normalZ]
})
const merchDir='EmberDemo/Content/EmberData/'
fs.writeFileSync(merchDir+'Merch.sites',Buffer.from(new Float32Array(merchSites.flat()).buffer))
page=page.replace('MERCH_SITES',JSON.stringify(merchSites))
 .replace('SHOP_IMAGE',fs.readFileSync(merchDir+'Shop.jpg').toString('base64'))
 .replace('MERCH_MESH',fs.readFileSync(merchDir+'Merch.mesh').toString('base64'))
 .replace('MERCH_ATLAS',fs.readFileSync(merchDir+'Merch.jpg').toString('base64'))
page=page.replace('KIOSK_STOCK',fs.readFileSync('EmberDemo/Content/EmberData/TerminalStock.png').toString('base64'))
page=page.replace('KIOSK_IMAGE',fs.readFileSync('EmberDemo/Content/EmberData/Terminal.png').toString('base64'))
for(const [token,file] of Object.entries({CONCESSION_HOTDOG:'Hotdog.jpg',CONCESSION_BURGER:'Burger.jpg',CONCESSION_DRINK:'Drink.webp'})){
 page=page.replace(token,fs.readFileSync('References/Foyer/'+file).toString('base64'))
}
for(const [token,file] of Object.entries({PEOPLE_OLD_JPEG:'old.jpg',PEOPLE_LADY_JPEG:'lady.jpg',PEOPLE_MAN_11255:'man11255.jpg',PEOPLE_MAN_11250:'man11250.jpg'})){
 page=page.replace(token,fs.readFileSync('References/People/'+file).toString('base64'))
}
page=page.replace('LONG_UV_DATA',fs.readFileSync('EmberDemo/Content/EmberData/Long.uv').toString('base64'))
page=page.replace('LONG_TEXTURE_DATA',fs.readFileSync('EmberDemo/Content/EmberData/Long.png').toString('base64'))
page=page.replace('MASCOT_PORTRAIT_DATA',fs.readFileSync('References/Mascot/Face.jpg').toString('base64'))
page=page.replace('SPRAY_DECAL_DATA',fs.readFileSync('References/Spray/Graffiti.webp').toString('base64'))
fs.writeFileSync('Dragons-101.html',page.replace('KIT_DATA',fs.readFileSync('EmberDemo/Content/EmberData/kit.jpg').toString('base64')).replace('GEO_CODE',src).replace('BODY_DATA',fs.readFileSync('EmberDemo/Content/EmberData/body.bin').toString('base64')))
const a=eval(src+';district()')
const buf=Buffer.alloc(16);[a.v.length/10,a.idx.length,a.doorStart,a.bounds.length].forEach((n,i)=>buf.writeUInt32LE(n,4*i))
fs.writeFileSync('EmberDemo/Content/EmberData/park.bin',Buffer.concat([buf,Buffer.from(a.v.buffer),Buffer.from(a.idx.buffer),Buffer.from(new Float32Array(a.bounds.flat()).buffer)]))
fs.writeFileSync('groups.json',JSON.stringify(a.groups))

// Export one cabinet in UE centimetres. The screen and paper are runtime components.
const kioskVertices=[],kioskIndices=[],kioskMap=new Map()
for(let i=0;i<a.idx.length;i+=3){
 const start=10*a.idx[i],kind=a.v[start+9]
 if(kind<550||kind>560)continue
 if(Math.abs(a.v[start]-3.51)>.345||Math.abs(a.v[start+2]-93.88)>.22)continue
 for(const j of [i,i+2,i+1]){
  const id=a.idx[j]
  if(!kioskMap.has(id)){
   const [x,y,z,nx,ny,nz,r,g,b]=a.v.subarray(id*10,id*10+9)
   kioskMap.set(id,kioskVertices.length/9)
   const color=kind===552?[.2,.2,.24]:kind===553?[1,.38,.04]:[r,g,b]
   kioskVertices.push((93.88-z)*100,(3.51-x)*100,(y-4.505)*100,-nz,-nx,ny,...color)
  }
  kioskIndices.push(kioskMap.get(id))
 }
}
if(!kioskIndices.length)throw Error('Missing terminal geometry')
fs.writeFileSync('EmberDemo/Content/EmberData/Terminal.bin',Buffer.concat([
 Buffer.from(new Int32Array([kioskMap.size,kioskIndices.length]).buffer),
 Buffer.from(new Float32Array(kioskVertices).buffer),Buffer.from(new Int32Array(kioskIndices).buffer)
]))
