"""Mix the three shots from the game's original recordings. No external audio.

Requires FFmpeg, NumPy and SciPy. Run from any working directory.
The optional --bed exports mix-bed.wav at exactly -6 dB relative to mix.wav.
"""
from pathlib import Path
from argparse import ArgumentParser
import subprocess
import numpy as np
from scipy import signal
from scipy.io import wavfile

ROOT = Path(__file__).resolve().parents[2]
SOUND = ROOT / 'Echo' / 'Christmas' / 'Sound'
OUTPUT = ROOT / 'build' / 'story'
RATE = 48000
N = 17 * RATE
a = ArgumentParser(description=__doc__)
a.add_argument('--bed', action='store_true')
a.add_argument('--stem',choices=['music','effects'])
args = a.parse_args()
OUTPUT.mkdir(parents=True, exist_ok=True)


def get(name, channels=1):
    samples = subprocess.check_output(['ffmpeg', '-nostdin', '-v', 'error', '-i', str(SOUND / name),
                                       '-ac', str(channels), '-ar', str(RATE), '-f', 'f32le', '-'])
    x = np.frombuffer(samples, dtype='<f4').astype('float64')
    return x.reshape((-1, channels)) if channels > 1 else x


def shape(x, lo=0, hi=0):
    if lo:
        x = signal.sosfilt(signal.butter(2, lo, 'highpass', fs=RATE, output='sos'), x, axis=0)
    if hi:
        x = signal.sosfilt(signal.butter(2, hi, 'lowpass', fs=RATE, output='sos'), x, axis=0)
    return x


def envelope(points, length=N):
    values = np.array(points)
    return np.interp(np.arange(length) / RATE, values[:, 0], values[:, 1])


def gain(db):
    return 10 ** (db / 20.0)


chips = {f.stem: get(f.name) for f in SOUND.glob('*.wav')}
direct = np.zeros((N, 2))
room = np.zeros_like(direct)


def cue(src, start, peak, pan=0, *, rate=1, endpan=None, lo=55, hi=0, send=.28,
        backwards=False, clip=None, fade=.02):
    x = chips[src]
    if clip:
        x = x[round(clip[0] * RATE):round(clip[1] * RATE)]
    if backwards:
        x = x[::-1]
    if rate != 1:
        x = signal.resample_poly(x, 1000, round(1000 * rate))
    x = shape(x, lo, hi)
    t = round(start * RATE)
    x = x[:N-t]
    duration = len(x) / RATE
    x *= gain(peak) / max(abs(x))
    x *= envelope([(0, 0), (.004, 1), (duration-fade, 1), (duration, 0)], len(x))
    # Equal-power motion, slightly eased at either end.
    theta = np.linspace(0, np.pi, len(x))
    position = pan + ((pan if endpan is None else endpan)-pan) * (.5-.5*np.cos(theta))
    angle = (position + 1) * (np.pi / 4)
    wet = x[:, None] * np.column_stack((np.cos(angle), np.sin(angle)))
    direct[t:t+len(x)] += wet
    room[t:t+len(x)] += wet * send


# Tilly springs up, raises the parcel, and lowers it onto the counter.
for i, at in enumerate([.25, 1.25, 2.25, 3.25, 4.25, 5.25]):
    r = (.905 if i % 2 else 1.005)
    cue('tick', at-.108/r, -15 + i*.65, .29-.05*i, rate=r, hi=7400, send=.38)
cue('powder', .075, -18, -.43, rate=1.18, endpan=.13, lo=690, hi=7600)
cue('gift', .505, -19, -.16, rate=.91)
cue('powder', 1.984, -21, -.16, rate=1.22, endpan=.05, lo=860)
cue('powder', 2.902, -23, .07, rate=1.07, lo=450)
cue('gift', 3.201, -17, -.02, rate=.815, hi=4700)
cue('powder', 4.567, -22, .42, endpan=-.32, rate=.67, lo=145, hi=4400)

# One clear latch, with a wider resonance as the cover swings open.
cue('tick', 5.416, -7, -.10, rate=.808, send=.41)
cue('gift', 5.401, -15, -.03, rate=.68, hi=2500)
cue('midnight', 5.529, -24, -.12, rate=.802, send=.86)
cue('powder', 5.552, -23, .01, endpan=-.68, rate=.83, lo=520)
cue('tick', 6.121, -15, -.45, rate=1.145, send=.4)
cue('windup', 6.857, -6.9, .20, endpan=.025, rate=.914, hi=8900, send=.37)
cue('gift', 7.941, -20, .12, rate=1.144)
# Make the luminous thread circle the listener with a reversed bell and
# a slowly widening sweep of the actual sparkle recording.
cue('glint', 7.421, -25, .62, rate=.71, endpan=-.85, hi=9800, send=.8)
cue('midnight', 7.958, -22, -.63, rate=1.012, endpan=.26, backwards=True, send=.77)
cue('glint', 8.675, -26, -.88, rate=.926, endpan=.86, backwards=True, hi=12900, send=.94)
cue('midnight', 8.787, -21, .22, endpan=.53, rate=1.013, send=1.0)
cue('powder', 9.065, -17, -.46, rate=.684, lo=270, endpan=.55, backwards=True, send=.67)
cue('plane', 9.369, -17, -.58, endpan=.8, rate=1.102, lo=105, hi=1400, send=.45)
cue('landing', 9.961, -17, .09, rate=.77, lo=48, hi=415, send=.6)
cue('midnight', 9.921, -23, .065, rate=.807, send=.95)

# Rooftops: the same sleigh passes twice, the later one lighter and farther away.
cue('glint', 10.036, -29, -.31, endpan=.77, rate=.84, hi=10500)
cue('plane', 10.241, -24, .45, rate=.552, endpan=-.48, lo=280, hi=3900)
cue('powder', 11.379, -22, -.86, endpan=-.20, rate=.825, lo=610, backwards=True)
cue('midnight', 11.963, -24.5, -.58, endpan=-.2, rate=1.213, send=1.05)
cue('glint', 11.894, -26, -.72, endpan=.41, rate=.78, hi=11200, send=.72)
cue('plane', 12.112, -22, -.67, endpan=.28, rate=.631, lo=180, hi=2300)
cue('powder', 13.802, -27, .42, endpan=.1, rate=.514, lo=465, hi=4300)
cue('plane', 14.518, -22, .51, endpan=-.38, rate=.785, lo=360, hi=6300)
cue('midnight', 15.462, -23, -.04, rate=1.013, send=.85)
cue('glint', 15.384, -31, -.3, endpan=.36, rate=.818, hi=10000, fade=.24)

# Celesta arrives with the sleigh at the 12-second downbeat of Solstice.
# Hold the previous harmony across the end, leaving the next passage out.
music = get('Solstice.m4a', 2)[2*RATE:19*RATE].copy()
music = shape(music, lo=49)
music *= envelope([(0,0), (.16,.18), (1,.52), (3.4,.56), (4.84,.43), (5.55,.34),
                   (6.78,.50), (7.1,.39), (8.8,.66), (9.65,.49), (9.94,.61),
                   (10.27,.86), (11.3,.71), (12.89,.72), (14.67,.69), (15.2,.67),
                   (15.65,.36), (15.99,0)])[:, None]
if args.stem == 'music':
    direct.fill(0)
    room.fill(0)
elif args.stem == 'effects':
    music.fill(0)
room += music * envelope([(0,.03), (14.7,.045), (15.38,.50), (16,.76)])[:, None]

# Stereo returns from short wood reflections into a longer, damped tail.
reflections = np.zeros_like(room)
for offset, left, right, swap in [(29,.42,.24,True), (52,.21,.37,False),
                                  (89,.18,.24,True), (141,.165,.138,False),
                                  (215,.108,.128,True), (325,.067,.043,False),
                                  (515,.027,.031,True)]:
    lag = int(RATE * offset / 1000)
    echoes = room[:-lag, ::-1] if swap else room[:-lag]
    reflections[lag:] += echoes * (left, right)
mix = direct + music + shape(reflections, 180, 6000)
mix *= envelope([(0,0), (.042,1), (16.27,1), (16.93,0)])[:,None]
# A gentle safety knee for isolated mechanical transients.
mix = .859 * np.tanh(mix * 1.28)
# Leave two decibels of peak headroom for the AAC encode.
mix *= gain(4.1) if args.stem else min(gain(5.8), gain(-2) / np.max(np.abs(mix)))
if args.bed:
    mix *= gain(-6)
target = OUTPUT / ('mix-bed.wav' if args.bed else 'mix.wav')
if args.stem:
    target = OUTPUT / ('minute-' + args.stem + '.wav')
    mix = np.clip(mix, -.92, .92)
wavfile.write(target, RATE, np.rint(mix * 32767).astype('<i2'))
print(target, 'stereo', RATE, 'Hz,', len(mix) / RATE, 'seconds')
