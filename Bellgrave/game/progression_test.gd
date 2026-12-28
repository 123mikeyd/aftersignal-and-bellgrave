extends SceneTree
# Godot 4.7.2 --headless --path <imported scratch copy> -s res://progression_test.gd
# Fixture: just after Dawn, before the Bull. Position at real interaction markers;
# no combat simulation. The bypass route never seeds camps, bosses or Keep progress:
# Arrears -> Dominion site 14 (Royal Keep) -> near return door (no fight)
# -> Save/Continue in Abbey -> Dominion -> Arrears fire -> Fast travel -> Abbey.
# Observed: travel(1,0) adds camp 2. Continue keeps it, and abbey_road treats
# it as legacy access even when keep.passed is false. Do not revoke old saves.
# Royal Keep itself may be optional; its exit must not grant an unearned Abbey.
# Separate controls seed boss victories and previous-release unlocked camps.

class PrivateSlots extends "res://files.gd":
    var save_path := "user://progression_%s_%s.sav" % [OS.get_process_id(), Time.get_ticks_usec()]
    func path(_slot: int) -> String:
        return save_path

var m
var w
var failures := 0
var checks := 0
var slots := PrivateSlots.new()

func _initialize():
    run.call_deferred()

func check(ok: bool, label: String) -> bool:
    checks += 1
    if not ok:
        failures += 1
        print("FAIL ", label, " | mode=", m.mode, " zone=", w.zone, " over=", w.over,
            " camps=", w.camps, " cleared=", w.cleared, " fortress_passed=", w.keep.get('passed', false))
    else:
        print("PASS ", label)
    return ok

func arrears(bull := false, abbess := false):
    m.film_stop()
    w = preload('res://war.gd').new()
    w.service = [0, 0, 0, 0, 0, 0]
    w.road = {'ransom': 0, 'bosses': [0, 1, 2, 3]}
    w.cleared[0] = bull
    w.cleared[1] = abbess
    if abbess:
        w.keep = {'passed': true}
        w.camps.append(2)
    w.fresh()
    m.w = w
    m.change('play')
    m.build()

func use_prop(kind: int) -> bool:
    w.at = m.find_prop(kind)
    var prop = m.nearest_prop()
    if not check(m.mode == 'play' and prop != null and prop.kind == kind and w.closest(5) == null,
            'usable prop %d in zone %d' % [kind, w.zone]): return false
    m.press(KEY_E)
    return true

func gate(zone: int) -> bool:
    if not w.over and not use_prop(18): return false
    if not check(w.over and m.mode == 'play', 'entered Dominion'): return false
    w.at = w.site(w.GATES[zone])
    m.frontier.stream()
    if not check(m.frontier.current == w.GATES[zone] and m.frontier.prompt().begins_with('Enter'),
            'gate prompt: ' + m.frontier.GATE_NAMES[zone]): return false
    m.press(KEY_E)
    return true

func reload_level() -> bool:
    var old = w
    m.press(KEY_ESCAPE)
    m.press(KEY_7)
    if not check(m.mode == 'title' and slots.read_slot(m.slot_id) == old.pack(), 'Save and quit wrote current level'): return false
    m.press(KEY_ENTER)
    w = m.w
    return check(w != old and m.mode == 'play', 'Continue rebuilt the level')

func abbey_locked() -> bool:
    return w.zone != 1 and 2 not in w.camps and 3 not in w.camps

func retreat(bull: bool):
    arrears(bull)
    var stage := 'before Fortress' if bull else 'before Bull'
    if not gate(3): return
    if w.over or w.fort_active:
        check(abbey_locked(), stage + ': Royal Keep approach protected')
        return
    if not check(w.zone == 3 and not w.cleared[3], 'entered undefeated Royal Keep'): return
    if not use_prop(7): return
    check(abbey_locked(), stage + ': immediate retreat cannot grant Abbey')
    if w.fort_active or w.over or m.mode != 'play': return
    if not reload_level(): return
    check(abbey_locked(), stage + ': reloading retreat cannot grant Abbey')
    if not gate(0): return
    if not check(w.zone == 0 and not w.over, 'returned to Arrears'): return
    if not use_prop(0): return
    if not check(m.mode == 'camp', 'Arrears fire opened'): return
    m.press(KEY_6)
    if not check(m.mode == 'travel', 'opened Fast travel'): return
    var target := -1
    for i in m.choices().size():
        if m.choices()[i].begins_with(m.Story.NAMES[1]): target = i
    check(target == -1, stage + ': no unearned Abbey in Fast travel')
    if target >= 0:
        for i in target: m.press(KEY_DOWN)
        m.press(KEY_ENTER)
        check(w.zone != 1, stage + ': Fast travel cannot enter Abbey')
        if m.mode == 'play' and reload_level():
            check(abbey_locked(), stage + ': Continue cannot preserve illicit fast travel')
    else:
        m.press(KEY_ESCAPE)
        m.press(KEY_ESCAPE)
    if bull and m.mode == 'play' and gate(1):
        check(w.fort_active and w.zone != 1, 'after retreat, Abbey approach still requires Fortress')

func return_to_fire(region: String, locked_camp: int):
    while m.mode in ['writ', 'pearldoor', 'read']:
        var previous = m.mode
        m.press(KEY_ESCAPE)
        if not check(m.mode != previous, 'dismiss ' + previous): return
    m.press(KEY_ESCAPE)
    m.press(KEY_6)
    m.press(KEY_ENTER)
    if not check(w.dead, region + ': confirmed Return to last fire'): return
    for frame in 75: w.tick(1.0 / 60, Vector3.ZERO, Vector3.FORWARD, '', false, false)
    m.press(KEY_ENTER)
    check(not w.dead and w.get(region) and locked_camp not in w.camps, region + ': respawn stays inside')
    if reload_level():
        check(w.get(region) and locked_camp not in w.camps, region + ': reload stays inside')

func run():
    m = preload('res://main.tscn').instantiate()
    m.testing = true
    m.slots = slots
    root.add_child(m)
    arrears()
    if gate(1): check(w.over and abbey_locked(), 'direct Abbey gate requires Bull')
    if gate(2): check(w.over and not w.drowned and 4 not in w.camps, 'direct Bridge gate requires Abbess')
    if gate(4) and check(w.zone == 4 and not w.over, 'Salt Below still accessible') and use_prop(7):
        check(w.zone == 0 and abbey_locked(), 'Salt retreat returns to Arrears')
    await process_frame
    retreat(false)
    await process_frame
    retreat(true)
    await process_frame
    arrears(true)
    if gate(1) and check(w.fort_active and abbey_locked(), 'Bull alone routes to Fortress'):
        return_to_fire('fort_active', 2)
    await process_frame
    arrears(true, true)
    if gate(2) and check(w.drowned and 4 not in w.camps, 'Abbess alone routes to Undertow'):
        return_to_fire('drowned', 4)
    await process_frame
    arrears()
    w.coins = w.cost()
    var vigor = w.stats[0]
    if use_prop(0) and m.mode == 'camp':
        m.press(KEY_2)
        m.press(KEY_ESCAPE)
        if reload_level():
            check(w.stats[0] == vigor + 1 and w.coins == 0 and abbey_locked(), 'camp level and cost survive reload without unlocking Abbey')
    else: check(false, 'level-up camp unavailable')
    arrears(true, true)
    w.keep.clear()
    if reload_level() and gate(1):
        check(w.zone == 1 and not w.fort_active and not w.over, 'legacy Abbey camp remains accessible')
    m.film_stop()
    m.free()
    await process_frame
    for suffix in ['', '.bak', '.tmp', '.bak.tmp']:
        var path: String = slots.save_path + suffix
        if FileAccess.file_exists(path) and DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) != OK:
            print('FAIL cleanup ', path)
            failures += 1
    print('PROGRESSION COMPLETE checks=', checks, ' failures=', failures)
    quit(1 if failures else 0)
