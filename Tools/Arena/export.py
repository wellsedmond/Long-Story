"""Run blender -b -P Tools/Arena/export.py. Coordinates stay in FBX metres."""
from pathlib import Path
import bpy, struct
from mathutils import Vector

root = Path(__file__).resolve().parent
out = bytearray()
for name in ['turniket '] + [f'{n}kresla {c}' for c in ('sinie','krasnie') for n in (2,4)]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=str(root/(name+'.fbx')))
    count = 0 if name.startswith('turn') else int(name[0])
    # Gate glass is drawn separately. Distant seats use cushion bounds.
    for second in (False,True):
        vertices, indices, seen = {}, [], set()
        for o in bpy.data.objects:
            if o.type != 'MESH': continue
            mesh, matrix = o.data, o.matrix_world
            mat = mesh.materials[0]
            m, label = mat.name, o.name
            if count and second and 'Cushion' not in label: continue
            if not count and second != (m=='M_Tempered_Glass'): continue
            center = matrix @ (sum(map(Vector,o.bound_box),Vector()) / 8)
            key = (m, *[round(a,4) for a in center], *[round(a,4) for a in o.dimensions])
            if "Badge" in m:
                assert abs(center.x - ((int(m[-3:])-101)*.54 - (.27 if count==2 else 0))) < .001
            if key in seen: continue
            seen.add(key)
            rgb = {'M_Seat_Blue_Fabric':(.085,.34,.73),'M_Seat_Red_Fabric':(.78,.09,.16)}.get(m,mat.diffuse_color[:3])
            badge = int(m[-3:])-100 if 'Badge' in m else 0
            hinge = light = 0
            if '_Wing_' in label and not label.endswith('Hub'):
                hinge = (-.57 if 'Gate1' in label else .57) + (-.495 if '_Left' in label else .495)
            if m in ('M_LED_Green','M_Scanner_Backlight'):
                light = -1 if center.x<-.01 else 1 if center.x>.01 else 2
            normal = matrix.to_3x3().inverted().transposed()
            def emit(p,n):
                x,y,z = p
                uv = ((center.x-x)/.076+.5,(.655-z)/.04) if badge else (0,0)
                data = (x-.81 if count==4 else x,y,z,*n,*rgb,badge,*uv,hinge,light)
                indices.append(vertices.setdefault(data,len(vertices)))
            if count and second:
                corners = [matrix@Vector(v) for v in o.bound_box]
                for a,b,c,d in [(0,1,2,3),(4,7,6,5),(0,4,5,1),(3,2,6,7),(1,5,6,2),(0,3,7,4)]:
                    n = (corners[b]-corners[a]).cross(corners[c]-corners[a]).normalized()
                    for i in (a,b,c,a,c,d): emit(corners[i],n)
                continue
            mesh.calc_loop_triangles()
            for mirror in ([1,-1] if label.startswith('Wall_') else [1]):
                for tri in mesh.loop_triangles:
                    for i in tri.loops:
                        loop = mesh.loops[i]
                        p = matrix @ mesh.vertices[loop.vertex_index].co
                        n = (normal @ loop.normal).normalized()
                        p.x *= mirror
                        n.x *= mirror
                        emit(p,n)
        print(name,second,len(vertices),len(indices))
        out.extend(struct.pack('<II',len(vertices),len(indices)))
        for v in vertices: out.extend(struct.pack('<14f',*v))
        out.extend(struct.pack(f'<{len(indices)}I',*indices))
(root/'arena.mesh').write_bytes(out)
