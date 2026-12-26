extends RefCounted
## Tiny independent pieces of the animated reliefs, all drawn at 120×120.
## These never contain the card picture, which belongs to Canvas.card_art.
var _images={}

func get_print(name:String)->Texture2D:
	if _images.has(name):return _images[name]
	var source=_cut(name)
	if source.is_empty():
		push_error("Unknown relief "+name)
		return null
	var sheet='<svg xmlns="http://www.w3.org/2000/svg" width="120" height="120" stroke-linecap="round" stroke-linejoin="round">'
	sheet+="""
	<defs>
	<linearGradient id="gold" x2=".2" y2="1"><stop stop-color="#ffffdf"/><stop offset=".44" stop-color="#ffd765"/><stop offset=".78" stop-color="#ec8e29"/><stop offset="1" stop-color="#bc4217"/></linearGradient>
	<linearGradient id="ice" x2=".12" y2="1"><stop stop-color="#fffaff"/><stop offset=".54" stop-color="#92fbff"/><stop offset="1" stop-color="#9862ee"/></linearGradient>
	<linearGradient id="ruby" x2=".24" y2=".87"><stop stop-color="#fff694"/><stop offset=".3" stop-color="#ff8f25"/><stop offset="1" stop-color="#a41127"/></linearGradient>
	<linearGradient id="leaf" x2=".34" y2="1"><stop stop-color="#ffffff"/><stop offset=".48" stop-color="#f0f6ff"/><stop offset="1" stop-color="#c483fa"/></linearGradient>
	</defs>
	"""
	var image=Image.new()
	if image.load_svg_from_string(sheet+source+'</svg>')!=OK:return null
	image.fix_alpha_edges()
	image.generate_mipmaps()
	var tex=ImageTexture.create_from_image(image)
	_images[name]=tex
	return tex

func _cut(name:String)->String:
	match name:
		"quill":return """
		<path d="M20 94Q4 58 26 33L34 47 39 22 61 14 59 24Q74 11 112 4L103 43 87 58 78 56 84 63 66 78 47 83 45 91Z" fill="url(#ruby)" stroke="#7c1f14" stroke-width="4"/>
		<path d="M13 114Q29 77 100 19" fill="none" stroke="#fffad4" stroke-width="6"/>
		<path d="M15 109Q46 66 94 31M37 75L32 55M52 61L84 43M29 86L43 83" fill="none" stroke="#ffcc45" stroke-width="3"/>
		"""
		"swallow":return """
		<path d="M9 85Q41 39 84 49L109 39 102 51 116 56 101 61Q86 79 48 70L13 95 35 67Z" fill="#431933" stroke="#fff2a2" stroke-width="3.8"/>
		<path d="M44 55L18 17 70 31 95 53Q75 45 44 55ZM58 68L33 96 85 66Z" fill="url(#gold)" stroke="#852821" stroke-width="3"/>
		<path d="M24 24L63 42 83 48ZM34 88L78 67 46 72Z" fill="#fffbc4"/>
		<path d="M25 67L63 53 95 57 71 65Z" fill="#ec4628"/><circle cx="96" cy="52" r="3" fill="#fff"/>
		"""
		"post":return """
		<path d="M8 28L111 18 115 94 10 105Z" fill="#ffe5a6" stroke="#6f2f23" stroke-width="5"/>
		<path d="M10 104L52 55Q59 49 76 57L114 94" fill="#fff4c8" stroke="#bf6332" stroke-width="5"/>
		<path d="M8 28L53 69Q60 75 70 67L111 18Z" fill="#fff5dd" stroke="#8e382c" stroke-width="4"/>
		<circle cx="62" cy="66" r="14" fill="#b42620" stroke="#ea8a43" stroke-width="3"/>
		<path d="M54 69Q59 61 62 63L71 60 66 70H56Z" fill="#ffea8c"/>
		"""
		"brush":return """
		<path d="M48 11Q49 3 61 3Q73 3 74 11V56H48Z" fill="url(#ruby)" stroke="#461a28" stroke-width="5"/>
		<path d="M52 10L55 38M62 13L64 39" stroke="#fff3a9" stroke-width="4"/>
		<path d="M43 39H77V52H43Z" fill="url(#gold)" stroke="#633427" stroke-width="3"/>
		<path d="M44 54Q25 88 64 116Q49 99 70 87Q91 72 75 54Z" fill="#361b28" stroke="#e5a652" stroke-width="4"/>
		<path d="M47 57Q30 85 53 92Q43 76 62 57Z" fill="#f1d6a9"/>
		<path d="M44 81Q61 96 70 77Q49 102 65 116L47 102Z" fill="#ee2516"/>
		"""
		"fin":return """
		<path d="M3 96Q42 71 42 38L23 6Q78 26 94 77L117 98Z" fill="#152c46" stroke="#79e4e9" stroke-width="4"/>
		<path d="M45 10Q80 35 82 78L68 72Q69 39 45 10Z" fill="url(#ice)"/>
		<path d="M38 22L67 38 86 72M40 95Q78 78 108 99" stroke="#edb966" stroke-width="4" fill="none"/>
		"""
		"prow":return """
		<path d="M7 83L96 80 116 49Q117 92 94 108L30 110Z" fill="#142d37" stroke="#e5ae54" stroke-width="4"/>
		<path d="M17 72L39 44 42 35 69 29 81 46 90 78 49 85Z" fill="#143141" stroke="#a67b46" stroke-width="4"/>
		<path d="M24 54L51 47 82 45M43 61L73 57M32 76L53 72M28 90Q68 105 105 77" fill="none" stroke="#ffe8a2" stroke-width="4"/>
		<path d="M53 33L52 5 31 17 52 21M71 39L81 12 89 17 81 48Z" fill="#ee8145" stroke="#482721" stroke-width="3"/>
		<path d="M35 73L94 64 114 43" stroke="#fff7b1" stroke-width="4" fill="none"/>
		"""
		"brass":return """
		<path d="M55 18Q49 6 60 5Q70 7 65 18" fill="none" stroke="#ffdf72" stroke-width="7"/>
		<circle cx="59" cy="103" r="10" fill="#eb9d36" stroke="#834219" stroke-width="4"/>
		<path d="M11 93Q35 69 29 37L45 22 74 20 91 32Q86 65 110 90Q68 108 11 93Z" fill="url(#gold)" stroke="#551f21" stroke-width="6"/>
		<path d="M33 40L87 40 90 65 29 62Z" fill="#357e70" stroke="#6b4323" stroke-width="4"/>
		<path d="M34 51L43 57 58 46 74 59 87 49M19 85Q63 100 103 83" fill="none" stroke="#fff7d2" stroke-width="5"/>
		"""
		"lantern":return """
		<path d="M33 19L44 7 74 7 85 19 105 43 106 65 90 87 29 90 13 65 15 38Z" fill="url(#ruby)" stroke="#9b3123" stroke-width="5"/>
		<path d="M25 23Q62 12 94 25M33 81Q61 93 90 81M43 17Q19 41 46 83M74 17Q99 43 75 83" fill="none" stroke="#ffd26c" stroke-width="4"/>
		<path d="M34 18H84L76 5H42ZM26 85H95L83 95H34Z" fill="#522037" stroke="#ffbd5b" stroke-width="3.6"/>
		<path d="M59 95L55 114 63 116 68 111 63 95" fill="#ffe062"/>
		<path d="M61 28Q63 49 75 51Q65 56 59 75Q57 55 44 52Q55 47 61 28Z" fill="#fffad2"/>
		"""
		"jelly":return """
		<path d="M6 79Q18 6 63 10Q106 11 116 79L91 92 83 85Q67 109 45 87Q35 101 21 85Z" fill="url(#ice)" stroke="#fff7ff" stroke-width="5" opacity=".91"/>
		<path d="M6 79Q18 54 38 67Q62 54 83 67Q107 58 116 79M63 13Q39 23 38 61M61 13Q83 27 84 62" fill="none" stroke="#aa60eb" stroke-width="4"/>
		<path d="M25 50Q31 28 54 20" fill="none" stroke="#fff" stroke-width="7"/>
		<path d="M8 76Q16 63 37 73L43 88Q63 75 83 89L91 75 114 77Q105 60 84 68Q60 57 38 69Q20 55 8 76Z" fill="#ffd7ff"/>
		"""
		"koi":return """
		<path d="M33 61Q12 36 4 36Q16 57 6 85Q24 81 33 61Z" fill="url(#gold)" stroke="#c74a28" stroke-width="4"/>
		<path d="M34 57Q55 13 97 40L116 60Q92 92 50 72L32 66Z" fill="#fff2c4" stroke="#8b3530" stroke-width="4.5"/>
		<path d="M34 56Q44 35 57 36L65 26 81 17 77 32 67 57 52 63Z" fill="url(#ruby)"/>
		<path d="M75 34Q90 33 99 42L105 51 88 63Q69 59 75 34ZM62 63Q81 55 83 90L66 81 62 88 51 80Z" fill="#e85026"/>
		<circle cx="99" cy="53" r="5" fill="#321d29"/><circle cx="100" cy="50" r="2.5" fill="#fff"/>
		<path d="M35 64Q60 70 77 62M8 48Q23 57 22 68M79 72Q96 71 101 65" stroke="#ffcf55" stroke-width="3.7" fill="none"/>
		"""
		"neko":return """
		<path d="M8 56Q2 29 12 7Q33 7 46 29L71 24 108 7Q117 29 108 53Q129 105 64 112Q1 113 8 56Z" fill="url(#gold)" stroke="#723224" stroke-width="5"/>
		<path d="M13 42L14 14 34 30ZM78 31L105 15 101 41Z" fill="#ed6781"/>
		<path d="M20 73Q25 51 61 59Q90 50 100 70Q95 97 61 103Q18 97 20 73Z" fill="#fff1ce"/>
		<path d="M22 61Q31 47 44 57M76 57Q87 49 97 58M46 80Q53 88 61 77Q69 87 77 79M53 69L65 69 60 75Z" fill="none" stroke="#602536" stroke-width="5"/>
		<path d="M44 34L48 43M59 30V42M73 34L69 43" stroke="#bd5126" stroke-width="6"/>
		<circle cx="27" cy="73" r="7" fill="#fc8491"/><circle cx="94" cy="73" r="7" fill="#fc8491"/>
		"""
		"paw":return """
		<path d="M19 82Q19 68 40 56Q57 32 78 55Q113 81 93 98Q83 104 60 98Q34 111 19 98Z" fill="#ff9968" stroke="#fff0b4" stroke-width="5"/>
		<g fill="#ff9678" stroke="#fff7cc" stroke-width="4">
		<ellipse cx="19" cy="49" rx="12" ry="14"/><ellipse cx="45" cy="29" rx="13" ry="16"/>
		<ellipse cx="76" cy="29" rx="13" ry="16"/><ellipse cx="103" cy="49" rx="11" ry="14"/>
		</g>
		"""
		"dragon":return """
		<path d="M54 29L9 6 17 21 4 22 35 45 4 50 14 63 6 78 36 81 16 98 56 88 76 107 106 85 116 56 85 53 82 36Z" fill="url(#gold)" stroke="#a33626" stroke-width="4"/>
		<path d="M73 33L28 3 38 17 11 16 52 41M44 41L10 39 34 49 12 58 43 63 41 78 62 52" fill="#fa6d23" stroke="#fff0af" stroke-width="4"/>
		<path d="M75 54L110 57 100 69 63 68 41 76 44 59Z" fill="#fff4bc"/>
		<path d="M59 43L83 50 72 56 62 51ZM67 69Q78 85 102 75L88 93 58 80Z" fill="#662239"/>
		<circle cx="72" cy="51" r="3.1" fill="#fff"/>
		<path d="M94 64Q92 41 112 50M87 73Q72 80 65 98Q54 116 36 110" fill="none" stroke="#fff1a5" stroke-width="4.2"/>
		"""
	return ""
