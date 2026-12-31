import bpy,sys,math,random
from mathutils import Vector as V, Matrix as M, noise
mode,W,H,S,out=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),int(sys.argv[4]),sys.argv[5]
random.seed(4)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene; D=bpy.data
def link(o): sc.collection.objects.link(o); return o
def load(n,glow=None,power=8):
    b=set(D.objects); bpy.ops.import_scene.gltf(filepath=f'/tmp/glb2/{n}.glb')
    o=[x for x in D.objects if x not in b]
    for x in o:
        if x.type!='MESH': continue
        for m in x.data.materials:
            p=m.node_tree.nodes.get('Principled BSDF')
            if p: p.inputs['Roughness'].default_value=.75; p.inputs['Metallic'].default_value=0
        if glow and 'Glow' in x.name:
            m=D.materials.new('g'); m.use_nodes=True; p=m.node_tree.nodes['Principled BSDF']
            p.inputs['Emission Color'].default_value=(*glow,1); p.inputs['Emission Strength'].default_value=power; p.inputs['Base Color'].default_value=(*glow,1)
            x.data=x.data.copy(); x.data.materials.clear(); x.data.materials.append(m)
    return [x for x in o if x.type=='MESH']
def put(parts,mat):
    for o in parts:
        w=mat@o.matrix_world; o.parent=None; o.matrix_world=w
def xf(p,s,yaw=0,tilt=0): return M.Translation(p)@M.Rotation(yaw,4,'Z')@M.Rotation(tilt,4,'X')@M.Scale(s,4)
def about(p,r): return M.Translation(p)@r@M.Translation(-V(p))
def flat(c,rough=.8,em=0,name='f'):
    m=D.materials.new(name); m.use_nodes=True; p=m.node_tree.nodes['Principled BSDF']; p.inputs['Base Color'].default_value=(*c,1); p.inputs['Roughness'].default_value=rough
    if em: p.inputs['Emission Color'].default_value=(*c,1); p.inputs['Emission Strength'].default_value=em
    return m
def height(x,y):
    d=max(0,math.hypot(x*.7,y+4)-24)
    return noise.noise(V((x*.05,y*.05,0)))*1.2*min(1,d/12)+ min(d*.05,5)*noise.noise(V((x*.02,y*.02,3)))*2+ (max(0,y-30)*.06)
# ground
bpy.ops.mesh.primitive_grid_add(x_subdivisions=220,y_subdivisions=220,size=260,location=(0,80,0)); g=bpy.context.object
for v in g.data.vertices: v.co.z=height(v.co.x,v.co.y+80)
gm=flat((.1,.1,.1),.95); nt=gm.node_tree; n1=nt.nodes.new('ShaderNodeTexNoise'); n1.inputs['Scale'].default_value=60; n1.inputs['Detail'].default_value=8
r=nt.nodes.new('ShaderNodeValToRGB'); r.color_ramp.elements[0].position=.35; r.color_ramp.elements[0].color=(.055,.035,.07,1); r.color_ramp.elements[1].position=.66; r.color_ramp.elements[1].color=(.16,.2,.09,1)
nt.links.new(n1.outputs[0],r.inputs[0]); nt.links.new(r.outputs[0],nt.nodes['Principled BSDF'].inputs['Base Color']); g.data.materials.append(gm)
for p in g.data.polygons: p.use_smooth=True
icon=mode=='icon'
L=V((0,0,0)) if icon else V((6,2,0)); K=3.6
# the God beast
lich=load('Dreadlich',(.25,1,.18),9); bpy.context.view_layer.update()
face=math.pi if '-flip' in sys.argv else 0
for side,s in (('L',-1),('R',1)):
    up=V((s*.95,-.03,2.35)); el=V((s*1.75,.45,1.35))
    A=about(up,M.Rotation(-s*math.radians(14 if s>0 else 4),4,'Y')@M.Rotation(-s*math.radians(12),4,'Z'))
    B=A@about(el,M.Rotation(-s*math.radians(48),4,'Z')@M.Rotation(math.radians(20 if s>0 else 6),4,'X'))
    for o in lich:
        if o.name.startswith('ArmU'+side): put([o],A)
        if o.name.startswith('ArmD'+side): put([o],B)
hd=about(V((0,0,3)),M.Rotation(math.radians(-10),4,'X')@M.Rotation(math.radians(8),4,'Y'))
for o in lich:
    if o.name.startswith('Head'): put([o],hd)
put(lich,xf(L+V((0,0,1.5*K+.3)),K,face+(.12 if icon else -.22)))
def lamp(kind,loc,e,c,size=1,look=None):
    d=D.lights.new('l',kind); d.energy=e; d.color=c
    if kind=='AREA': d.size=size
    elif kind=='SUN': d.angle=size
    else: d.shadow_soft_size=size
    o=link(D.objects.new('l',d)); o.location=loc
    if look is not None: o.rotation_euler=(V(look)-V(loc)).to_track_quat('-Z','Y').to_euler()
    return o
def many(n,spots,lo,hi,glow=None,power=6):
    base=load(n,glow,power)
    for i,(x,y) in enumerate(spots):
        m=xf(V((x,y,height(x,y))),random.uniform(lo,hi),random.random()*6.28)
        for b in base:
            o=link(D.objects.new('i',b.data)); o.matrix_world=m@b.matrix_world
    for b in base: b.hide_render=True
def scatter(k,x0,x1,y0,y1,keep=9):
    r=[]
    while len(r)<k:
        x,y=random.uniform(x0,x1),random.uniform(y0,y1)
        if math.hypot(x-L.x,y-L.y)>keep and not(abs(x+7)<5 and -20<y<-8) and not (abs(x)<8 and y<-10 and not icon and y<-22): r.append((x,y))
    return r
many('TuftDead',scatter(170,-34,36,-24,30,5),.5,1.1)
many('TuftFlower',scatter(16,-26,26,-20,10,6),.5,.8)
many('DeadTree',[(-27,14),(28,10),(21,30),(-40,32),(40,34)],1.2,1.9)
many('Pine',scatter(46,-85,85,45,95,30),1.1,1.9)
many('RockB',scatter(12,-30,32,-14,28,9),.5,1.3)
many('CrystalA',[(-17,3),(20,-1),(25,20),(-31,24)],.6,1.1,(.6,.2,1),5)
many('Spire',[(-20,30),(33,24),(-48,50)],1.4,2.2)
many('Ruin',[(-24,42)],1.7,1.8)
mt=load('MountainA'); 
for x,y,w,h in ((-95,170,130,62),(-20,190,120,46),(60,175,150,72),(130,165,120,56),(-160,150,120,50)):
    for b in mt:
        o=link(D.objects.new('m',b.data)); o.matrix_world=M.Translation((x,y,-3))@M.Rotation(x,4,'Z')@M.Diagonal((w,w,h,1))@b.matrix_world
for b in mt: b.hide_render=True
if not icon:
    # the player and their Voltfang, small in front
    vf=load('Voltfang',(1,.85,.2),9); put(vf,xf(V((-12.2,-6.5,1.85)),1.12,(math.pi if '-flip' not in sys.argv else 0)-.75))
    P=M.Translation((-6.2,-8.5,0))@M.Rotation(-.75,4,'Z'); skin,shirt,pants,hair=[flat(c) for c in ((.8,.5,.32),(.75,.09,.07),(.05,.08,.2),(.09,.045,.025))]
    def bx(c,s,m,rot=None,piv=None,b=.12):
        bpy.ops.mesh.primitive_cube_add(size=1); o=bpy.context.object; t=M.Translation(c)@M.Diagonal((*s,1))
        if rot: t=about(V(piv),rot)@t
        o.matrix_world=P@t; bpy.context.view_layer.update(); bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); q=o.modifiers.new('b','BEVEL'); q.width=b; q.segments=3; o.data.materials.append(m)
    bx((0,0,3),(2,1,2),shirt); bx((0,0,4.65),(1.25,1.2,1.2),skin,b=.3); bx((0,-.08,5.05),(1.42,1.4,.75),hair,b=.25); bx((0,-.55,4.75),(1.4,.4,1),hair,b=.15)
    bx((-.52,0,1),(.95,.98,2),pants,M.Rotation(.18,4,'X'),(0,0,2)); bx((.52,0,1),(.95,.98,2),pants,M.Rotation(-.2,4,'X'),(0,0,2))
    bx((-1.5,0,3),(.95,.95,2),skin,M.Rotation(.3,4,'X'),(-1.5,0,3.8)); bx((1.5,0,3),(.95,.95,2),skin,M.Rotation(2.0,4,'X'),(1.5,0,3.8))
# sky
w=D.worlds.new('w'); sc.world=w; w.use_nodes=True; nt=w.node_tree; bg=nt.nodes['Background']
tc=nt.nodes.new('ShaderNodeTexCoord'); sx=nt.nodes.new('ShaderNodeSeparateXYZ'); cr=nt.nodes.new('ShaderNodeValToRGB'); nz=nt.nodes.new('ShaderNodeTexNoise'); mp=nt.nodes.new('ShaderNodeMapping')
mp.inputs['Scale'].default_value=(1.2,1.2,6); nz.inputs['Scale'].default_value=2.4; nz.inputs['Detail'].default_value=7
ad=nt.nodes.new('ShaderNodeMath'); ad.operation='MULTIPLY_ADD'; ad.inputs[1].default_value=.22
sb=nt.nodes.new('ShaderNodeMath'); sb.operation='ADD'; sb.inputs[1].default_value=-.11
nt.links.new(tc.outputs['Generated'],sx.inputs[0]); nt.links.new(tc.outputs['Generated'],mp.inputs[0]); nt.links.new(mp.outputs[0],nz.inputs[0])
nt.links.new(nz.outputs[0],ad.inputs[0]); nt.links.new(sx.outputs[2],ad.inputs[2]); nt.links.new(ad.outputs[0],sb.inputs[0]); nt.links.new(sb.outputs[0],cr.inputs[0]); nt.links.new(cr.outputs[0],bg.inputs[0])
e=cr.color_ramp.elements; e[0].position=0; e[0].color=(1,.42,.12,1); e[1].position=.75; e[1].color=(.025,.02,.11,1)
for p,c in ((.1,(1,.23,.14,1)),(.24,(.5,.08,.26,1)),(.45,(.13,.04,.26,1))): q=e.new(p); q.color=c
bg.inputs[1].default_value=.95
# moon behind its horns
bpy.ops.mesh.primitive_uv_sphere_add(radius=26,location=(16 if icon else 58,150,52 if icon else 44),segments=48,ring_count=32); mo=bpy.context.object
mm=flat((1,.62,.3),1,2.2); mo.data.materials.append(mm); bpy.ops.object.shade_smooth()
lamp('SUN',(30,80,34),4.2,(1,.5,.25),.03,(0,0,5))
lamp('AREA',(-16,-24,20),5200,(.72,.68,1),12,L+V((0,0,9)))
lamp('AREA',(18,-18,6),1500,(.45,1,.5),6,L+V((0,0,11)))
lamp('POINT',L+V((0,-5,3)),700,(.3,1,.25),1)
lamp('AREA',(-14,-24,16),2600,(1,.72,.55),10,(-8,0,0))
lamp('AREA',(-17,-26,10),900,(1,.8,.6),6,(-9,-11,3))
cam=D.cameras.new('c'); co=link(D.objects.new('c',cam)); sc.camera=co
if icon: co.location=(-5,-26,11.5); look=V((.2,0,17)); cam.lens=46
else: co.location=(-7.5,-33,9.5); look=V((-1.5,0,11.9)); cam.lens=25.5
co.rotation_euler=(look-co.location).to_track_quat('-Z','Y').to_euler()
cam.dof.use_dof=True; cam.dof.focus_distance=(L-co.location).length; cam.dof.aperture_fstop=1.6
sc.render.engine='CYCLES'; c=sc.cycles; c.samples=S; c.use_denoising=True; c.max_bounces=4
sc.render.resolution_x,sc.render.resolution_y=W,H; sc.view_settings.view_transform='AgX'; sc.view_settings.look='AgX - Punchy'; sc.view_settings.exposure=.55
# haze from the depth pass is added afterwards
sc.view_layers[0].use_pass_mist=True; w.mist_settings.start=30; w.mist_settings.depth=230
sc.render.image_settings.file_format='PNG'; sc.render.filepath=out
sc.view_layers[0].use_pass_mist=False
bpy.ops.render.render(write_still=True)
