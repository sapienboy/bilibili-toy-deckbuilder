extends RefCounted
## 翼膜、鲸腹、锦缎都连在关节上。给各根骨骼指定抓点，共享边的两个面
## 以相同的重心坐标受力，拍翼与垂首时不会把相邻的羽毛或衣褶撕开。
var pins=PackedVector2Array()
var bones=PackedInt32Array()
var mesh=[]
var vertices=PackedVector2Array()
var frame_faces=PackedInt32Array()
var relax=[]
var at_rest=PackedVector2Array()

func bind(profile:Array,source:Array,rigid_pearl:bool=false):
	pins.clear()
	bones.clear()
	mesh.clear()
	for j in profile.size():
		var row=profile[j][8]
		for i in range(0,row.size(),2):
			pins.append(Vector2(row[i],row[i+1]))
			bones.append(j)
	vertices.resize(pins.size())
	var tris=Geometry2D.triangulate_delaunay(pins)
	frame_faces=tris
	relax.clear()
	at_rest.clear()
	for i in range(0,tris.size(),3):
		var a=pins[tris[i]]
		var b=pins[tris[i+1]]
		var c=pins[tris[i+2]]
		var mid=(a+b+c)/3.
		var axis=Transform2D(b-a,c-a,a).affine_inverse()
		relax.append([a-mid,b-mid,c-mid,axis])
	for part in source:
		var indexes=PackedInt32Array()
		var uv=PackedVector2Array()
		var weights=[]
		# 龙珠和逆鳞只借用掌心的位移，不能随鳍翼拉长或被拍成椭圆。
		var box=Rect2(part[0][0],Vector2.ZERO)
		for pt in part[0]:box=box.expand(pt)
		var rigid=rigid_pearl and box.size.x<100.
		var center=box.get_center()
		for i in range(0,tris.size(),3):
			var ia=tris[i]
			var ib=tris[i+1]
			var ic=tris[i+2]
			var a=pins[ia]
			var b=pins[ib]
			var c=pins[ic]
			var local=Transform2D(b-a,c-a,a).affine_inverse()
			if rigid:
				var xy=local*center
				if xy.x<-.00001 or xy.y<-.00001 or xy.x+xy.y>1.00001:continue
				indexes=Geometry2D.triangulate_polygon(part[0])
				for pt in part[0]:
					uv.append(part[1]*pt)
					weights.append([ia,ib,ic,1.-xy.x-xy.y,xy.x,xy.y,pt-center])
				break
			var tri=PackedVector2Array([a,b,c])
			for face in Geometry2D.intersect_polygons(part[0],tri):
				if face.size()<3:continue
				var order=Geometry2D.triangulate_polygon(face)
				if order.is_empty():continue
				for ix in order:indexes.append(weights.size()+ix)
				for pos in face:
					var xy=local*pos
					uv.append(part[1]*pos)
					weights.append([ia,ib,ic,1.-xy.x-xy.y,xy.x,xy.y])
		if not indexes.is_empty():mesh.append([weights,indexes,uv,part[2],part[3]])

# 以邻接三角形限制骨节的最大剪切。关节可以转，帆骨和鳞片不能反折。
# 倒地停稳后复用局部姿态，不让镜头视差造成二次形变。
func _pose(frame:Dictionary):
	var root=frame.rig_home
	var still=frame.get("still",false)
	if still and not at_rest.is_empty():
		vertices=root*at_rest
		return
	var local=root.affine_inverse()
	for i in pins.size():vertices[i]=local*(frame.mounts[bones[i]]*pins[i])
	var aim=vertices.duplicate()
	var delta=Vector2.ZERO
	for i in pins.size():delta+=aim[i]-pins[i]
	delta/=pins.size()
	for i in pins.size():vertices[i]=pins[i]+delta
	var tally=PackedFloat32Array()
	tally.resize(pins.size())
	var moved=PackedVector2Array()
	for step in 13:
		moved=aim.duplicate()
		tally.fill(1.)
		for j in relax.size():
			var at=j*3
			var a=vertices[frame_faces[at]]
			var b=vertices[frame_faces[at+1]]
			var c=vertices[frame_faces[at+2]]
			var center=(a+b+c)/3.
			var bone=relax[j]
			var deformation=Transform2D(b-a,c-a,a)*bone[3]
			var angle=clampf(atan2(deformation.x.y-deformation.y.x,deformation.x.x+deformation.y.y),-.48,.47)
			var rotation=Transform2D(angle,Vector2.ZERO)
			var twist=clampf(rotation.x.dot(deformation.y),-.07,.07)
			var scale_x=clampf(rotation.x.dot(deformation.x),.92,1.05)
			var scale_y=clampf(rotation.y.dot(deformation.y),.84,1.04)
			var skeleton=Transform2D(rotation.x*scale_x+rotation.y*twist,rotation.y*scale_y+rotation.x*twist,center)
			var weight=6.
			for k in 3:
				var index=frame_faces[at+k]
				tally[index]+=weight
				moved[index]+=weight*(skeleton*bone[k])
		for i in pins.size():vertices[i]=moved[i]/tally[i]
	if still:at_rest=vertices.duplicate()
	vertices=root*vertices

func paint(brush,frame:Dictionary):
	_pose(frame)
	for pane in mesh:
		var points=PackedVector2Array()
		points.resize(pane[0].size())
		for i in pane[0].size():
			var w=pane[0][i]
			points[i]=vertices[w[0]]*w[3]+vertices[w[1]]*w[4]+vertices[w[2]]*w[5]
			if w.size()==7:points[i]+=w[6]*(frame.box.size.x/300.)
		if brush.has_method("posed_mesh"):
			brush.posed_mesh(points,pane[1],pane[2],pane[3],pane[4])
		else:
			RenderingServer.canvas_item_add_triangle_array(brush.get_canvas_item(),pane[1],points,PackedColorArray([pane[4]]),pane[2],PackedInt32Array(),PackedFloat32Array(),pane[3].get_rid())
