extends RefCounted
## Small independent pieces of hardware. Render once per used design via
## battle_fx._prop. The warm glazes and ink edges use the courier case palette.
const SURFACE="""
<defs>
 <linearGradient id="patina" x2=".03" y2="1">
  <stop stop-color="#211d2a"/><stop offset=".13" stop-color="#44706c"/>
  <stop offset=".23" stop-color="#aad1af"/><stop offset=".34" stop-color="#448787"/>
  <stop offset=".55" stop-color="#27565e"/><stop offset=".83" stop-color="#172639"/>
  <stop offset=".93" stop-color="#44747a"/><stop offset="1" stop-color="#1d2432"/>
 </linearGradient>
 <radialGradient id="globe" cx=".36" cy=".26" r=".8">
  <stop stop-color="#dafaf0"/><stop offset=".23" stop-color="#74b3a9"/>
  <stop offset=".48" stop-color="#316673"/><stop offset=".8" stop-color="#192439"/>
  <stop offset=".97" stop-color="#273746"/><stop offset="1" stop-color="#778478"/>
 </radialGradient>
 <radialGradient id="opal" cx=".39" cy=".3" r=".73">
  <stop stop-color="#fffde5"/><stop offset=".21" stop-color="#f3d9f4"/>
  <stop offset=".59" stop-color="#b78cda"/><stop offset=".77" stop-color="#72568e"/>
  <stop offset="1" stop-color="#43a9a6"/>
 </radialGradient>
</defs>
"""
const BARREL="""
<path d="M13 60Q19 46 32 45L98 49 123 46Q133 70 124 98L96 95 27 99Q4 92 13 60Z"
 fill="url(#patina)" stroke="#271d25" stroke-width="4"/>
<path d="M26 48L66 51 96 51Q73 55 62 55L43 58 69 57 43 60Q27 62 24 66Z"
 fill="#f6efbb" opacity=".62"/>
<path d="M30 55L69 53M46 87L76 86M43 89L58 89M69 93L98 91M70 59L96 59"
 stroke="#e9e2b2" opacity=".79" stroke-width="1.35"/>
<path d="M27 51L42 50 48 82 33 95 24 79Z" fill="#223546" opacity=".7"/>
<path d="M61 81Q61 70 78 65Q86 62 97 66Q92 63 85 67L91 68Q85 70 83 73Q81 68 79 76Q78 79 68 78L62 81Z"
 fill="url(#honey)" stroke="#4e3227" stroke-width="1.3"/>
<path d="M66 83Q71 80 81 81T94 75M72 85Q89 90 96 78M66 65Q76 59 89 62"
 fill="none" stroke="#e7b56b" stroke-width="1.5"/>
<circle cx="74" cy="71" r="1.7" fill="#301b28"/>
<g stroke="#422531" stroke-width="2.2" fill="url(#brass)">
 <path d="M21 43L33 42Q21 74 32 101L19 99Q5 79 21 43Z"/>
 <path d="M48 42L62 43Q49 72 60 100L46 101Q35 76 48 42Z"/>
 <path d="M99 44L108 46Q99 70 108 98H98Q88 68 99 44Z"/>
 <path d="M110 42L127 42Q137 63 132 87L126 102H109Q99 73 110 42Z"/>
</g>
<path d="M23 44Q18 57 17 69M51 45Q44 62 45 76M100 48Q96 62 97 73M111 44Q105 61 107 78"
 fill="none" stroke="#fff4c2" stroke-width="2"/>
<path d="M123 43Q112 72 124 102" stroke="#6e3625" fill="none" stroke-width="2.4"/>
<ellipse cx="128" cy="72" rx="8" ry="29" fill="url(#idle)" stroke="#f0c36e" stroke-width="2.4"/>
<ellipse cx="130" cy="73" rx="4" ry="21" fill="#481f24"/>
<path d="M130 51Q133 57 133 66M115 48L113 55M49 60L54 54" stroke="#ffefb9" stroke-width="1.7"/>
<circle cx="50" cy="72" r="4.2" fill="#602d27"/>
<circle cx="49" cy="71" r="2.8" fill="url(#honey)"/>
"""
const WAVE="""
<path d="M72 15Q46 28 50 54Q54 68 65 65Q50 41 82 28L77 27 91 20Q80 18 72 15Z"
 fill="url(#brass)" stroke="#49242a" stroke-width="2.6"/>
<path d="M54 46Q57 33 71 27" stroke="#fff0b1" stroke-width="2.5" fill="none"/>
"""
const RIVET="""
<circle cx="72" cy="17" r="6" fill="#412929"/><circle cx="71" cy="16" r="4.1" fill="url(#honey)"/>
"""
const TOOTH="""
<path d="M52 37L60 17 72 6 84 19 92 37 80 48Z" fill="url(#brass)" stroke="#34212a" stroke-width="3.2"/>
<path d="M57 33L72 10 69 30 62 39Z" fill="#ffeeae"/>
<path d="M70 24L80 35 74 47 66 36Z" fill="#812d23" stroke="#4c2b27" stroke-width="2"/>
"""
const DART="""
<path d="M14 52L32 54 59 71 32 74Z M13 91L34 90 58 74 30 71Z" fill="url(#patina)" stroke="#221e2c" stroke-width="3"/>
<path d="M8 71L79 67 94 72 76 77 5 74Z" fill="url(#brass)" stroke="#34202b" stroke-width="2"/>
<path d="M51 58L90 58 138 72 92 86 49 88 64 74Z" fill="url(#honey)" stroke="#2b1a23" stroke-width="3"/>
<path d="M54 57L88 54 138 72 92 68 73 70Z" fill="#f9edbf" stroke="#664137" stroke-width="1.8"/>
<path d="M58 59L77 69 117 71Q96 62 58 59Z" fill="#50ac95"/>
<path d="M52 88L78 72 130 72 98 82Z" fill="#235760"/>
<path d="M51 59L74 72 50 86 62 72Z" fill="#793324" stroke="#331f27" stroke-width="2"/>
<circle cx="84" cy="72" r="6" fill="#20555b" stroke="#f7c576" stroke-width="2"/>
<path d="M18 54L35 64M19 90L35 79M42 68L46 76M46 68L49 76M50 68L54 76" stroke="#fff7c8" stroke-width="2"/>
"""
const PLUME="""
<path d="M19 83Q21 63 45 57L41 65Q59 45 83 47L73 54Q114 48 141 66Q118 65 95 81L94 76Q82 89 56 91L62 84Q45 92 23 84Z"
 fill="url(#wax)" stroke="#5e2b25" stroke-width="2.5"/>
<path d="M20 82Q27 60 43 59L37 68Q56 51 78 50L66 56Q107 49 137 65L63 72Z" fill="url(#honey)"/>
<path d="M37 79L56 65 48 76 72 57 60 73 90 58 79 71 108 61 95 68Z" fill="#fff4bd"/>
<path d="M34 80L46 83 63 78 73 80 99 72 114 69 87 80 92 74 62 84 64 81 45 86Z" fill="#ffb347"/>
<path d="M4 89Q48 66 137 65" fill="none" stroke="#763224" stroke-width="4"/>
<path d="M4 87Q50 66 137 65" fill="none" stroke="#fff9dc" stroke-width="2.8"/>
"""
const LETTER="""
<path d="M13 29L132 31 131 114 12 112Z" fill="url(#honey)" stroke="#362131" stroke-width="4"/>
<path d="M17 34H129V110H17Z" fill="#ffe6b7" stroke="#9b4527" stroke-width="3" stroke-dasharray="10 5"/>
<path d="M18 104L58 68 92 70 125 107Z" fill="#e5b57c" stroke="#925632" stroke-width="2"/>
<path d="M14 33L69 83 131 32 88 33 74 37Z" fill="url(#honey)" stroke="#74342e" stroke-width="3"/>
<path d="M30 37L69 72 117 36" stroke="#fef4d0" stroke-width="3" fill="none"/>
<circle cx="69" cy="76" r="15.5" fill="url(#wax)" stroke="#56252e" stroke-width="2.5"/>
<path d="M60 80Q70 66 78 73L74 73Q76 79 62 79M62 83L72 75" stroke="#ffd88d" stroke-width="2.5" fill="none"/>
"""
const SILK="""
<path d="M102 65C68 100 53 43 10 66L23 53 11 48Q40 28 67 55T102 65Z" fill="url(#wax)" stroke="#491f26" stroke-width="2.3"/>
<path d="M101 64C74 103 36 32 14 63M26 45Q42 38 63 57" fill="none" stroke="#f4b261" stroke-width="1.8"/>
<path d="M104 70C60 96 30 49 5 114L23 103 28 119C40 81 71 124 104 70Z" fill="url(#wax)" stroke="#3f2029" stroke-width="2.4"/>
<path d="M100 75Q83 92 65 90T31 99M11 107Q27 78 52 82M38 98Q53 92 60 96" fill="none" stroke="#eec07a" stroke-width="2"/>
<path d="M70 76C72 54 88 53 99 64C102 68 103 79 94 82C84 87 73 83 70 76Z" fill="url(#brass)" stroke="#471e24" stroke-width="2"/>
<path d="M77 70Q87 61 92 71T77 72Z" fill="#632226" stroke="#3f2326" stroke-width="1.7"/>
<path d="M92 53Q105 43 129 46Q121 53 132 61L127 70 132 82Q123 88 128 99Q108 103 92 91Q83 75 92 53Z" fill="url(#brass)" stroke="#392129" stroke-width="3"/>
<path d="M99 55Q117 50 125 50Q118 56 124 65L119 74 124 80 117 94Q105 96 96 87Z" fill="url(#patina)" stroke="#753f28" stroke-width="2.2"/>
<path d="M98 74L107 69 113 54 116 69 123 75 112 77 107 91 105 77Z" fill="url(#honey)" stroke="#5c3225" stroke-width="1.5"/>
<path d="M93 52Q85 71 94 91M128 50L124 55M97 50L110 49M100 95L113 98" fill="none" stroke="#fff3c0" stroke-width="2"/>
<circle cx="112" cy="73" r="5" fill="url(#wax)" stroke="#ffe6ae" stroke-width="1.8"/>
<path d="M131 66Q150 74 131 79Z" fill="url(#iron)" stroke="#482438" stroke-width="2"/>
"""
const BEAD="""
<path d="M21 73Q21 32 60 23Q99 15 117 48L126 74Q120 114 81 123Q28 128 21 73Z" fill="url(#opal)" stroke="#352747" stroke-width="5"/>
<path d="M26 79Q28 38 59 32M40 101Q86 133 117 86M75 32Q98 31 108 52"
 fill="none" stroke="#fff5cf" stroke-width="4"/>
<path d="M33 69Q64 79 64 34Q76 51 73 62Q101 48 106 59Q80 72 85 103Q64 92 67 75Q54 84 33 69Z" fill="#eee7ff" opacity=".84"/>
<circle cx="57" cy="46" r="8" fill="#fffce6"/><circle cx="45" cy="57" r="3" fill="#fffce6"/>
"""

static func _rotate(stamp:String,count:int)->String:
	var s=""
	for n in count:
		s+='<g transform="rotate(%s 72 72)">'%(360.*n/count)+stamp+'</g>'
	return s

static func plate(key:String)->String:
	match key:
		"cannon":return SURFACE+BARREL
		"hub":
			return SURFACE+"""<circle cx="72" cy="72" r="64" fill="url(#brass)" stroke="#35202a" stroke-width="4"/>
			<circle cx="72" cy="72" r="50" fill="url(#globe)" stroke="#47302e" stroke-width="3"/>"""+_rotate(RIVET,8)+_rotate(WAVE,5)+"""
			<circle cx="72" cy="72" r="21" fill="url(#brass)" stroke="#371e2b" stroke-width="4"/>
			<circle cx="72" cy="72" r="12" fill="url(#globe)"/>"""
		"ballast":
			return SURFACE+_rotate(TOOTH,7)+"""<circle cx="72" cy="72" r="45" fill="url(#brass)" stroke="#30202b" stroke-width="4"/>
			<circle cx="72" cy="72" r="36" fill="url(#globe)" stroke="#47302e" stroke-width="2.5"/>
			<path d="M46 60Q54 42 80 43M54 93Q82 119 103 78" fill="none" stroke="#f8d18f" stroke-width="3"/>
			<path d="M49 72L63 63 72 42 82 62 96 72 81 83 72 101 62 82Z" fill="url(#brass)" stroke="#40222a" stroke-width="3"/>
			<circle cx="72" cy="72" r="10" fill="url(#wax)" stroke="#fff6d5" stroke-width="2"/>"""
		"dart":return SURFACE+DART
		"feather":return PLUME
		"letter":return LETTER
		"silk":return SURFACE+SILK
		"bead":return SURFACE+BEAD
	return ""
