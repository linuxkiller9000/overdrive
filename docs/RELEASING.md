# Releasing OVERDRIVE

Two branches, two jobs. Do not mix them.

| branch | what it is | ships as |
| --- | --- | --- |
| `integration` | the working line, and the GitHub default | nothing |
| `patch-look` | `integration` with the unreviewed audio code reverted | every patch `.pck` until the owner has heard the audio |

## Why patch-look exists

`integration` carries new engine-audio code (`vehicle/vehicle_audio.gd`, and the
call sites in `vehicle/vehicle.gd`) that the owner has never run on a phone.
`tools/make_patch.py` drops audio files (`audio/music`, `audio/sfx`, `.wav`,
`.ogg`) but it ships scripts, so a patch built from `integration` would change
how the car sounds on his device with no sound in the pak to check it by.
Nobody can hear a `.pck`.

So until the owner has driven the audio and said yes, every patch is built the
`patch-look` way.

## Recipe

    git checkout patch-look
    git merge integration            # or cherry-pick the commits that ship
    git checkout fcb22ad -- vehicle/vehicle_audio.gd vehicle/vehicle.gd
    # bump APP_VERSION in autoload/Updater.gd, commit, push
    tools/publish_patch.sh vX.Y.Z "notes"

The APP_VERSION bump has to be pushed before `publish_patch.sh` runs, because
the updater reads `/releases/latest` and the release has to carry the version it
announces. Push by URL, never force-push, never `git add -A`, never commit the
pck.

## Standing release rules

- Every patch release must stay **Latest**, or the in-game updater stops seeing
  it. Desktop builds are published with `--latest=false` and stay put.
- Never build an APK. GLES2 only. No new dependencies.
- One patch at a time, and nothing ships that has not been looked at in a
  render or measured in a run.
