class_name HudIcons
extends RefCounted
## The small pictures on the screen: drawn here as lines and shapes, made into textures when they are first needed.

const SIZE := 48
const INK := "#f2efe6"
const SHAPES := {
	# Somebody bent over, hands on the knees, out of breath.
	"breath": "<circle cx='33' cy='13' r='5.2' fill='INK'/><path d='M29 20 Q20 18 15 24 L15 34 L13 43 M15 33 L22 36 L21 43 M28 21 L27 30 L21 34' fill='none' stroke='INK' stroke-width='4.6' stroke-linecap='round' stroke-linejoin='round'/><path d='M40 16 q3 1 4 4 M39 21 q2 1 3 3' fill='none' stroke='INK' stroke-width='2.2' stroke-linecap='round'/>",
	"load": "<path d='M15 18 Q15 10 24 10 Q33 10 33 18' fill='none' stroke='INK' stroke-width='3.4'/><path d='M11 22 Q11 16 17 16 H31 Q37 16 37 22 V38 Q37 41 34 41 H14 Q11 41 11 38 Z' fill='INK'/><rect x='16' y='28' width='16' height='9' rx='2' fill='none' stroke='#26241f' stroke-width='2.4'/><path d='M16 21.5 H32' stroke='#26241f' stroke-width='2.4'/>",
	# An arm that is bent to show its muscle, and what throbs in it.
	"strain": "<path d='M31 8 L25 11 L26 19 Q20 18 15 24 Q9 31 8 40 Q22 45 33 38 Q41 32 39 23 Q36 17 32 19 Z' fill='INK' stroke='INK' stroke-width='2.5' stroke-linejoin='round'/><path d='M18 32 Q23 24 31 28' fill='none' stroke='#5b120e' stroke-width='2.8' stroke-linecap='round'/><path d='M12 17 L8 13 M18 13 L16 7 M9 24 L4 22' fill='none' stroke='INK' stroke-width='2.8' stroke-linecap='round'/>",
	"pain": "<path d='M27 5 L13 26 H22 L18 43 L35 20 H25.5 Z' fill='INK'/>",
	"blood": "<path d='M24 6 C30 16 36 22 36 30 A12 12 0 0 1 12 30 C12 22 18 16 24 6 Z' fill='INK'/><path d='M18 30 A6.5 6.5 0 0 0 23 36.5' fill='none' stroke='#7a1410' stroke-width='2.6' stroke-linecap='round'/>",
	"hurt": "<path d='M24 41 C8 30 7 22 7 18 A8.6 8.6 0 0 1 24 14 A8.6 8.6 0 0 1 41 18 C41 22 40 30 24 41 Z' fill='INK'/><path d='M25 13 L20 21 L28 25 L22 33' fill='none' stroke='#5b120e' stroke-width='3' stroke-linejoin='round'/>",
	"heart": "<path d='M24 41 C8 30 7 22 7 18 A8.6 8.6 0 0 1 24 14 A8.6 8.6 0 0 1 41 18 C41 22 40 30 24 41 Z' fill='INK'/>",
	"lungs": "<path d='M24 7 V22 M24 20 L18 25 M24 20 L30 25' fill='none' stroke='INK' stroke-width='3.4' stroke-linecap='round'/><path d='M20 17 C12 17 7 28 7 37 C7 42 12 42 16 40 C20 38 20.5 35 20.5 30 Z M28 17 C36 17 41 28 41 37 C41 42 36 42 32 40 C28 38 27.5 35 27.5 30 Z' fill='INK'/>",
	# A germ.
	"germs": "<g stroke='INK' stroke-width='3.4' stroke-linecap='round'><path d='M24 24 L24 5 M24 24 L24 43 M24 24 L5 24 M24 24 L43 24 M24 24 L11 11 M24 24 L37 37 M24 24 L37 11 M24 24 L11 37'/></g><circle cx='24' cy='24' r='12.5' fill='INK'/><circle cx='20' cy='21' r='3' fill='#2f3a16'/><circle cx='28.5' cy='23' r='2.2' fill='#2f3a16'/><circle cx='23' cy='29.5' r='2.4' fill='#2f3a16'/>",
	# A fork and a knife.
	"hunger": "<path d='M11 6 V15 Q11 21 16 21 Q21 21 21 15 V6 M16 6 V41' fill='none' stroke='INK' stroke-width='3.8' stroke-linecap='round' stroke-linejoin='round'/><path d='M33 42 V6 Q26 11 26 25 H33' fill='INK' stroke='INK' stroke-width='3.8' stroke-linecap='round' stroke-linejoin='round'/>",
	# Eyes half shut and a flat mouth; and a face with a tear.
	"bored": "<circle cx='24' cy='24' r='17' fill='INK'/><path d='M12.5 19 H21 M27 19 H35.5' stroke='#2b2a24' stroke-width='3' stroke-linecap='round'/><path d='M14.5 20 a3 3.4 0 0 0 5 0 Z M29 20 a3 3.4 0 0 0 5 0 Z' fill='#2b2a24' stroke='#2b2a24' stroke-width='1.5'/><path d='M17 32 H31' stroke='#2b2a24' stroke-width='3' stroke-linecap='round'/>",
	"sad": "<circle cx='24' cy='24' r='17' fill='INK'/><path d='M13.5 18.5 L20 15.5 M34.5 18.5 L28 15.5' stroke='#1f2b3a' stroke-width='2.8' stroke-linecap='round'/><circle cx='18' cy='22' r='2.5' fill='#1f2b3a'/><circle cx='30' cy='22' r='2.5' fill='#1f2b3a'/><path d='M16.5 35 Q24 27.5 31.5 35' fill='none' stroke='#1f2b3a' stroke-width='3' stroke-linecap='round'/><path d='M32.5 26 C34.5 29 35.6 30.4 35.6 32.2 A3 3 0 0 1 29.6 32.2 C29.6 30.4 30.8 29 32.5 26 Z' fill='#4f8fd0'/>",
	"sick": "<circle cx='24' cy='24' r='17' fill='INK'/><path d='M14 19 L20 21 M34 19 L28 21' stroke='#26341a' stroke-width='3' stroke-linecap='round'/><path d='M14 32 Q17 28 20.5 31 T27 31 T34 31' fill='none' stroke='#26341a' stroke-width='3' stroke-linecap='round'/>",
}

static var _made := {}


static func get_icon(which: String) -> Texture2D:
	if not _made.has(which):
		var picture := Image.new()
		var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='48' height='48' viewBox='0 0 48 48'>%s</svg>" % String(SHAPES[which]).replace("INK", INK)
		picture.load_svg_from_string(svg, SIZE * 2.0 / 48.0)
		_made[which] = ImageTexture.create_from_image(picture)
	return _made[which]
