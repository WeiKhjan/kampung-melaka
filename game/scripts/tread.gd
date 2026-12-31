class_name Tread
extends RefCounted
## Weight: a foot that bears somebody stays where it was put. The animations move the feet about under a body that somebody else
## moves over the land (Agents.step), so at every change of pace, in every turn and at every stop the two did not agree and the
## feet slid. Here, once the pose is made and before the joints are worked out (Anim.pose):
##   - walking, a foot on the ground is held to its spot in the world until it is lifted, and the steps begin short and end short;
##   - standing, it stays where it is when the body turns or comes to rest above it, and is set right with a step, one foot after
##     the other, once it is too far out (somebody who stops brings the other foot up to the first);
##   - the body leans a little into a turn, forward when it sets off and back when it stops, the head turning first. A child does all
##     that quickly, the old and those with a load slowly and less, and a load on a pole swings after.
## Only in the picture, and only for whoever stands tall enough in it: nothing is told to those who decide where people are. Whoever
## has never moved (thumbnails, sheets, the Pentas) is left as the animation has them, and so is whoever is borne along by a boat.

const J := Anim.J
const FAR := 0.09            # a foot is held no farther from where the animation wants it (the model's measure: people are 0.59 tall)
const OUT := 0.03            # standing: set right when it is farther out than this...
const TWIST := 0.5           # ...or turned by more than this
const GIVE := 1.3            # how far a leg may stretch to reach its foot, as the arms do
const REACH := 0.1076 * GIVE
const SINK := 0.018          # ...after the hips have come down by so much
const TOE := 0.042           # from under the ankle to the ball of the foot, on which it rolls off,
const HEEL := -0.02          # ...and to the heel, on which it comes down
const BORNE := 0.45          # seconds of being moved without a step: in a boat, on a litter

static func tick(r: Anim.Rig, p: PackedVector3Array, dt: float) -> void:
	var n := r.root
	var yaw := n.rotation.y
	var at := n.position
	var sc := n.scale.y
	var cs := cos(yaw) * sc
	var sn := sin(yaw) * sc
	var walks := r.stride > 0.0
	var on := r.tread
	var gone := at - r.tr_pos
	gone.y = 0.0
	if on and gone.length_squared() > 0.09:   # (set down somewhere else)
		on = false
	var turn := angle_difference(r.tr_yaw, yaw) if on else 0.0
	var switched := r.tr_anim != r.anim
	var loaded := r.ids[2] != "" or r.ids[3] != "" or r.ids[4] != "" or r.ids[5] != ""
	var small := r.small if walks else 1.0
	# is it the body that goes, or the boat?
	if walks:
		r.tr_borne = 0.0
	elif on and dt > 0.0:
		r.tr_borne = minf(r.tr_borne + dt, 1.0) if gone.length_squared() > 0.0009 * dt * dt else maxf(0.0, r.tr_borne - dt * 2.0)
	var borne := r.tr_borne > BORNE
	for side in 2:
		var sx := 0.045 - 0.09 * side
		var k := J.FOOT_L + side * 2
		var f := p[k]
		if small < 1.0:   # short steps
			f.z *= small
			f.y *= 0.5 + 0.5 * small
			p[k + 1].x *= small
		var roll := p[k + 1].x
		var qx := sx + f.x
		var now := Vector3(at.x + cs * qx + sn * f.z, f.y, at.z - sn * qx + cs * f.z)   # where the animation has it, in the world
		var err := r.tr_err[side]
		var tw := r.tr_twist[side]
		var h := 0.0
		if not on:
			err = Vector3.ZERO
			tw = 0.0
			r.tr_step = -1
		elif switched:   # from where it was in the last animation
			err = r.tr_foot[side] - now
			tw -= turn
			if walks:
				err.y = maxf(err.y, 0.0)
			elif err.y > 0.012 and r.tr_step < 0:   # caught in the air: that foot comes down first
				r.tr_step = side
				r.tr_t = 0.4
				err.y = 0.0
			else:
				err.y = 0.0
		elif walks:
			if f.y < 0.02 and f.z <= r.tr_z[side] + 0.0002:   # it bears: held to the spot
				err.x = r.tr_foot[side].x - now.x
				err.z = r.tr_foot[side].z - now.z
				tw -= turn
			else:
				var off := exp(-dt * 13.0)
				err *= off
				tw *= off
			err.y *= exp(-dt * 13.0)
		else:
			var was := r.tr_pos
			var ca := cos(r.tr_yaw) * sc
			var sa := sin(r.tr_yaw) * sc
			if borne:
				var off := exp(-dt * 9.0)
				err *= off
				tw *= off
			else:
				err.x += was.x + ca * qx + sa * f.z - now.x
				err.z += was.z - sa * qx + ca * f.z - now.z
				tw -= turn
			err.y = 0.0
		var far := Vector2(err.x, err.z)
		if far.length_squared() > FAR * FAR * sc * sc:
			far = far.normalized() * FAR * sc
			err.x = far.x
			err.z = far.y
		tw = clampf(tw, -1.2, 1.2)
		if r.tr_step == side and not walks:
			var secs := 0.3 if r.age == 2 else (0.15 if r.age == 0 else (0.26 if loaded else 0.2))
			var a := r.tr_t
			var b := minf(1.0, a + dt / secs)
			var left := (1.0 - smoothstep(0.0, 1.0, b)) / maxf(0.001, 1.0 - smoothstep(0.0, 1.0, a))
			err *= left
			tw *= left
			h = sin(PI * b) * 0.02
			p[J.HIPS].x -= signf(sx) * 0.007 * sin(PI * b)
			r.tr_t = b
			if b >= 1.0:
				r.tr_step = -1
		r.tr_err[side] = err
		r.tr_twist[side] = tw
		r.tr_z[side] = f.z
		# back into the figure's own space
		now += err
		r.tr_foot[side] = now
		var ex := (cs * err.x - sn * err.z) / (sc * sc)
		var ez := (sn * err.x + cs * err.z) / (sc * sc)
		p[k] = Vector3(f.x + ex, f.y + err.y + h, f.z + ez)
		if walks and roll != 0.0:   # the foot rolls over its heel and its toes, not about the ankle: whichever of them is down stays put
			var t := TOE if roll > 0.0 else HEEL
			p[k] += Vector3(0, Anim.ANKLE * (cos(roll) - 1.0) + t * sin(roll) - maxf(0.0, roll) * 0.0213, t * (1.0 - cos(roll)) + Anim.ANKLE * sin(roll))
		if tw != 0.0:
			p[k + 1].y += tw if side == 0 else -tw
	if walks:
		r.tr_step = -1
	elif r.tr_step < 0 and not borne:
		var a := r.tr_err[0]
		var b := r.tr_err[1]
		var la := maxf(sqrt(a.x * a.x + a.z * a.z) / (OUT * sc), absf(r.tr_twist[0]) / TWIST)
		var lb := maxf(sqrt(b.x * b.x + b.z * b.z) / (OUT * sc), absf(r.tr_twist[1]) / TWIST)
		if la > 1.0 or lb > 1.0:
			r.tr_step = 0 if la >= lb else 1
			r.tr_t = 0.0
	# the body
	if dt > 0.0:
		var want := Vector3.ZERO
		if on and walks:
			var spin := clampf(turn / dt, -8.0, 8.0)
			want = Vector3(clampf((r.vel - r.tr_vel) / dt * 0.05, -0.1, 0.12), clampf(spin * r.vel * 0.06, -0.12, 0.12), clampf(spin * 0.07, -0.35, 0.35))
			want *= 0.55 if loaded or r.age == 2 else (1.25 if r.age == 0 else 1.0)
		r.tr_lean = r.tr_lean.lerp(want, 1.0 - exp(-dt * (5.0 if loaded or r.age == 2 else 9.0)))
	var ln := r.tr_lean
	if ln.length_squared() > 0.00001:
		p[J.HIPR] += Vector3(ln.x * 0.4, 0, -ln.y * 0.5)
		p[J.CHEST] += Vector3(ln.x, 0, -ln.y)
		p[J.HEAD] += Vector3(-ln.x * 0.8, ln.z, ln.y * 0.7)
		if r.ids[5] != "":
			p[J.LOAD_R].x -= ln.x * 1.6
	# down a little when a foot is far out, and the rest of the way the leg stretches
	var hip := p[J.HIPS]
	var sink := 0.0
	for side in 2:
		var f := p[J.FOOT_L + side * 2]
		var dx := f.x - hip.x
		var dz := f.z - hip.z
		var v := Anim.HIP - Anim.ANKLE + hip.y - f.y
		var o := dx * dx + dz * dz
		if v > 0.0 and o + v * v > REACH * REACH and f.y < 0.02:
			sink = maxf(sink, v - sqrt(maxf(0.0036, REACH * REACH - o)))
	p[J.HIPS].y -= minf(sink, SINK)
	r.tread = true
	r.tr_pos = at
	r.tr_yaw = yaw
	r.tr_vel = r.vel
	r.tr_anim = r.anim
