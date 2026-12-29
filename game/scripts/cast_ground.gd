extends RefCounted
## The painter below accepts the same atlas contours as actor_light. A foot
## and its reflection meet on the support line. Nothing reads back the GPU.
const Plates=preload("res://scripts/boss_plates.gd")
const Rig=preload("res://scripts/combat_pose.gd")
# (x, sole y, half-width) on the original 300-square proof. The floor can
# meet several points of a shell or a hem, rather than a pair of human feet.
const SOLES={
	112:[[87,293,57],[202,293,57]],
	0:[[84,273,25],[195,277,12],[260,274,7]],
	2:[[24,274,10],[78,274,9],[140,279,10],[210,276,9]],
	5:[[139,289,36],[207,291,34]],7:[[155,280,64]],
	8:[[67,271,26],[147,272,31]],9:[[72,269,26],[259,270,21]],
	11:[[26,282,9],[139,285,36],[239,278,9]],
	14:[[56,288,45],[247,285,31]],
	17:[[32,282,8],[119,286,12],[202,289,9],[253,283,7]],
	18:[[65,276,27],[193,279,20]],22:[[211,269,29]],
	23:[[57,285,20],[212,288,10],[269,279,7]],28:[[70,273,18]],
	30:[[33,270,11],[143,270,28],[231,265,9],[276,264,8]],
	31:[[23,266,11],[190,270,12]],32:[[62,263,30],[217,265,28]],
	33:[[82,279,22],[229,272,15]],35:[[103,276,27],[207,282,30]],
	38:[[37,283,24],[266,283,16]],
	41:[[68,263,16],[154,268,9],[202,264,9],[247,259,16]],
	45:[[113,275,17],[162,273,22]],46:[[19,263,17],[128,255,10],[215,256,19]],
	100:[[149,280,39],[255,275,9]],101:[[83,276,14],[119,285,10],[247,280,7]],
	107:[[59,274,31],[196,274,25]]
}
const SECOND={11:[[53,272,9],[106,278,40],[257,271,9]],14:[[91,286,37],[248,284,24]]}
const RIPPLES=[[.004,.041,.51],[.046,.091,.41],[.100,.143,.28],[.164,.194,.14]]

var canvas
var joint:Transform2D
var anchor:Vector2
var slope:float
var width:float
var lateral:float
var wet:float
var weight:float
var shadow_length=.11

func _tex(key:String):
	return canvas._tex(key)

func base_enemy_art(r:Rect2,id:int,tint:Color=Color.WHITE):
	canvas.base_enemy_art(r,id,tint,self)

func _level(x:float)->float:
	return anchor.y+(x-anchor.x)*slope

func paint(p,brush,r:Rect2,ground:float,frame:Dictionary,id:int,region:int,hero:bool,light:Dictionary):
	joint=frame.get("root",Transform2D.IDENTITY)
	width=r.size.x
	var phase=int(frame.get("phase",1))
	var flying=id==2 if hero else Rig.free_flight(id)
	var feet=[]
	if hero:
		for mark in [Rig.BOOT[id],Rig.HIND[id]]:
			feet.append([mark.x,mark.y,22 if id==1 else 15])
	else:
		feet=SECOND[id] if phase>1 and SECOND.has(id) else SOLES.get(id,[])
	var center=Vector2(r.get_center().x,ground)
	if frame.has("resting"):
		var u=frame.resting
		var mass=frame.mass_center
		brush._shadow(p,mass,Vector2(width*(.49+.08*u),width*(.068+.038*u)),Color("14101c"),.35+.18*u)
		brush._shadow(p,mass,Vector2(width*.39,width*.042),Color("0a0815"),.35+.28*u)
		brush._shadow(p,frame.impact_on_deck,Vector2(width*.16,width*.019),Color("060614"),.60*u)
		return
	var hd=p.get("hd")
	var sky=light
	wet=0.
	if hd!=null and not hd.lit.is_empty():
		sky=hd.lit
		wet=smoothstep(.5,.64,float(hd.ZONES[region][7]))
	var source=sky.get("source",Vector2(.5,.4))
	var glow=sky.get("glow",brush.LANTERNS[region])
	var skimming=[1.53,1.06,.84,1.25,1.38,1.17][region]
	lateral=clampf((center.x/p.w-source.x)*skimming,-.51,.51)
	shadow_length=.102 if ground>532. else .173
	if hd!=null:
		var flash=hd.impact_point
		lateral=lerpf(lateral,clampf((center.x/p.w-flash.x)*1.57,-.48,.48),minf(1.,flash.z*.49))
	var softness=1. if flying else 0.
	var lift=0.
	var support=[]
	var lowest=-INF
	for pad in feet:
		var at=joint*(r.position+r.size*Vector2(pad[0],pad[1])/300.)
		support.append(at)
		lowest=maxf(lowest,at.y)
	if not feet.is_empty() and not flying:
		# A leap raises the sprite, not the deck. Undo only the vertical
		# travel for the sole and let the horizontal lunge carry its shadow.
		var beat=frame.get("beat",Vector4.ZERO)
		var travel=Rig.player_travel(id,beat,p.portrait) if hero else Rig.enemy_travel(id,beat,p.portrait)
		lift=maxf(0.,-travel.y)
		softness=maxf(smoothstep(.018,.135,(ground-lowest)/width),smoothstep(.004,.067,lift/width))
	var opacity=frame.get("exit_alpha",1.)
	weight=(1.-softness)*opacity
	wet*=opacity
	var bias=Vector2(lateral*width*.39,width*.019)
	# Diffuse skylight beneath the mass, with a longer penumbra away from
	# the stage's key. Airborne actors never get a hard sole or a reflection.
	brush._shadow(p,center-Vector2(0,width*.034),Vector2(width*.49,width*.079),glow,.055*opacity)
	brush._shadow(p,center+bias,Vector2(.51,.054+.016*softness)*width,Color("#161224"),(.34-.1*softness)*opacity)
	brush._shadow(p,center+bias*.38,Vector2(.36,.033+.013*softness)*width,Color("#080c19"),(.39-.19*softness)*opacity)
	if weight<=.015 or feet.is_empty():return
	anchor=Vector2(center.x,minf(ground,lowest+lift+width*.004))
	slope=0.
	if hero:
		var delta=support[1]-support[0]
		slope=clampf(delta.y/delta.x,-.09,.09)
		anchor=support[1]+Vector2(0,lift)
	canvas=p
	if hero:
		var tex=_tex("heroes")
		if tex:
			var cell=tex.get_size()*.5
			var source_rect=Rect2(Vector2(id%2,id/2)*cell,cell).grow(-1)
			var fit=r.size/source_rect.size
			var dims=source_rect.size*minf(fit.x,fit.y)
			draw_texture_rect_region(tex,Rect2(r.get_center()-dims*.5,dims),source_rect)
	elif phase<2 or not Plates.available(id,phase) or not Plates.paint(self,r,id,phase):
		p.enemy_art(r,id,self)
	canvas=null
	for i in support.size():
		var point=support[i]
		var half=maxf(4.,width*feet[i][2]/300.)
		var y=clampf(point.y+lift,ground-width*.058,ground+width*.022)
		var sole=Vector2(point.x,y)
		brush._shadow(p,sole+Vector2(lateral*half*.27,1),Vector2(half*1.74,width*.023),Color("#140d1d"),.57*weight)
		brush._shadow(p,sole,Vector2(half*1.11,maxf(1.9,width*.011)),Color("#060914"),.89*weight)

func draw_texture_rect_region(tex:Texture2D,r:Rect2,area:Rect2,tint:Color=Color.WHITE,_transpose:bool=false,_clip:bool=true):
	var a=r.position
	var b=r.end
	var u=area.position/tex.get_size()
	var v=area.end/tex.get_size()
	draw_polygon(PackedVector2Array([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)]),
		PackedColorArray([tint]),PackedVector2Array([u,Vector2(v.x,u.y),v,Vector2(u.x,v.y)]),tex)

func draw_polygon(points:PackedVector2Array,_colours:PackedColorArray,uv:PackedVector2Array,tex:Texture2D):
	if not tex or points.size()!=uv.size():return
	var cast=PackedVector2Array()
	var wash=PackedColorArray()
	var hull=PackedVector4Array()
	for j in points.size():
		var q=joint*points[j]
		var height=_level(q.x)-q.y
		cast.append(Vector2(q.x+lateral*height,_level(q.x)+height*shadow_length))
		wash.append(Color(.032,.028,.082,weight*clampf(.52-height/width*.28,.19,.52)))
		if wet>0.:hull.append(Vector4(q.x,height,uv[j].x,uv[j].y))
	canvas.draw_polygon(cast,wash,uv,tex)
	if wet<=0.:return
	# Read only the bottom fifth of the real contour in broken strips. This
	# preserves the atlas gutters and leaves dry grain between the highlights.
	var t=canvas.t if canvas._motion else 0.
	for band in RIPPLES:
		var near=_span(hull,width*band[0])
		var far=_span(hull,width*band[1])
		if near.size()!=2 or far.size()!=2:continue
		var offset=width*band[0]*.1*sin(t*1.8+band[1]*67.+anchor.x*.02)
		var corners=PackedVector2Array()
		var sample=PackedVector2Array()
		for q in [near[0],near[1],far[1],far[0]]:
			corners.append(Vector2(q.x+offset,_level(q.x)+q.y*.43))
			sample.append(Vector2(q.z,q.w))
		var tint=Color(1.13,1.06,1.02,wet*weight*band[2])
		canvas.draw_polygon(corners,PackedColorArray([tint]),sample,tex)

func _span(hull:PackedVector4Array,height:float)->PackedVector4Array:
	var found=PackedVector4Array()
	var prev=hull[hull.size()-1]
	for edge in hull:
		if (prev.y<height)!=(edge.y<height):
			found.append(prev.lerp(edge,(height-prev.y)/(edge.y-prev.y)))
		prev=edge
	if found.size()==2 and found[0].x>found[1].x:found.reverse()
	return found
