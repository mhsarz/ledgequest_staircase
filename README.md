# ledgequest_staircase
MATLAB version of the stereo ledge test (QUEST staircase), with optional Tobii eye tracking.

Code on the lab PC: `D:\Mahsa\ledgequest_staircase`

---

## Running a participant (flicker rig, step by step)

### A. Once at the start of the testing day
1. **Log in to your own Windows account** and open MATLAB.
2. **Check the Tobii display setup.**
   1. Open **Tobii Pro Eye Tracker Manager** and click the Pro Fusion.
   2. Check the **Display Setup** box on the Overview tab. It must be Katya's stereoscope setup (values in [Tobii display setup](#tobii-display-setup-do-not-change)). If it shows anything else, or "Unknown setup", fix it before testing (see [Troubleshooting](#troubleshooting)).
   3. **Never click "New" or edit the display setup.** It's stored on the tracker and also used by the flicker experiment.
3. **Check Windows is in Extend mode** (Windows key + P → **Extend**).
4. **In MATLAB**, go to the code folder:
   ```matlab
   cd D:\Mahsa\ledgequest_staircase
   ```
5. **Optional quick check, if anything was moved or changed on the rig:** run `gazeCheck` on yourself after calibrating (steps B4–B5). The mean error should be under about 1 deg. Today's reference: 0.74 deg mean, 0.83 deg at the centre.

### B. For each participant
1. **Seat the participant** in the chin rest and adjust the height so they look straight into the stereoscope. From now on they keep their head still in the chin rest.
2. **Check tracking.** In Eye Tracker Manager, look at the head/eyes picture on the Overview tab (position guide). Both eyes must be visible and steady. If not, adjust the chin rest height or the participant's position.
3. **Start the mirror** so the calibration dots are shown mirrored on both monitors. Run this in PowerShell:
   ```
   D:\Mahsa\WindowMirrorApp\WindowMirror.exe --both --title "Eye Tracker Manager"
   ```
   If a list of windows appears instead, pick **Eye Tracker Manager**.
   Katya's alternative does the same: Windows key + P → **Duplicate**, then run her `WindowMirror.exe` and pick the Tobii window.
4. **Calibrate.**
   1. **Maximise** Eye Tracker Manager and click **Calibrate**.
   2. Tell the participant: "Look at the centre of each dot until it disappears."
   3. On the result screen, the dots of both eyes should sit on or near each calibration cross, **especially the centre one**.
   4. If they do, click **Use calibration**. If the centre is far off, or one eye has no dots, click **Discard** and calibrate again (or use **Recalibrate left/right eye**).
5. **Close the mirror:** press **Ctrl+Alt+Q**.
   **If you used Duplicate mode**, switch back now: Windows key + P → **Extend**.
   The ledge test needs Extend.
6. **Run the practice:**
   ```matlab
   ledgeTest
   ```
   Fill in the dialog:

   | Field | Value |
   |---|---|
   | Participant ID | the participant's ID (no spaces) |
   | Practice (0) or Full Experiment (1) | `0` |
   | Include Buffer Trials (0 or 1) | as in your protocol (`0` = straight to QUEST) |
   | Rig | `flicker` |
   | Eye Tracking | `1` |

   Read the instructions on screen to the participant:
   - Look at the cross until the dots appear.
   - Press **Up arrow** if the upper dots look closer, and **Down arrow** if the lower dots look closer.
   - There is no time limit, and they can look around the dots freely.

   The practice is 10 trials. Press any key at the end screen.
7. **Run the full experiment:** run `ledgeTest` again with the **same ID**, and `1` for Practice/Full. It's up to 50 trials and stops earlier if QUEST is certain enough (after at least 20 trials).
8. **During the run (experimenter keys):**
   - **Space:** skip the fixation check for this trial, if the participant can't hold fixation. It's logged as `FixBypassed = 1`.
   - **Esc**, during the cross or while the dots are on: end the session. Everything collected so far is saved.
   - **"Please look at the centre of the cross"** appears after 10 s without fixation. The trial then restarts by itself.
     - If this happens repeatedly, end with Esc, recalibrate (steps B3–B5) and restart.
9. **After the participant**, check the files (section [Output](#output)). There should be 5 files per run, all with the same timestamp. In the `_stair_trials` CSV:
   - **`FixAchieved`** should be 1 on every trial.
   - Many **`FixTimeouts`** or **`FixBypassed`** mean the calibration or the participant's position was poor. Note it in your log.
10. **Next participant:** start again at B1. **Calibrate every participant**, because the calibration belongs to the person.

### C. At the end of the day
- Leave Windows in **Extend** and Eye Tracker Manager on Katya's display setup.
- Back up `ledgeTest_staircase\ledgeTestData`.

---

## Tobii display setup (DO NOT CHANGE)
Katya's Eye Tracker Manager profile for the cold-mirror stereoscope (Advanced setup). If it's ever lost, recreate it with exactly these values via Display Setup → New → **Advanced setup**:

| Field | Value |
|---|---|
| Screen size | 699.5 x 394.7 mm |
| Screen angle | 0 |
| Distance to eye tracker | 20 mm |
| Height difference | -15 mm |
| Eye tracker angle | 0 |

On the tracker this appears as display-area corners, in mm and the tracker's own coordinates:
- top left [-349.8, 379.7, -20]
- top right [349.8, 379.7, -20]
- bottom left [-349.8, -15, -20]

These values are not the physical geometry. The eyes are level with the tracker, about 670 mm from it, and the screen image is 620 mm from the eyes. A physically "correct" setup made the calibration fail, so use these values.

## Troubleshooting
- **Display Setup shows "Unknown setup" or a setup someone else made:**
  1. Log in to Katya's Windows account.
  2. Open Eye Tracker Manager and select her stereoscope profile in the Display Setup list.
  3. Calibrate.
  4. Log out. The setup stays on the tracker for every account.

  If her profile is gone, recreate it from the table above.
- **Calibration failed:**
  - Check that the position guide shows both eyes.
  - Check that Eye Tracker Manager is maximised and that `WindowMirror` is running, so the dots appear mirrored on both monitors.
  - Check the display setup (above).
- **Eye Tracker Manager won't open:** it's probably already running in the background. Close all "Tobii Pro Eye Tracker Manager" entries in Task Manager, plus any `WindowMirror`, then start it again.
- **`etInit: Titta not found`:**
  ```matlab
  addpath(genpath('C:\toolboxes\Titta')); savepath
  ```
  Use the folder where Titta actually is.
- **`getCalibration: offsets file not found`:** run `alignEyes` once (see One-time setup).
- **Many fixation timeouts for one participant:**
  1. Recalibrate.
  2. If it continues, check `FixSpreadLDeg` and `FixSpreadRDeg` in the CSV. If one eye's spread is always near 0.5, that eye is noisy. Raising `rig.et.maxSpreadDeg` in `rigSettings.m` slightly (e.g. 1.0 → 1.2) is an option; note it if you do.
- **Gaze looks mirrored or offset:** run `gazeCheck`. It reports whether `rig.et.mirrorGazeX` (in `rigSettings.m`) should be true. It's `true` on this rig, confirmed 2026-12-04.

---

## Rigs
`rigSettings.m` holds the display and eye-tracking settings for each rig. The stimulus is defined in degrees (dot size, dot density, cross size), taken from the original rig, so both rigs show the same stimulus.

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
- WindowMirror (https://github.com/mhsarz/window-mirror, with the `--both` option), built to `D:\Mahsa\WindowMirrorApp\WindowMirror.exe`

## One-time setup on a new rig
1. `alignEyes` makes the per-eye offsets file. The left eye sees a cross and the right eye a square: move the square with the arrows (Shift = big steps, Ctrl = fine steps) until the cross is centred, then press Enter.
2. `gazeCheck` checks gaze accuracy and whether gaze must be mirrored (`rig.et.mirrorGazeX`).

## Fixation (eye tracking on)
The cross stays up for at least 1 s, and until the last 150 ms of gaze passes the same rules as the flicker experiment:
- all samples are valid for both eyes;
- each eye stays within 1.0 deg (diameter) of its own mean;
- the binocular mean is within 2.5 deg (diameter) of the cross.

After 10 s a reminder is shown and fixation starts again. Space = experimenter bypass; Esc = end the session (data so far are saved).

While the dots are on, viewing is free (as in the original test). Gaze is recorded but not checked.

## Output
Saved in `ledgeTest_staircase\ledgeTestData`. Practice files start with `practice_`. All files from one run share the same timestamp.
- `*_stair_trials_*.csv` - one row per trial: disparity, response, correct, reaction time, QUEST SD, and the fixation columns FixAchieved, FixBypassed, FixTimeouts, FixTimeS, FixMeanErrDeg, FixSpreadLDeg, FixSpreadRDeg
- `*_stair_trials_*.mat` - the same trial data as a MATLAB struct
- `*_staircase_summary_*.csv` - the threshold, plus Rig, EyeTracking, ArcsecPerPixel, Escaped
- `*_gaze.mat` (saved by Titta) holds:
  - all gaze samples (120 Hz);
  - the tracker's display setup and system info;
  - event messages: FIX_ON, FIX_OK, FIX_TIMEOUT, FIX_BYPASS, STIM_ON (with the disparity), RESPONSE (with the key), SESSION_START/END
- `*.png` - staircase plot

## Depth direction
Positive disparity draws the upper half crossed on the monitor; the mirrors reverse it, so the subject sees the LOWER half in front and "down" is scored correct. Checked on the flicker rig (lower looked closer).
