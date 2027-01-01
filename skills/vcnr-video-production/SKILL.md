---
name: vcnr-video-production
description: VCNR's method for narrated demo and training videos recorded from a running product, in every project and any tech stack. Read BEFORE writing a video script, recording or re-recording videos, setting up the video toolchain on a new machine, or producing a manual from recordings. Covers the mandatory video shape (purpose, agenda, brief, how, chapters, summary) and plain-language narration, persona-based folders, scripts as code that also test the journeys, a free local toolchain (any browser automation that records video, any local TTS, ffmpeg; reference set Node, Playwright Chromium, Kokoro TTS through kokoro-onnx, bundled ffmpeg) and how to install it from nothing, how picture, voice and captions are kept in step and proved in step, encoding settings that cannot hang, pre-voicing, running long batches safely (keep-awake, memory watch, resumable filters), and promo videos that explain each idea with 3D illustrations (code-built scenes rendered frame by frame) beside real screens.
---

# VCNR video production

Demo and training videos are **recorded from the real product**, not edited by hand. Each video is a script (code)
that drives the app in a browser (or device) while a local voice narrates it. Recording a video is also an end-to-end
test of the journey it shows: a step that does not happen as scripted fails the video and is reported. Each project
keeps its scripts, recorder and voice step in one folder, and lists every video in the project's video index.

The principles (sections 1-5, 7-9) apply whatever tools you use. Section 6 names the **reference toolchain** (free,
local); a team may replace any part with an equivalent: any browser automation that records video, any local TTS,
ffmpeg or another encoder with the same settings.

## 1. Every video has the same shape

| Part | What it says | Rules |
|---|---|---|
| Title card | title, subtitle, audience | one line each |
| **Purpose (why)** | the problem this solves, in the viewer's world | 3-5 sentences, no feature names first |
| **Agenda** | what the chapters cover | 3-7 items, the same words as the chapter titles |
| **Quick brief** | the idea in plain words before any screen | what a layman needs to follow the rest |
| **How** | who we sign in as and where we start | names the persona and the screen |
| **Chapters** | the live app, scene by scene | one idea per scene; say what is on screen as it appears |
| **Summary** | what to remember | 4-6 short lines |
| Closing card | what to watch next | |

- **A layman must follow it.** Plain words, short sentences, no jargon without a one-line meaning. Say *why*
  before *how*. Never read the screen word for word; explain what it means for the viewer.
- **Folders by audience**: `00-overview`, `01-getting-started`, then one folder per persona (for example employee,
  manager, HR, finance, administrator) and one for cross-persona journeys (approvals end to end). Number files `NN-name`.
- **An overview video** sells the platform: strengths, benefits, key features, how it solves the domain's problems
  across industries. It is for leaders and evaluators, so it stays at the level of outcomes.
- **Real journeys across people.** Show a request leaving one person and arriving with another (sign in as each).
  Use a `prepare(api)` step to put the data in the same starting state on every run, so a script is repeatable.
- **Fictitious demo data only.** Never real people, money, payments, punches or messages. A journey that would act
  in the real world (pay, file, send) stops at the confirmation, or runs only against a sandbox.
- Length: 3-10 minutes per video; split anything longer. A product overview may run 10-12. A **promo** (section 8)
  does not use this shape and runs 90 seconds to 3 minutes.

## 2. Writing narration for a voice

- Written for the ear: one thought per sentence, no brackets, no symbols (write "and", not "&").
- **Acronyms**: keep a spoken map in the voice step (`SOP` -> "S O P", `ESIC` -> "E S I C", `e.g.` -> "for example")
  so the voice spells letters. Script text may also spell them ("H R"); **screen text and captions always show the
  written form** ("HR", "PAN"): the recorder joins single capitals separated by spaces before display.
- Numbers as people say them; Indian grouping in anything shown (1,25,000).
- Before recording, **check every product claim against the feature docs or code**. A video that promises a
  feature the product lacks (a form, an offline mode, an integration) is a defect, not a simplification.

## 3. A script is code

A script is data plus steps, in whatever language the recorder uses. In the reference toolchain it is a JavaScript
module:

```js
export default {
  id: "02-employee/02-leave", title: "...", subtitle: "...", audience: "For employees",
  persona: "demo-login", start: "/leave", shots: "employee",       // screenshots for the manual
  async prepare(api) { /* reset state through the API */ },
  purpose: "...", agenda: ["..."], brief: "...", how: "...",
  chapters: [{ title: "...", scenes: [{ say: "...", do: async (t) => { await t.click(...); }, shot: "name" }] }],
  summary: ["..."], next: "Next: ...",
};
```

- The step API waits for the real screen: `go`, `as(persona, path)`, `click`, `type`, `fill`, `choose`, `see(text)`
  (fails if it never appears), `show`/`point` (highlight), `confirm`, `wait`, `top`.
- **Hard steps** (click, type, see) fail the video. **Soft steps** (`t.soft(fn)`, a highlight of something
  optional) record a `soft-miss` finding and continue. Review soft-misses after every batch.
- Locate elements by role and accessible name (for example Playwright `getByRole`, `getByLabel`, or the equivalent
  in your tool) the way the accessibility tree names things; that also proves the screen is accessible. Read the
  component before scripting it; never guess labels.
- Findings collected per video: console errors, page crashes, failed API calls, failed steps, slow screens, and the
  API timings seen. A video with findings is fixed (product or script) and recorded again.

## 4. Keeping picture, voice and captions in step

The recorder owns one clock. **Never estimate timing afterwards.**

1. Voice every line first (cached), so each scene knows its exact spoken length.
2. Start the clock when the recorded page is created (the video starts at the same moment).
3. For each scene: note the time, start the action, wait the spoken length plus a short gap. Each clip is placed in
   the narration track at the moment its scene started; each caption chunk is timed inside it.
4. Cards (title, agenda, chapters, summary) cut the picture hard at the moment their narration starts.
5. Trim the lead-in by the **measured** time of the first settled screen, and shift voice and captions by the same.
6. **Prove it**: after encoding, find the scene cuts in the MP4 (with ffmpeg: `select='gt(scene,0.25)',showinfo`)
   and compare them with the card times. The median difference must be within **0.25 s**, or the video fails
   (write the result to a `sync.json` beside the video).

Never compute a trim from "video length minus narration length": browser video files run several seconds longer
than the clock (this exact mistake produced a 9.9 s offset).

## 5. Encoding settings

Shown as the ffmpeg command line; any encoder must match these settings.

```
ffmpeg -nostdin -y -ss <measured trim> -i page.webm -i narration.wav -i captions.srt
  -map 0:v -map 1:a -map 2:s -c:v libx264 -preset veryfast -tune stillimage -crf 21 -pix_fmt yuv420p -r 25
  -c:a aac -b:a 128k -c:s mov_text -metadata:s:s:0 language=eng
  -t <exact duration> -max_interleave_delta 0 -movflags +faststart out.mp4
```

- **Never `-shortest` with a subtitle stream**: the muxer can wait forever on the sparse subtitle track (observed:
  a hang of over an hour). Use a fixed `-t`.
- `-nostdin` always; every child process (voice, mix, encode) has a **timeout** so a stuck step fails one video,
  not the batch.
- `veryfast` + `stillimage` suits screen content: about 30x faster than `medium` at the same visible quality.
- Deliver the MP4 (H.264, AAC, soft English subtitles) and an `.srt` beside it. Videos are build output: keep them
  out of git and record again after a release.

## 6. Reference toolchain (free, local): install on a new machine

Everything is free and runs locally; no paid API, no cloud TTS. Replace any row with an equivalent if your team
prefers (for example another browser automation tool that records video, another local TTS engine, a system ffmpeg).

| Tool | Version used | Purpose |
|---|---|---|
| Node.js | 22 LTS or newer (24 used) | runs the scripts and recorder |
| Playwright + Chromium | 1.65 | drives and records the browser (1600 x 900) |
| Python | 3.12 | voice and audio mixing, in its own venv **outside the repo** |
| kokoro-onnx | 0.6.x (pulls onnxruntime, phonemizer, espeakng-loader, numpy) | Kokoro TTS on the CPU; voice `af_heart` |
| soundfile | 0.14 | WAV read and write |
| imageio-ffmpeg | 0.8 | a bundled ffmpeg binary: no system ffmpeg needed |
| Kokoro model files | v1.0: `kokoro-v1.0.onnx` (~325 MB), `voices-v1.0.bin` (~28 MB) | from the kokoro-onnx GitHub releases, asset set `model-files-v1.0` |

```powershell
# Windows (PowerShell)
# 1. Voice environment (once), outside the repository
python -m venv C:\projects\<product>-media\.venv
C:\projects\<product>-media\.venv\Scripts\python -m pip install kokoro-onnx soundfile imageio-ffmpeg
# 2. Model files into C:\projects\<product>-media\models (kokoro-v1.0.onnx, voices-v1.0.bin)
# 3. Recorder
cd <recorder folder>; npm install; npx playwright install chromium
# 4. Prove the setup: voice one line, then record the shortest video and check its sync.json
```

```bash
# macOS / Linux (bash or zsh)
python3 -m venv ~/<product>-media/.venv
~/<product>-media/.venv/bin/python -m pip install kokoro-onnx soundfile imageio-ffmpeg
# Model files into ~/<product>-media/models (kokoro-v1.0.onnx, voices-v1.0.bin)
cd <recorder folder> && npm install && npx playwright install --with-deps chromium
# Prove the setup: voice one line, then record the shortest video and check its sync.json
```

The recorder finds the voice environment through `MEDIA_HOME` (for example `C:\projects\<product>-media` or
`~/<product>-media`). Machine: 8 cores and 16 GB RAM recommended (24 GB comfortable); about 30 MB of MP4 per 10 minutes.

**Services the recording needs**: the product running exactly as users see it (API, background worker, web on its
production build), a **development sign-in** so the recorder can sign in as any demo persona without passwords, and
the **demo seed data** loaded. Start them in order and wait for each health check (API, then worker, then web).

## 7. Running long batches safely

- **Keep the machine awake** for the whole batch: run it inside a process that asks the OS to stay awake, released
  at the end (Windows: `SetThreadExecutionState(ES_CONTINUOUS | ES_SYSTEM_REQUIRED)`; macOS: `caffeinate -i <cmd>`;
  Linux: `systemd-inhibit <cmd>`). A sleeping machine silently ruins a batch (lost a night once).
- **Watch memory**: sample free RAM every 30 s to a CSV and alert below 3 GB; run nothing heavy beside a recording
  (no full test suite, load test or second browser). Measure performance (TAT) before or after, never during.
- **Pre-voice** upcoming videos at idle (lowest) priority so each recording starts at once; the voice cache is keyed
  by voice, speed and spoken text, and written atomically (temp file, then rename).
- **Resumable**: record by filter (for example `run 02-employee approvals`); a failed video does not stop the batch.
- Report each video as it finishes: pass or fail, length, sync offset, findings.

## 8. Promo videos: 3D illustrations with real screens

A promo is for people who have never seen the product (a demo, a pitch, the website). Purpose, agenda and brief cards
would eat most of 90 seconds, so a promo is a list of **beats** instead: one idea each, **explained** by a 3D
illustration and **proved** by a real screen of the running product. Keep one builder, one stage (the 3D studio and
its scenes) and one spec per cut; a longer cut imports the short spec and adds beats, so the two never drift apart.

**The story.** Problem first (how the work is done today, without naming or making claims about competitors), then
the one-line answer, then the strengths in the order a buyer thinks of them, each beat leading into the next (org chart,
then a vacant seat, then hiring it, then the approval it goes through), then the logo with the tagline. A layman must
get each beat from the picture alone; the voice adds why it matters.

**A beat** is `{ scene, label, say, screen | screens, caption? }`. Its length is the length of its narration plus a
short gap, so picture and voice are in step by construction. Inside a scene, `beat.cue("words")` gives the moment
those words are spoken (by their share of the line; it throws if the words are not in the narration), and every
animation starts on a cue: the vacant seat pulses on "vacancies stand out", the card is stamped on "approved".

**How the illustrations are drawn** (no stock 3D, no paid generators, nothing that can carry someone else's art;
reference: three.js in a browser page):
- Built in code from primitives: rounded boxes, capsule people, discs, rings, tubes for links and flows, extruded
  shapes (a shield), small stylised models per industry (factory, school, hospital, store, crane, truck...).
- Brand colours only, from the brand guide; the logo is placed as an image and never recoloured.
- Text in 3D is a canvas-drawn label sprite that never hides behind a model (depth test off); keep titles short
  enough to fit (check in the preview; "Laptop for the new joiner" was cut off, "Laptop for joiner" fits).
- **Numbers in the illustration match the real screen beside it** (111 people, match scores 85 / 76 / 59, "Late since
  5 Dec", +9.5% increment). An illustration that shows figures the product does not is a false claim.
- Layout that works: the 3D story on the left two thirds, the real screen on a floating monitor on the right (tilted
  towards the centre, sliding in), the beat label as a chip top left, the caption at the bottom. Tall captures scroll
  inside the monitor on cues (pipeline, late tasks, the 9-box). Keep everything inside the frame: a camera at about
  16 units with a 36 degree field of view shows roughly 18 x 10 units.
- Motion is purposeful and short: pop in (overshoot ease), move along a curve, pulse to point, swap or flip to show a
  change of state (request card flips into the job), people walk into the seat they fill. No idle spinning of whole
  scenes.

**Real screens:** captured first (`capture`) as the right persona per screen, each waiting for its own text and for
loading to finish; console errors, crashes and failed API calls stop the build. Use steps to reach a state that shows
data (open a tab, expand details, pick a date with demo data when today is empty), blur the focus and park the mouse
before the shot. Look at every capture before using it: a screen with oddities (repeated names, an empty list) is
swapped for a better view (a departments tree instead of a reporting line with repeated top-level people).

**Rendering:** render frame by frame, never by screen recording, so there are no dropped frames and every frame is
reproducible. Reference: headless Chromium with WebGL through SwiftShader (`--use-angle=swiftshader
--enable-unsafe-swiftshader --ignore-gpu-blocklist`), so it runs on any PC; the builder calls `stage.enter(beat)` then
`stage.frame(t, caption)` for every frame at 25 fps and pipes JPEG screenshots to ffmpeg. Expect about 0.35 s a frame
(2:24 took about 21 minutes). Encode with `scale=in_range=pc:out_range=tv,format=yuv420p`, `-color_range tv`
(projectors and PowerPoint show full-range video washed out) and `loudnorm=I=-16:TP=-1.5:LRA=11` for a room.

**Sound:** the same local voice (Kokoro in the reference set; speed 1.1 suits a promo), captions burned in (a hall's
sound is often poor) plus soft subtitles and an `.srt`, and a music bed synthesised locally (no licences) that ducks
under the voice. Deliver two files: with music, and voice-only.

**Workflow:** `capture` (optionally only some screens), then `preview <spec> <beats>` (stills at 15, 50 and 90 per
cent of each beat; read them as a contact sheet and fix overlaps, clipping and empty moments), then `render`, then
spot-check frames from the final MP4 at each new beat. `finish` re-mixes sound without re-rendering.

## 9. Definition of done for a video

1. The script follows the shape in section 1, and every claim matches the product.
2. Recorded with **zero findings** (or each finding explained and accepted), and the sync proof ok (within 0.25 s).
3. Spot-checked: frames at the start, middle and end look right; captions read correctly; acronyms shown joined.
4. Listed in the project's video index with audience and login; manual screenshots refreshed.
5. Any product bug the recording exposed is fixed with a test, and the video recorded again.
6. A promo: every beat's claim checked against the feature docs, illustration figures match the screens, previews
   reviewed, final frames spot-checked, sync ok, both files (music and voice-only) plus the `.srt` delivered.
