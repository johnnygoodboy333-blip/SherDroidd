# Updating SherDroidd from upstream (Elixir)

SherDroidd is a rebranded derivative of Elixir (Apache License 2.0). `tools/sync_upstream.py`
pulls the latest upstream source, re-applies the SherDroidd rename and branding, and merges it
into this tree. Needs Python 3.8+ and, ideally, git.

```powershell
git add -A; git commit -m "before sync"                 # optional safety net
python tools\sync_upstream.py                            # dry run: shows add / update / delete / conflicts
python tools\sync_upstream.py --apply                    # write the changes
powershell -ExecutionPolicy Bypass -File tools\build.ps1 -Guest -Config Release
```

- Set your GitHub name once (replaces `YOUR-GITHUB-USER` everywhere and is kept on later syncs):
  `python tools\sync_upstream.py --set-github-user YourName`
- Files you never edited are updated or removed to match upstream.
- Files you edited are kept. If upstream changed them too, the new upstream version goes to
  `.sherdroidd-sync/conflicts/<path>` and your file stays untouched; merge by hand.
- Never overwritten: `NOTICE`, `assets/branding/sherdroidd*.png|ico`, the launcher/tauri icons.
- `.sherdroidd-sync/base.json` records what the last sync imported; commit it. `config.json`
  holds upstream repo, branch and your GitHub name.
- With git installed, the sync clones with `--recurse-submodules`, so `third_party/libjnivm` and
  `third_party/Vulkan-Headers` come in at the commits upstream pins. Without git they stay empty.
- Upstream release binaries are NOT used: the in-app updater points at your own repo's
  releases (`launcher/core/project.h`), so an update can never turn SherDroidd back into Elixir.
  Publish your own `SherDroidd.exe` build there.
- If a patch in the script no longer matches upstream (cmake branding block, README credits), the
  tool prints a `warning:`; fix that file by hand and tell the script's patch list to match.
