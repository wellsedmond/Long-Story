const fs=require('fs');let page=fs.readFileSync('web.tpl','utf8')+fs.readFileSync('play.tpl','utf8');let src=fs.readFileSync('geo.js','utf8').replaceAll('DRAGON_ROWS',fs.readFileSync('logo.json','utf8'));
fs.writeFileSync('Dragons-101.html',page.replace('KIT_DATA',fs.readFileSync('EmberDemo/Content/EmberData/kit.jpg').toString('base64')).replace('GEO_CODE',src).replace('BODY_DATA',fs.readFileSync('EmberDemo/Content/EmberData/body.bin').toString('base64')))
const a=eval(src+';district()')
const buf=Buffer.alloc(16);[a.v.length/10,a.idx.length,a.doorStart,a.bounds.length].forEach((n,i)=>buf.writeUInt32LE(n,4*i))
fs.writeFileSync('EmberDemo/Content/EmberData/park.bin',Buffer.concat([buf,Buffer.from(a.v.buffer),Buffer.from(a.idx.buffer),Buffer.from(new Float32Array(a.bounds.flat()).buffer)]))
fs.writeFileSync('groups.json',JSON.stringify(a.groups))
