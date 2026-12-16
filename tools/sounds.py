"""Generate the game's original stereo PCM effects with Python's standard library."""
from array import array
from math import exp, sin, pi, tau
from pathlib import Path
from random import Random
import wave

rng = Random(391)
rate = 22050
out = Path(__file__).resolve().parents[1] / "assets" / "sounds"
out.mkdir(parents=True, exist_ok=True)


def render(name, length, synth):
    samples = array("h")
    low = [0., 0.]
    for i in range(round(length * rate)):
        t = i / rate
        env = min(1, t * 90, (length - t) * 25)
        for channel in range(2):
            noise = rng.uniform(-1, 1)
            low[channel] += .085 * (noise - low[channel])
            v = synth(t, channel, noise, low[channel])
            samples.append(round(30000 * env * max(-1, min(1, v))))
    with wave.open(str(out / (name + ".wav")), "wb") as f:
        f.setparams((2, 2, rate, 0, 'NONE', 'not compressed'))
        f.writeframes(samples.tobytes())


def room(t, c, n, l):
    wind = (.12 + .08 * sin(tau * t / 4 + c)) * l
    hum = .08 * sin(tau * 55 * t) + .04 * sin(tau * (110.25 + c / 4) * t)
    creak = .035 * sin(tau * 293 * t + sin(17 * t)) * exp(-((t - 6 - c * .1) ** 2))
    return wind + hum + creak


def knock(t, c, n, l):
    v = 0
    for j, start in enumerate([0, .23, .51]):
        u = t - start - .0006 * (c != j % 2)
        if u > 0:
            v += (.5 * sin(tau * 83 * u) + .26 * sin(tau * 206 * u) + l) * exp(-17 * u)
    return v


render("night", 8, room)
render("knock", .96, knock)
render("cloth", .43, lambda t, c, n, l:
       (.48 * l + .058 * n) * sin(pi * t / .43) ** 2 * (1 + .4 * sin(48 * t + c)))
render("pulse", .78, lambda t, c, n, l:
       .47 * sin(tau * 68 * t) * (exp(-190 * (t - .1)**2) + .7 * exp(-310 * (t - .32)**2)))
render("caught", 1.25, lambda t, c, n, l:
       exp(-3.6*t) * (.48 * sin(tau * (90 * t - 22 * t * t)) + .55 * l
                       + .19 * sin(tau * (450 + 11*c) * t + 4 * sin(61*t))))
render("day", 2.5, lambda t, c, n, l:
       sum(.14 * sin(tau * f * t) * exp(-2 * (t-j*.31)) for j, f in
           enumerate((392, 493.88, 587.33, 783.99)) if t > j*.31))


def creak(t, c, n, l):
    hinge = tau * (295*t - 83*t*t) + 2*sin(49*t)
    uneven = (.65 + .35*sin(86*t + sin(31*t))) * sin(pi*t/.86)
    return (.56 + .44*c) * uneven * (.24*sin(hinge) + .11*sin(2*hinge) + .35*l)


def scratch(t, c, n, l):
    scrape = sum(exp(-680*(t-start)**2) for start in (.09, .27, .56))
    return (.48 + .52*abs(c-t/.8)) * scrape * (.60*l + .09*n + .10*sin(tau*136*t))


render("creak", .86, creak)
render("scratch", .80, scratch)
