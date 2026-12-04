# ledgequest_staircase
MATLAB version of the stereo ledge test (QUEST staircase), now with optional Tobii eye tracking.

## Rigs
`rigSettings.m` holds the display and eye-tracking settings for each rig. The stimulus is defined in
degrees (dot size, dot density, cross size), taken from the original rig, so both rigs show the same stimulus.

| | old | flicker |
|---|---|---|
| Monitors (per eye) | 1920x1200, 52 cm wide | 3840x2160, 69.9 cm wide |
| Viewing distance | 47 cm | 62 cm |
| One pixel | 118.9 arcsec | 60.6 arcsec |
| Dots | 8000 x 4 px | 7497 x 8 px |
| Offsets file | C:\projects\monitorOffsets.mat | C:\projects\monitorOffsets_flicker.mat |
| Eye tracker | none | Tobii Pro Fusion, 120 Hz (via Titta) |

## Requirements (flicker rig)
- MATLAB (64-bit), Psychtoolbox 3.0.19+, GStreamer
- Titta (https://github.com/dcnieho/Titta) on the MATLAB path, Microsoft Visual C++ Redistributable x64

## Before each session (flicker rig)
1. Calibrate the tracker in Tobii Pro Eye Tracker Manager, through `window-mirror`.
2. Run `ledgeTest` and choose rig `flicker`, eye tracking `1`.

## One-time setup on a new rig
1. `alignEyes` - makes the per-eye offsets file.
2. `gazeCheck` - checks gaze accuracy and whether gaze must be mirrored (`rig.et.mirrorGazeX`).

## Fixation (eye tracking on)
The cross stays up for at least 1 s and until the last 150 ms of gaze passes the same rules as the
flicker experiment: all samples valid for both eyes; each eye within 1.0 deg (diameter) of its own mean;
the binocular mean within 2.5 deg (diameter) of the cross. After 10 s a reminder is shown and fixation starts again.
Space = experimenter bypass, Esc = end the session (data so far are saved).

## Output (ledgeTest_staircase/ledgeTestData)
- `*_stair_trials_*.csv` - one row per trial; new columns FixAchieved, FixBypassed, FixTimeouts, FixTimeS,
  FixMeanErrDeg, FixSpreadLDeg, FixSpreadRDeg
- `*_staircase_summary_*.csv` - threshold; new columns Rig, EyeTracking, ArcsecPerPixel, Escaped
- `*_gaze.mat` - all gaze samples plus event messages (FIX_ON, FIX_OK, FIX_TIMEOUT, FIX_BYPASS,
  STIM_ON with disparity, RESPONSE), saved by Titta
- `*.png` - staircase plot

## Depth direction
Positive disparity draws the upper half crossed on the monitor; the mirrors reverse it, so the subject sees the
LOWER half in front and "down" is scored correct. Checked on the flicker rig (lower looked closer).
