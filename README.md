# Gaze cursor viewer

Shows images and videos full-screen and draws the participant's gaze on top of
them **in real time** — the eye behaves like a mouse cursor.

Useful for demos, for checking calibration quality at a glance, and for
building and testing a stimulus set before a real experiment. Built on
Psychtoolbox and the EyeLink toolbox, following the same structure and
conventions as the eye-tracking experiment in
[chunking-pointers](https://github.com/Pessegir/chunking-pointers).

## Quick start

1. Paste images and/or videos into `stimuli/`.
2. Open MATLAB and run:

```matlab
run('runGazeCursor.m')
```

3. Enter a session ID at the prompt. Calibrate. Look at pictures.

**No eye tracker attached?** It still runs — the mouse pointer stands in for the
eye, so you can build and check your whole stimulus set at your desk. No setting
to change; it detects the missing tracker and falls back automatically.

## Keys during presentation

| Key | Action |
| --- | --- |
| `SPACE` / `→` | next stimulus |
| `←` | previous stimulus |
| `ESC` | quit and save |
| `P` | pause |
| `C` | recalibrate, then drift correct |
| `D` | drift correct only |
| `G` | show / hide the gaze cursor |
| `T` | show / hide the gaze trail |
| `H` | show / hide the operator HUD |

`C` and `D` return to the same stimulus afterwards rather than skipping it.

## Pacing

By default **nothing advances on its own.** Each picture stays up until you press
a key, and a video that reaches its end holds its last frame — with the gaze
cursor still live over it — rather than jumping to the next stimulus. So you can
sit on anything for as long as it stays interesting, and a video ending never
yanks the picture away at the moment you were watching where the gaze went.

For a hands-off slideshow instead, set `advanceMode = 'time'` and
`slideshowSeconds` in `runGazeCursor.m`. Videos then advance when they finish.

## What you see

- A **ring** at the current gaze position. Hollow by default so it does not
  cover the thing being looked at — the whole point is to see *what* they are
  looking at, and a filled dot hides exactly that.
- A **fading trail** of the last ~0.75 s of gaze, which makes saccades and
  fixation clusters readable live rather than only in an offline scanpath plot.
- The ring turns **orange** during a blink, while the last known position is
  being held rather than freshly measured.
- A red **NO EYE SIGNAL** banner once tracking is genuinely lost (the cursor
  disappears at the same moment).

## Configuration

Everything you would want to change is in one block at the top of
`runGazeCursor.m`, grouped and commented. The settings people actually reach
for:

| Setting | Default | Notes |
| --- | --- | --- |
| `useEyeTracker` | `true` | `false` forces mouse mode |
| `advanceMode` | `'key'` | `'key'` = nothing advances on its own. `'time'` = slideshow |
| `slideshowSeconds` | `8` | only used when `advanceMode = 'time'` |
| `fitMode` | `'fit'` | `fit` / `fill` / `native` / `stretch` |
| `calibrationProportion` | `0.70` | how far out calibration targets sit. **Lower this if calibration fails** |
| `calibrationType` | `'HV9'` | `'HV5'` drops the four corner points |
| `stimulusScale` | `1.0` | shrink the picture to sit inside the calibrated area |
| `cursorStyle` | `'bullseye'` | `ring` / `bullseye` / `dot` / `crosshair` |
| `cursorSizePx` | `46` | outer diameter |
| `trailLength` | `45` | gaze points in the tail; `0` disables |
| `smoothAlpha` | `0.35` | display smoothing only — never touches logged or EDF data |
| `shuffleOrder` | `false` | randomise presentation order |
| `debugWindow` | `false` | small window instead of fullscreen, for development |

## Output

Written to `data/<sessionId>/`:

- **`<sessionId>_gaze.csv`** — one row per presented frame:

  | column | meaning |
  | --- | --- |
  | `stimIndex`, `stimName`, `stimType` | which stimulus |
  | `frame`, `tSec` | frame number and time since stimulus onset |
  | `gazeXraw`, `gazeYraw` | gaze in screen pixels, exactly as the tracker reported it |
  | `gazeXsmooth`, `gazeYsmooth` | where the cursor was actually drawn |
  | `valid` | 1 = fresh sample, 0 = held or missing |
  | `imgU`, `imgV` | 0–1 position within the displayed image |
  | `imgPxX`, `imgPxY` | gaze in **source image pixels** |

  `imgPxX`/`imgPxY` are the screen-independent ones: they mean the same thing
  regardless of monitor, resolution or fit mode, so they are what to use for
  AOIs. They are `NaN` when gaze fell outside the picture (in the letterbox, or
  off screen) — which is honest, since there was nothing there to look at.

- **`<sessionId>_gaze.mat`** — the same table, plus `stimuli` and a `meta` struct
  with the screen geometry, options and tracker settings.

- **`<prefix><sessionId>.edf`** — the full-rate EyeLink recording, pulled off the
  Host PC. This is the real data: every sample, plus events, and messages
  marking each stimulus:

  ```
  STIM_ONSET <index> <type> <name>
  STIM_RECT <left> <top> <right> <bottom>
  STIM_SOURCE_SIZE <width> <height>
  STIM_OFFSET <index> <type> <name>
  ```

  `STIM_RECT` and `STIM_SOURCE_SIZE` are what let an offline analysis redo the
  screen→image mapping from the EDF alone, at the full sample rate.

Recording starts and stops per stimulus, so the EDF has clean trial boundaries
that Data Viewer can segment on.

## Layout

```
runGazeCursor.m           entry point — all options live at the top
setupGazeCursorPath.m     puts code/ on the MATLAB path
stimuli/                  paste your images and videos here
data/                     one folder per session
code/
  loadStimulusList.m      scans stimuli/, sorts, filters
  openViewerWindow.m      opens the PTB window
  loadImageTexture.m      reads any image format into a texture
  fitRectToScreen.m       aspect-preserving placement
  presentStimulus.m       the frame loop — one function for images and video
  gazeSourceInit.m        picks EyeLink or mouse
  gazeSourceSample.m      one sample per frame: eye selection, blinks, smoothing
  drawGazeCursor.m        the cursor and its trail
  gazeTrail*.m            ring buffer for the trail
  gazeLog*.m              per-frame record → CSV + MAT
  viewerKeys*.m           edge-triggered key handling
  drawViewerOverlay.m     HUD and the no-signal banner
  showMessage.m           centred text screens
  eyelink/                EyeLink helpers, adapted from ../exp_2_eyeTracking
```

## Calibration

**If calibration or validation will not complete, lower `calibrationProportion`.**
This is the setting that decides whether calibration is pleasant or impossible.

```matlab
calibrationProportion = 0.70;   % how far out the targets are spread
```

It controls how far from centre the calibration targets sit, as a proportion of
the screen. At `1.0` they sit at the physical edge of the display, where the eye
is rotated far enough off-axis that the eyelid starts to cover the pupil and the
corneal reflection slides off the cornea — so the tracker frequently cannot
accept the point at all. EyeLink's own default is about `0.88`. `0.70` is
comfortable on most setups; drop to `0.6` or `0.55` if edge targets are still a
fight.

The dot **count** is the second lever, not the first:

| | Points | Where they sit |
| --- | --- | --- |
| `HV9` (default) | 9 | 3×3 grid — **includes the four diagonal corners** |
| `HV5` | 5 | centre + four edge midpoints — no corners at all |

`HV9` fits better off-centre, so it stays the default. If calibration is still
hard after lowering `calibrationProportion`, switch to `HV5` — dropping the
diagonal corners removes the four hardest positions outright.

### Keeping the picture inside the calibrated area

Gaze **outside** the calibrated area is extrapolated, not measured, so the cursor
drifts off out there. Calibrating over the central 70% while drawing pictures
across 100% of the screen means the outer band of every image is extrapolated —
the cursor reads true in the middle of a photo and visibly wrong at its edges.

`stimulusScale` is how you avoid that:

```matlab
stimulusScale = 1.0;    % 1.0 = full screen; set ≈ calibrationProportion to match
```

Setting it to roughly `calibrationProportion` puts the whole picture inside the
calibrated region, so the cursor is honest everywhere on it. The cost is a
smaller picture with background around it. It ships at `1.0` because a
full-screen image looks better and, for just watching where someone looks, edge
accuracy usually does not matter.

`02_corner_targets.png` in `stimuli/` is the quick check: if the centre target
reads true and the edge ones do not, your calibrated area is smaller than your
picture.

## Other notes on accuracy

- **The calibration background matches the stimulus background.** Pupil size
  follows luminance and the apparent pupil centre shifts as the pupil dilates,
  so calibrating at one brightness and recording at another biases every gaze
  coordinate. Both are driven from `bgLevel`.
- **Drift correct when it looks off.** Press `D`. If the cursor starts sitting
  consistently above or left of what the participant is plainly looking at, that
  is drift, not a broken tracker.
- **Judge accuracy fullscreen only.** In `debugWindow` mode gaze is still in
  screen coordinates, so the cursor is offset by wherever the window happens to
  sit.

## Requirements

- Psychtoolbox-3 (developed against 3.0.19.14)
- SR Research EyeLink Developers Kit + EyeLink toolbox, for real gaze.
  Without it the viewer runs in mouse mode.
- Video playback uses Psychtoolbox's GStreamer support.

Nothing here is timing-critical — no measurement is made against the clock — so
Psychtoolbox's sync tests are skipped (`skipSyncTests = 1`). If PTB complains
about timing on your machine, you can ignore it.

## License

[MIT](LICENSE). Author: Nurullah Ertaş, Sabancı University.
