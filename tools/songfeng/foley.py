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
print("Foley", len(list(DEST.glob("*.wav"))), "sounds")
