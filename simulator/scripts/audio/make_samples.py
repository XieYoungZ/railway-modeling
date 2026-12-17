"""Regenerate AU01 WAVs in a checkout with NumPy. Not used at runtime."""
import base64
from hashlib import sha256
import json
from pathlib import Path
import wave

import numpy as np

HERE = Path(__file__).resolve().parent
BANK = HERE.parents[2] / "viewer/src/railBank.js"
RATE = 24000
TAU = 2 * np.pi
rng = np.random.default_rng(1066)


def write(name, data):
    with wave.open(str(HERE / f"{name}.wav"), "wb") as wav:
        wav.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        wav.writeframes(data)


def pcm(signal):
    signal = np.rint(signal * 32767)
    assert np.max(np.abs(signal)) <= 32767
    return signal.astype("<i2").tobytes()


def unit(signal):
    return signal / np.std(signal)


def band(noise, center, bandwidth):
    """Circular filter so successive playthroughs meet smoothly."""
    freq = np.fft.rfftfreq(len(noise), 1 / RATE)
    weight = np.exp(-.5 * ((freq - center) / bandwidth) ** 2)
    weight[0] = 0
    return unit(np.fft.irfft(np.fft.rfft(noise) * weight))


def diesel():
    # Six firings in two revolutions. At idle this is 360 rpm. Use an
    # integral number of cycles plus small cylinder-to-cylinder differences.
    t = np.arange(4 * RATE) / RATE
    phase = 18 * t + .035 * np.sin(TAU*.75*t) + .026 * np.sin(TAU*1.25*t)
    excitation = np.zeros_like(t)
    for i in range(72):
        start = np.searchsorted(phase, i)
        excitation[start] = [1., .82, .93, .75, .95, .87][i % 6] * rng.uniform(.85, 1.15)

    # Broad low exhaust note over a higher, rattling machinery sound.
    engine = np.zeros_like(t)
    for f, bw, gain in [(53, 17, .52), (88, 21, .44), (161, 42, .34),
                        (348, 94, .16), (880, 245, .085)]:
        kernel = np.exp(-bw*t) * np.sin(TAU*f*t)
        pulse = np.fft.irfft(np.fft.rfft(excitation) * np.fft.rfft(kernel))
        engine += gain * unit(pulse - pulse.mean())
    burst = .27 + .73 * np.exp(-6 * (phase % 1))
    noise = rng.normal(size=len(t))
    engine += burst * (.41 * band(noise, 195, 78) + .37 * band(noise, 890, 370)
                       + .14 * band(noise, 2890, 950))
    engine += .27 * band(noise, 85, 37) + .07 * band(noise, 2010, 970)
    engine = np.tanh(.60 * unit(engine))
    return .21 * unit(engine - engine.mean())


def horn():
    # Follow the project's generic RS-1 single-note horn profile.
    t = np.arange(int(1.1 * RATE)) / RATE
    attack = (1-np.exp(-42*t))**2
    release = np.exp(-13*np.maximum(0, t-.61))
    air = band(rng.normal(size=len(t)), 1500, 850)
    phase = TAU * np.cumsum(247 - 11*np.exp(-42*t) - 4*(1-release)) / RATE
    partials = [1., .8, .51, .38, .31, .22, .14, .08]
    note = sum(a*np.sin(k*phase + rng.uniform(-np.pi, np.pi))
               for k, a in enumerate(partials, 1))
    return .32 * np.tanh(unit(note)*.97 + .052*air) * attack * release * np.minimum(1., 50*(1.1-t))


def brake():
    # Continuous, lightly metallic shoe friction with a little air hiss.
    # Circular filters let even gradual braking outlast this one-second loop.
    noise = rng.normal(size=RATE)
    friction = band(noise, 1140, 175) + .45 * band(noise, 2260, 105)
    hiss = band(noise, 3450, 1350)
    return .135 * unit(np.tanh(.42 * (friction + .85 * hiss)))


def main():
    source = BANK.read_bytes()
    assert sha256(source).hexdigest() == 'e879f3a66fcaf5c5c3178816041afc5ad81bf706a55f6c8a507ccce694be3e9e'
    bank = json.loads(source[source.index(b"{"):source.rindex(b"}")+1])
    write("rolling", base64.b64decode(bank["roll"]))
    write("diesel", pcm(diesel()))
    write("horn", pcm(horn()))
    write("brake", pcm(brake()))


if __name__ == "__main__":
    main()
