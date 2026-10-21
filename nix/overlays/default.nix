# This file defines overlays
{ inputs, ... }:
rec {
  # This one brings our custom packages from the 'pkgs' directory
  additions = final: _prev: import ../pkgs { pkgs = final; };

  # This one contains whatever you want to overlay
  # You can change versions, add patches, set compilation flags, anything really.
  # https://nixos.wiki/wiki/Overlays
  modifications = final: prev: {
    # example = prev.example.overrideAttrs (oldAttrs: rec {
    # ...
    # });

    # XXX Skip direnv tests to avoid fish dependency (fish tests fail on macOS)
    direnv = prev.direnv.overrideAttrs (oldAttrs: {
      doCheck = false;
    });

    # XXX niri 26.04's smithay leaks a CRTC every time a DP-MST connector
    # vanishes (G9 input switch / power cycle). After 4 leaks niri silently
    # ignores the monitor until restarted. Fixed in smithay e76f1af14
    # (Smithay/smithay#2075), not in any niri release yet. Pin a niri main
    # commit past the dGPU context regression fix. Drop on niri > 26.04.
    niri = prev.niri.overrideAttrs (
      oldAttrs:
      let
        rev = "5f4469b6a992492cf7221b269e9379f42e737649";
      in
      rec {
        src = prev.fetchFromGitHub {
          owner = "niri-wm";
          repo = "niri";
          inherit rev;
          hash = "sha256-3nX7BEcI3swElm9J5GycBkyglLYWumtKcIz9eMuo+Ug=";
        };
        cargoDeps = prev.rustPlatform.fetchCargoVendor {
          inherit src;
          name = "niri-${builtins.substring 0 7 rev}";
          hash = "sha256-vtTh+TG6TdX46QydGKaeo50u2qdQf3UkQ50EML+5H9c=";
        };
        env = oldAttrs.env // {
          NIRI_BUILD_COMMIT = builtins.substring 0 7 rev;
        };
      }
    );

    # libbluray = pkgs.libbluray.override {
    #   withAACS = true;
    #   withBDplus = true;
    # };
    # vlc = pkgs.vlc.override { inherit libbluray; };
    #
    # lutris-unwrapped = prev.lutris-unwrapped.overrideAttrs (oldAttrs: rec {
    #   inherit (oldAttrs) pname;
    #   version = "0.5.17";
    #   src = prev.fetchFromGitHub {
    #     owner = "lutris";
    #     repo = "lutris";
    #     # rev = "v${version}";
    #     rev = "v0.5.17";
    #     hash = "sha256-Tr5k5LU0s75+1B17oK8tlgA6SlS1SHyyLS6UBKadUmw=";
    #   };
    # });
  };

  # When applied, the stable nixpkgs set (declared in the flake inputs) will
  # be accessible through 'pkgs.stable'
  stable-packages = final: _prev: {
    stable = import inputs.nixpkgs-stable {
      system = final.stdenv.hostPlatform.system;
      config.allowUnfree = true;
    };
  };

  nil = inputs.nil.overlays.nil;
  zls = final: _prev: {
    zls = inputs.zls.packages.${final.stdenv.hostPlatform.system}.zls;
  };

  my-neovim-env = final: prev: {
    neovim = import ./my-neovim.nix {
      pkgs = final;
      nightlyNvim = inputs.neovim-nightly.packages.${final.stdenv.hostPlatform.system}.default;
    };
  };
}
