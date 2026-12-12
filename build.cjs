const fs=require('fs');let page=fs.readFileSync('web.tpl','utf8')+fs.readFileSync('spray.tpl','utf8')+fs.readFileSync('mascot.tpl','utf8')+fs.readFileSync('play.tpl','utf8');let src=fs.readFileSync('people-data.js','utf8')+fs.readFileSync('food.js','utf8')+'\n'+fs.readFileSync('geo.js','utf8').replaceAll('DRAGON_ROWS',fs.readFileSync('logo.json','utf8'));
for(const [token,file] of Object.entries({CONCESSION_HOTDOG:'Hotdog.jpg',CONCESSION_BURGER:'Burger.jpg',CONCESSION_DRINK:'Drink.webp'})){
 page=page.replace(token,fs.readFileSync('References/Foyer/'+file).toString('base64'))
}
for(const [token,file] of Object.entries({PEOPLE_OLD_JPEG:'old.jpg',PEOPLE_LADY_JPEG:'lady.jpg',PEOPLE_MAN_11255:'man11255.jpg',PEOPLE_MAN_11250:'man11250.jpg'})){
 page=page.replace(token,fs.readFileSync('References/People/'+file).toString('base64'))
}
page=page.replace('MASCOT_PORTRAIT_DATA',fs.readFileSync('References/Mascot/Face.jpg').toString('base64'))
page=page.replace('SPRAY_DECAL_DATA',fs.readFileSync('References/Spray/Graffiti.webp').toString('base64'))
fs.writeFileSync('Dragons-101.html',page.replace('KIT_DATA',fs.readFileSync('EmberDemo/Content/EmberData/kit.jpg').toString('base64')).replace('GEO_CODE',src).replace('BODY_DATA',fs.readFileSync('EmberDemo/Content/EmberData/body.bin').toString('base64')))
const a=eval(src+';district()')
const buf=Buffer.alloc(16);[a.v.length/10,a.idx.length,a.doorStart,a.bounds.length].forEach((n,i)=>buf.writeUInt32LE(n,4*i))
fs.writeFileSync('EmberDemo/Content/EmberData/park.bin',Buffer.concat([buf,Buffer.from(a.v.buffer),Buffer.from(a.idx.buffer),Buffer.from(new Float32Array(a.bounds.flat()).buffer)]))
fs.writeFileSync('groups.json',JSON.stringify(a.groups))
