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
	var result=path(d,dark,2.25*width)+path(d,middle,1.46*width)
	result+='<g transform="translate(0 -.39)">'+path(d,light,.58*width)+'</g>'
	var points=cut(coords)
	for j in range(0,points.size()-1,2):
		var a=points[j]
		var b=points[j+1]
		var tip=a.lerp(b,.61)-a.direction_to(b).orthogonal()*width*(1.17+j%3*.65)
		result+=path("M%s %sL%s %s %s %sZ"%[a.x,a.y,tip.x,tip.y,b.x,b.y],middle)
	return result

static func fissure(d:String,crack:String="#2b1c21",rim:String="#fed093",width:float=1.)->String:
	var bright='<g transform="translate(-.53 -.32)">'+path(d,rim,1.22*width,.78)+'</g>'
	return bright+path(d,crack,1.15*width)
