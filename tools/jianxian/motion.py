"""Author a reusable set of skeletal actions. The exported game only samples/bends the rig."""

from math import atan2, cos, pi, sin, sqrt, tau

import bpy
from mathutils import Quaternion as Q
from rig import HIPS
from weave import SIDES, V, clamp, mix, xyz

X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))
TO_BLENDER = Q(X, pi / 2)
identity = Q()


def turn(pitch=0, yaw=0, roll=0):
    return Q(Y, yaw) @ Q(Z, roll) @ Q(X, pitch)


def smooth(x):
    f = clamp(x)
    return f * f * (3 - 2 * f)


def game(v):
    return V((v.x, v.z, -v.y))


class Pose:
    # Solve limbs in actor space, then convert the result into the actual
    # bone-local rest bases. This also keeps the goals editable in Blender.
    def __init__(self, armature, offset):
        self.bones = armature.data.bones
        self.offset = offset
        self.loc = {}
        self.rot = {}
        self.local = {}

    def origin(self, name):
        b = self.bones[name]
        if b.parent is None:
            return V(HIPS) + self.offset
        parent = b.parent.name
        return self.loc[parent] + self.rot[parent] @ game(b.head_local - b.parent.head_local)

    def put(self, name, q, absolute=False):
        self.loc[name] = self.origin(name)
        b = self.bones[name]
        p = self.rot[b.parent.name] if b.parent else identity
        self.rot[name] = q if absolute else p @ q
        self.local[name] = p.inverted() @ q if absolute else q

    def two(self, upper, lower, target, pole):
        base = self.origin(upper)
        first, second = (game(self.bones[k].tail_local - self.bones[k].head_local) for k in (upper, lower))
        a, b = first.length, second.length
        goal = target - base
        r = min(goal.length, (a + b) * 0.9995)
        forward = goal.normalized()
        bend = (pole - forward * pole.dot(forward)).normalized()
        h = (a * a - b * b + r * r) / (2 * r)
        elbow = h * forward + sqrt(max(0, a * a - h * h)) * bend
        arm = first.rotation_difference(elbow)
        self.put(upper, arm, True)
        self.put(lower, (arm @ second).rotation_difference(forward * r - elbow) @ arm, True)

    def key(self, actor, frame, previous):
        for b in actor.pose.bones:
            name = b.name
            q = self.local[name]
            basis = TO_BLENDER.inverted() @ b.bone.matrix_local.to_quaternion()
            value = basis.inverted() @ q @ basis
            if name in previous and previous[name].dot(value) < 0:
                value.negate()
            previous[name] = value
            b.rotation_quaternion = value
            b.keyframe_insert('rotation_quaternion', frame=frame, group=name)
            if name == 'Hips':
                b.location = b.bone.matrix_local.to_quaternion().inverted() @ xyz(self.offset)
                b.keyframe_insert('location', frame=frame, group=name)


def path(t, keys):
    for (a, p), (b, q) in zip(keys, keys[1:]):
        if t <= b:
            return V(p).lerp(V(q), smooth((t - a) / (b - a)))
    return V(keys[-1][1])


def action(actor, name, t):
    run, fly, ride, dash = (name == s for s in ('Run', 'Fly', 'Ride', 'Dodge'))
    cut = name in ('Cut', 'Return', 'Cleave')
    spell = name in ('Raise', 'Thrust', 'Sweep', 'Ward')
    sign = -1 if name == 'Return' else 1
    heavy = name == 'Cleave'
    cycle = t * tau if not (cut or spell or dash) else t * 1.26
    wave = sin(cycle)
    breath = sin(cycle * 2)
    swing = 1 - (1 - clamp(t / (0.61 if heavy else 0.48))) ** 3
    sweep = sign * ((0.89 * (0.39 + 0.61 * swing) - 0.55) * (3.93 if heavy else 3.11) - 0.43 + 0.68 * swing)
    strike = sin(pi * clamp(t) ** (0.68 if heavy else 0.59)) if cut else 0
    cast = sin(pi * t**0.68) if spell else 0
    force = strike + cast
    raise_arm = cast if name == 'Raise' else 0
    ward = cast if name == 'Ward' else 0
    stab = cast if name == 'Thrust' else 0
    across = cast if name == 'Sweep' else 0
    slash = (swing * 2 - 1) * sign * strike + (t * 2 - 0.85) * across
    # Shift the mass toward the supporting foot before the shoulders follow the blade.
    yaw = -0.302 + 0.031 * wave + 0.82 * slash + 0.52 * stab - 0.24 * raise_arm
    lean = 0.021 + 0.14 * strike + 0.28 * stab - 0.13 * raise_arm + 0.17 * ward
    roll = 0.054 - 0.029 * wave - 0.133 * slash + 0.072 * raise_arm
    offset = V(
        (
            0.056 + 0.008 * wave - 0.057 * force,
            -0.024 + 0.004 * breath - 0.175 * strike - 0.183 * stab - 0.217 * ward - 0.106 * across,
            0.008 + 0.17 * force,
        )
    )
    if run:
        yaw = 0.014 + 0.227 * sin(cycle + 0.4)
        lean = 0.285 + 0.021 * sin(2 * cycle)
        roll = -0.065 * wave
        offset = V((-0.032 * sin(cycle + 0.5), -0.086 - 0.034 * cos(2 * cycle - 1.62), 0.006))
    if fly or ride or dash:
        yaw = -0.232 if fly else 0.045 * wave
        lean = (0.194 if ride else 0.61 if dash else 0.225) + 0.016 * breath
        roll = 0.061 * wave
        offset = V((0, 0.014 * breath - (0.204 if dash else 0), 0))
    p = Pose(actor, offset)
    p.put('Hips', turn(0, yaw * 0.26, roll * 0.25))
    p.put('Spine', turn(lean * 0.53, yaw * 0.29, roll * 0.37))
    p.put('Chest', turn(lean * 0.47, yaw * 0.45, roll * 0.38))
    p.put('Neck', turn(-0.42 * lean, -0.29 * yaw, -0.38 * roll))
    p.put(
        'Head',
        turn(
            -0.49 * lean + 0.02 * wave - 0.151 * raise_arm + 0.065 * ward,
            -0.54 * yaw + 0.072 * wave + 0.247 * slash + 0.137 * stab,
            -0.34 * roll,
        ),
    )
    for d, k in SIDES:
        right = d < 0
        ph = (t + (0.5 if right else 0)) % 1
        # A short fixed stance, heel lift, passing knee and the new plant.
        foot = V((d * 0.086 + 0.018, 0.119, 0.033 - d * 0.121))
        toe = 0
        if run:
            foot = path(
                ph,
                [
                    (0, (0.146, 0.119, 0.36)),
                    (0.25, (0.146, 0.119, -0.36)),
                    (0.423, (0.175, 0.319, -0.573)),
                    (0.59, (0.181, 0.484, -0.311)),
                    (0.76, (0.167, 0.405, 0.144)),
                    (0.91, (0.147, 0.219, 0.462)),
                    (1, (0.146, 0.119, 0.36)),
                ],
            )
            # Quarter-cycle stance, constant ground speed over a 2.88 unit stride.
            if ph <= 0.25:
                foot.z = 0.36 - 2.88 * ph
            foot.x *= d * 0.533
            toe = 1.02 * sin(pi * clamp((ph - 0.25) / 0.595))
        if cut or spell:
            foot += force * V((d * 0.218, 0, (-0.366 if d > 0 else 0.391)))
        if fly:
            foot = V((d * 0.08, 0.134, -d * 0.256))
        if dash:
            foot = V((d * 0.109, 0.181 if right else 0.349, 0.312 if right else -0.543))
            toe = 0.13 if right else 0.78
        if ride:
            foot = V((d * 0.578, 0.391, 0.038))
            toe = 0.147
        p.two('Thigh' + k, 'Calf' + k, foot, V((d * (0.54 if ride else (-0.024 if run or dash else 0.12)), 0.023, 1)))
        p.put('Foot' + k, turn(toe, d * (0.066 if run else (0.087 if right else 0.455))), True)

        # The free hand counterbalances the sword arm. A pole keeps the elbow
        # outside the ribcage when the wrist crosses in front of the body.
        p.put('Shoulder' + k, turn(0, -d * (0.09 + 0.128 * strike + 0.167 * cast), d * (0.02 + 0.136 * raise_arm)))
        start = p.origin('Arm' + k)
        if right:
            arm = V((-0.098 - 0.008 * wave, -0.579 + 0.007 * breath, 0.332 + 0.019 * wave))
            if cut:
                goal = V(
                    (
                        0.65 * sin(sweep) - 0.067,
                        0.448 - 0.785 * swing if heavy else (0.246 * swing - 0.29) * sign - 0.105,
                        0.675 * cos(sweep) + 0.125,
                    )
                )
                arm = arm.lerp(goal, smooth(t / 0.12) * (1 - smooth((t - 0.6) / 0.4)))
            if spell:
                goal = {
                    'Raise': (-0.282, 0.53, 0.378),
                    'Thrust': (0.108, -0.078, 0.79),
                    'Sweep': (0.54 * sin(4.37 * t - 1.54), -0.13, 0.524),
                    'Ward': (0.341, -0.304, 0.46),
                }[name]
                arm = arm.lerp(V(goal), cast)
        else:
            arm = V((0.117, -0.677 + 0.005 * breath, -0.082 + 0.021 * wave))
            if cut:
                arm = arm.lerp(V((0.556, -0.115, -0.343 + 0.1 * sign)), strike)
            if spell:
                goal = {
                    'Raise': (0.365, 0.235, 0.494),
                    'Thrust': (0.405, 0.152, -0.44),
                    'Sweep': (0.277, -0.221, -0.397),
                    'Ward': (-0.199, -0.213, 0.44),
                }[name]
                arm = arm.lerp(V(goal), cast)
        if run:
            forward = cos(ph * tau - 0.091)
            arm = V((d * 0.215, -0.498 + 0.086 * forward, -0.167 - 0.341 * forward))
            if not right:
                arm = V((d * 0.126 - 0.085 * forward, -0.366 - 0.22 * forward, 0.054 - 0.53 * forward))
        if fly:
            arm = V((d * (0.56 + 0.032 * wave), -0.212 + d * 0.103, -0.36 - 0.06 * breath))
        if dash:
            arm = V((-0.321, -0.243, -0.47)) if right else V((0.132, -0.277, 0.532))
        if ride:
            arm = V((-0.049 * d, -0.43, 0.428 + 0.044 * wave))
        p.two('Arm' + k, 'Forearm' + k, start + arm, V((d * 0.256, -0.487, -0.963)))
        p.put('Hand' + k, turn(0.046 if right else 0.052, 0.028 if right else -0.193, -d * 0.137))

    direction = V((-0.613, -0.549 + 0.021 * wave, 0.702))
    if cut:
        # Interpolate the horizontal arc and pitch separately. A straight
        # blend between opposite vectors dips the tip through the ground.
        aim = smooth(t / 0.098) * (1 - smooth((t - 0.612) / 0.388))
        azimuth = mix(-1.03, sweep, aim)
        lift = mix(-0.456 + 0.039 * wave, 0.75 - 1.18 * swing if heavy else sign * 0.165, aim)
        direction = V((sin(azimuth), lift, cos(azimuth)))
    if spell:
        goal = {
            'Raise': (-0.23, 1, 0.09),
            'Thrust': (0.083, 0.029, 1),
            'Sweep': (sin(5 * t - 1.8), 0.06, cos(5 * t - 1.8)),
            'Ward': (0.029, 1, 0.017),
        }[name]
        if name == 'Sweep':
            azimuth = mix(-1.03, 5 * t - 1.8, smooth(cast))
            direction = V((sin(azimuth), mix(-0.456 + 0.039 * wave, 0.06, smooth(cast)), cos(azimuth)))
        else:
            direction = direction.lerp(V(goal), smooth(cast))
    if run or dash or fly:
        direction = V((-0.489, -0.279 + 0.046 * wave, -0.891))
    if ride:
        direction = V((-0.778, 0.342, 0.65))
    p.put('Blade', Z.rotation_difference(direction.normalized()), True)

    # Graduated phase delays keep the tips following after the torso turns.
    wind = 0.451 if run else 0.655 if fly else 0.803 if dash else 0.309 if ride else 0.018
    for i in range(1, 6):
        phase = cycle - 0.41 * i
        pulse = 0.07 * sin(phase) + 0.041 * sin(2 * phase)
        lag = sin(pi * clamp((t - 0.029 * i) / (1 - 0.029 * i))) * (sign if cut else -1) if (cut or spell) else 0
        if i == 1:
            p.put(
                'Ponytail1',
                turn(0.056 + wind + 0.04 * wave + 0.27 * force, -0.15 * yaw, 0.08 * wave + 0.22 * lag),
                True,
            )
        else:
            p.put('Ponytail' + str(i), turn(0.017 + (wind + 0.33) * pulse, 0, 0.047 * cos(phase) + 0.106 * lag))
    lifted = 0
    for d, k in SIDES:
        p.put('Tress' + k, turn(-0.067 + 0.018 * breath + 0.97 * wind, -0.27 * yaw, d * (0.034 * wave + 0.032)))
        p.put('Pendant' + k, turn(0.046 * sin(cycle + 0.92) + 0.19 * wind, 0, d * (0.11 + 0.043 * wave)), True)
        for i in range(1, 5):
            phase = cycle - 0.57 * i + d * 0.625
            if i == 1:
                p.put(
                    'Ribbon1' + k,
                    turn(
                        0.061 + wind + 0.21 * force + 0.055 * sin(phase),
                        0,
                        d * (0.111 + 0.108 * wind) + 0.096 * sin(phase) + 0.19 * slash,
                    ),
                    True,
                )
            else:
                p.put(
                    'Ribbon' + str(i) + k,
                    turn(0.078 * sin(phase) + 0.046 * cos(phase * 2), 0, 0.119 * cos(phase) + 0.119 * slash),
                )
        # Sash ends stream behind the skirt. Start each wave at the knot
        # and let it propagate down the separate, progressively lighter ties.
        for i in range(1, 4):
            phase = cycle - 0.67 * i + 0.81 * d
            swing = 0.099 * sin(phase) + 0.077 * force
            if i == 1:
                p.put(
                    'Sash1' + k,
                    turn(
                        0.078 + 0.627 * wind + 0.205 * force + 0.041 * sin(phase),
                        0.28 * slash - 0.103 * d,
                        d * (0.033 + 0.188 * force + 0.038 * wave + (0.523 if ride else 0)),
                    ),
                )
            else:
                p.put(
                    'Sash' + str(i) + k,
                    turn(swing + 0.112 * wind, 0.24 * slash + 0.127 * cos(phase), d * 0.14 * sin(phase)),
                )
        forward = cos(cycle + 0.61) * d if run else 0
        angle = 0.059 + wind * 0.491 - 0.23 * forward
        if ride:
            angle = -0.14
        knee = p.rot['Hips'].inverted() @ (p.loc['Calf' + k] - p.loc['Hips'])
        fold = -atan2(max(0, knee.z - (0.053 if run or dash else 0.113)), 0.202 - knee.y)
        if ride:
            fold = -0.96
        lifted = min(lifted, fold)
        p.put(
            'Fold' + k,
            turn(
                fold,
                d * 0.029 + 0.091 * slash,
                d * (0.034 + 0.146 * force + (0.038 if run or dash else 0) + (0.44 if ride else 0)),
            ),
        )
        p.put(
            'Hem1' + k,
            turn(
                angle, d * 0.063 + 0.235 * slash, d * (0.036 + 0.068 * wind + 0.242 * force + (0.813 if ride else 0))
            ),
        )
        p.put('Hem2' + k, turn(0.11 * wind + 0.03 * sin(cycle + d), 0.061 * slash, d * (0.038 + 0.075 * force)))
        p.put(
            'Hem3' + k,
            turn(0.087 * sin(cycle + d - 0.88) + 0.137 * wind, 0.09 * slash, d * 0.045 * sin(cycle + 0.81)),
        )
    p.put('Train1', turn(0.09 + 0.671 * wind + 0.327 * force, 0, 0.134 * wave + 0.232 * slash))
    p.put('Train2', turn(0.057 * wave + 0.078 * wind, 0, 0.052 * sin(cycle - 0.664) + 0.11 * slash))
    p.put('Train3', turn(0.086 * sin(cycle - 1.4), 0, 0.057 * sin(cycle - 1.2)))
    flap = -1.079 if ride else -0.174 - 0.404 * force - (0.26 if run or fly else 0)
    p.put('Apron1', turn(min(flap, lifted - 0.082), 0.053 * wave, 0.149 * wave + 0.224 * slash))
    p.put('Apron2', turn(0.041 * breath + 0.117, 0, 0.052 * sin(cycle - 0.85)))
    p.put('Apron3', turn(0.057 * sin(cycle - 1.2), 0, 0.014 * wave))
    return p


def animate(actor):
    actor.animation_data_create()
    clips = [
        ('Idle', 216, 9),
        ('Run', 32, 2),
        ('Cut', 19, 1),
        ('Return', 19, 1),
        ('Cleave', 19, 1),
        ('Raise', 27, 1),
        ('Thrust', 27, 1),
        ('Sweep', 27, 1),
        ('Ward', 27, 1),
        ('Dodge', 10, 1),
        ('Fly', 138, 6),
        ('Ride', 66, 3),
    ]
    for name, frames, step in clips:
        clip = bpy.data.actions.new(name)
        clip.use_fake_user = True
        actor.animation_data.action = clip
        prev = {}
        for frame in range(0, frames + 1, step):
            action(actor, name, frame / frames).key(actor, frame, prev)
        for channel in clip.fcurves:
            for key in channel.keyframe_points:
                key.interpolation = 'LINEAR'
    actor.animation_data.action = bpy.data.actions['Idle']
    bpy.context.scene.frame_start = 0
    bpy.context.scene.frame_end = 216
    bpy.context.scene.frame_set(1)
