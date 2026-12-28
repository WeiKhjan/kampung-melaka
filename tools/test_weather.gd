extends SceneTree
## Run from the repository root with godot --headless --path game --script ../tools/test_weather.gd

var sky: DaySky
var failures := 0
var seconds := 0.0
var last_flash := -1.0
var rumbles := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _hear_thunder(_pan: float, _gain: float) -> void:
	var delay := seconds - last_flash
	_check(last_flash >= 0.0 and delay >= 0.99 and delay <= 4.0, "Thunder should follow a flash by 1–4 real seconds")
	last_flash = -1.0
	rumbles += 1

func _run() -> void:
	var rig := CamRig.new()
	root.add_child(rig)
	sky = DaySky.new()
	root.add_child(sky)
	sky.setup(rig.cam)
	sky.thunder.connect(_hear_thunder)
	sky._weather_rng.seed = 1234
	sky.t = 0.04
	sky.apply(0.0)
	var haze := sky.env.fog_density
	_check(sky.dawn > 0.99, "Mist should gather around dawn")
	sky.t = 0.26
	sky.apply(0.0)
	_check(sky.noon > 0.99 and sky.dawn == 0.0 and sky.env.fog_density < haze, "Mist should lift by noon")
	var middle := sky.env.fog_depth_end
	rig.zoom = CamRig.ZOOM_MIN
	rig.refresh()
	sky.apply(0.0)
	_check(sky.env.fog_depth_end < middle and sky.env.fog_depth_begin < 90.0 and sky.env.fog_depth_end > 90.0, "Street view haze should fall behind the subject")
	rig.zoom = CamRig.ZOOM_MAX
	rig.refresh()
	sky.apply(0.0)
	_check(sky.env.fog_depth_end > middle, "Island view should spread haze out over the landscape")
	rig.zoom = 15.0
	rig.refresh()
	for rate in [1.0, 3.0]:
		Engine.time_scale = rate
		for peak in [DaySky.DRIZZLE, DaySky.SHOWER, DaySky.STORM]:
			_shower(peak)
	_monsoon()
	print("Weather checks finished with %d failures" % failures)
	quit(1 if failures else 0)

func _shower(peak: float) -> void:
	Prefs.low = false
	rumbles = 0
	sky.next_rain = 14.0
	sky._peak = peak
	sky.apply(7.0)
	_check(sky.overcast > 0.1 and not sky.rain.visible, "Clouds should arrive before the rain")
	# Step through one shower, including the fastest game speed and the longest possible dry-down.
	var reached_peak := false
	var stayed_wet := false
	for frame in 1300:
		var flash := sky._flash
		var raining := sky.raining
		seconds += 0.1
		sky.apply(0.1 * Engine.time_scale)
		if sky._flash > flash:
			_check(peak == DaySky.STORM and last_flash < 0.0, "Only storms should flash, with time between strikes")
			last_flash = seconds
		if not reached_peak and sky.rain_strength >= peak:
			reached_peak = true
			var full := sky.rain.multimesh.visible_instance_count
			var remaining := sky.rain_left
			Prefs.low = true
			sky.apply(0.0)
			var saver := sky.rain.multimesh.visible_instance_count
			_check(sky.rain.visible and saver > 0 and saver <= full * 0.35, "Saver should draw at most a third of the drops")
			_check(sky.rain_left == remaining, "Pausing should preserve the shower")
			Prefs.low = false
		if raining and not sky.raining:
			stayed_wet = sky.wet > 0.0
		if stayed_wet and sky.wet == 0.0 and sky.overcast == 0.0:
			break
	_check(reached_peak and stayed_wet, "Rain should reach its peak and leave wet ground")
	_check(sky.wet == 0.0 and not sky.rain.visible and sky.overcast == 0.0, "Ground and sky should clear")
	_check((rumbles > 0) == (peak == DaySky.STORM) and last_flash < 0.0, "Only storms should produce thunder")

func _monsoon() -> void:
	# A hazard can interrupt a forecast of drizzle. It supplies the timing of its own lightning.
	sky.wind = Story.WIND["ne"]
	sky.rain_gap = Story.RAIN_GAP["ne"]
	sky._peak = DaySky.DRIZZLE
	sky.raining = true
	sky.heavy = true
	sky.rain_left = 60.0
	sky._lightning_in = 0.1
	rumbles = 0
	for frame in 50:
		seconds += 0.1
		sky.apply(0.3)
	_check(sky.rain_strength == DaySky.STORM and sky.wind_power > sky.wind, "Monsoon should override drizzle")
	_check(sky._flash == 0.0 and rumbles == 0, "No competing lightning during a hazard")
	last_flash = seconds
	sky.distant_bolt(0.86)
	for frame in 42:
		seconds += 0.1
		sky.apply(0.3)
	_check(rumbles == 1, "Distant hazard lightning should rumble once")
	sky.bolt()
	_check(sky._flash > 0.0, "A roof strike should light the sky")
	var interval := 0.0
	for frame in 300:
		seconds += 0.1
		sky.apply(0.3)
		if not sky.raining and interval == 0.0:
			interval = sky.next_rain
	_check(rumbles == 1, "Roof strikes already have a local sound")
	_check(not sky.heavy and sky.wind_power == Story.WIND["ne"], "Wind should return to the seasonal level")
	_check(interval >= 180.0 * sky.rain_gap and interval <= 420.0 * sky.rain_gap, "Season should scale the dry spell")
