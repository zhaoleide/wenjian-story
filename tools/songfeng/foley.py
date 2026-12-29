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

print("Foley", len(list(DEST.glob("*.wav"))), "sounds")
