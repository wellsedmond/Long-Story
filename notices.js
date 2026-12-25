const news=(()=>{
 const host=el('notices'),pending=[],active=[],pool=[]
 const headings={quest:'Новое задание',done:'Задание выполнено',item:'Получено',warning:'Внимание',place:'Новая локация',award:'Достижение'}
 const symbols={quest:'✧',done:'✓',warning:'!',info:'◇',item:'◇',place:''}
 const emblem='<svg viewBox="0 0 42 48" stroke="currentColor" fill="none" stroke-width="1.5"><path d="M21 2 38 13 34 35 21 45 8 35 4 13Z M21 6 34 15 31 33 21 40 11 33 8 15Z M21 12 26 24 21 33 16 24Z M21 33 11 20 17 22 M21 33 31 20 25 22"/></svg>'
 let area='',dwell=0,complete=null
 const visited=new Set()
 function create(){
  const node=document.createElement('article')
  node.className='scroll'
  node.innerHTML='<div><section><div class="mark"></div><div><header></header><strong></strong><small></small></div><i class="stamp"></i><i class="dust"></i></section></div>'
  return node
 }
 function paint(x){
  const n=x.node,find=s=>n.querySelector(s)
  n.dataset.type=x.type
  n.style.setProperty('--accent',x.accent||'var(--jade)')
  find('.mark').innerHTML=x.icon?iconFor(x.icon):x.type==='award'?emblem:symbols[x.type]
  const header=find('header')
  header.hidden=!headings[x.type];header.textContent=headings[x.type]||''
  find('strong').textContent=x.title+((x.count>1||x.type==='item')?'  ×'+x.count:'')
  find('small').hidden=!x.body;find('small').textContent=x.body
  find('.stamp').hidden=!['quest','done','award'].includes(x.type)
  find('.dust').hidden=x.type!=='done'
 }
 function push(title,type='info',body='',icon='',accent=''){
  const same=[...pending,...active].find(x=>x.type===type&&x.title===title&&x.body===body&&!x.leaving)
  if(same){
   same.count++;same.age=0
   if(same.node)paint(same)
   return
  }
  pending.push({title,type,body,icon,accent,count:1,age:0,lifetime:['info','item'].includes(type)?3.9:5.7})
 }
 function update(dt){
  const hidden=interaction||mascotLocks()||wheelOpen||document.body.classList.contains('hide')||settingsOpen
  document.body.classList.toggle('modal',!!(mascotLocks()||settingsOpen))
  if(hidden)return
  const label=el('area').textContent
  if(label!==area){area=label;dwell=0}
  dwell+=dt
  if(dwell>.62&&!visited.has(label)){
   visited.add(label);push(label,'place')
  }
  if(complete===false&&mascot.completed)push(mascotQuestData.title,'done',(mascotQuestData.rewards||[]).join(' · '))
  complete=mascot.completed
  const limit=innerWidth<851||innerHeight<600?1:2
  for(const [i,x] of active.entries()){
   x.node.hidden=i>=limit
   if(x.node.hidden)continue
   x.age+=dt
   if(x.age>=x.lifetime&&!x.leaving){x.leaving=true;x.node.classList.add('leaving')}
  }
  for(let i=active.length-1;i>=0;i--){
   const x=active[i]
   if(x.age<x.lifetime+.39)continue
   x.node.remove();pool.push(x.node);active.splice(i,1)
  }
  while(active.length<limit&&pending.length){
   const x=pending.shift()
   x.node=pool.pop()||create()
   x.node.hidden=false;x.node.className='scroll'
   paint(x);host.append(x.node);active.push(x)
  }
  document.body.classList.toggle('announcing',!!active.length)
 }
 return {push,update}
})()
function tell(s,type,body,icon,accent){
 notice=s;hold=3.9
 news.push(s,type||(/^(Отойди|Необходим|Недостаточно|Подойди|На этом|Встань|Графика)/.test(s)?'warning':'info'),body,icon,accent)
}
