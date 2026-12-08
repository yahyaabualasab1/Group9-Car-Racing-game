"""Synthesize original ambient electronic music and UI cues at 22,050 Hz."""
from pathlib import Path
import wave
import numpy as np

ROOT = Path(__file__).resolve().parents[1] / "assets/audio"
RATE = 22050
TAU = 2 * np.pi


def wav(path, samples):
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as out:
        out.setnchannels(samples.shape[1] if samples.ndim == 2 else 1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes((np.clip(samples, -1, 1) * 32760).astype("<i2").tobytes())


def music(name, bpm, chords, root, energy):
    beat = int(round(RATE * 60 / bpm))
    length = beat * 32
    mix = np.zeros((length, 2))
    rng = np.random.default_rng(bpm)

    def put(signal, when, pan=0.0):
        at = (int(when * beat) + np.arange(len(signal))) % length
        mix[at] += np.column_stack((signal * (1-pan*.35), signal * (1+pan*.35)))

    for bar in range(8):
        chord = chords[(bar // 2) % len(chords)]
        t = np.arange(beat * 5) / RATE
        envelope = np.minimum(1, t * 2.4) * np.minimum(1, (t[-1] - t) * 2.2)
        for index, offset in enumerate(chord):
            hz = root * 2 ** (offset / 12)
            pad = (np.sin(TAU*hz*t) + .42*np.sin(TAU*hz*2.004*t) + .25*np.sin(TAU*hz*3*t)) * envelope
            put(.017*pad, 4*bar, (index-1.5)*.36)
        for pulse in range(8):
            t = np.arange(int(.44*beat)) / RATE
            hz = root * .5 * 2 ** (chord[0]/12)
            throb = (np.sin(TAU*hz*t) + .22*np.sin(TAU*hz*2*t)) * (1-np.exp(-t*120)) * np.exp(-t*17)
            put(throb*.124*energy, bar*4+pulse*.5)
        for step in range(16):
            if step % 4 in (1,2):
                t = np.arange(int(.68*beat)) / RATE
                hz = root * 4 * 2 ** (chord[(step+bar)%4]/12)
                bell = (np.sin(TAU*hz*t) + .34*np.sin(TAU*hz*2.002*t))*(1-np.exp(-t*260))*np.exp(-t*9)
                start = bar*4+step*.25
                put(bell*.041, start, (-1)**step*.70)
                put(bell*.017, start+.375, (-1)**(step+1)*.70)
            t = np.arange(int(.085*RATE))/RATE
            noise = rng.uniform(-1, 1, len(t))
            shimmer = np.diff(noise,prepend=noise[0]) * (1-np.exp(-t*500))*np.exp(-t*55)
            put(shimmer*.021*energy, bar*4+step*.25, (-1)**step*.54)
        for step in range(4):
            t = np.arange(int(.28*RATE))/RATE
            drum = np.sin(TAU*(47*t + 1.38*(1-np.exp(-37*t)))) * (1-np.exp(-t*600))*np.exp(-t*16)
            put(drum * (0.20 if step % 2 == 0 else 0.13)*energy, bar*4+step)
            if step % 2:
                s = np.arange(int(.14*RATE))/RATE
                clap = (rng.uniform(-1,1,len(s)) + .42*np.sin(TAU*184*s))*(1-np.exp(-s*180))*np.exp(-s*35)
                put(clap*.084*energy,bar*4+step,.15)
    wav(ROOT / "music" / f"{name}.wav", mix)


def cue(name, notes):
    t = np.arange(int(RATE * (len(notes)*.079 + .135))) / RATE
    signal = np.zeros_like(t)
    for i, hz in enumerate(notes):
        part = t - i*.079
        active = np.maximum(part,0)
        signal += (np.sin(TAU*hz*active)+.18*np.sin(TAU*hz*2.001*active)) * (1-np.exp(-active*400))*np.exp(-active*38) * (part>=0)
    wav(ROOT / "sfx" / f"{name}.wav", signal*.22)


if __name__ == "__main__":
    music("night_grid", 106, [(0,3,7,10),(-4,0,3,7),(-2,2,5,9),(-5,-2,2,5)], 146.83, .72)
    music("redline", 142, [(0,3,7,12),(-2,1,5,10),(-5,-2,2,7),(-4,0,3,8)], 130.81, 1.0)
    music("afterglow", 92, [(0,4,7,11),(-3,0,4,7),(-5,-1,2,5),(-7,-3,0,4)], 164.81, .55)
    for name, notes in {
        "hover":[740], "press":[292,389], "navigation":[380,520], "confirm":[391,523,659],
        "open":[315,480], "close":[480,300], "error":[221,173], "success":[480,640],
        "vehicle":[343,480], "paint":[565,720], "copy":[680,900], "join":[390,570,770],
        "ready":[440,660], "countdown":[440], "notification":[590,740], "finish":[392,520,700],
        "victory":[440,554,660,880], "defeat":[440,370,293], "message":[523,784],
    }.items():
        cue(name,notes)

