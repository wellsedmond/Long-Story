"""blender -b -Y long_story_arena_v15.blend -P Tools/export_v15.py"""
import bpy, numpy as np, json, re, collections
from pathlib import Path
out=Path('Tools/Arena')
from mathutils.bvhtree import BVHTree
# Reserve a conservative envelope for the wider FBX armrests and back.
barriers=[]
for o in bpy.data.objects:
 if o.name.startswith("LS_L") and o.name.endswith(("railings","aisle","stair","recess")):
    barriers.append(BVHTree.FromObject(o,bpy.context.evaluated_depsgraph_get()))
parts=[]; seats=[]; stats=collections.Counter()
with (out/'v15.bin').open('wb') as f:
 for o in sorted(bpy.data.objects,key=lambda o:o.name):
    name=o.name
    if o.type!='MESH' or not re.match('LS_(L[126]_|VIP_floors|VIP_partition|VIP_front_rails|Continuous_LED|Tier_underside|Upper_fill|Stand_fill)',name):continue
    m=o.data
    v=np.empty(len(m.vertices)*3,'f');m.vertices.foreach_get('co',v)
    v=v.reshape(-1,3)
    if 'seats' in name:
        level,num=map(int,re.findall(r'\d+',name)[:2])
        rows=collections.Counter()
        for a in v.reshape(-1,24,3):
            x,y,h=a[:4].mean(0); dx,dy,_=a[1]-a[0]
            key=round(float(h),2)
            rows[key]+=1
            seats.append([level,num,*map(lambda t:round(float(t),4),(x,a[:,2].min(),144+y,dx,dy)),rows[key]])
        continue
    m.calc_loop_triangles()
    ids=np.empty(len(m.loop_triangles)*3,'i');m.loop_triangles.foreach_get('vertices',ids)
    xyz=np.rint(v*100).astype('<i2')
    assert len(v)<65536
    xyz.tofile(f);ids.astype('<u2').tofile(f)
    parts.append([name,len(v),len(ids)])
    stats[name.split('_')[-1]]+=len(ids)//3
    if '604_' in name or 'fill' in name or 'walkway' in name:print(name,v.min(0),v.max(0))
def clear(seat):
 _,_,x,y,z,*_=seat
 return not any(b.find_nearest((x,z-144,y+h),.43)[0] is not None
                for b in barriers for h in (.28,.49,.71,.92))
print(stats,len(seats))
for seat in seats:
 if not clear(seat):seat[-1]=0
print("Reserved",sum(not seat[-1] for seat in seats))
(out/'v15.json').write_text(json.dumps([parts,seats],separators=(',',':')))
