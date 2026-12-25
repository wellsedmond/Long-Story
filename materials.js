// Uploaded in pairs. RGB + AO, tangent normal XY + roughness + inverted metal.
// Units 6 and 11 are 2D textures in other programs, array bindings here.
const materialSources=MATERIAL_DATA
const materialArrays=[]
let generation=0
async function loadMaterials(){
 const request=++generation
 for(const tex of materialArrays)g.deleteTexture(tex)
 materialArrays.length=0
 g.useProgram(main);g.uniform1i(loc('mapped'),0)
 const an=g.getExtension('EXT_texture_filter_anisotropic')
 const pending=[]
 for(const [index,unit] of [13,15,6,11].entries()){
  const paving=index<2, target=g.TEXTURE_2D_ARRAY,texture=g.createTexture()
  const size=(paving?2048:1024)>>(quality<2?1:0)
  const list=paving?materialSources.slice(0,1):materialSources.slice(1)
  materialArrays.push(texture)
  g.activeTexture(g.TEXTURE0+unit)
  g.bindTexture(target,texture)
  g.texStorage3D(target,1+Math.log2(size),g.RGBA8,size,size,list.length)
  g.texParameteri(target,g.TEXTURE_MIN_FILTER,g.LINEAR_MIPMAP_LINEAR)
  if(an)g.texParameterf(target,an.TEXTURE_MAX_ANISOTROPY_EXT,min(quality>1?4:2,g.getParameter(an.MAX_TEXTURE_MAX_ANISOTROPY_EXT)))
  g.useProgram(main)
  g.uniform1i(loc(['pathColor','pathSurface','baseArray','detailArray'][index]),unit)
  g.activeTexture(g.TEXTURE1)
  pending.push(Promise.all(list.map(async(pair,layer)=>{
   const source=new Image()
   source.src='data:image/webp;base64,'+pair[index%2]
   await source.decode()
   const bitmap=await createImageBitmap(source,{resizeWidth:size,resizeHeight:size,resizeQuality:'high',premultiplyAlpha:'none',colorSpaceConversion:'none'})
   if(request!==generation){bitmap.close();return}
   g.activeTexture(g.TEXTURE0+unit)
   g.texSubImage3D(target,0,0,0,layer,size,size,1,g.RGBA,g.UNSIGNED_BYTE,bitmap)
   bitmap.close()
   g.activeTexture(g.TEXTURE1)
  })).then(()=>{
   if(request!==generation)return
   g.activeTexture(g.TEXTURE0+unit)
   g.generateMipmap(target)
   g.activeTexture(g.TEXTURE1)
  }))
 }
 await Promise.all(pending)
 if(request!==generation)return
 g.useProgram(main);g.uniform1i(loc('mapped'),1)
}
let surfaceReady=loadMaterials()
