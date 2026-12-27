"""鲸落邮局 · 七处灯火
blender --background --factory-startup --python-exit-code 1 --python tools/scenery.py
All measures in metres. Blender Z is up. Camera looks toward +Y.
There is no downloaded model, texture, rig, or Blender plug-in dependency.
"""
from math import sin, cos, pi, tau, sqrt
from pathlib import Path
import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
DRAFT = ROOT / '.work' / 'miniatures'
DRAFT.mkdir(exist_ok=True, parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scn = bpy.context.scene
scn.unit_settings.system = 'METRIC'
scn.unit_settings.scale_length = 1.
bpy.context.preferences.filepaths.save_version = 0

# Along with RGB the alpha channel carries the surface type.
# 01 wood, 22 brass, 38 paper, 50 silk, 64 glass, 82 lamp, 100 wick.
LAC = ('331b1a', .025)
EBONY = ('241921', .06)
RED = ('792020', .048)
BRUSH = ('895032', .05)
INDIGO = ('123b47', .09)
PEARL = ('e4c797', .37)
LIGHT = ('ecb953', .24)
GOLD = ('b27736', .19)
COLD = ('235c60', .22)
DARK = ('624132', .17)
ROPE = ('b5794d', .40)
CORD = ('991523', .49)
TASSEL = ('cf3920', .53)
RUBY = ('ff4820', .75)
FIRE = ('ff9d27', .88)
SUN = ('ffdf87', .86)
GLOW = ('fff1c2', .91)
FLAME = ('fff1a7', 1.)
BRINE = ('46c8de', .69)
BLUE = ('8affee', .86)
AQUA = ('93fbff', .96)
V = Vector
x = V((1, 0, 0))
y = V((0, 1, 0))
z = V((0, 0, 1))
o = V((0, 0, 0))


def color(tone, amount):
    hexrgb, category = tone
    return tuple(min(.999, amount*int(hexrgb[i:i+2],16)/255) for i in (0,2,4))+(category,)


class Piece:
    """Turned ware and hand bent wire, with a shared indexed mesh per moving part."""
    def __init__(self, name):
        self.name = name
        self.pos = []
        self.col = []
        self.faces = []

    def v(self, p, dye, light=1.):
        self.pos.append(tuple(p))
        self.col.append(color(dye, light))
        return len(self.pos)-1

    def rows(self, a, b, loop=True, flip=False):
        assert len(a)==len(b)
        for i in range(0 if not loop else -1, len(a)-1):
            quad=(a[i],a[i+1],b[i+1],b[i])
            self.faces.append(quad[::-1] if flip else quad)

    def rod(self, a, b, r, dye, n=6, end=None, cap=False):
        d=(b-a).normalized()
        u=(x if abs(d.x)<.8 else y)
        u=(u-d*u.dot(d)).normalized()
        v=d.cross(u)
        self.turn(a,[(0,r),((b-a).length,end if end is not None else r)],dye,n,u,v,cap=cap)

    def turn(self, centre, profile, dye, n=12, u=x, v=y, rotate=0, cap=False):
        w=u.cross(v).normalized()
        last=None
        for idx,values in enumerate(profile):
            h, r=values[:2]
            row=[]
            tint=values[2] if len(values)>2 else dye
            level=values[3] if len(values)>3 else 1.
            for j in range(n):
                phi=rotate+j*tau/n
                p=centre+w*h+(u*cos(phi)+v*sin(phi))*r
                row.append(self.v(p,tint,(.96+.064*cos(3*phi+.4))*level))
            if last:self.rows(last,row)
            elif cap:self.faces.append(tuple(reversed(row)))
            last=row
        if cap:self.faces.append(tuple(last))

    def ring(self, c, radius, thickness, dye, u=x, v=y, n=16, m=5):
        axis=u.cross(v).normalized()
        first=last=None
        for i in range(n):
            q=(u*cos(tau*i/n)+v*sin(tau*i/n))
            cur=[]
            for j in range(m):
                f=j*tau/m
                cur.append(self.v(c+q*(radius+thickness*cos(f))+axis*(thickness*sin(f)),dye,.95+.15*sin(f)))
            if last:self.rows(last,cur,flip=True)
            else:first=cur
            last=cur
        self.rows(last,first,flip=True)

    def wire(self, path, r, dye, n=5):
        last=None
        u=None
        for i,centre in enumerate(path):
            d=(path[min(len(path)-1,i+1)]-path[max(0,i-1)]).normalized()
            if u is None:u=x if abs(x.dot(d))<.7 else y
            u=(u-d.dot(u)*d).normalized()
            v=d.cross(u)
            line=[]
            for j in range(n):
                a=tau*j/n
                line.append(self.v(centre+r*(u*cos(a)+v*sin(a)),dye,.88+.17*sin(pi*i/len(path))))
            if last:self.rows(last,line)
            last=line

    def box(self,c,dx,dy,dz,dye,b=.006,angle=0):
        sx,sy=dx*.5,dy*.5
        u=cos(angle)*x+sin(angle)*y
        v=cos(angle)*y-sin(angle)*x
        b=min(b,dz*.35,dx*.18,dy*.18)
        last=None
        for h,bevel,level in [(-dz*.5,b,.73),(-dz*.5+b,0,.9),(dz*.5-b,0,1.),(dz*.5,b,1.12)]:
            a=sx-bevel
            d=sy-bevel
            corners=[(-a+b,-d),(a-b,-d),(a,-d+b),(a,d-b),(a-b,d),(-a+b,d),(-a,d-b),(-a,-d+b)]
            row=[self.v(c+u*px+v*py+z*h,dye,level) for px,py in corners]
            if last:self.rows(last,row)
            else:self.faces.append(row[::-1])
            last=row
        self.faces.append(last)

    def plume(self,centre,direction,reach,spread,dye,arch,normal=z):
        # Pointed glass leaves, each one fluted, gilded down one ridge.
        v=direction.normalized()
        u=normal.cross(v).normalized()
        last=None
        ridge=[]
        for j in range(7):
            f=j/6
            w=spread*(.024+sin(pi*f)**.78)
            p=centre+v*reach*f+normal*arch*(f**1.73)
            ridge.append(p+normal*w*.50)
            edge=[self.v(p-u*w,dye,.79),self.v(ridge[-1],dye,1.12),self.v(p+u*w,dye,.87)]
            if last:self.rows(last,edge,False)
            last=edge
        self.wire(ridge,.0038,LIGHT,4)

    def save(self, pivot=o):
        mesh=bpy.data.meshes.new(self.name)
        mesh.from_pydata([V(p)-pivot for p in self.pos],[],self.faces)
        mesh.update()
        assert not mesh.validate(verbose=True), self.name
        attrs=mesh.color_attributes
        attr=attrs.new(name='Enamel',type='FLOAT_COLOR',domain='POINT')
        attr.data.foreach_set('color',[a for tone in self.col for a in tone])
        attrs.active_color=attr
        for f in mesh.polygons:f.use_smooth=True
        mesh.update()
        obj=bpy.data.objects.new(self.name,mesh)
        obj.location=pivot
        scn.collection.objects.link(obj)
        return obj


def tassel(m, p, length=.24, scale=1.):
    c=p-z*(length*.23)
    m.rod(p,c,.009*scale,CORD,5)
    m.turn(c,[(-.036,.026*scale),(-.011,.018*scale),(.0,.021*scale)],GOLD,8,cap=True)
    for i in range(7):
        a=tau*i/7.
        m.rod(c-z*.035,c-z*(length*(.69+.076*cos(i*5.)))+(x*cos(a)+y*sin(a))*.031*scale,
              .010*scale,TASSEL if i%3==1 else CORD,4,.004)


def base(m, zone, top):
    stain=[LAC,BRUSH,RED,INDIGO,COLD,RED][zone]
    n=[6,8,8,12,12,6][zone]
    m.turn(o,[(0,.191,DARK),(.023,.19,GOLD),(.055,.176,stain),(.105,.142,stain),(.118,.148,GOLD),
              (.148,.148,LIGHT),(.166,.124,stain),(.224,.092,stain),(.257,.105,GOLD),(.272,.103,GOLD),
              (.295,.087,stain),(top-.157,.069,stain),(top-.131,.089,GOLD),(top-.113,.086,LIGHT),
              (top-.075,.109,stain),(top-.035,.152,stain),(top-.021,.154,GOLD),(top,.127,LIGHT)],
           stain,n,rotate=pi/n,cap=True)
    for i in range(n):
        ang=tau*(i+.5)/n
        a=x*cos(ang)+y*sin(ang)
        m.rod(z*.286+a*.089,z*(top-.14)+a*.069,.005,GOLD,5,.004)
    if zone in (0,1):
        for h in (.327,top-.26):
            m.wire([z*(h+.067*i/28)+(x*cos(tau*3*i/28)+y*sin(tau*3*i/28))*(.088 if h<.4 else .077)
                    for i in range(29)],.014,ROPE,5)


def eaves(m, c, rad, n, dye):
    # Corner ridges really bend up; each roof shelters the glass below it.
    m.turn(c,[(0,rad*.67),(.033,rad*.78),(.064,rad*.34)],GOLD,n,rotate=pi/n,cap=True)
    for j in range(n):
        left=(j-.5)*tau/n
        right=left+tau/n
        u=x*cos(left)+y*sin(left)
        v=x*cos(right)+y*sin(right)
        last=None
        for k in range(5):
            f=k/4
            row=[]
            for h in range(7):
                a=h/6
                r=rad*(.105+.92*f)
                p=c+r*(u*(1-a)+v*a)+z*(.041+.153*(1-f)**1.75+.057*abs(2*a-1)**3*f*f)
                row.append(m.v(p,LIGHT if k==4 or h in (0,6) else dye,.85+.19*cos(a*6*pi)))
            if last:m.rows(last,row,False,True)
            last=row
        tip=c+u*rad*1.082+z*.111
        m.wire([c+z*.195,c+u*rad*.41+z*.099,c+u*rad*.78+z*.061,tip],.013,GOLD)
        m.turn(tip,[(-.013,.011),(.012,.024),(.043,.007)],LIGHT,6)
    m.turn(c,[(.181,.063,GOLD),(.205,.051,LIGHT),(.224,.041,EBONY),(.243,.055,GOLD),(.28,.035,LIGHT),(.324,.004,GOLD)],GOLD,9,cap=True)



def paper_lamp(m,t,zone):
    # A squared timber lantern, a brass hurricane lantern and the lacquer
    # temple lamps use the same joinery but different glass, crown and rails.
    n={0:4,1:8,5:6}[zone]
    r={0:.225,1:.178,5:.214}[zone]
    bottom={0:.984,1:.977,5:.969}[zone]
    base(m,zone,bottom)
    d=z*bottom
    body=SUN if zone!=5 else FIRE
    m.turn(d,[(0,.64*r,GOLD),(.022,.986*r,LIGHT),(.051,1.01*r,RED if zone==5 else EBONY),(.067,.98*r,GOLD),
              (.074,.89*r,body),(.228,.945*r,GLOW),(.359,.88*r,body),(.372,r,GOLD),(.401,r,EBONY),(.426,.92*r,LIGHT)],
              body,n,rotate=pi/n,cap=True)
    for i in range(n):
        f=(i+.5)*tau/n
        u=x*cos(f)+y*sin(f)
        m.rod(d+u*r+z*.043,d+u*r+z*.38,.0145,LAC if zone==0 else GOLD,5)
        if zone==0:
            a=(x*cos(f-pi/4)+y*sin(f-pi/4))*(r*.70)
            q=z.cross(a)
            p=d+a+z*.216
            m.ring(p,.069,.008,RED,q.normalized(),z,10,4)
            for j in (-1,1):
                m.rod(p+q*j*.43,p+q*j*.96,.007,GOLD,5)
                m.rod(p+z*j*.069,p+z*j*.152,.006,GOLD,5)
        if zone==1:
            v=x*cos(f+tau/n)+y*sin(f+tau/n)
            m.rod(d+u*r+z*.079,d+v*r+z*.33,.0065,DARK)
            m.rod(d+u*r+z*.33,d+v*r+z*.079,.0065,DARK)
        if zone==5:
            m.plume(d+u*.161+z*.018,u,.123,.058,RED,.16)
    if zone==1:
        for h in (.127,.268):m.ring(d+z*h,.185,.008,GOLD)
        m.turn(d,[(.405,.212,EBONY),(.427,.219,LIGHT),(.453,.15,GOLD),(.54,.076,COLD),(.551,.083,GOLD),
                  (.603,.066,EBONY),(.619,.082,LIGHT),(.659,.009,GOLD)],DARK,10,cap=True)
        m.ring(d+z*.54,.186,.014,DARK,x,z)
    else:
        eaves(m,d+z*.409,r*(1.51 if zone==5 else 1.59),n,INDIGO if zone==0 else RED)
        if zone==5:
            for s in (-1,1):tassel(t,V((s*.30,-.174,bottom+.504)),.248,.71)


def theatre(m,t):
    top=z*1.495
    # All of this lantern is suspended from the ceiling.
    m.rod(top,top+z*4.7,.012,CORD)
    m.ring(top,.057,.012,LIGHT,x,z,12)
    d=z*1.158
    t.turn(d,[(-.282,.074,GOLD),(-.253,.109,LIGHT),(-.242,.109,EBONY),(-.21,.119,RUBY,.69),
              (-.128,.201,RUBY),(-.037,.226,FIRE,.88),(.058,.226,FIRE),(.143,.203,RUBY),
              (.218,.13,RUBY,.79),(.244,.115,RED),(.273,.127,GOLD),(.298,.065,LIGHT)],
           RUBY,18,rotate=pi/18,cap=True)
    for i in range(12):
        a=i*tau/12
        u=x*cos(a)+y*sin(a)
        t.wire([d+u*r+z*h for h,r in [(-.248,.121),(-.13,.211),(-.038,.239),(.068,.238),(.15,.212),(.221,.142),(.249,.128)]],.007,LAC,4)
    for i in (-1.,1.):
        t.ring(d+z*(i*.15),.192,.007,LIGHT)
        t.ring(d+z*(i*.194),.159,.009,GOLD)
    for s in range(6):
        a=s*tau/6
        u=x*cos(a)+y*sin(a)
        t.plume(d+u*.095-z*.26,u,.121,.052,GOLD,.133)
    tassel(t,d-z*.276,.397,1.22)
    for side in (-1,1):tassel(t,d-z*.199+x*side*.148,.293,.75)


def measure(m,t):
    base(m,3,.924)
    c=z*1.188
    m.ring(c,.282,.033,DARK,x,z,24,6)
    m.ring(c-y*.025,.286,.009,LIGHT,x,z,22)
    for i in range(12):
        a=i*tau/12
        u=x*cos(a)+z*sin(a)
        m.rod(c+u*.252-y*.026,c+u*.304-y*.026,.007,LIGHT)
        if i%3==0:m.rod(c+u*.283-y*.051,c+u*.283+y*.049,.027,BRINE,8,.023,True)
    m.rod(c-z*.323,c+z*.38,.01,GOLD)
    m.turn(c,[(.31,.025),(.352,.051),(.44,.002)],LIGHT,8,cap=True)
    t.ring(c,.234,.014,GOLD,x,(z*.57+y*.82).normalized(),28)
    t.ring(c,.187,.013,LIGHT,(x*.871+y*.49).normalized(),z,22)
    for i in range(2):
        t.turn(c+x*(.23*(-1)**i),[(-.031,.007),(-.008,.038),(.025,.027),(.038,.005)],BLUE,7,cap=True)
    t.turn(c,[(-.158,.013,BRINE),(-.092,.109,BLUE),(.012,.132,AQUA),(.077,.10,BLUE),(.177,.005,BRINE)],BLUE,9,cap=True)


def bone(m,t):
    base(m,4,.931)
    c=z*.928
    for i in range(7):
        a=tau*i/7
        u=x*cos(a)+y*sin(a)
        m.plume(c+u*.044,u,.226,.085,PEARL,.207+.085*(i%2))
        p=c+u*.26+z*(.207+.085*(i%2))
        m.turn(p,[(-.012,.004),(0,.018),(.031,.004)],BLUE,7,cap=True)
    for side in (1.,-1.):
        m.wire([c+x*side*.077,c+x*side*.24+z*.12,c+x*side*.268+z*.191,c+x*side*.231+z*.312,c+x*side*.142+z*.355],.013,GOLD)
    m.turn(c,[(.063,.078),(.112,.139),(.172,.162),(.211,.123)],INDIGO,10,cap=True)
    t.turn(c,[(.107,.008,COLD),(.169,.089,BRINE),(.26,.154,BLUE),(.331,.141,AQUA),
              (.393,.092,BLUE),(.493,.064,BRINE),(.573,.004,AQUA)],BLUE,10,cap=True)
    for i in range(6):
        u=x*cos(i*pi/3)+y*sin(i*pi/3)
        t.wire([c+z*.179+u*.116,c+u*.158+z*.287,c+u*.125+z*.373,c+u*.064+z*.465],.007,LIGHT)


def porcelain(m,c,r):
    m.turn(c,[(0,.46*r,INDIGO),(.022,.47*r,PEARL),(.049,r*.72,PEARL),(.12,r*.944,PEARL),(.15,r,INDIGO),
              (.167,.99*r,PEARL),(.168,.925*r,INDIGO),(.14,.879*r,PEARL),(.067,.582*r,PEARL),(.04,.01,INDIGO)],PEARL,14,cap=True)
    for k in range(8):
        a=k*pi/4
        u=x*cos(a)+y*sin(a)
        w=z.cross(u)
        m.wire([c+u*.142+z*.079+w*.039,c+u*.154+z*.109,c+u*.143+z*.079-w*.039],.005,INDIGO)


def bound_letters(m,c):
    for i in range(5):
        m.box(c+z*(i*.025+.012),.48,.277,.024,PEARL if i%3 else ROPE,b=.004,angle=.06*sin(i*1.41))
    m.box(c+z*.057,.027,.298,.155,CORD,b=.004)
    m.box(c+z*.057,.51,.023,.165,CORD,b=.004)
    for side in (-1,1):
        m.ring(c+x*.047*side+z*.153,.048,.011,TASSEL,n=10)
    m.turn(c,[(.127,.028),(.153,.037),(.176,.025)],CORD,7,cap=True)
    m.wire([c+z*.161,c+z*.141-x*.064-y*.054,c+z*.118-x*.134-y*.17,c-x*.16-y*.215+z*.019,c-x*.227-y*.312+z*.007],.009,TASSEL)


def candle(m,t):
    # A separate family altogether. The vault uses a table and a ritual wick.
    m.turn(o,[(.0,.226,LAC),(.037,.22,DARK),(.06,.201,LIGHT),(.092,.14,EBONY),(.151,.095,COLD),
              (.173,.122,GOLD),(.188,.122,LIGHT),(.21,.078,EBONY),(.475,.055,DARK),(.492,.114,GOLD),
              (.515,.128,LIGHT),(.547,.075,INDIGO),(.58,.086,DARK),(.643,.248,COLD),(.697,.295,GOLD),
              (.725,.293,LIGHT),(.738,.259,DARK),(.673,.193,EBONY),(.668,.086,FIRE)],GOLD,16,cap=True)
    m.ring(z*.672,.284,.008,LIGHT)
    for j in range(10):
        u=x*cos(j*tau/10)+y*sin(j*tau/10)
        m.plume(z*.571+u*.065,u,.25,.075,GOLD,.137)
    m.rod(z*.681,z*.784,.018,EBONY)
    t.turn(o,[(.743,.012,RUBY),(.78,.054,SUN),(.841,.043,FLAME),(.95,.002,FIRE)],FLAME,9,cap=True)
    porcelain(m,x*.44-y*.012,.181)
    m.box(o+z*.011,.65,.49,.017,DARK)


def inkstand(m,t):
    m.turn(o,[(0,.203,DARK),(.048,.218,GOLD),(.082,.22,LIGHT),(.102,.177,INDIGO),(.173,.169,COLD),
              (.422,.182,LAC),(.442,.198,LIGHT),(.47,.192,GOLD),(.474,.138,EBONY),(.38,.13,LAC)],COLD,12,cap=True)
    for j in range(8):
        u=x*cos(j*tau/8)+y*sin(j*tau/8)
        m.ring(u*.177+z*.312,.054,.008,LIGHT,z.cross(u),z,8)
    for n,(a,b,h) in enumerate([(-.28,-.026,1.14),(.17,.05,1.30),(-.086,.104,1.029)]):
        top=V((a,b,h))
        shaft=(top-z*.144).normalized()
        m.rod(z*.176,top,.026 if n!=1 else .035,BRUSH if n else RED)
        m.rod(top,top+shaft*.075,.031,GOLD,7,.028)
        m.rod(top+shaft*.082,top+shaft*.242,.04,EBONY,7,.003)
    m.turn(o-x*.411,[(0,.112,RED),(.053,.12,GOLD),(.087,.123,RED),(.109,.117,RUBY)],RED,12,cap=True)
    t.ring(V((.0,-.183,.31)),.118,.015,GOLD,x,z)
    tassel(t,V((0,-.20,.205)),.178,.65)



def sculpt(i):
    m=Piece('Stand')
    t=Piece('Pendant')
    pivot=z*1.18
    if i in (0,1,5):
        paper_lamp(m,t,i)
        pivot=z*1.475
    if i==2:
        theatre(m,t)
        pivot=z*1.473
    if i==3:measure(m,t)
    if i==4:bone(m,t)
    if i==6:
        candle(m,t)
        pivot=z*.74
    if i==7:
        inkstand(m,t)
        pivot=z*.443
    if i==8:bound_letters(m,o)
    objects=[m.save()]
    if t.faces:objects.append(t.save(pivot))
    return objects


def export():
    scene_names=['locust','topsail','peony','orrery','nautilus','vermillion','wick','inkstone','receipts']
    for i,key in enumerate(scene_names):
        scene=sculpt(i)
        bpy.ops.object.select_all(action='DESELECT')
        for model in scene:
            model.select_set(True)
            model.name=key+('_hand' if 'Pendant' in model.name else '_stand')
        bpy.context.view_layer.objects.active=scene[0]
        dest=DRAFT / (key+'.glb')
        bpy.ops.export_scene.gltf(filepath=str(dest),export_format='GLB',use_selection=True,export_animations=False,
                                 export_materials='NONE',export_vertex_color='ACTIVE',export_all_vertex_colors=False,
                                 export_active_vertex_color_when_no_material=True,export_normals=True,
                                 export_texcoords=False,export_yup=True,export_extras=False,export_tangents=False)
        print(key, dest.stat().st_size,'bytes',sum(len(obj.data.vertices) for obj in scene),'vertices')
        for obj in scene:obj.location.x+=(i-4)*1.36
    bpy.ops.wm.save_as_mainfile(filepath=str(DRAFT / 'Lanterns.blend'))


if __name__=='__main__':
    export()
