# Audio and music

`GameSettings` applies and persists Master, Music and SFX volume in `user://settings.cfg`. The Master mute and zero-volume bus mute are separate. Music and SFX send into Master. Settings preview tones use their corresponding buses.

`GameAudio` is a single autoload with two Music decks and six pooled SFX players. The active score group is stable across navigation within that group. A 0.65 s overlap transitions between groups. An interrupted transition drops the old tween. Shutdown fades no new content in and flushes stopping streams before quitting.

| Original track | Use |
| --- | --- |
| `night_grid.wav` | Main Menu, Garage, Multiplayer, Race Configuration, menu Settings and FUSION AI |
| `redline.wav` | Race demo and its pause/settings overlays |
| `afterglow.wav` | Results |

The score and 19 cues were synthesized by `tools/build_phase9_audio.py`. Music uses stereo 16-bit PCM at 22,050 Hz. Cues use mono 16-bit PCM at the same sampling rate. The audio director loops the score at playback. It rate-limits rapid repeat cues, lowers hover level, and reuses a fixed player pool.

Cue files cover hover, press, navigation, confirm, open/close, error, success, vehicle, paint, copy, join, ready, countdown, notification, finish, victory, defeat, and assistant message. Call `GameAudio.cue("confirm")` from the event handler where feedback belongs. Avoid triggering one effect for every telemetry frame.

