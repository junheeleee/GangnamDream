"""Render the opening's acoustic cues from pinned instrument takes and shipping foley.

Place the source checkouts listed below in --sources/piano and --sources/cello.
Pass --score for the long cue. Its slow middle uses the same four-bar seam at
72 and 126 seconds. The notebook plays through that seam into the coda.
"""
import argparse
import hashlib
import json
import math
import subprocess
from functools import lru_cache
from pathlib import Path

import numpy as np

from build_sample_audio_assets import find_ffmpeg, normalize_ogg_pages, stable_ogg_serial, write_wav
import build_sample_audio_assets as pipeline

pipeline.np = np
AUDIO = Path(__file__).resolve().parents[1] / 'assets/audio'
RATE = 44100
CELLO_REPO = 'https://github.com/sgossner/VSCO-2-CE/tree/440300901dfe9275fd84e0b7763af1f8443ae62e'
PIANO_REPO = 'https://github.com/sfzinstruments/SalamanderGrandPiano/tree/3382bf9496bba2486f5ab0de55a264d1dfc38404'


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def decode(path, filters='anull'):
    pcm = subprocess.check_output([str(find_ffmpeg()), '-loglevel', 'error', '-i', str(path),
                                   '-af', filters, '-ac', '2', '-ar', str(RATE),
                                   '-f', 'f32le', '-'])
    return np.frombuffer(pcm, dtype='<f4').reshape(-1, 2).copy()


def envelope(audio, attack, release):
    for frames, reverse in [(int(attack * RATE), False), (int(release * RATE), True)]:
        n = min(len(audio), frames)
        if n:
            part = audio[::-1] if reverse else audio
            part[:n] *= np.linspace(0., 1., n, dtype='float32')[:, None]
    return audio


def midi(note):
    pitch, octave = note[:-1], int(note[-1])
    return (octave + 1) * 12 + {'C': 0, 'D': 2, 'D#': 3, 'E': 4, 'F': 5, 'F#': 6,
                                 'Eb': 3, 'G': 7, 'Ab': 8, 'A': 9, 'Bb': 10, 'B': 11}[pitch]


class Render:
    def __init__(self, sources, output=AUDIO):
        self.sources = sources
        self.output = output
        self.manifest = json.loads((self.output / 'AUDIO_SOURCE_MANIFEST.json').read_text())
        self.manifest['libraries']['vsco_cello'] = {
            'provider': 'Versilian Studios / Sam Gossner and Simon Dalzell',
            'title': 'VS Chamber Orchestra Community Edition, cello section (sample cutting by Elan Hickler/Soundemote)',
            'source_type': 'real_instrument_sample', 'license': 'CC0 1.0',
            'license_url': 'https://creativecommons.org/publicdomain/zero/1.0/',
            'source_url': CELLO_REPO, 'attribution_required': False,
        }
        self.used = set()
        self.memory_samples = set()

    @lru_cache(maxsize=128)
    def instrument(self, family, note, layer):
        bases = ['B1','D2','F2','A2','C3','E3','G3'] if family == 'cello' else [
            'A2','C3','D#3','F#3','A3','C4','D#4','F#4','A4']
        base = min(bases, key=lambda n: abs(midi(n) - midi(note)))
        path = self.sources / family / (f'Strings/Cello Section/susvib/susvib_{base}_v1_1.wav'
                                         if family == 'cello' else f'Samples/{base}v{layer}.flac')
        # Resample before varispeed: the piano and string archives have different native rates.
        factor = 2 ** ((midi(note) - midi(base)) / 12)
        return path, decode(path, f'aresample={RATE},asetrate={round(RATE * factor)},aresample={RATE}')

    def note(self, mix, family, note, t, length, gain, layer=6):
        path, source = self.instrument(family, note, layer)
        self.used.add(path)
        if t < 18.35:
            self.memory_samples.add(path)
        start = round(t * RATE)
        size = min(len(source), round(length * RATE), len(mix) - start)
        sample = envelope(source[:size].copy(), .22 if family == 'cello' else .003,
                          min(.95, length * .36))
        mix[start:start+size] += sample * gain

    def instrument_rows(self):
        rows = []
        for path in sorted(self.used):
            family = path.relative_to(self.sources).parts[0]
            rows.append(dict(pack='vsco_cello' if family == 'cello' else 'salamander_piano',
                             original_file=str(path.relative_to(self.sources / family)),
                             sha256=digest(path), source_type='real_instrument_sample'))
        self.used.clear()
        return rows

    def write(self, name, mix, sources, edit, rms, derivative=None):
        target = self.output / name
        level = math.sqrt(float(np.mean(mix.astype('float64')**2)))
        mix *= min(10**(rms/20) / max(1e-8,level), .86 / max(1e-8,float(np.max(np.abs(mix)))))
        if name.endswith('.ogg'):
            subprocess.run([str(find_ffmpeg()), '-y','-loglevel','error','-f','f32le','-ar',str(RATE),
                                   '-ac','2','-i','-','-c:a','libvorbis','-q:a','5','-fflags','+bitexact',
                                   str(target)], input=mix.astype('<f4').tobytes(),check=True)
            normalize_ogg_pages(target, stable_ogg_serial(name))
        else:
            write_wav(target,mix.mean(axis=1),RATE)
        entry = dict(provenance='sample_derived_mix', sources=sources,
                     transform=edit, output_sha256=digest(target))
        if derivative:
            entry['derived_from'] = dict(file=derivative.name,sha256=digest(derivative))
        self.manifest['assets'][name] = entry

    def foley(self):
        for key, original, start, length, filters, attack, release, rms in (
            ('ink_move','page_turn',.16,.095,'highpass=f=480,lowpass=f=3800',.007,.034,-27),
            ('ink_confirm','pen_ballpoint',.15,.16,'highpass=f=220,lowpass=f=4800',.005,.05,-24),
            ('ink_close','paper_handle',.18,.22,'highpass=f=170,lowpass=f=3500',.009,.08,-25),
            ('ink_decision','pen_write',.08,.36,'highpass=f=140,lowpass=f=4000',.007,.11,-23),
            ('ktx_rail','train_interior',0,22,'highpass=f=36,lowpass=f=240',.17,.25,-33)):
            prefix = 'amb_' if key == 'ktx_rail' else 'sfx_'
            src = self.output / (prefix + original + '.wav')
            body = decode(src,filters)[round(start*RATE):round((start+length)*RATE)]
            self.write(prefix+key+'.wav',envelope(body,attack,release),
                       self.manifest['assets'][src.name]['sources'],
                       f'{src.name} {start}s + {length}s; {filters}; fades {attack}/{release}s',rms,src)
        for key, seconds, voices, rms in [
            ('loss',2.8,[('cello','D2',0.,2.8,.63,3)],-25),
            ('cold',.92,[('piano','F#4',0.,.83,.7,3),('piano','G4',.115,.80,.29,3)],-25),
            ('reveal',1.45,[('piano','A3',0.,1.45,.76,9),('piano','E4',.19,1.25,.34,6)],-23)]:
            mix = np.zeros((round(seconds*RATE),2),'float32')
            for voice in voices:self.note(mix,*voice)
            self.write('sfx_sting_'+key+'.wav',mix,self.instrument_rows(),
                       'New acoustic punctuation; independent performed sample takes and edited tails. '
                       + ', '.join(str(v) for v in voices),rms)

    def score(self):
        # 32 bars in a slow triple metre. A late eighth on the third note and
        # the empty last beat distinguish this from the other short piano loops.
        self.memory_samples.clear()
        bar = 4.5
        mix = np.zeros((150 * RATE, 2), dtype='float32')
        bass = ['D2','A2','F2','C3', 'G2','D2','A2','A2']
        harmonies = [
            ['A3','D4','E4'], ['G3','C4','E4'], ['A3','C4','F4'], ['G3','C4','D4'],
            ['G3','B3','D4'], ['F3','A3','E4'], ['E3','A3','B3'], ['E3','A3','D4'],
        ]
        phrases = [
            [('D4',.16),('A3',1.40),('C4',2.71)], [('E4',.12)],
            [('D4',.09),('C4',1.83)], [('A3',.25)],
            [('G3',.27),('A3',1.57),('E4',2.92)], [('F4',.20),('D4',2.04)],
            [('C4',.25),('B3',2.65)], [],
        ]
        for i in range(32):
            t = i * bar
            # Start and end the optional middle repeat on the same quiet D.
            phrase = i % 8 if i < 28 else [0, 2, 6, 7][i-28]
            notes = phrases[phrase]
            weight = [.84, .58, .75, .50, .68, .86, .61, .48][phrase]
            quiet = 16 <= i < 28
            if i < 28 and (i % 2 == 0 or i in [5, 13, 15]):
                self.note(mix, 'cello', bass[phrase], t+.28, 4.8 if i % 2 == 0 else 3.2,
                          (.18 if quiet else .38) * weight)
            if i >= 28:
                self.note(mix,'cello',['D2','F2','A2','D2'][i-28],t+.12,
                          5.4 if i==31 else 3.8,.38)
            if i in [2,5,9,10,13,18,22,25,28,29,30]:
                self.note(mix,'piano',harmonies[phrase][0],t+.51,3.3,.28,3)
            for n,(note,offset) in enumerate(notes):
                # Leave whole measures open as the pen, the stamp and the
                # other end of the call take the rhythmic foreground.
                if quiet and n == 1 and i % 3: continue
                self.note(mix,'piano',note,t+offset,3.9 if n==0 else 2.4,
                          weight*(.58 if quiet else .94),3 if quiet or n>0 else 6)
        self.note(mix,'piano','D4',140.1,7.1,1.08,6)
        self.note(mix,'piano','A3',141.7,6.8,.44,3)
        sources = self.instrument_rows()
        self.used = self.memory_samples.copy()
        memory_sources = self.instrument_rows()
        memory = mix[:round(18.35*RATE)].copy()
        envelope(memory,.001,1.4)
        self.write('bgm_notebook.ogg',mix,sources,
                   'An original 32-bar score by Codex. Recorded Yamaha and bowed cello, 3/4, '
                   '40 BPM. Middle hold from 126s back to 72s; notebook coda at 126s. '
                   f'Source checkouts {PIANO_REPO} and {CELLO_REPO}.',-24)
        self.write('bgm_notebook_memory.ogg',memory,memory_sources,
                   'First four bars of the same performance, 1.4s release; non-looping.',
                   -24)

    def branch_scores(self):
        # Floor and table can crossfade on any beat. Keep their four chords,
        # tempo and loop length aligned, with 3+3+2 accents on the floor.
        beat = 60 / 92
        casino = np.zeros((round(beat * 64 * RATE), 2), dtype='float32')
        roots = ['Eb2', 'Ab2', 'F2', 'Bb2']
        fifths = ['Bb2', 'Eb3', 'C3', 'F3']
        answers = ['G4', 'C4', 'A3', 'D4']
        for bar in range(16):
            chord = bar % 4
            start = 4 * bar * beat
            self.note(casino, 'cello', roots[chord], start, beat * 2.7, .66)
            if bar not in (3, 11, 15):
                self.note(casino, 'piano', fifths[chord], start + beat * 1.5, beat * .72, .55, 3)
            if 4 <= bar < 15:
                self.note(casino, 'piano', answers[chord], start + beat * 3, beat * .86, .44, 6)
            if 8 <= bar < 12:
                self.note(casino, 'cello', fifths[chord], start + beat * 2, beat * 1.8, .38)
        self.write('bgm_casino_floor.ogg', casino, self.instrument_rows(),
                   'Original 16-bar floor entrance in 4/4 at 92 bpm. Bowed bass and '
                   '3+3+2 piano accents share chord changes and loop points with the table.', -27.25)

        # One melody for the two first-kiss paths. The cello picks up the
        # piano's answer late, then both leave the last beat empty.
        bar_seconds = 3.6
        duet = np.zeros((round(32 * bar_seconds * RATE), 2), dtype='float32')
        line = ['E4', 'G4', 'D4', 'E4', 'C4', 'A3', 'D4', 'G3']
        roots = ['C3', 'E3', 'B2', 'G2', 'A2', 'F2', 'D2', 'G2']
        for bar in range(32):
            phrase = bar % 8
            start = bar * bar_seconds
            self.note(duet, 'cello', roots[phrase], start + .12, 2.9, .46)
            if bar not in (7, 15, 31):
                self.note(duet, 'piano', line[phrase], start + .61, 1.65, .68, 3)
            if phrase in (1, 4, 6):
                self.note(duet, 'piano', line[(phrase + 2) % 8], start + 2.31, 1.12, .42, 3)
            if 9 <= bar < 24 and phrase % 2:
                self.note(duet, 'cello', roots[(phrase + 2) % 8], start + 1.84, 1.50, .35)
        self.write('bgm_first_kiss.ogg', duet, self.instrument_rows(),
                   'Original 32-bar duet in 6/8. A six-beat phrase passed between bowed cello '
                   'and felt-soft Yamaha attacks, with the answer withdrawn in the last refrain.', -26)

    def casino_table(self):
        beat = 60 / 92
        mix = np.zeros((round(32 * 4 * beat * RATE), 2), dtype='float32')
        roots = ('Eb2', 'Ab2', 'F2', 'Bb2')
        fifths = ('Bb2', 'Eb3', 'C3', 'F3')
        answers = ('G4', 'C4', 'A3', 'D4')
        for bar in range(32):
            chord = bar % 4
            start = bar * 4 * beat
            # In the second chorus leave whole measures to the actual table.
            if bar in (19, 23, 26, 27, 31):
                continue
            self.note(mix, 'piano', roots[chord], start, beat * 2.2, .51)
            if bar < 16:
                self.note(mix, 'piano', fifths[chord], start + beat * 1.5, beat * .88, .40)
                if chord in (1, 3):
                    self.note(mix, 'piano', answers[chord], start + beat * 2.75, beat, .48)
            elif chord == 0:
                self.note(mix, 'piano', answers[chord], start + beat * 2, beat * 1.7, .36)
        self.write('bgm_casino_table.ogg', mix, self.instrument_rows(),
                   'Two 16-bar choruses at 92 BPM on the floor chord cycle. '
                   'Second chorus omits the walking fifth and rests for five measures. '
                   + PIANO_REPO, -24)

    def table_foley(self):
        # All offsets are seconds into a shipped recording. Four short spaced
        # contacts resolve the wheel; the rolling bed is a continuous excerpt.
        edits = (
            ('buy', 'keyboard_short', [(0.0, .15, 0.0, 1)], -23),
            ('roulette_ball', 'roulette_wheel', [(.12, .54, 0.0, 1)], -25),
            ('roulette_land', 'roulette_wheel', [
                (.38, .065, 0.0, 1), (.53, .045, .082, .68),
                (.67, .036, .15, .42), (.56, .029, .197, .25)], -23),
        )
        for name, master, contacts, rms in edits:
            src = self.output / ('sfx_' + master + '.wav')
            take = decode(src)
            frames = max(round(offset * RATE) + round(length * RATE)
                         for _, length, offset, _ in contacts)
            body = np.zeros((frames, 2), dtype='float32')
            for start, length, offset, gain in contacts:
                clip = take[round(start * RATE):round(start * RATE) + round(length * RATE)].copy()
                index = round(offset * RATE)
                body[index:index + len(clip)] += gain * envelope(clip, .002, .012)
            self.write('sfx_' + name + '.wav', body, self.manifest['assets'][src.name]['sources'],
                       f'Recorded {master} contacts (start, length, offset, gain): {contacts}', rms, src)
        paper = self.output / 'sfx_paper_handle.wav'
        contact = self.output / 'sfx_cup_set.wav'
        body = envelope(decode(paper, 'lowpass=f=2600')[round(.12*RATE):round(.46*RATE)].copy(), .012, .09)
        tap = envelope(decode(contact, 'lowpass=f=900')[:round(.09*RATE)].copy(), .002, .035)
        start = round(.072 * RATE)
        body[start:start+len(tap)] += tap * 1.8
        sources = [row for master in (paper, contact) for row in self.manifest['assets'][master.name]['sources']]
        self.write('sfx_document_stamp.wav', body, sources,
                   'Paper compression from paper_handle at .12-.46s with low-passed cup contact at .072s.', -23)

    def save(self):
        self.manifest['assets'] = dict(sorted(self.manifest['assets'].items()))
        (self.output/'AUDIO_SOURCE_MANIFEST.json').write_text(json.dumps(self.manifest,indent=2,ensure_ascii=False)+'\n')


if __name__ == '__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--sources',type=Path,required=True)
    scores=parser.add_mutually_exclusive_group()
    scores.add_argument('--sound-review',action='store_true')
    scores.add_argument('--score',action='store_true')
    scores.add_argument('--branch-scores',action='store_true')
    parser.add_argument('--output-root', type=Path, default=AUDIO)
    args=parser.parse_args()
    r=Render(args.sources,args.output_root)
    if args.sound_review:
        r.table_foley()
        r.casino_table()
    elif args.branch_scores:
        r.branch_scores()
    elif args.score:
        r.score()
    else:
        r.foley()
    r.save()
