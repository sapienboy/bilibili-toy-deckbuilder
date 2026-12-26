extends RefCounted
## All coordinates are in the same 300-unit pose as the battle sockets.
## Only the broken material is inked. Varying nib widths expose the edge
## of torn cloth, cast brass and bone separately from the deep fissures.

static func cut(coords:Array)->PackedVector2Array:
	var poly=PackedVector2Array()
	for i in range(0,coords.size(),2):poly.append(Vector2(coords[i],coords[i+1]))
	return poly

static func path(d:String,ink:String,width:float=0.,opacity:float=1.)->String:
	if width>0.:
		return '<path d="%s" fill="none" stroke="%s" stroke-width="%s" opacity="%s"/>'%[d,ink,width,opacity]
	return '<path d="%s" fill="%s" opacity="%s"/>'%[d,ink,opacity]

static func seam(coords:Array,dark:String="#2f181d",middle:String="#95593a",light:String="#efca8c",width:float=1.)->String:
	var d="M"
	for i in range(0,coords.size(),2):d+="%s %s "%[coords[i],coords[i+1]]
	var result=path(d,dark,1.76*width,.71)+path(d,middle,.88*width,.89)
	var points=cut(coords)
	# A change of plane catches light only on the upward-facing lip.
	for j in points.size()-1:
		var a=points[j]
		var b=points[j+1]
		var n=a.direction_to(b).orthogonal()
		var tip=a.lerp(b,.56)-n*width*(.56+j%3*.34)
		result+=path("M%s %sL%s %s %s %sZ"%[a.x,a.y,tip.x,tip.y,b.x,b.y],middle,0.,.74)
		if j%4!=2:
			var start=a.lerp(b,.09)-Vector2(0,.35*width)
			var end=a.lerp(b,.57+.13*(j%3))-Vector2(0,.35*width)
			var mid=start.lerp(end,.31)+n*width*.52
			result+=path("M%s %sL%s %s %s %sZ"%[start.x,start.y,mid.x,mid.y,end.x,end.y],light,0.,.81)
	return result

static func fissure(d:String,crack:String="#2b1c21",rim:String="#fed093",width:float=1.)->String:
	var bright='<g transform="translate(-.39 -.27)">'+path(d,rim,.81*width,.55)+'</g>'
	return path(d,crack,1.8*width,.15)+bright+path(d,crack,.74*width,.82)
