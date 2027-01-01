import bpy,sys,json,math
from mathutils import Vector as V, Matrix as M
fit=json.load(open('/tmp/fit/fit.json')); pairs=[a.split(':') for a in sys.argv[2:]]; out=sys.argv[1]
cols=min(6,len(pairs)); rows=-(-len(pairs)//cols)
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
def load(f,mat):
    b=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f); bpy.context.view_layer.update()
    for o in bpy.data.objects:
        if o not in b and o.type=='MESH':
            w=mat@o.matrix_world; o.parent=None; o.matrix_world=w
            if 'Glow' in o.name:
                m=bpy.data.materials.new('g'); m.use_nodes=True; p=m.node_tree.nodes['Principled BSDF']; p.inputs['Emission Color'].default_value=(1,.85,.4,1); p.inputs['Emission Strength'].default_value=1.6; o.data.materials.clear(); o.data.materials.append(m)
R=M(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1))) # roblox -> blender
for i,(b,h) in enumerate(pairs):
    y,z,s,t=fit[b]; big={'Dreadlich':.55,'Infernyx':.6,'Wraithcoil':.65,'Magmaw':.62,'Shade':.8,'Razorclaw':.68,'Voltfang':.85,'Hydravorn':.5,'Krakenox':.5,'Voidmaw':.4,'Solarion':.5,'Ragnaroth':.6,'Obsidior':.6,'Seraphex':.8,'Cerbervex':.6,'Ironhide':.7,'Thornmaw':.6,'Leviathorn':.6}.get(b,1)
    at=V((i%cols*4.2,0,-(i//cols)*4.2)); focus=V((0,y-.35/big,z))
    base=M.Translation(at)@M.Rotation(math.radians(28),4,'Z')@M.Scale(big,4)@R@M.Translation(-focus)
    load(f'/tmp/glb2/{b}.glb',base@R.inverted())
    if h!='-': load(f'/tmp/hats/{h}.glb',base@M.Translation((0,y,z))@M.Rotation(-t,4,'X')@M.Scale(s,4)@R.inverted())
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.55,.62,.75,1); w.node_tree.nodes['Background'].inputs[1].default_value=.8
l=bpy.data.lights.new('s','SUN'); l.energy=3; o=bpy.data.objects.new('s',l); sc.collection.objects.link(o); o.rotation_euler=(.7,.3,2.6)
c=bpy.data.cameras.new('c'); c.type='ORTHO'; c.ortho_scale=4.2*max(cols,rows*1.0); o=bpy.data.objects.new('c',c); sc.collection.objects.link(o); sc.camera=o
mid=V(((cols-1)*2.1,0,-(rows-1)*2.1)); 
d=V((0,60,8)); o.location=mid+d; o.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler()
sc.render.engine='CYCLES'; sc.cycles.samples=10; sc.cycles.use_denoising=True; sc.render.resolution_x=cols*260; sc.render.resolution_y=rows*260; sc.view_settings.view_transform='Standard'; sc.render.filepath=out; bpy.ops.render.render(write_still=True)
