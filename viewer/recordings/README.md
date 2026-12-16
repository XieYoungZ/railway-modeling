# Railway Sounds · 001

[R16-20-Train Wheels Clacking.wav](https://freesound.org/people/craigsmith/sounds/480813/) by craigsmith, Freesound, [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/), retrieved 2026-12-14. The source describes vintage sound effects. No specific locomotive identification is assumed.

Included file [480813.mp3](https://cdn.freesound.org/previews/480/480813_2524442-hq.mp3) is the site's HQ preview, not the archival WAV. SHA-256 819c1c8e3c91a27a71da692f6a3a097a0b1c75754dba2d3d0baaec309f7ffa69.

make_rail.py resamples to 24 kHz mono and extracts six dynamically accented, presence-enhanced, tapered 64 ms impacts near 2.295, 3.745, 17.605, 39.36, 38.035 and 39.74 seconds. The rolling bed uses the median spectrum with randomized phase. Wind and curve sounds are procedurally synthesized. All derived PCM is embedded in src/railBank.js for offline use.

## v0.8.5 · D 版

原六段只用于能量标定。取以下录音各四次单击，72 ms 加窗，合成共振和余响延至 200 ms。录音由 Cassiopeia sweet 于 2011-09-22 释入公有领域。

- h.ogg https://commons.wikimedia.org/wiki/File:Rail_Joint_sound_OER_HiSE.ogg SHA-256 23ac87e0e557ffc9344b36bd9769d1266f7107eaf4c8c05b210f7ecbd17dc804

- v.ogg https://commons.wikimedia.org/wiki/File:Rail_Joint_sound_OER_VSE.ogg SHA-256 ce746b93fb98445f37ab196cd5e86b030eaf3d2197d9d4992021cdbae852c984
