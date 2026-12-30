# t440p-unrattle

Stops the speakers of my ThinkPad T440p from rattling on Linux, and makes them
sound close to how they did from the factory.

## My setup

- ThinkPad T440p (codec Realtek ALC3232 = ALC292, subsystem `17aa:220e`)
- coreboot instead of the Lenovo BIOS
- Ubuntu 26.04, PipeWire 1.6.2, WirePlumber 0.5.13

The speakers rattled on bass and mids, and sounded thin. coreboot was not the
reason: its codec setup for the T440p is the same as in the Lenovo BIOS (I
compared the tables with two Lenovo versions). The difference is Windows. There,
Lenovo's audio driver runs Dolby software that shapes the sound and limits every
frequency band separately before it reaches these small speakers. Linux sends
the sound as it is.

This repo does the same job in PipeWire. It is made for my machine and tuned on
it. Another T440p should behave the same, with or without coreboot, but I have
not tried one. Do not use these values on a different model.

## What it does

    leveller -> EQ -> +9 dB -> limiter in 7 bands -> peak limiter (-1 dB) -> speakers

- The EQ corrects the speakers.
- The band limiters hold back a band only when it is too loud. Quiet bass
  stays, loud bass does not rattle.
- The +9 dB makes it about as loud as in Windows.
- The leveller evens out quiet and loud passages a little.
- With headphones in the 3.5 mm jack the filter is switched off.

Highest level that gets through, measured with tones at -3 dBFS:

| Hz | 140 | 234 | 328 | 468 | 656 | 1000 | 1300 |
|---|---|---|---|---|---|---|---|
| dBFS | -21.6 | -20.5 | -16.7 | -15.5 | -13.0 | -10.4 | -4.7 |

## Where the EQ comes from

The numbers are Lenovo's and Dolby's own tuning for this laptop, not my guess.
They are in the Windows audio driver that Lenovo offers for the T440p
(`n10a516w.exe`, Realtek driver 6.0.8907.1):

| Part | Source |
|---|---|
| EQ, 20 bands, left and right | Dolby preset `PCEE4_Preset_17AA220E` in `HDXLVJ.inf`, "Audio Optimizer" |
| Limits per band | the same preset, "Audio Regulator" |
| +9 dB | "Volume Maximizer" default built into the Dolby module, the preset does not set it |
| Leveller | my own approximation of Dolby Volume Leveler, music setting 4 of 10 |

The driver has the preset for two Dolby versions; I use their mean.

My own changes: EQ boost is capped at 12 dB, bass under 100 Hz is cut, and the
limits are set a little lower than Lenovo's because the filter bands overlap.
Dolby's virtual surround and dialogue enhancer are left out.

This repo has only the resulting numbers and my own code, no Lenovo, Dolby or
Realtek files. It is not made or approved by them.

## Install

    sudo apt install lsp-plugins-lv2 libspa-0.2-modules-extra python3-numpy pulseaudio-utils
    git clone https://github.com/patapovich/t440p-unrattle ~/t440p-unrattle
    cd ~/t440p-unrattle
    mkdir -p ~/.config/pipewire/filter-chain.conf.d ~/.config/systemd/user
    ./build_speaker_filter.py ~/.config/pipewire/filter-chain.conf.d/t440p-speaker.conf
    cp speaker-filter-switch.service ~/.config/systemd/user/
    systemctl --user daemon-reload
    systemctl --user enable filter-chain speaker-filter-switch
    systemctl --user restart filter-chain speaker-filter-switch

Keep the normal speaker output selected. WirePlumber puts the filter in front of
it. The filter also shows up as a second output, "T440p speakers (factory-like)";
both sound the same.

Do not hide the second output with `media.class = Audio/Sink/Internal`. I tried,
and PulseAudio apps such as Firefox went silent (PipeWire 1.6.2). After changes,
test with `paplay`, not only with `pw-play`, which kept working.

Remove:

    systemctl --user disable --now speaker-filter-switch
    rm ~/.config/pipewire/filter-chain.conf.d/t440p-speaker.conf ~/.config/systemd/user/speaker-filter-switch.service
    systemctl --user restart filter-chain

## Tuning

Change the constants at the top of `build_speaker_filter.py`, run it again and
restart `filter-chain`.

- Still rattles: lower the thresholds in `BANDS`, for example -21 to -24.
- Too loud or too compressed: lower `MAXIMIZER`.
- No levelling: run the script with `--no-leveler`.

## Why not in coreboot?

I tried. The codec has its own EQ and a limiter, and coreboot (like the Lenovo
BIOS) already turns on a 250 Hz high-pass and that limiter. But the limiter has
one band only, so the bass has to be cut all the time. Side by side, the
PipeWire filter sounded much better, so coreboot stays as it is.

## Not tested

- A real plug in the headphone jack. The switch has only been tested by hand.
- Other T440p machines and other distributions.

## License

MIT
