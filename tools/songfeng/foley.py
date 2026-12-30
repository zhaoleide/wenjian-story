"""Render the game's original non-musical Foley with filtered noise and physical transients."""

from pathlib import Path
import numpy as np
from scipy import signal
from scipy.io import wavfile

DEST = Path(__file__).resolve().parents[2] / "output/songfeng/audio"
DEST.mkdir(parents=True, exist_ok=True)
rng = np.random.default_rng(14024)
SR = 44100


def clock(seconds):
    return np.arange(round(SR * seconds)) / SR


def noise(t, lo, hi):
    raw = rng.normal(0, 1, len(t))
    filtered = signal.sosfilt(signal.butter(2, [lo, hi], "band", fs=SR, output="sos"), raw)
    return filtered / max(0.00001, np.std(filtered))


def arc(t, a, w):
    return np.exp(-(((t - a) / w) ** 2))


def ring(t, freq, tau):
    return np.sin(2 * np.pi * freq * t) * np.exp(-t / tau)


def thud(t, start, rest, speed):
    return np.sin(2 * np.pi * t * (rest + start * np.exp(-speed * t)))


def strike(t, hz, length):
    out = np.zeros_like(t)
    for k, ratio in enumerate((1, 1.413, 1.988, 2.633, 3.192, 3.639, 4.874, 5.862)):
        out += ring(t, ratio * hz, length / (1 + k * 0.51)) * (1 / (1 + 0.242 * k))
    return out


def save(name, track, air=0.0):
    dry = track.copy()
    for i in range(7):
        shift = int(SR * (0.024 + i * 0.0194 + rng.uniform(0, 0.009)))
        if shift >= len(dry):
            continue
        track[shift:] += dry[:-shift] * air / (1.3 + i * 0.85)
    track *= np.minimum(1, np.arange(len(track)) / 84) * np.minimum(1, np.arange(len(track))[::-1] / 811)
    track = np.tanh(0.91 * track / max(0.001, np.percentile(np.abs(track), 99.79)))
    wavfile.write(str(DEST / (name + ".wav")), SR, (np.clip(track, -1.0, 1.0) * 27923).astype("<i2"))


for k in range(3):
    t = clock(0.419 + k * 0.03)
    sweep = (noise(t, 197, 1113) + 0.42 * noise(t, 2251, 5143)) * arc(t, 0.118, 0.077)
    edge = thud(t, 1287 - k * 42, 319, 9.1) * arc(t, 0.119, 0.051) * 0.787
    weight = noise(t, 63, 224) * arc(t, 0.161, 0.13)
    save("edge" + str(k), sweep + edge + weight * 0.607 + strike(t, 1153 + k * 21, 0.064) * 0.081, 0.21)
t = clock(0.529)
save(
    "strike",
    3.01 * thud(t, 161, 61, 36.0) * np.exp(-25 * t)
    + 1.03 * noise(t, 257, 2713) * np.exp(-28 * t)
    + 1.212 * noise(t, 4588, 9795) * np.exp(-121 * t)
    + strike(t, 911, 0.107) * 0.492,
    0.224,
)
t = clock(0.689)
save(
    "gust",
    noise(t, 160, 1884) * arc(t, 0.161, 0.111)
    + thud(t, 422, 174, 5.71) * arc(t, 0.184, 0.104) * 0.344
    + noise(t, 65, 284) * arc(t, 0.278, 0.201) * 0.61,
    0.213,
)
t = clock(0.913)
save(
    "jade",
    0.75 * strike(t, 1720, 0.254)
    + noise(t, 6000, 10583) * np.exp(-41 * t) * 0.145
    + noise(t, 1881, 2341) * arc(t, 0.29, 0.147) * 0.072,
    0.263,
)
t = clock(1.039)
save(
    "heavy",
    thud(t, 105, 39, 37.0) * np.exp(-6.5 * t) * 2.36
    + noise(t, 51, 211) * np.exp(-4.46 * t) * 1.91
    + noise(t, 211, 2211) * np.exp(-9.4 * t)
    + noise(t, 3784, 6922) * np.exp(-29 * t)
    + strike(t, 286, 0.14) * 0.614,
    0.373,
)
t = clock(0.866)
save(
    "focus",
    noise(t, 792, 2190) * arc(t, 0.386, 0.271) * 0.461
    + np.sin(2 * np.pi * t * (309 + 891 * t)) * arc(t, 0.402, 0.221) * 0.21
    + noise(t, 95, 482) * arc(t, 0.449, 0.283)
    + strike(t, 724, 0.2) * 0.268,
    0.339,
)
t = clock(0.279)
save(
    "step",
    noise(t, 144, 693) * np.exp(-24 * t)
    + 0.27 * noise(t, 1896, 5110) * np.exp(-15 * t)
    + thud(t, 93, 81, 37.0) * np.exp(-34 * t),
    0.078,
)
t = clock(0.339)
save("tap", strike(t, 1154, 0.053) * 0.65 + noise(t, 315, 4589) * np.exp(-81 * t) * 0.616, 0.106)
t = clock(11.68)
wind = noise(t, 119, 775) * (0.31 + 0.071 * np.sin(2 * np.pi * t * 0.371))
leaves = noise(t, 2124, 6522) * (0.039 + 0.014 * np.sin(2 * np.pi * t * 0.673))
save("breeze", wind + leaves)

# Five air cuts open, then pass through a compressed rush of wind.
t = clock(0.831)
pierce = np.zeros_like(t)
for i in range(5):
    launch = 0.062 + 0.024 * i
    phase = np.maximum(0.0, t - launch)
    hiss = noise(t, 2510 + 190 * i, 8810) * 0.231 + noise(t, 440, 1771) * 0.423
    pierce += (hiss + thud(phase, 2107 - 196 * i, 557, 16.4) * 0.34) * arc(t, launch + 0.052, 0.051)
pierce += 0.39 * noise(t, 72, 410) * arc(t, 0.197, 0.143)
save("quills", pierce, 0.293)

# A short glassy scatter at the end of each of the two sweeps.
t = clock(1.067)
spray = np.zeros_like(t)
for start in rng.uniform(0, 0.26, 19):
    phase = np.maximum(0.0, t - start)
    spark = ring(phase, rng.uniform(3091, 7781), rng.uniform(0.017, 0.109))
    spray += spark * rng.uniform(0.067, 0.181)
spray += (noise(t, 873, 4167) * 0.178 + noise(t, 124, 642) * 0.49) * arc(t, 0.097, 0.107)
save("rime", spray, 0.37)

# Rapid blade impacts and the larger shock of the last seal.
t = clock(1.438)
toll = 2.714 * thud(t, 177, 43, 32) * np.exp(-5.4 * t)
toll += noise(t, 47, 199) * 1.46 * np.exp(-4.51 * t)
toll += strike(t, 341, 0.391) * 0.72
toll += noise(t, 317, 3931) * (0.896 * np.exp(-29 * t) + 0.288 * arc(t, 0.263, 0.262))
for delay in [0.062, 0.148, 0.21, 0.29]:
    toll += noise(t, 340, 2610) * arc(t, delay, 0.015) * 0.393
save("verdict", toll, 0.484)

# Original impact recordings synthesized as aperiodic collisions. The guard
# and the tip have independent inharmonic resonances, a few ms out of phase.
t = clock(0.857)
steel = noise(t, 1780, 11610) * np.exp(-92 * t) * 1.77 + noise(t, 216, 1801) * np.exp(-33 * t)
for n, ratio in enumerate((1.0, 1.758, 2.39, 3.091, 4.814, 6.591)):
    for delay, hz in ((0.0, 1097.0), (0.013, 791.0)):
        lag = np.maximum(0.0, t - delay)
        steel += 0.663 / (1.0 + 0.29 * n) * ring(lag, hz * ratio, 0.159 / (1.0 + n * 0.317))
steel += (
    thud(t, 210, 104, 48) * 1.74 * np.exp(-24 * t) + noise(t, 2616, 9302) * arc(t, 0.091, 0.041) * 0.213
)
save("clash", steel, 0.296)

# Draw the blade through cloth or a soft pelt. Two short fibres tear behind it.
t = clock(0.447)
slice0 = noise(t, 151, 1263) * 1.41 * np.exp(-27 * t) + 0.53 * noise(t, 1182, 6173) * arc(
    t, 0.037, 0.033
)
slice0 += thud(t, 186, 74, 28.0) * 2.44 * np.exp(-26 * t)
for at in [0.008, 0.052, 0.084]:
    slice0 += noise(t, 169, 3379) * arc(t, at, 0.007) * 0.689
save("cut", slice0, 0.196)

# A frozen shell breaks. Tiny chips rebound irregularly behind the first snap.
t = clock(0.813)
glass = 1.12 * noise(t, 131, 3426) * np.exp(-58 * t) + thud(t, 254, 82, 48.0) * np.exp(-27 * t)
for start in [0.0, 0.007, *rng.uniform(0.014, 0.285, 26)]:
    lag = np.maximum(0.0, t - start)
    glass += (
        ring(lag, rng.uniform(2166, 7124), rng.uniform(0.011, 0.088)) * 0.252 * np.exp(-start * 6.79)
    )
    glass += noise(t, 2710, 9865) * arc(t, start, 0.005) * 0.472 * np.exp(-start * 5.817)
save("shatter", glass, 0.241)

# Sudden ignition, then a bed of crackling sparks.
t = clock(0.794)
fire = thud(t, 154, 51, 21) * arc(t, 0.058, 0.079) * 1.43
fire += noise(t, 55, 314) * arc(t, 0.09, 0.148) + noise(t, 211, 2132) * np.exp(-6.473 * t) * 0.651
for start in rng.uniform(0.009, 0.467, 42):
    fire += (
        noise(t, 1586, 8212) * arc(t, start, rng.uniform(0.001, 0.006)) * 0.473 * np.exp(-start * 2.419)
    )
save("cinder", fire, 0.221)

# The floor heaves, individual rocks drop back with increasing separation.
t = clock(1.118)
rock = noise(t, 37, 133) * arc(t, 0.147, 0.191) * 1.81 + thud(t, 123, 44, 14) * np.exp(-5.0 * t) * 1.49
rock += noise(t, 256, 1931) * np.exp(-24 * t)
chatter = noise(t, 794, 5941) + noise(t, 88, 614) * 1.76
for start in [0.011, 0.043, *rng.uniform(0.031, 0.701, 27)]:
    rock += chatter * arc(t, start, rng.uniform(0.005, 0.017)) * 0.73 * np.exp(-start * 3.96)
save("quake", rock, 0.341)

# Electric arc for the thunder step. Three rapid transients with a short hiss.
t = clock(0.489)
bolt = noise(t, 367, 9448) * np.exp(-12.7 * t) * 0.411
for at in [0.0, 0.014, 0.051]:
    bolt += noise(t, 184, 4220) * arc(t, at, 0.005) + thud(t, 594, 183, 48.0) * arc(t, at + 0.016, 0.027)
save("snap", bolt, 0.218)
# Contact is separate from the swish. A second, shorter midrange knock
# carries the weight on small laptop speakers that roll off the low end.
t = clock(0.291)
mass = thud(t, 144, 79, 45) * np.exp(-28 * t) * 2.24
mass += thud(t, 263, 144, 67) * np.exp(-38 * t) * 1.81
mass += noise(t, 129, 769) * arc(t, 0.011, 0.014) * 1.07 + noise(t, 891, 4189) * np.exp(-78 * t) * 0.73
mass += noise(t, 77, 348) * arc(t, 0.054, 0.027) * 0.755
save("body", mass, 0.084)

# Rising static before a sword discharge, then a compact rip for each jump.
t = clock(0.532)
static = noise(t, 614, 5503) * arc(t, 0.251, 0.137) * 0.318
static += noise(t, 109, 637) * arc(t, 0.307, 0.151) * 0.725
static += signal.chirp(t, 93, 0.405, 1127, method="quadratic") * arc(t, 0.244, 0.132) * 0.408
for at in np.linspace(0.0, 1.0, 27):
    u = 0.02 + 0.349 * (1.0 - (1.0 - at) ** 1.61)
    static += noise(t, 505, 7397) * arc(t, u, 0.0014 + rng.uniform(0.0, 0.003)) * (0.174 + 0.517 * at)
save("gather", static, 0.197)

t = clock(0.377)
zap = noise(t, 314, 5611) * np.exp(-23 * t) + thud(t, 573, 137, 36) * arc(t, 0.025, 0.025) * 1.27
for at in [0.004, 0.012, 0.018, 0.037, 0.049, 0.091, 0.105, 0.15]:
    zap += noise(t, 834, 8399) * arc(t, at, 0.0027) * 1.4 * np.exp(-12.0 * at)
zap += noise(t, 129, 837) * arc(t, 0.056, 0.063) * 0.617
save("arc", zap, 0.273)

# A close thunderclap starts as two sharp shocks. A wider low tail rolls
# across the valley, with a few delayed reflections after the initial split.
t = clock(0.801)
crack = noise(t, 124, 1767) * np.exp(-9.1 * t) * 1.23 + noise(t, 53, 233) * arc(t, 0.112, 0.133) * 1.542
crack += noise(t, 637, 7174) * np.exp(-29.0 * t) * 1.314 + thud(t, 316, 51, 47) * np.exp(-17 * t) * 2.707
for start in [0.0, 0.014, 0.047, 0.068, 0.125, 0.211, 0.268]:
    crack += noise(t, 227, 5384) * arc(t, start, 0.007 + start * 0.083) * np.exp(-6.37 * start) * 1.413
save("clap", crack, 0.462)
t = clock(1.859)
roll = noise(t, 38, 126) * 1.58 + noise(t, 107, 338) * 0.92 + noise(t, 247, 837) * 0.39
roll *= (
    arc(t, 0.127, 0.152)
    + 0.617 * arc(t, 0.42, 0.242)
    + 0.397 * arc(t, 0.791, 0.406)
    + 0.155 * arc(t, 1.28, 0.287)
)
for start in [0.102, 0.253, 0.371, 0.616, 0.67, 0.92, 1.203]:
    roll += noise(t, 89, 797) * arc(t, start, 0.035 + start * 0.061) * np.exp(-1.967 * start) * 0.851
save("roll", roll, 0.559)

# Ivory pieces skitter inside a lacquer chest. Surface modes are inharmonic,
# with small delayed reflections so a rare drop reads above busy combat.
t = clock(1.297)
chest = noise(t, 595, 7801) * np.exp(-69 * t) * 0.86 + thud(t, 431, 107, 35) * np.exp(-35 * t)
for start in [0.0, 0.034, 0.121, 0.158, 0.213, 0.259, 0.387]:
    lag = np.maximum(0.0, t - start)
    hz = rng.uniform(1146, 2052)
    for ratio, tail in [(1.0, 0.241), (1.72, 0.377), (2.291, 0.199), (3.113, 0.099)]:
        chest += ring(lag, hz * ratio, tail) * np.exp(-5.91 * start) * 0.47 / ratio
    chest += noise(t, 1180, 7263) * arc(t, start, 0.005) * np.exp(-3.0 * start)
chest += noise(t, 1602, 10377) * arc(t, 0.234, 0.192) * 0.162
save("prize", chest, 0.317)

# Fracturing stone plate with a deeper impact and a loose metallic rattle.
t = clock(0.948)
plate = 2.16 * thud(t, 317, 68, 37) * np.exp(-12 * t) + noise(t, 82, 348) * arc(t, 0.103, 0.117) * 1.36
plate += noise(t, 420, 7692) * np.exp(-24 * t) * 1.79
for start in [0.0, 0.028, 0.065, *rng.uniform(0.085, 0.459, 20)]:
    lag = np.maximum(0.0, t - start)
    plate += (
        ring(lag, rng.uniform(796, 5703), 0.069) * 0.568 + noise(t, 404, 8397) * arc(t, start, 0.006)
    ) * np.exp(-4 * start)
save("splinter", plate, 0.352)


def stereo(name, dry, clouds, delay, wet=0.23, loop=False):
    """Keep the moving air centred. Spread only the noisy edge and distant echoes."""
    channels = []
    for side in [-1, 1]:
        channel = dry + clouds(side)
        early = channel.copy()
        for i in range(5):
            offset = round(SR * delay * (0.77 + i * 0.847 + side * 0.099 * cosine[i]))
            if offset < len(early):
                channel[offset:] += wet * early[:-offset] / (1.0 + i * 0.574)
        channels.append(channel)
    pair = np.stack(channels, axis=1)
    pair = signal.sosfilt(signal.butter(2, 31, "highpass", fs=SR, output="sos"), pair, axis=0)
    if loop:
        # Equal-power overlap produces a seamless loop without a period of quiet.
        n = round(0.35 * SR)
        u = np.linspace(0, np.pi / 2, n)[:, None]
        pair[:n] = np.sin(u) * pair[:n] + np.cos(u) * pair[-n:]
        pair = pair[:-n]
    else:
        pair[:56] *= np.linspace(0, 1, 56)[:, None]
        pair[-974:] *= np.linspace(1, 0, 974)[:, None]
    pair = np.tanh(pair * 0.887 / max(0.001, np.percentile(abs(pair), 99.873)))
    wavfile.write(str(DEST / (name + ".wav")), SR, np.round(pair * 26632).astype("<i2"))


cosine = np.cos(np.arange(5) * 2.39)
# Pressure discontinuity, a deep falling thump and secondary fractures in stone.
# Short enough for interleaved attacks but audible on small laptop speakers.
t = clock(0.752)
front = thud(t, 137, 72, 36) * np.exp(-10.3 * t) * 1.621
front += noise(t, 85, 219) * arc(t, 0.097, 0.086) * 0.613
front += noise(t, 359, 2586) * np.exp(-82 * t) * 1.463
front += thud(t, 603, 142, 96) * np.exp(-28 * t) * 0.877
front += noise(t, 171, 1037) * arc(t, 0.028, 0.007) * 0.641
stereo(
    "airbreak",
    front,
    lambda s: noise(t, 762, 7905) * np.exp(-51.0 * t) * 0.538
    + noise(t, 172, 1306) * arc(t, 0.076 + s * 0.013, 0.053) * 0.388,
    0.047,
    0.371,
)

# Stored charge rupturing. A brief dry glass-like snap, then receding sparks.
t = clock(0.471)
snap = noise(t, 777, 8307) * np.exp(-41 * t) * 0.991 + thud(t, 1197, 163, 38) * np.exp(-29 * t) * 0.643
snap += noise(t, 169, 968) * arc(t, 0.034, 0.028)


def sparks(s):
    static = np.zeros_like(t)
    for i in range(16):
        at = rng.uniform(0.003, 0.191)
        static += (
            noise(t, 1437, 9661) * arc(t, at, rng.uniform(0.001, 0.0047)) * 0.663 * np.exp(-9.11 * at)
        )
    return static


stereo("fulgur", snap, sparks, 0.033, 0.233)

# The updraft grows through the two probing strokes, then gets out of the
# way just before Judgment's third impact.
t = clock(0.931)
wind = (
    noise(t, 56, 186) * arc(t, 0.418, 0.282) * 0.649 + noise(t, 266, 1416) * arc(t, 0.762, 0.118) * 0.319
)


def gusts(s):
    go = noise(t, 196, 633) * arc(t, 0.177 + s * 0.08, 0.15) * 0.263
    for i in range(33):
        at = 0.837 - 0.674 * (1.0 - i / 33) ** 1.57 + s * 0.002
        go += noise(t, 1033, 10911) * arc(t, at, 0.0031) * 0.187 * (0.317 + i / 27)
    return go


stereo("tension", wind, gusts, 0.023, 0.193)

t = clock(3.03)
far = noise(t, 34, 119) * (
    arc(t, 0.406, 0.281) + 0.831 * arc(t, 1.14, 0.461) + 0.33 * arc(t, 1.846, 0.519)
)
far += noise(t, 142, 502) * arc(t, 0.124, 0.136) * 0.461
stereo(
    "peal",
    far,
    lambda s: noise(t, 113, 421)
    * (0.627 * arc(t, 0.513 + 0.17 * s, 0.272) + 0.289 * arc(t, 1.41 + 0.37 * s, 0.463)),
    0.171,
    0.327,
)
t = clock(6.35)


def drops(s):
    spray = noise(t, 1201, 8323) * 0.248 + noise(t, 461, 2624) * 0.339
    for j in range(739):
        i = int(rng.uniform(0, len(t) - 1937))
        u = t[:1937]
        f = rng.uniform(751.0, 3741.0)
        spray[i : i + len(u)] += (
            noise(u, f * 0.67, f * 1.29) * np.exp(-u * 126.0) * rng.uniform(0.074, 0.91)
        )
    return spray


stereo("shower", noise(t, 174, 1224) * 0.391, drops, 0.023, 0.054, True)

# An inhuman warning. Modulate a noisy air column with two uneven sets
# of vocal folds, then add reflections from the chamber walls.
t = clock(1.734)
cycles = 68 + 54 * arc(t, 0.259, 0.186) + 7 * np.sin(24 * t) + 3.3 * noise(t, 4, 23)
folds = np.cumsum(cycles) * (2 * np.pi / SR)
source = np.tanh(1.76 * (np.sin(folds) + 0.48 * np.sin(0.496 * folds)))
throat = (source + 0.47 * noise(t, 173, 1208)) * (0.81 + 0.19 * np.sin(145 * t + 3 * np.sin(t * 16)))
throat += noise(t, 81, 224) * 0.496 + (0.11 + 0.194 * arc(t, 0.512, 0.29)) * noise(t, 498, 3543)
throat *= 0.977 * arc(t, 0.23, 0.141) + 0.796 * arc(t, 0.543, 0.319) + 0.316 * arc(t, 0.93, 0.27)


def echo(side):
    delay = round(SR * (0.127 + side * 0.026))
    return (
        0.37 * np.roll(throat, delay)
        + 0.237 * np.roll(throat, delay * 2)
        + 0.191 * noise(t, 161, 799) * arc(t, 0.671, 0.466)
    )


stereo("longyin", throat, echo, 0.237, 0.342)

# The four forms have different envelopes and register. Break sounds are
# brief so long boss fights never leave a continuous high-frequency layer.
t = clock(0.397)
crackle = noise(t, 711, 10123)
streak = 0.09 * arc(t, 0.071, 0.064)
for lead in [0.004, 0.031, 0.061, 0.117, 0.153]:
    streak += arc(t, lead, rng.uniform(0.001, 0.006)) * (1.1 - lead * 3.9)
save("relay", crackle * streak + 0.54 * thud(t, 422, 111, 35) * np.exp(-t * 24), 0.43)
t = clock(0.883)
pulse = np.sin(np.cumsum((94 + 61 * arc(t, 0.092, 0.069) + noise(t, 13, 25) * 2.4) * np.pi * 2 / SR))
rasp = noise(t, 92, 469) * (0.74 + 0.26 * pulse) + 0.27 * noise(t, 581, 1744)
growl = (rasp + 0.98 * np.tanh(2.31 * pulse)) * arc(t, 0.189, 0.172)
save(
    "roar",
    growl
    + noise(t, 81, 254) * 0.772 * arc(t, 0.352, 0.246)
    + 1.39 * thud(t, 130, 53, 19) * arc(t, 0.352, 0.139),
    0.38,
)
t = clock(0.405)
save(
    "whistle",
    noise(t, 614, 3744) * arc(t, 0.046, 0.038) * 0.45
    + thud(t, 553, 773, 11) * arc(t, 0.051, 0.044) * 0.47
    + strike(t, 1363, 0.087) * 0.24,
    0.261,
)
t = clock(0.734)
ice = noise(t, 304, 3473) * np.exp(-t * 18) + 1.23 * thud(t, 209, 84, 39) * np.exp(-t * 17)
for _ in range(39):
    u = rng.uniform(0.0, 0.304) ** 1.27
    i = round(u * SR)
    ice[i:] += (
        strike(t[: len(t) - i], rng.uniform(986.0, 2824.0), 0.044)
        * rng.uniform(0.052, 0.411)
        * (1.22 - 3.0 * u)
    )
save("sleet", ice, 0.362)
# Two unpitched metal resonances and a jet of air for an engraved drop.
for name, base in [("reveal", 539.0), ("seal", 817.0)]:
    t = clock(1.19)
    stamp = strike(t, base, 0.399) + 0.61 * strike(t, base * 1.017, 0.271)
    gleam = noise(t, 631, 4943) * arc(t, 0.21, 0.141) * 0.16
    save(
        name,
        (stamp + gleam) * (0.31 + 0.69 * arc(t, 0.148, 0.241))
        + 0.17 * noise(t, 153, 407) * np.exp(-t * 12),
        0.43,
    )

# Distinct single attacks, keyed to the four windups. Unstable pressure,
# membrane decay and filtered air leave room for the hero's sword transients.
t = clock(1.913)
flutter = np.cumsum(noise(t, 12, 54)) / SR
wave = noise(t, 53, 312) * arc(t, 0.42, 0.441) + 0.263 * noise(t, 660, 7243) * arc(t, 0.771, 0.521)
shell = np.sin(2 * np.pi * (143 * t - 5 * t * t + 22 * flutter)) + 0.27 * np.sin(
    2 * np.pi * (293 * t - 13 * t * t)
)
save("conch", wave + 1.31 * shell * (1 - np.exp(-t * 22)) * np.exp(-t * 2.31), 0.481)
t = clock(1.183)
skin = thud(t, 152, 69.0, 28.0) * 1.641 + 0.62 * thud(t, 198, 112.0, 31.0) + 0.296 * noise(t, 68, 425)
hit = noise(t, 852, 5947) * np.exp(-t * 139.0) * 0.57 + strike(t, 122, 0.072) * 0.281
save("drum", skin * np.exp(-t * 6.7) + hit + noise(t, 29, 93) * arc(t, 0.32, 0.327) * 0.262, 0.31)
t = clock(1.423)
wings = noise(t, 211, 785) * arc(t, 0.243, 0.192) + noise(t, 71, 427) * arc(t, 0.527, 0.314)
cry = np.sin(
    np.cumsum(
        (867 + 422 * arc(t, 0.339, 0.162) + 193 * np.sin(t * 12.33) + 25 * noise(t, 34, 152))
        * 2
        * np.pi
        / SR
    )
)
save(
    "sunbird",
    0.439 * cry * arc(t, 0.39, 0.22)
    + 0.322 * wings
    + noise(t, 1876, 6930) * arc(t, 0.326, 0.33) * 0.124,
    0.546,
)
t = clock(1.741)
sway = np.cumsum(noise(t, 28, 117)) / SR
chime = strike(t + 0.151 * sway, 389.0, 0.39) * 0.531 + strike(t - 0.149 * sway, 615.0, 0.21) * 0.173
save(
    "orbit",
    chime
    + noise(t, 681, 2191) * arc(t, 0.119, 0.14) * 0.31
    + thud(t, 123.0, 53.0, 22.0) * np.exp(-t * 5),
    0.682,
)

# Four short material gestures. The follow-up swings and the thunder tail
# are triggered at collision by the game, even if time slows during a strike.
t = clock(0.646)
spray = noise(t, 717, 6547) * (arc(t, 0.104, 0.083) + 0.761 * arc(t, 0.272, 0.074))
slice_wind = noise(t, 126, 743) * (arc(t, 0.081, 0.056) + arc(t, 0.242, 0.058))
save("raincut", spray * 0.415 + slice_wind * 0.612 + strike(t, 1038, 0.081) * 0.12, 0.36)
t = clock(0.939)
flame = noise(t, 83, 396) * arc(t, 0.223, 0.158) + noise(t, 934, 3876) * arc(t, 0.308, 0.244) * 0.413
for i in range(16):
    flame += noise(t, 972, 7217) * arc(t, rng.uniform(0.05, 0.674), rng.uniform(0.001, 0.009)) * 0.236
save("blossom", flame + 0.867 * thud(t, 127.0, 48.0, 11.0) * arc(t, 0.201, 0.094), 0.33)
t = clock(0.841)
flutter = noise(t, 263, 4511) * 0.267 + noise(t, 89, 597) * 0.613
wing = flutter * (arc(t, 0.126, 0.092) + arc(t, 0.378, 0.115) * 0.607)
save(
    "windfeather",
    wing + strike(t, 814, 0.21) * 0.216 + noise(t, 3553, 10587) * arc(t, 0.223, 0.138) * 0.134,
    0.338,
)
t = clock(1.269)
air = noise(t, 39, 171) * np.exp(-3.62 * t) + 0.28 * noise(t, 472, 1741) * arc(t, 0.168, 0.186)
tear = noise(t, 640, 7342) * np.exp(-51.0 * t)
ground = thud(t, 196.0, 56.0, 42.0) * np.exp(-7.7 * t)
save(
    "stormseal",
    air * 0.683 + tear * 0.75 + ground * 1.236 + noise(t, 42, 191) * arc(t, 0.41, 0.291) * 0.41,
    0.513,
)

print("Foley", len(list(DEST.glob("*.wav"))), "sounds")
