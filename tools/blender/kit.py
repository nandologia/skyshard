"""Small modelling kit for Skyshard. Models face +Y, Z is up (Godot sees -Z forward, Y up).
Each model becomes ONE mesh whose extra vertex data drives the game shader:
  COLOR = (leg swing weight, leg phase, edge wear, turret mask)   UV2 = (ambient occlusion, wing flap weight)"""
import bpy, bmesh, math, random, os
from mathutils import Vector as V, Matrix, noise, Euler
from mathutils.bvhtree import BVHTree
TAU=math.tau
def rot(x=0,y=0,z=0): return Euler((math.radians(x),math.radians(y),math.radians(z))).to_matrix().to_4x4()
def at(p,x=0,y=0,z=0): return Matrix.Translation(V(p))@rot(x,y,z)
class Model:
    def __init__(s): s.v=[];s.f=[];s.fm=[];s.fe=[];s.vd=[];s.smooth=[];s.mats=[];s.base=Matrix();s.d={}
    def put(s,bm,mat,bev=0.03,mir=False,seg=1,**k):
        """append a bmesh part. k: swing, phase, turret, flap = number or function(Vector)->number"""
        k={**s.d,**k}; hard=not k.pop('smooth',False)
        bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5); bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
        for f in bm.faces: f.material_index=0
        if bev>0 and hard:
            es=[e for e in bm.edges if len(e.link_faces)==2 and e.calc_face_angle(0)>.5]
            if es: bmesh.ops.bevel(bm,geom=es,offset=bev,segments=seg,profile=.6,affect='EDGES',material=1,clamp_overlap=True)
        bm.verts.ensure_lookup_table(); bm.verts.index_update()
        if mat not in s.mats: s.mats.append(mat)
        mi=s.mats.index(mat); val=lambda n,p:(k[n](p) if callable(k.get(n)) else k.get(n,0.0))
        for m in ((1,-1) if mir else (1,)):
            o=len(s.v)
            for v in bm.verts:
                p=s.base@v.co; q=V((p.x*m,p.y,p.z)); s.v.append(q)
                s.vd.append((val('swing',v.co),(val('phase',v.co)+(.5 if m<0 else 0))%1.0,val('turret',v.co),val('flap',v.co)))
            for f in bm.faces:
                ids=[o+v.index for v in f.verts]; s.f.append(ids if m>0 else ids[::-1]); s.fm.append(mi); s.fe.append(1.0 if f.material_index==1 else 0.0); s.smooth.append(True)
        bm.free(); return s
    # ---- primitives
    def box(s,c,size,mat,taper=(1,1),shift=(0,0),r=(0,0,0),**k):
        bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1)
        for v in bm.verts:
            top=v.co.z>0; v.co=V((v.co.x*size[0]*(taper[0] if top else 1)+(shift[0] if top else 0),v.co.y*size[1]*(taper[1] if top else 1)+(shift[1] if top else 0),v.co.z*size[2]))
        bm.transform(at(c,*r)); k.setdefault('bev',min(.05,min(size)*.18)); return s.put(bm,mat,**k)
    def cyl(s,a,b,r0,r1,mat,n=12,**k):
        a,b=V(a),V(b); d=b-a; bm=bmesh.new(); bmesh.ops.create_cone(bm,cap_ends=True,segments=n,radius1=r0,radius2=max(r1,1e-4),depth=d.length)
        bm.transform(Matrix.Translation((a+b)/2)@V((0,0,1)).rotation_difference(d).to_matrix().to_4x4()); k.setdefault('bev',min(.03,r0*.2,d.length*.2)); return s.put(bm,mat,**k)
    def tube(s,pts,rad,mat,n=8,steps=4,flat=1.0,**k):
        """smooth tapering limb through points (Catmull-Rom)"""
        P=[V(p) for p in pts]; P=[P[0]*2-P[1]]+P+[P[-1]*2-P[-2]]; R=[rad[0]]+list(rad)+[rad[-1]]; ring=[]; bm=bmesh.new()
        for i in range(1,len(P)-2):
            for j in range(steps+(i==len(P)-3)):
                t=j/steps; f=lambda a,b,c,d:.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3)
                ring.append((f(*P[i-1:i+3]),max(.004,f(*R[i-1:i+3]))))
        up=V((0,0,1)); prev=None
        for i,(p,r) in enumerate(ring):
            d=(ring[min(i+1,len(ring)-1)][0]-ring[max(i-1,0)][0]).normalized(); x=d.cross(up if abs(d.z)<.9 else V((0,1,0))).normalized()
            if i and x.dot(px)<0: x=-x
            px=x; y=x.cross(d); cur=[bm.verts.new(p+x*math.cos(a*TAU/n)*r+y*math.sin(a*TAU/n)*r*flat) for a in range(n)]
            if prev: [bm.faces.new((prev[a],prev[(a+1)%n],cur[(a+1)%n],cur[a])) for a in range(n)]
            else: bm.faces.new(cur)
            prev=cur
        bm.faces.new(prev[::-1]); k.setdefault('smooth',True); return s.put(bm,mat,**k)
    def lathe(s,prof,mat,c=(0,0,0),n=24,r=(0,0,0),star=0,**k):
        bm=bmesh.new(); prev=None
        for (rr,z) in prof:
            cur=[bm.verts.new((math.cos(a*TAU/n)*rr*(1-star*(a%2)),math.sin(a*TAU/n)*rr*(1-star*(a%2)),z)) for a in range(n)] if rr>1e-4 else [bm.verts.new((0,0,z))]
            if prev:
                for a in range(n):
                    q=[prev[a%len(prev)],prev[(a+1)%len(prev)],cur[(a+1)%len(cur)],cur[a%len(cur)]]; q=list(dict.fromkeys(q)); bm.faces.new(q)
            elif rr>1e-4: bm.faces.new(cur[::-1])
            prev=cur
        if len(prev)>1: bm.faces.new(prev)
        bm.transform(at(c,*r)); k.setdefault('bev',0.02); return s.put(bm,mat,**k)
    def blob(s,c,size,mat,sub=3,amp=.12,freq=1.6,seed=0,r=(0,0,0),**k):
        bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=sub,radius=1)
        for v in bm.verts: v.co*=1+amp*noise.noise(v.co*freq+V((seed*7.1,seed,0))); v.co=V((v.co.x*size[0],v.co.y*size[1],v.co.z*size[2]))
        bm.transform(at(c,*r)); k.setdefault('smooth',True); return s.put(bm,mat,**k)
    def gem(s,a,b,rad,mat,n=6,waist=.35,tip=.0,seed=0,**k):
        """faceted crystal from a to b"""
        a,b=V(a),V(b); d=b-a; L=d.length; rn=random.Random(seed); bm=bmesh.new(); M=Matrix.Translation(a)@V((0,0,1)).rotation_difference(d).to_matrix().to_4x4()@Matrix.Rotation(rn.random()*6,4,'Z')
        rs=[rn.uniform(.8,1.15) for _ in range(n)]; lo=[bm.verts.new((math.cos(i*TAU/n)*rad*.72*rs[i],math.sin(i*TAU/n)*rad*.72*rs[i],L*.12)) for i in range(n)]
        hi=[bm.verts.new((math.cos(i*TAU/n)*rad*rs[i],math.sin(i*TAU/n)*rad*rs[i],L*(waist+rn.uniform(-.05,.05)))) for i in range(n)]; A=bm.verts.new((0,0,0)); B=bm.verts.new((rad*tip,0,L))
        for i in range(n): j=(i+1)%n; bm.faces.new((A,lo[j],lo[i])); bm.faces.new((lo[i],lo[j],hi[j],hi[i])); bm.faces.new((hi[i],hi[j],B))
        bm.transform(M); k.setdefault('bev',rad*.07); return s.put(bm,mat,**k)
    def slab(s,pts,z0,z1,mat,inset=0.0,M=Matrix(),**k):
        """polygon in XY pulled from z0 to z1, top shrunk by inset"""
        bm=bmesh.new(); c=sum((V((p[0],p[1],0)) for p in pts),V())/len(pts); lo=[bm.verts.new((p[0],p[1],z0)) for p in pts]
        hi=[bm.verts.new(V((p[0],p[1],z1))+((c-V((p[0],p[1],0))).normalized()*inset)) for p in pts]; n=len(pts); bm.faces.new(lo[::-1]); bm.faces.new(hi)
        for i in range(n): bm.faces.new((lo[i],lo[(i+1)%n],hi[(i+1)%n],hi[i]))
        bm.transform(M); k.setdefault('bev',min(.05,abs(z1-z0)*.25)); return s.put(bm,mat,**k)
    def fin(s,pts,x,th,mat,M=Matrix(),**k):
        """side profile in (y,z), thickness th centred on x"""
        return s.slab(pts,x-th/2,x+th/2,mat,0,M@Matrix(((0,0,1,0),(1,0,0,0),(0,1,0,0),(0,0,0,1))),**k)
    def ring(s,c,R,r,mat,n=32,m=6,arc=1.0,rt=(0,0,0),flat=1.0,**k):
        bm=bmesh.new(); rows=[]; full=arc>=1
        for i in range(n if full else n+1):
            a=i/n*TAU*arc; rows.append([bm.verts.new((math.cos(a)*(R+r*math.cos(b*TAU/m)),math.sin(a)*(R+r*math.cos(b*TAU/m)),r*flat*math.sin(b*TAU/m))) for b in range(m)])
        for i in range(n):
            A=rows[i];B=rows[(i+1)%len(rows)]; [bm.faces.new((A[b],B[b],B[(b+1)%m],A[(b+1)%m])) for b in range(m)]
        if not full: bm.faces.new(rows[0]); bm.faces.new(rows[-1][::-1])
        bm.transform(at(c,*rt)); k.setdefault('bev',0); return s.put(bm,mat,**k)
    def greeble(s,c,w,d,mat,n=8,seed=1,h=.12,M=None,**k):
        """small boxes, vents and pipes scattered over a flat area"""
        rn=random.Random(seed); keep=s.base
        if M: s.base=s.base@M
        for _ in range(n):
            a,b=rn.uniform(.08,.3)*w,rn.uniform(.08,.3)*d; x=c[0]+rn.uniform(-.5,.5)*(w-a); y=c[1]+rn.uniform(-.5,.5)*(d-b); hh=h*rn.uniform(.4,1.2)
            if rn.random()<.3: s.cyl((x,y,c[2]),(x,y,c[2]+hh*1.5),min(a,b)*.5,min(a,b)*.4,mat,8,**k)
            else: s.box((x,y,c[2]+hh/2),(a,b,hh),mat,taper=(.85,.85),**k)
        s.base=keep
    # ---- finish
    def build(s,name,out,ao_dist=1.6,ground=True,rays=20):
        me=bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in s.v],[],s.f)
        for m in s.mats: me.materials.append(bpy.data.materials.get(m) or bpy.data.materials.new(m))
        me.polygons.foreach_set('material_index',s.fm); me.polygons.foreach_set('use_smooth',s.smooth); me.update(); me.set_sharp_from_angle(angle=math.radians(34))
        polys=[list(p.vertices) for p in me.polygons]; pts=[v.co.copy() for v in me.vertices]
        if ground: o=len(pts); pts+=[V((-30,-30,-.01)),V((30,-30,-.01)),V((30,30,-.01)),V((-30,30,-.01))]; polys.append([o,o+1,o+2,o+3])
        bvh=BVHTree.FromPolygons(pts,polys); rn=random.Random(3); dirs=[]
        for i in range(rays): z=1-(i+.5)/rays; a=i*2.399963; r=math.sqrt(1-z*z); dirs.append(V((r*math.cos(a),r*math.sin(a),z)))
        ao=[]
        for v in me.vertices:
            q=V((0,0,1)).rotation_difference(v.normal); hit=0;tot=0; o=v.co+v.normal*.012
            for d in dirs:
                w=d.z+.1; tot+=w; h=bvh.ray_cast(o,q@d,ao_dist)
                if h[0] is not None: hit+=w*(1-h[3]/ao_dist*.75)
            ao.append(max(0,1-hit/tot))
        col=me.color_attributes.new('Col','FLOAT_COLOR','CORNER'); uv=me.uv_layers.new(name='UVMap'); u2=me.uv_layers.new(name='UV2')
        for p,e in zip(me.polygons,s.fe):
            n=p.normal; ax=max(range(3),key=lambda i:abs(n[i])); A,B=[(1,2),(0,2),(0,1)][ax]
            for li in p.loop_indices:
                vi=me.loops[li].vertex_index; c=me.vertices[vi].co; sw,ph,tu,fl=s.vd[vi]
                col.data[li].color=(sw,ph,e,tu); uv.data[li].uv=(c[A]*.42+ax*.37,c[B]*.42); u2.data[li].uv=(ao[vi],fl)
        me.color_attributes.active_color=col; me.color_attributes.render_color_index=0
        ob=bpy.data.objects.new(name,me); sc=bpy.context.scene; sc.collection.objects.link(ob); bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True); bpy.context.view_layer.objects.active=ob
        bpy.ops.export_scene.gltf(filepath=os.path.join(out,name+'.glb'),use_selection=True,export_format='GLB',export_yup=True,export_normals=True,export_texcoords=True,export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_materials='EXPORT',export_animations=False)
        print(f'MODEL {name} tris={sum(len(p.vertices)-2 for p in me.polygons)} mats={s.mats}'); bpy.data.objects.remove(ob)
