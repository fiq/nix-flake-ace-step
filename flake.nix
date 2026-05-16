{
  description = "Runnable ACE-Step local music generation app for NixOS";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";

    ace-step = {
      url = "github:ace-step/ACE-Step";
      flake = false;
    };
  };

  outputs = { self, nixpkgs, flake-utils, ace-step }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = import nixpkgs {
          inherit system;
          config = {
            allowUnfree = true;
            cudaSupport = true;
          };
        };

        python = pkgs.python312;

        runtimeLibs = with pkgs; [
          stdenv.cc.cc.lib
          zlib

          linuxPackages.nvidia_x11

          cudaPackages.cudatoolkit
          cudaPackages.cuda_cudart
          cudaPackages.cudnn

          ffmpeg
          sox
          portaudio
        ];

        aceStepApp = pkgs.writeShellApplication {
          name = "acestep-local";

          runtimeInputs = with pkgs; [
            python
            git
            git-lfs
            ffmpeg
            sox
            portaudio
            pkg-config

            linuxPackages.nvidia_x11
            cudaPackages.cudatoolkit
            cudaPackages.cuda_cudart
            cudaPackages.cudnn
          ];

          text = ''
            set -euo pipefail

            export ACE_STEP_SRC="${ace-step}"
            export LD_LIBRARY_PATH="${pkgs.lib.makeLibraryPath runtimeLibs}:''${LD_LIBRARY_PATH:-}"
            export CUDA_PATH="${pkgs.cudaPackages.cudatoolkit}"
            export HF_HOME="''${HF_HOME:-$HOME/.cache/huggingface}"
            export XDG_CACHE_HOME="''${XDG_CACHE_HOME:-$HOME/.cache}"

            WORK_DIR="''${ACE_STEP_WORK_DIR:-$HOME/.cache/ace-step-nix}"
            VENV_DIR="$WORK_DIR/.venv"
            SRC_COPY="$WORK_DIR/ACE-Step-src"

            patch_ace_step_source() {
              echo "Patching ACE-Step Gradio compatibility"
              grep -RIl "show_download_button" "$SRC_COPY/acestep" \
                | xargs -r sed -i \
                  's/, *show_download_button=True//g; s/show_download_button=True, *//g; s/show_download_button=True//g' \
                || true

              sed -i \
                's|^DEFAULT_ROOT_DIR = "examples/default/input_params"|DEFAULT_ROOT_DIR = Path(__file__).resolve().parent.parent / "examples/default/input_params"|' \
                "$SRC_COPY/acestep/data_sampler.py"
              sed -i \
                's|^ZH_RAP_LORA_ROOT_DIR = "examples/zh_rap_lora/input_params"|ZH_RAP_LORA_ROOT_DIR = Path(__file__).resolve().parent.parent / "examples/zh_rap_lora/input_params"|' \
                "$SRC_COPY/acestep/data_sampler.py"

              if ! grep -q "return \[gr.update()\] \* 21" "$SRC_COPY/acestep/ui/components.py"; then
                sed -i \
                  's|^        def load_data(json_file):|        def load_data(json_file):\n            if not json_file:\n                return [gr.update()] * 21|' \
                  "$SRC_COPY/acestep/ui/components.py"
              fi
            }

            mkdir -p "$WORK_DIR"

            if [ ! -d "$VENV_DIR" ]; then
              echo "Creating ACE-Step venv in $VENV_DIR"
              python -m venv "$VENV_DIR"

              "$VENV_DIR/bin/pip" install --upgrade pip setuptools wheel

              echo "Installing CUDA PyTorch wheels"
              "$VENV_DIR/bin/pip" install --upgrade \
                torch torchvision torchaudio \
                --index-url https://download.pytorch.org/whl/cu121

              echo "Copying ACE-Step source to writable work dir"
              rm -rf "$SRC_COPY"
              cp -R "$ACE_STEP_SRC" "$SRC_COPY"
              chmod -R u+w "$SRC_COPY"

              patch_ace_step_source

              "$VENV_DIR/bin/pip" install -e "$SRC_COPY"
            elif [ -d "$SRC_COPY/acestep" ]; then
              patch_ace_step_source
            fi

            export PATH="$VENV_DIR/bin:$PATH"

            echo "Checking CUDA:"
            python - <<'PY'
            import torch

            print("torch:", torch.__version__)
            print("torch cuda:", torch.version.cuda)
            print("cuda available:", torch.cuda.is_available())

            if torch.cuda.is_available():
                print("gpu:", torch.cuda.get_device_name(0))
            PY

            exec acestep --port "''${ACE_STEP_PORT:-7865}"
          '';
        };

      in
      {
        packages.default = aceStepApp;
        packages.acestep-local = aceStepApp;

        apps.default = {
          type = "app";
          program = "${aceStepApp}/bin/acestep-local";
        };

        apps.acestep-local = {
          type = "app";
          program = "${aceStepApp}/bin/acestep-local";
        };

        devShells.default = pkgs.mkShell {
          name = "ace-step-dev";

          packages = with pkgs; [
            python
            git
            git-lfs
            ffmpeg
            sox
            portaudio
            pkg-config

            linuxPackages.nvidia_x11
            cudaPackages.cudatoolkit
            cudaPackages.cuda_cudart
            cudaPackages.cudnn
          ];

          LD_LIBRARY_PATH = pkgs.lib.makeLibraryPath runtimeLibs;
          CUDA_PATH = "${pkgs.cudaPackages.cudatoolkit}";

          shellHook = ''
            echo "ACE-Step local music generation shell"
            echo
            echo "Run:"
            echo "  nix run"
            echo
            echo "Clean rebuild:"
            echo "  rm -rf ~/.cache/ace-step-nix && nix run"
            echo
            echo "Optional env vars:"
            echo "  ACE_STEP_PORT=7865"
            echo "  ACE_STEP_WORK_DIR=$HOME/.cache/ace-step-nix"
          '';
        };
      });
}
