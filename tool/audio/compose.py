"""Composes the music of Enter CG as MIDI files.

Rendered with FluidSynth and the FluidR3 GM soundfont (MIT licence).
"""
import random
from mido import Message, MetaMessage, MidiFile, MidiTrack, bpm2tempo

TPB = 480
S = TPB // 4  # a sixteenth
MAJOR = [0, 2, 4, 5, 7, 9, 11]


class Song:
    def __init__(self, bpm, key, seed=1):
        self.bpm, self.key, self.ev, self.r = bpm, key, [], random.Random(seed)

    def voice(self, ch, program, vol, pan, reverb=45):
        self.ev += [(0, 0, Message('program_change', channel=ch, program=program)),
                    (0, 0, Message('control_change', channel=ch, control=7, value=vol)),
                    (0, 0, Message('control_change', channel=ch, control=10, value=pan)),
                    (0, 0, Message('control_change', channel=ch, control=91, value=reverb))]

    def note(self, ch, step, length, pitch, vel, loose=7):
        t = max(0, int(step * S + self.r.uniform(-loose, loose)))
        v = max(1, min(127, int(vel + self.r.uniform(-6, 6))))
        self.ev += [(t, 2, Message('note_on', channel=ch, note=pitch, velocity=v)),
                    (t + int(length * S), 1, Message('note_off', channel=ch, note=pitch))]

    def deg(self, d, octave=0):
        return self.key + 12 * (octave + d // 7) + MAJOR[d % 7]

    def melody(self, ch, bar, line, octave, vel, third=False):
        """line: (step, length, degree), steps counted from the bar."""
        for s, l, d in line:
            self.note(ch, bar * 16 + s, l * .92, self.deg(d, octave), vel + (6 if s % 4 == 0 else 0))
            if third:
                self.note(ch, bar * 16 + s, l * .92, self.deg(d - 2, octave), vel - 14)

    def save(self, name):
        m = MidiFile(ticks_per_beat=TPB)
        t = MidiTrack(); m.tracks.append(t)
        t.append(MetaMessage('set_tempo', tempo=bpm2tempo(self.bpm)))
        now = 0
        for at, _, msg in sorted(self.ev, key=lambda e: (e[0], e[1])):
            t.append(msg.copy(time=at - now)); now = at
        m.save(name + '.mid')


# chords as scale degrees: root, and the tones above it
def chord(root, seventh=False):
    return [root, root + 2, root + 4] + ([root + 6] if seventh else [root + 7])


def menu():
    """Rumba: a sunny I IV V IV, guitars talking over the clave."""
    s = Song(112, 55, 3)  # G
    s.voice(0, 27, 84, 38); s.voice(1, 24, 92, 92); s.voice(2, 33, 104, 64, 15)
    s.voice(3, 12, 104, 72, 55); s.voice(4, 73, 78, 54, 60); s.voice(9, 0, 96, 64, 30)
    A = [0, 3, 4, 3]; B = [5, 1, 4, 0]
    prog = [0, 3] + A * 2 + B * 2 + A * 2 + [0, 4, 0]
    n = len(prog)
    for b, root in enumerate(prog):
        c, at, last = chord(root), b * 16, b == n - 1
        if last:
            for ch, o in ((0, 1), (1, 0)):
                for i, d in enumerate([0, 2, 4, 7]):
                    s.note(ch, at + i * .25, 14, s.deg(d, o), 74)
            s.note(2, at, 12, s.deg(0, -1), 88); s.note(3, at, 8, s.deg(7, 1), 80)
            for p, v in ((49, 34), (64, 70)): s.note(9, at, 2, p, v)
            continue
        # lead guitar figure, and its answer on the other side
        for st, k in zip([0, 2, 3, 5, 6, 8, 10, 11, 13, 14], [2, 3, 1, 2, 3, 2, 3, 1, 2, 1]):
            s.note(0, at + st, 1.7, s.deg(c[k], 1), 62 if st % 4 else 72)
        if b >= 2:
            for st, k in zip([1, 4, 7, 9, 12, 15], [0, 2, 1, 2, 0, 1]):
                s.note(1, at + st, 2, s.deg(c[k], 1), 58)
            for st, d, l in ((0, root, 4), (6, root + 4, 3), (10, root + 7, 2), (12, root + 4, 3)):
                s.note(2, at + st, l, s.deg(d, -1) if d < 9 else s.deg(d - 7, -1), 86 if st == 0 else 74, 4)
        else:
            s.note(2, at, 12, s.deg(root, -1), 70)
        # percussion
        for st in range(0, 16): s.note(9, at + st, 1, 70, (44 if st % 4 == 2 else 30 if st % 2 == 0 else 20), 3)
        if b >= 1:
            for st in (0, 3, 6, 10, 12): s.note(9, at + st, 1, 75, 46, 3)
        if b >= 2:
            for st, p, v in ((0, 64, 62), (3, 62, 44), (4, 63, 54), (6, 63, 42), (8, 64, 52), (10, 63, 66), (11, 63, 50), (14, 64, 66), (15, 64, 54)):
                s.note(9, at + st, 1, p, v, 5)
            for st in (0, 8): s.note(9, at + st, 1, 36, 52, 3)
            for st in (4, 12): s.note(9, at + st, 1, 37, 44, 3)
        if b in (9, 17):
            for i, st in enumerate((12, 13, 14, 15)): s.note(9, at + st, 1, (60, 60, 61, 61)[i], 62 + i * 8, 3)
    tune = {0: [(0, 3, 4), (3, 3, 4), (6, 2, 5), (8, 4, 4), (14, 2, 2)], 1: [(0, 3, 3), (3, 3, 5), (6, 6, 7), (14, 2, 5)],
            2: [(0, 3, 8), (3, 3, 8), (6, 2, 6), (8, 6, 4)], 3: [(0, 2, 5), (2, 2, 4), (4, 2, 3), (6, 6, 5), (14, 2, 4)],
            4: [(0, 3, 4), (3, 3, 4), (6, 2, 5), (8, 4, 7), (14, 2, 7)], 5: [(0, 3, 9), (3, 3, 7), (6, 6, 5), (14, 2, 5)],
            6: [(0, 3, 6), (3, 3, 8), (6, 2, 6), (8, 4, 4), (12, 2, 3), (14, 2, 1)], 7: [(0, 10, 5)]}
    for i, l in tune.items():
        s.melody(3, 2 + i, l, 1, 84)
        s.melody(3, 18 + i, l, 1, 86, third=True)
    reply = {0: [(0, 6, 7), (6, 2, 9), (8, 6, 7)], 1: [(2, 2, 5), (4, 2, 7), (6, 8, 8)], 2: [(0, 4, 8), (4, 2, 6), (6, 2, 8), (8, 6, 11)],
             3: [(0, 12, 9)], 4: [(0, 6, 9), (6, 2, 11), (8, 6, 9)], 5: [(2, 2, 8), (4, 2, 7), (6, 8, 5)], 6: [(0, 3, 4), (3, 3, 6), (6, 2, 8), (8, 4, 6), (12, 4, 4)], 7: [(0, 12, 7)]}
    for i, l in reply.items(): s.melody(4, 10 + i, l, 1, 70)
    s.save('menu')


def table():
    """Quieter: it must stay pleasant for a whole game."""
    s = Song(88, 60, 8)  # C
    s.voice(0, 24, 92, 44, 55); s.voice(1, 11, 74, 84, 70); s.voice(2, 32, 100, 64, 20)
    s.voice(3, 12, 84, 74, 60); s.voice(5, 4, 66, 56, 60); s.voice(9, 0, 82, 64, 35)
    P = [0, 5, 1, 4]; Q = [3, 2, 1, 4]
    prog = P * 3 + Q * 2 + P * 2 + [3, 4, 0, 0]
    n = len(prog)
    for b, root in enumerate(prog):
        c, at, tail = chord(root, True), b * 16, b >= n - 2
        if b == n - 1: continue
        if tail:
            for i, d in enumerate([0, 4, 6, 9]): s.note(0, at + i, 20, s.deg(d, 0), 60)
            s.note(2, at, 20, s.deg(0, -2) + 12, 66); s.note(1, at + 4, 18, s.deg(8, 1), 50)
            s.note(9, at, 1, 51, 30); continue
        pick = [0, 2, 3, 2, 1, 3, 2, 3] if b % 2 == 0 else [0, 3, 2, 1, 3, 2, 1, 2]
        for i, k in enumerate(pick):
            s.note(0, at + i * 2 + (.25 if i % 2 else 0), 3.4, s.deg(c[k], 0), 64 if i == 0 else 50, 9)
        if b >= 4:
            s.note(2, at, 6, s.deg(root, -2) + (12 if root < 3 else 0), 72, 5)
            s.note(2, at + 6, 2, s.deg(root + 4, -2) + (12 if root < 1 else 0), 56, 5)
            s.note(2, at + 8, 6, s.deg(root + 2, -2) + (12 if root < 3 else 0), 62, 5)
            for i, d in enumerate(c[1:]): s.note(5, at + 6 + i * .12, 7, s.deg(d, 0), 40)
        if b >= 2:
            for st in range(0, 16, 2): s.note(9, at + st + (.3 if st % 4 else 0), 1, 70, 34 if st % 4 == 2 else 22, 4)
        if b >= 8:
            for st, p, v in ((0, 64, 44), (6, 63, 32), (7, 63, 24), (10, 62, 36), (12, 64, 40), (14, 63, 30)): s.note(9, at + st, 1, p, v, 6)
            s.note(9, at + 4, 1, 37, 30, 4); s.note(9, at + 12, 1, 37, 32, 4)
    tune = {4: [(2, 2, 4), (4, 4, 7), (10, 2, 6), (12, 4, 4)], 5: [(4, 8, 5)], 6: [(2, 2, 3), (4, 4, 5), (10, 2, 4), (12, 4, 3)], 7: [(4, 8, 4)],
            8: [(2, 2, 4), (4, 4, 7), (10, 2, 8), (12, 4, 9)], 9: [(4, 8, 7)], 10: [(2, 2, 8), (4, 3, 7), (8, 2, 5), (10, 6, 3)], 11: [(2, 10, 4)]}
    for b, l in tune.items(): s.melody(3, b, l, 1, 62)
    vib = {12: [(0, 6, 7), (8, 6, 9)], 13: [(0, 8, 8)], 14: [(0, 6, 5), (8, 6, 7)], 15: [(0, 10, 6)],
           16: [(0, 6, 9), (8, 6, 11)], 17: [(0, 8, 8)], 18: [(0, 4, 7), (4, 4, 5), (8, 6, 3)], 19: [(0, 12, 4)]}
    for b, l in vib.items(): s.melody(1, b, l, 1, 60)
    for b, l in tune.items():
        if b < 8: s.melody(3, b + 16, l, 1, 60); s.melody(1, b + 16, [(x + .1, y, d - 2) for x, y, d in l], 1, 44)
    for b, l in {24: [(2, 2, 9), (4, 8, 8)], 25: [(2, 2, 9), (4, 8, 7)]}.items(): s.melody(1, b, l, 1, 50)
    s.save('table')


def jingles():
    def j(name, bpm, build):
        s = Song(bpm, 55, 2)
        s.voice(0, 12, 110, 64, 50); s.voice(1, 27, 88, 40, 45); s.voice(2, 61, 84, 84, 55); s.voice(3, 33, 100, 64, 20); s.voice(9, 0, 100, 64, 40)
        build(s); s.save(name)

    def win(s):
        for st, d in ((0, 4), (2, 7), (4, 9), (6, 11)): s.note(0, st, 2, s.deg(d, 1), 92, 2); s.note(1, st, 2, s.deg(d - 2, 1), 70, 2)
        for d in (7, 9, 11, 14): s.note(0, 8, 8, s.deg(d, 1), 88, 2)
        s.note(3, 0, 3, s.deg(4, -1), 84, 2); s.note(3, 8, 8, s.deg(0, -1), 92, 2)
        for st in (0, 2, 4, 6): s.note(9, st, 1, 63, 70, 2)
        s.note(9, 8, 2, 49, 52, 2)

    def lose(s):
        for st, l, d in ((0, 3, 7), (3, 3, 5), (6, 3, 3), (9, 9, 2)): s.note(0, st, l, s.deg(d, 1), 76, 2); s.note(1, st, l, s.deg(d - 2, 0), 62, 2)
        s.note(3, 0, 6, s.deg(3, -1), 74, 2); s.note(3, 9, 9, s.deg(0, -1), 74, 2)

    def champion(s):
        for st, l, d in ((0, 2, 4), (2, 1, 4), (3, 1, 4), (4, 4, 7), (8, 2, 5), (10, 2, 7), (12, 4, 8), (16, 2, 7), (18, 2, 8), (20, 16, 9)):
            s.note(2, st, l, s.deg(d, 1), 96, 2); s.note(2, st, l, s.deg(d - 2, 1), 80, 2); s.note(0, st, l, s.deg(d, 2), 72, 2)
        for st, d in ((0, 0), (4, 0), (8, 3), (12, 4), (16, 4), (20, 0)): s.note(3, st, 4, s.deg(d, -1), 92, 2); s.note(9, st, 1, 36, 84, 2)
        for d in (0, 2, 4, 7): s.note(1, 20, 16, s.deg(d, 1), 76, 2)
        for i, st in enumerate((24, 25, 26, 27, 28, 30, 32)): s.note(0, st, 2, s.deg([7, 9, 11, 14, 11, 14, 16][i], 1), 80, 2)
        for st in range(0, 20, 2): s.note(9, st, 1, 63 if st % 4 else 64, 72, 2)
        s.note(9, 20, 4, 49, 76, 2)

    def defeat(s):
        for st, l, d in ((0, 4, 7), (4, 2, 6), (6, 2, 5), (8, 6, 4), (14, 2, 3), (16, 4, 2), (20, 12, 0)): s.note(0, st, l, s.deg(d, 1), 74, 2); s.note(1, st, l, s.deg(d + 2, 0), 60, 2)
        for st, d in ((0, 5), (8, 3), (16, 4), (20, 0)): s.note(3, st, 6, s.deg(d, -2) + (12 if d < 3 else 0), 74, 2)

    j('hand_won', 132, win); j('hand_lost', 116, lose); j('game_won', 126, champion); j('game_lost', 104, defeat)

    def notes(name, line, program=12, bpm=120):
        s = Song(bpm, 60, 4); s.voice(0, program, 110, 64, 35)
        for st, p, v in line: s.note(0, st, 2, p, v, 0)
        s.save(name)

    notes('suit', [(0, 67, 84), (1, 74, 92)])
    notes('refuse', [(0, 48, 88), (1, 45, 84)])
    notes('tap', [(0, 76, 80)], program=115)

    s = Song(120, 43, 1); s.voice(0, 47, 127, 64, 40); s.voice(1, 12, 110, 64, 40)
    s.note(0, 0, 4, 43, 112, 0); s.note(0, 1, 4, 38, 120, 0); s.note(1, 0, 2, 55, 92, 0); s.note(1, 1, 2, 50, 96, 0)
    s.save('attack')


menu(); table(); jingles()
