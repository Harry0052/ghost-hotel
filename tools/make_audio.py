"""Renders every sound in assets/audio for Ghost Hotel.

All audio is synthesised from scratch by tools/audiokit.py (no samples, no
third-party recordings), so it is original and reproducible:

    python3 tools/make_audio.py          # needs numpy, scipy, soundfile

Sound effects are 16-bit mono WAV; the music loop is stereo Ogg Vorbis. The
four layers: tap (interface, a guest lifted, photos swapped), success (a guest
checked in, a memory solved, a guest moving on, a keepsake, a floor
restored), failure (a room that doesn't suit - gentle) and ambience (a slow,
cosy waltz in a minor key).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np

import audiokit as ak

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
KEY = 64  # E4
fx = ak.SFX(key=KEY, voice="kalimba", scale="minor")
low = ak.SFX(key=KEY - 12, voice="pluck", scale="minor")
bell = ak.SFX(key=KEY + 12, voice="bell", scale="major")
glass = ak.SFX(key=KEY + 12, voice="epiano", scale="major")


def mono(parts):
    return ak._mono(parts)


SOUNDS = {
    "tap": (low.tap(), dict(loud_db=-20)),
    "back": (low.back(), dict(loud_db=-20)),
    "toggle_on": (low.toggle(True), dict(loud_db=-20, max_len=0.25)),
    "toggle_off": (low.toggle(False), dict(loud_db=-20, max_len=0.25)),
    "lift": (fx.pop(4), dict(loud_db=-21, max_len=0.3, verb=0.15)),
    "swap": (low.paper(), dict(loud_db=-21, max_len=0.35)),
    "bell": (bell.bellring(), dict(loud_db=-17, max_len=1.2, verb=0.3)),
    "check_in": (mono([(fx.pickup(0), 0.0, 0.0), (fx.pickup(2), 0.08, -1.0), (fx.pickup(4), 0.16, -2.0)]), dict(loud_db=-17, max_len=0.8, verb=0.25)),
    "solved": (glass.success(), dict(loud_db=-15, max_len=1.2, verb=0.3)),
    "farewell": (mono([(glass.chime(0), 0.0, 0.0), (glass.chime(2), 0.25, -2.0), (glass.chime(4), 0.5, -3.0), (glass.chime(7), 0.8, -4.0)]), dict(loud_db=-15, max_len=2.6, verb=0.45)),
    "keepsake": (bell.star(2), dict(loud_db=-17, max_len=0.9, verb=0.3)),
    "restore": (glass.unlock(), dict(loud_db=-15, max_len=1.6, verb=0.4)),
    "buy": (fx.coin(), dict(loud_db=-18, max_len=0.6, verb=0.15)),
    "nope": (low.error(), dict(loud_db=-22, max_len=0.35)),
}

THEME = dict(
    bpm=84, root=52, mode="minor", bars=16, seed=1616, prog=[0, 3, 4, 0, 5, 3, 6, 4],
    reverb=dict(decay=1.6, bright=0.45, wet_db=-10), peak_db=-5.0,
    tracks=[
        dict(type="pad", gain=-27, send=0.5, kw=dict(cutoff=1100.0)),
        dict(type="bass", pattern="half", gain=-16),
        dict(type="arp", inst="kalimba", pattern="sparse", gain=-21, oct=1, send=0.3),
        dict(type="melody", inst="bell", style="sing", gain=-20, oct=1, send=0.35),
        dict(type="drums", pattern="bossa", gain=-27),
    ],
)


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, (raw, opts) in SOUNDS.items():
        x = ak.finish_sfx(raw, **opts)
        assert np.isfinite(x).all() and len(x) > 200, name
        ak.save_wav(os.path.join(OUT, name + ".wav"), x)
        st = ak.stats(x)
        print(f"{name:16s} {st['sec']:5.2f} {st['peak_db']:7.1f} {st['rms_db']:7.1f}")
    song = ak.Song(THEME).render()
    assert np.isfinite(song).all()
    ak.save_ogg(os.path.join(OUT, "theme.ogg"), song)
    print("theme", ak.stats(song))


if __name__ == "__main__":
    main()
