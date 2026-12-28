extends CanvasLayer
## Presentation only: the owning game decides what each choice does.
signal chosen(index: int)

const INK := Color("11181a")
const PAPER := Color("f3e8d4")
const BRASS := Color("eac58a")
const ASH := Color("bac9c4")
const PLATE := Color("101719ef")
const RED := Color("d47460")
const JADE := Color("85baaa")
const LINE := Color("766a50")

# An engraved pair of hanging bells, generated once on canvas invalidation.
class Frontispiece extends Control:
	func _draw() -> void:
		var mid := Vector2(size.x * 0.73, size.y * 0.48)
		var ink := Color("323c39")
		var etch := Color("8d8063")
		for radius in [210, 217, 252]:
			draw_arc(mid, radius, 0, TAU, 144, ink, 1.0, true)
		for i in 72:
			var ray := Vector2.RIGHT.rotated(TAU * i / 72.0)
			draw_line(mid + ray * 217, mid + ray * (229 if i % 6 == 0 else 221), etch, 1, true)
		for pair in [Vector2(-54,-35),Vector2(65,48)]:
			var p: Vector2 = mid + pair
			var k := 1.0 if pair.x < 0 else 0.72
			for x in [-3,3]:
				draw_line(Vector2(p.x + x, 0), p + Vector2(x,-85*k), ink, 1, true)
			draw_arc(p + Vector2(0,-74*k), 12*k, 0, TAU, 26, etch, 2, true)
			var rim := PackedVector2Array()
			var other := PackedVector2Array()
			for j in 41:
				var t := j / 40.0
				var w := 15 + 19 * sqrt(t) + 45 * pow(t,4.5)
				var y := lerpf(-62,62,t)
				rim.append(p + Vector2(-w,y) * k)
				other.append(p + Vector2(w,y) * k)
			other.reverse(); rim.append_array(other)
			draw_colored_polygon(rim, Color("504d40"))
			rim.append(rim[0]); draw_polyline(rim,etch,2,true)
			for j in 9:
				var line := PackedVector2Array()
				for m in 26:
					var t := m / 25.0
					line.append(p + Vector2((j-4)/5.0*(15+19*sqrt(t)+45*pow(t,4.5)),lerpf(-62,62,t))*k)
				draw_polyline(line, ink, 1, true)
			draw_circle(p+Vector2(0,67*k),10*k,etch)
			draw_line(p+Vector2(-80,62)*k,p+Vector2(80,62)*k,etch,4*k,true)

var sheet: Control
var title_page: Control
var hud: Control
var film: Control
var panel: Control
var current: Control
var serif := SystemFont.new()
var title_new: Button
var title_continue: Button
var menu_title: Label
var menu_tag: Label
var menu_body: Label
var menu_scroll: ScrollContainer
var options: VBoxContainer
var option_scroll: ScrollContainer
var speaker: Label
var subtitle: Label
var foe_card: Control
var tip_card: Control
var hp_bar: ProgressBar
var sta_bar: ProgressBar
var foe_bar: ProgressBar
var hp_text: Label
var sta_text: Label
var distance_text: Label
var labels := {}
var last := {}
var old_hp := -1
var old_max_hp := -1
var old_sta := -1
var old_max_sta := -1
var old_distance: Variant = null

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	get_viewport().size_changed.connect(_resize)
	_resize()

func _resize() -> void:
	var s := get_viewport().get_visible_rect().size
	var z := maxf(0.01,minf(s.x/1280.0,s.y/720.0))
	sheet.scale = Vector2(z,z)
	sheet.size = s/z

func _build() -> void:
	if sheet != null: return
	serif.font_names = PackedStringArray(["Georgia","Noto Serif","DejaVu Serif","serif"])
	sheet = Control.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sheet)
	title_page = _page(); hud = _page(); film = _page(); panel = _page()
	_build_title(); _build_hud(); _build_film(); _build_panel()

func _page() -> Control:
	var n := Control.new()
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(n); n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); n.hide()
	return n

func _place(p: Control, n: Control, x: float, y: float, w: float, h: float, ax := 0.0, ay := 0.0) -> void:
	p.add_child(n)
	n.anchor_left=ax; n.anchor_right=ax; n.anchor_top=ay; n.anchor_bottom=ay
	n.offset_left=x; n.offset_right=x+w; n.offset_top=y; n.offset_bottom=y+h

func _rect(p: Control, x: float, y: float, w: float, h: float, color: Color, ax := 0.0, ay := 0.0) -> ColorRect:
	var n := ColorRect.new(); n.color=color; n.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_place(p,n,x,y,w,h,ax,ay)
	return n

func _wash(p: Control,color: Color) -> void:
	var n := _rect(p,0,0,0,0,color)
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _label(value: String, pts: int, tint: Color, display := false) -> Label:
	var n := Label.new(); n.text=value; n.mouse_filter=Control.MOUSE_FILTER_IGNORE
	n.add_theme_font_size_override("font_size",pts); n.add_theme_color_override("font_color",tint)
	if display: n.add_theme_font_override("font",serif)
	return n

func _text(p: Control,x: float,y: float,w: float,h: float,value: String,pts: int,tint: Color,display := false) -> Label:
	var n := _label(value,pts,tint,display); n.clip_text=true
	_place(p,n,x,y,w,h); return n

func _box(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color=bg; s.border_color=border; s.set_border_width_all(width)
	s.content_margin_left=18; s.content_margin_right=18; s.content_margin_top=6; s.content_margin_bottom=6
	return s

func _button(value: String,i: int) -> Button:
	var b := Button.new(); b.text=value; b.alignment=HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size.y=45
	b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size",18); b.add_theme_color_override("font_color",PAPER)
	b.add_theme_stylebox_override("normal",_box(Color("212b2c"),Color("4f5953"),1))
	b.add_theme_stylebox_override("hover",_box(Color("495047"),BRASS,1))
	b.add_theme_stylebox_override("pressed",_box(Color("60523e"),BRASS,1))
	var f := _box(Color.TRANSPARENT,BRASS,2); f.draw_center=false; f.border_width_left=5
	b.add_theme_stylebox_override("focus",f)
	b.pressed.connect(func(): chosen.emit(i)); return b

func _build_title() -> void:
	_wash(title_page, INK)
	var art := Frontispiece.new(); art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	title_page.add_child(art); art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var block := Control.new(); block.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_place(title_page,block,88,-230,590,460,0,0.5)
	_rect(block,0,0,47,3,BRASS)
	_text(block,0,18,565,25,"THE BELL ARCHIVE     /     FOLIO  II",16,BRASS)
	_text(block,-5,78,650,110,"AFTERSIGNAL",78,PAPER,true)
	_text(block,0,184,560,44,"The Double Knock",32,ASH,true)
	_rect(block,0,254,366,1,LINE)
	title_new=_button("New game",0); _place(block,title_new,0,291,365,48)
	title_continue=_button("Continue",1); _place(block,title_continue,0,351,365,48)
	_place(block,_button("The Two Defenses",2),0,411,365,48)
	var note := _label("Up / Down   Select      /      Enter   Confirm",15,ASH)
	_place(title_page,note,88,-63,435,28,0,1)

func _meter(p: Control,x: int,y: int,w: int,h: int,c: Color) -> ProgressBar:
	var b := ProgressBar.new(); b.show_percentage=false; b.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new(); bg.bg_color=Color("414847")
	var fill := StyleBoxFlat.new(); fill.bg_color=c
	b.add_theme_stylebox_override("background",bg); b.add_theme_stylebox_override("fill",fill)
	b.step=0.01; _place(p,b,x,y,w,h); return b

func _build_hud() -> void:
	var vit := _rect(hud,24,20,352,129,PLATE)
	_rect(vit,0,0,3,129,BRASS)
	labels.hero=_text(vit,17,4,318,37,"",26,PAPER,true)
	_text(vit,17,48,65,21,"Health",15,ASH); hp_bar=_meter(vit,88,57,166,8,RED)
	hp_text=_text(vit,258,48,80,21,"",14,PAPER); hp_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	_text(vit,17,75,74,21,"Stamina",15,ASH); sta_bar=_meter(vit,88,84,166,6,JADE)
	sta_text=_text(vit,258,75,80,21,"",14,PAPER); sta_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	labels.kit=_text(vit,17,101,321,22,"",15,BRASS)
	var route := _rect(hud,-432,20,408,120,PLATE,1)
	labels.chapter=_text(route,15,6,376,24,"",16,BRASS)
	labels.objective=_text(route,15,32,376,58,"",19,PAPER); labels.objective.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	distance_text=_text(route,15,91,378,22,"",15,ASH)
	foe_card=_rect(hud,-174,20,348,64,PLATE,0.5)
	labels.foe=_text(foe_card,12,7,324,32,"",21,PAPER,true); labels.foe.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	foe_bar=_meter(foe_card,16,49,316,5,RED)
	tip_card=_rect(hud,-455,-116,910,57,PLATE,0.5,1)
	var edge := _rect(tip_card,0,0,3,0,BRASS); edge.anchor_bottom=1
	labels.hint=_text(tip_card,15,2,880,53,"",18,PAPER); labels.hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; labels.hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var foot := _rect(hud,0,-46,0,46,PLATE,0,1); foot.anchor_right=1
	var keys := HBoxContainer.new(); foot.add_child(keys); keys.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); keys.alignment=BoxContainer.ALIGNMENT_CENTER; keys.add_theme_constant_override("separation",9); keys.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for spec in [["WASD / Arrows","Move"],["LMB/J","Light"],["RMB/K","Heavy"],["L","Guard"],["Space","Evade"],["U","Skill"],["1/2/3","Styles"],["Tab","Cycle"],["F/E","Interact"],["Esc","Pause"]]:
		var row := HBoxContainer.new(); row.mouse_filter=Control.MOUSE_FILTER_IGNORE; keys.add_child(row); row.add_theme_constant_override("separation",5)
		var key_label=_label(spec[0],15,BRASS);var action_label=_label(spec[1],15,PAPER);row.add_child(key_label);row.add_child(action_label)
		if spec[1] in ["Guard","Evade","Skill"]:control_pairs[spec[1]]=[key_label,action_label]

func _build_film() -> void:
	var top := _rect(film,0,0,0,55,Color("0b1012")); top.anchor_right=1
	var skip := _label("Esc   Skip scene",15,ASH); skip.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	_place(top,skip,-183,8,151,37,1)
	var backing := PanelContainer.new(); backing.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var style := _box(Color("0b1012f8"),LINE,0); style.border_width_top=1
	style.content_margin_left=100; style.content_margin_right=100; style.content_margin_top=14; style.content_margin_bottom=20
	backing.add_theme_stylebox_override("panel",style); film.add_child(backing)
	backing.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); backing.grow_vertical=Control.GROW_DIRECTION_BEGIN; backing.offset_top=-114
	var lines := VBoxContainer.new(); lines.mouse_filter=Control.MOUSE_FILTER_IGNORE; backing.add_child(lines); lines.alignment=BoxContainer.ALIGNMENT_CENTER
	speaker=_label("",16,BRASS); speaker.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; lines.add_child(speaker)
	subtitle=_label("",25,PAPER,true); subtitle.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; subtitle.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; lines.add_child(subtitle)

func _build_panel() -> void:
	_wash(panel,Color("080c0edc"))
	var page := _rect(panel,-425,-295,850,590,INK,0.5,0.5)
	_rect(page,0,0,850,2,LINE); _rect(page,0,0,90,3,BRASS)
	menu_tag=_text(page,40,23,761,27,"",15,BRASS)
	menu_title=_text(page,38,55,774,65,"",39,PAPER,true)
	_rect(page,40,125,770,1,LINE)
	menu_scroll=ScrollContainer.new(); _place(page,menu_scroll,40,145,770,185); menu_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	menu_body=_label("",21,PAPER); menu_body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; menu_body.size_flags_horizontal=Control.SIZE_EXPAND_FILL; menu_scroll.add_child(menu_body)
	option_scroll=ScrollContainer.new(); _place(page,option_scroll,40,349,770,214); option_scroll.follow_focus=true; option_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	options=VBoxContainer.new(); options.size_flags_horizontal=Control.SIZE_EXPAND_FILL; options.add_theme_constant_override("separation",8); option_scroll.add_child(options)

func _activate(page: Control) -> void:
	if current == page: return
	if current: current.hide()
	current=page; current.show()

func show_title(has_save: bool) -> void:
	_build(); _activate(title_page)
	title_continue.visible=has_save
	if has_save: title_continue.grab_focus()
	else: title_new.grab_focus()

func show_panel(title: String,body: String,buttons: Array) -> void:
	_build(); _activate(panel)
	menu_tag.text="AFTERSIGNAL     /     FIELD RECORD"; menu_title.text=title; menu_body.text=body
	menu_scroll.scroll_vertical=0; option_scroll.scroll_vertical=0
	for n in options.get_children(): options.remove_child(n); n.queue_free()
	for i in buttons.size(): options.add_child(_button(str(buttons[i]),i))
	if options.get_child_count(): options.get_child(0).grab_focus()

func show_credits(text: String) -> void:
	show_panel("The Double Knock",text,["Return to title"]); menu_tag.text="AFTERSIGNAL     /     CREDITS"

func show_film(who: String,line: String) -> void:
	_build(); _activate(film)
	if speaker.text != who: speaker.text=who
	speaker.visible=not who.is_empty()
	if subtitle.text != line: subtitle.text=line

# Cache scalar fields, not the input dictionary: callers may mutate it in place.
# Normal HUD ticks never create controls/styles or format unchanged readouts.
func _field(data: Dictionary,key: StringName) -> void:
	var v: Variant = data.get(key,"")
	if last.get(key) != v:
		last[key]=v; labels[key].text=str(v)
		match key:
			&"objective":
				var h := _fit_lines(labels.objective,58)
				distance_text.position.y=33+h
				distance_text.get_parent().size.y=62+h
			&"hint":
				# Grow upward; keep the original gap above the controls.
				tip_card.offset_top=tip_card.offset_bottom-4-_fit_lines(labels.hint,53)
				tip_card.visible=not labels.hint.text.is_empty()

# The design widths stay fixed in logical pixels. Read Godot's shaped line heights
# (including explicit newlines) only when the field changes, not on every HUD tick.
func _fit_lines(label: Label, floor_height: float) -> float:
	var count := label.get_line_count()
	var height := maxi(0,count-1)*label.get_theme_constant("line_spacing")
	for i in count: height+=label.get_line_height(i)
	label.size.y=maxf(floor_height,height)
	return label.size.y

func _set_meter(b: ProgressBar,v: float,m: float) -> void:
	var cap := maxf(1,m)
	if b.max_value != cap: b.max_value=cap
	var bounded := clampf(v,0,cap)
	if not is_equal_approx(b.value,bounded): b.value=bounded

var control_pairs={}
func show_hud(data: Dictionary) -> void:
	if hud == null: _build()
	_activate(hud)
	var sword=data.get('hero','')=='Asmongold'
	for id in control_pairs:
		var pair=control_pairs[id];pair[0].text=({'Guard':'Shift','Evade':'Space','Skill':'E/U'} if sword else {'Guard':'L','Evade':'Space','Skill':'U'})[id];pair[1].text=({'Guard':'Block','Evade':'Tap roll / hold run','Skill':'Wardbreak'} if sword else {'Guard':'Guard','Evade':'Evade','Skill':'Skill'})[id]
	_field(data,&"hero"); _field(data,&"kit"); _field(data,&"chapter"); _field(data,&"objective"); _field(data,&"foe"); _field(data,&"hint")
	foe_card.visible=not labels.foe.text.is_empty()
	var hp := maxf(0,float(data.get(&"hp",0))); var mh := maxf(0,float(data.get(&"max_hp",0)))
	var sta := maxf(0,float(data.get(&"stamina",0))); var ms := maxf(0,float(data.get(&"max_stamina",0)))
	_set_meter(hp_bar,hp,mh); _set_meter(sta_bar,sta,ms)
	if foe_card.visible: _set_meter(foe_bar,float(data.get(&"foe_hp",0)),float(data.get(&"foe_max",0)))
	if old_hp != ceili(hp) or old_max_hp != ceili(mh):
		old_hp=ceili(hp); old_max_hp=ceili(mh); hp_text.text="%d / %d" % [old_hp,old_max_hp]
	if old_sta != ceili(sta) or old_max_sta != ceili(ms):
		old_sta=ceili(sta); old_max_sta=ceili(ms); sta_text.text="%d / %d" % [old_sta,old_max_sta]
	var d: Variant = data.get(&"distance","")
	if d is float: d=roundi(d)
	if old_distance != d:
		old_distance=d
		distance_text.text=("%d m" % d if d >= 0 else "") if d is int else str(d)
