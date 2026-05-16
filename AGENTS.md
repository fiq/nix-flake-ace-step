# Agent Notes

This repository is a small Nix wrapper around upstream ACE-Step. Keep changes focused on making the local runner reliable and understandable.

## Repository Layout

- `flake.nix`: the main runnable app and development shell.
- `flake.lock`: pinned Nix inputs.
- `scripts/patch_ace_step.py`: idempotent compatibility patches applied to the writable ACE-Step source copy.
- `assets/hero.png`: README banner.
- `outputs/`: local generated audio and parameter JSON; ignored by Git.

## Working Rules

- Prefer small compatibility patches in `scripts/patch_ace_step.py` over committing copied upstream ACE-Step source.
- Do not commit generated audio from `outputs/`.
- Do not vendor Python wheels, model files, Hugging Face caches, or the runtime virtualenv.
- Keep the wrapper usable with `nix run` as the primary workflow.
- Validate Nix syntax with `nix-instantiate --parse flake.nix` after editing the flake.

## Runtime Behavior

`nix run` creates a persistent work directory:

```text
~/.cache/ace-step-nix
```

Inside that directory it creates a Python virtualenv, copies upstream ACE-Step into a writable source tree, applies `scripts/patch_ace_step.py`, installs ACE-Step editable, checks CUDA, and launches Gradio.

The source patching must be idempotent. The app runs with `set -euo pipefail`, so commands that can validly produce no matches need to tolerate that case explicitly.

## Compatibility Patch Intent

Current patches fix:

- Gradio `show_download_button=True` incompatibility.
- Sample data paths being resolved from the wrong working directory.
- Empty Load dropdown selections causing a crash.

If upstream ACE-Step changes, update the patches conservatively and document why each patch exists.

## License Notes

Repo-local wrapper code, docs, and assets use Apache-2.0. Upstream ACE-Step code, model files, and dependencies retain their own licenses and terms.
