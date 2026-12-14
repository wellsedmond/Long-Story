import bpy,os,math
from mathutils import Vector
s=bpy.context.scene
s.cycles.samples=int(os.getenv("N",4))
s.cycles.max_bounces=4
s.cycles.sample_clamp_indirect=1.5
s.render.resolution_percentage=int(os.getenv("P",50))
def render(name):
    s.render.filepath=os.path.abspath(name+'.png')
    bpy.ops.render.render(write_still=True)
if not os.getenv('ONLY'):
    render('Kiosk')
for o in list(s.objects):
    if o.type!='CAMERA':
        o.hide_render=True
s.world.color=(.75,.75,.75)
for idx,name in enumerate(['Cap 11','Cap 12','Cap 13','Cap 14','Puck 15','Puck 16','Puck 17','Checkout plush']):
    o=bpy.data.objects.new('Look',bpy.data.objects[name].data)
    s.collection.objects.link(o)
    o.location=((idx%4-2)*.46,0,.39 if idx<4 else -.02)
    o.scale=(3.7,)*3 if idx<4 else (5,)*3
    if idx<4:o.rotation_euler.x=.25
    if idx==7:
        o.scale=(2.48,)*3
        o.location=(.91,0,-.12)
s.render.resolution_x=2200
for x in (-1,1):
    bpy.ops.object.light_add(type='AREA',location=(x,-.9,1.3))
    o=bpy.context.object
    o.data.energy=35
    o.data.size=1.1
    o.rotation_euler=(Vector((0,0,.3))-o.location).to_track_quat('-Z','Y').to_euler()
s.camera.location=(0,-2.35,.32)
s.camera.rotation_euler=(math.pi/2,0,0)
s.camera.data.lens=32
s.render.film_transparent=True
render('Accessories')
