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
for idx,name in enumerate(['Worn 1','Faceout 2','Worn 3','Faceout 4']):
    o=bpy.data.objects.new('Look',bpy.data.objects[name].data)
    s.collection.objects.link(o)
    o.location.x=(idx-1.5)*.615
    if 'Faceout' in name:o.scale=(2.45,2,1.71)
s.render.resolution_x=2600
for x in (-1,1):
    bpy.ops.object.light_add(type='AREA',location=(x,-.9,1.3))
    o=bpy.context.object
    o.data.energy=35
    o.data.size=1.1
    o.rotation_euler=(Vector((0,0,.3))-o.location).to_track_quat('-Z','Y').to_euler()
s.camera.location=(0,-2.35,.32)
s.camera.rotation_euler=(math.pi/2,0,0)
s.camera.data.lens=34
s.render.film_transparent=True
render('Team')
