# ACE-Step Local Nix Runner

![A runner moving through an immersive VR landscape with an audio waveform trail](assets/hero.png)

Run [ACE-Step](https://github.com/ace-step/ACE-Step) locally on NixOS with CUDA, Gradio, and the small compatibility patches needed to make the current upstream app work smoothly from a flake.

This repo is for people who want a practical local music generation workstation instead of renting time inside hosted music apps. With a normal consumer GPU, such as an RTX 4070, ACE-Step can generate full-length instrumental ideas locally, including long-form background music, soundtrack beds, loops, and VR fitness audio. For many use cases this replaces the need for apps like Suno/Sumo-style hosted generators: you keep the workflow local, avoid per-generation limits, and can iterate on long-form prompts without uploading everything to a third-party service.

## What You Get

- `nix run` launcher for ACE-Step with CUDA runtime libraries wired in.
- A persistent local virtualenv under `~/.cache/ace-step-nix`.
- CUDA PyTorch wheels installed into that virtualenv.
- A writable copy of upstream ACE-Step installed in editable mode.
- Runtime patches for current Gradio compatibility issues, kept in `scripts/patch_ace_step.py`.
- Local Gradio UI on `http://127.0.0.1:7865`.

## Requirements

- Nix with flakes enabled.
- Linux/NixOS with an NVIDIA GPU and working NVIDIA driver.
- Enough VRAM for ACE-Step generation. An RTX 4070 class GPU is a realistic baseline for useful local experimentation.
- Network access on first run to fetch Nix inputs, PyTorch wheels, Python packages, and model assets.

## Quick Start

```bash
nix run
```

Then open:

```text
http://127.0.0.1:7865
```

The first run creates:

```text
~/.cache/ace-step-nix/.venv
~/.cache/ace-step-nix/ACE-Step-src
~/.cache/huggingface
```

Subsequent runs reuse the same environment and patch the copied source before starting the server.

## Useful Commands

Start on a custom port:

```bash
ACE_STEP_PORT=7870 nix run
```

Use a different work directory:

```bash
ACE_STEP_WORK_DIR=/fast/ace-step-nix nix run
```

Force a clean rebuild of the Python environment:

```bash
rm -rf ~/.cache/ace-step-nix
nix run
```

Enter a development shell:

```bash
nix develop
```

## Local Output

ACE-Step writes generated audio and input parameter JSON files under `outputs/` by default. This directory is ignored by Git because it is local creative output, not project source.

## Compatibility Patches

The flake patches the copied ACE-Step source at startup using `scripts/patch_ace_step.py`. The patches are intentionally small and local to the cache copy:

- Remove `show_download_button=True`, which current Gradio versions no longer accept for the affected component usage.
- Resolve bundled example JSON paths relative to the copied ACE-Step source, so the Sample button works regardless of the current working directory.
- Make the Load button tolerate an empty dropdown selection instead of crashing.

These patches do not modify the upstream flake input in the Nix store.

## Prompting Notes

For instrumental long-form VR or fitness soundtracks, ACE-Step responds better to concrete musical direction than generic mood words. A useful pattern is:

```text
Instrumental cinematic running soundtrack, 112 BPM, steady forward pulse,
industrial ambient percussion, groovy bass, minimalist piano motif,
wide synth drones, subtle post-rock guitar textures, no vocals,
designed to loop cleanly under outdoor VR city or nature visuals.
```

Use negative prompts to remove common failure modes:

```text
vocals, singing, rap, spoken word, EDM drop, cheesy workout music,
generic fitness music, pop chorus, harsh lead synth, annoying loop
```

## Project Scope

This is a Nix wrapper and local compatibility layer for ACE-Step, not a fork of the ACE-Step model or application. ACE-Step itself remains owned and licensed by its upstream project. See upstream for model terms, weights, citation, and project details.

## License

This wrapper, documentation, and repo-local assets are licensed under the Apache License 2.0. ACE-Step and its dependencies keep their own upstream licenses.
