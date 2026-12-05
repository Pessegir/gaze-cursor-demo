# Paste your stimuli here

Drop image and video files straight into this folder. There is nothing to
register and no code to edit — `runGazeCursor.m` scans this folder every time it
starts and shows whatever it finds.

**Images:** `.png` `.jpg` `.jpeg` `.bmp` `.tif` `.tiff` `.gif`
**Videos:** `.mp4` `.mov` `.avi` `.mkv` `.m4v` `.webm` `.mpg` `.mpeg` `.wmv`

## Order

Files are shown in **filename order**, so prefix them with numbers to control
the sequence:

```
01_kitchen.jpg
02_street.png
03_clip.mp4
```

Set `shuffleOrder = true` in `runGazeCursor.m` to randomise instead.

## What gets ignored

Anything that is not a recognised image or video — `.txt`, `.docx`, this README,
hidden files, and the `._name` resource forks macOS leaves behind when you copy
files from a Mac. Subfolders are skipped too, so you can keep a `not_this_run/`
folder in here without renaming anything. Set `recursiveScan = true` to descend
into subfolders as well.

## A note on image size

Images are scaled to fit the screen with their aspect ratio preserved, so
anything roughly the shape of your monitor fills it best. Very small images get
scaled up and will look soft — for a gaze study, prefer images at least as large
as your screen resolution.
