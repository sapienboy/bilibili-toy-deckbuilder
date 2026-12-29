extends RefCounted
## 从原画的 UV 面裁出有前后关系的关节。只在换图或部位破损时裁一次。
## 不另存贴图，缺损、铆钉、鳞片和龙珠都沿用实战画稿。
const Plates=preload("res://scripts/boss_plates.gd")
const Joints=preload("res://scripts/keeper_joints.gd")
const FIGURES=preload("res://scripts/canvas.gd").FIGURES
const Wear=preload("res://scripts/keeper_damage.gd")
var desk
var textures={}
var _motion=false
var t=0.
var source=[]
var skin=preload("res://scripts/keeper_skin.gd").new()
var sewn=false
var pieces=[]
var profile=[]
var key=-1
var contact=[]

func _tex(name:String):return desk._tex(name)

func draw_texture_rect(tex:Texture2D,r:Rect2,_tile:bool,tint:Color=Color.WHITE):
	draw_texture_rect_region(tex,r,Rect2(Vector2.ZERO,tex.get_size()),tint)

func draw_texture_rect_region(tex:Texture2D,r:Rect2,area:Rect2,tint:Color=Color.WHITE):
	var a=r.position
	var b=r.end
	var u=area.position/tex.get_size()
	var v=area.end/tex.get_size()
	draw_polygon(PackedVector2Array([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)]),PackedColorArray([tint]),PackedVector2Array([u,Vector2(v.x,u.y),v,Vector2(u.x,v.y)]),tex)

func draw_polygon(poly:PackedVector2Array,inks:PackedColorArray,uv:PackedVector2Array,tex:Texture2D):
	if poly.size()<3:return
	for j in range(2,poly.size()):
		var world=Transform2D(poly[1]-poly[0],poly[j]-poly[0],poly[0])
		if absf(world.determinant())<.0001:continue
		var tile=Transform2D(uv[1]-uv[0],uv[j]-uv[0],uv[0])
		source.append([poly,tile*world.affine_inverse(),tex,inks[0]])
		break

func bind(p,s:Dictionary):
	var missing=Wear.mask(s)
	# 龙珠和逆鳞由画稿前后两层单独绘制，不在切除部件的 Wear.mask 里。
	var targets=s.get("targets",[])
	if s.enemy==16 and targets.size()>=3:
		for slot in [1,2]:
			if not targets[slot].alive:missing|=1<<(slot-1)
	var stamp=s.enemy*100+s.phase*10+missing
	if key==stamp:return
	key=stamp
	profile=Joints.find(s.enemy)
	contact=Joints.LAND[2112 if s.enemy==112 and s.phase==2 else s.enemy]
	# 面具的穗带和钟蟹的锤头碎后，落地的灰尘应出现在还留着的支点。
	if missing&1 and s.enemy in [11,13]:
		contact=contact.duplicate()
		contact[4]=64 if s.enemy==13 else (-102 if missing&2 else -22)
	pieces.clear()
	skin.mesh.clear()
	if profile.is_empty():return
	var frame=Rect2(0,0,300,300)
	desk=p
	textures=p.textures
	t=p.t
	var phase=int(s.phase)
	if not Plates.dragon(self,self,frame,s.enemy,phase,s,0.) and not Plates.damaged(self,self,frame,s.enemy,phase,s):
		if not Plates.paint(self,frame,s.enemy,phase):p.base_enemy_art(frame,s.enemy,Color.WHITE,self)
	desk=null
	textures={}
	sewn=Joints.sewn(s.enemy)
	if sewn:
		skin.bind(profile,source,s.enemy==16)
		source.clear()
		return
	for bone in profile:
		var cuts=[]
		var clip=PackedVector2Array()
		for i in range(0,bone[8].size(),2):clip.append(Vector2(bone[8][i],bone[8][i+1]))
		if not clip.is_empty():
			for segment in source:
				for face in Geometry2D.intersect_polygons(segment[0],clip):
					if face.size()>=3 and not Geometry2D.triangulate_polygon(face).is_empty():
						cuts.append([face,segment[1]*face,segment[2],segment[3]])
		pieces.append(cuts)
	source.clear()

# 到地前逐渐加速，悬挂的部件在躯干停住以后才摆回去。
func dress(frame:Dictionary,home:Rect2,elapsed:float):
	var box=frame.box
	var z=home.size.x/300.
	var settle=smoothstep(.045,.43,elapsed)
	var jolt=sin(PI*clampf(elapsed/.23,0.,1.))
	var landing=Vector2(home.position.x,frame.ground-287*z)
	var origin=box.position.lerp(landing,settle)
	var angles=frame.root.get_rotation()*(1.-settle)
	var base=Transform2D(angles,Vector2.ONE*z,0.,origin+Vector2(6*jolt,-2*jolt)*z)
	var land=contact
	# 飞行怪失速后胸口先落下，再收尾。俯角和落足点由翼尖、鳍、腹圈分开标定。
	var q=clampf(elapsed/.48,0.,1.)
	var dip=q*q*(1.45-.45*q)-.045*sin(PI*clampf((elapsed-.48)/.18,0.,1.))
	# 龙尾向前扫过，尾尖在腹部压下前先离地，落稳后收回。
	if frame.id in [16,110,111]:
		base.origin.y-=z*12.*sin(PI*clampf((elapsed-.19)/.29,0.,1.))
	var pitch=Basis(Vector3.RIGHT,deg_to_rad(land[1])*dip)*Basis(Vector3.BACK,deg_to_rad(land[0])*dip)
	var joint=Transform2D(Vector2(pitch.x.x,pitch.x.y),Vector2(pitch.y.x,pitch.y.y),Vector2(150,184.+land[2]*dip))
	base=base*joint*Transform2D(0.,Vector2(-150,-184))
	var joints=[]
	for bone in profile:
		var lag=bone[6]*.56
		var u=clampf((elapsed-lag)/(.48-lag*.67),0.,1.)
		var turn=u*u*(1.35-.35*u)
		var bounce=sin(PI*clampf((elapsed-.48-lag*.33)/.165,0.,1.))
		var pivot=Vector2(bone[1],bone[2])
		var weight=turn-.044*bounce
		var depth=cos(deg_to_rad(bone[9])*weight) if bone.size()>9 else 1.
		var change=Transform2D(deg_to_rad(bone[3])*weight,Vector2(1.,depth),0.,pivot+Vector2(bone[4],bone[5])*weight)*Transform2D(0.,-pivot)
		joints.append((base if bone[0]<0 else joints[bone[0]])*change)
	frame.root=Transform2D.IDENTITY
	frame.articulated=self
	frame.mounts=joints
	frame.rig_home=base
	frame.still=elapsed>=.70
	frame.body=joints[0]*Vector2(146,130)
	frame.fire=frame.body
	frame.alt=frame.body
	frame.resting=settle
	frame.mass_center=Vector2(home.get_center().x+land[3]*z*settle,frame.ground)
	frame.impact_on_deck=Vector2(home.get_center().x+land[4]*z,frame.ground)
	frame.wave=0.
	frame.air=0.

func paint(brush,frame:Dictionary):
	if sewn:
		skin.paint(brush,frame)
		return
	for i in pieces.size():
		var darkness=lerpf(1.,float(profile[i][7]),frame.resting)
		var tone=Color(darkness,darkness,darkness)
		for segment in pieces[i]:
			brush.draw_polygon(frame.mounts[i]*segment[0],PackedColorArray([segment[3]*tone]),segment[1],segment[2])
