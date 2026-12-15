{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.features.amethyst;

  mod1 = "mod1";
  mod2 = "mod2";
  mod3 = "mod3";

  settings = {
    # Tall is Amethyst's master/stack layout: one main pane on the left,
    # with remaining windows stacked on the right.
    layouts = [
      "tall"
      "wide"
      "fullscreen"
    ];

    mod1 = [ "option" ];
    mod2 = [
      "option"
      "shift"
    ];
    mod3 = [
      "option"
      "command"
    ];

    # Keep AeroSpace's 16px inner gaps and 13px outer gaps.
    window-margins = true;
    window-margin-size = 16;
    screen-padding-top = 13;
    screen-padding-right = 13;
    screen-padding-bottom = 13;
    screen-padding-left = 13;

    focus-follows-mouse = true;
    mouse-follows-focus = false;
    enables-layout-hud-on-space-change = false;
    new-windows-to-main = false;
    floating = [
      "com.apple.finder"
      "io.mpv"
    ];
    floating-is-blacklist = true;

    # ----------------------------------
    # General

    cycle-layout = {
      mod = mod1;
      key = "space";
    };
    select-tall-layout = {
      mod = mod1;
      key = "z";
    };
    select-wide-layout = {
      mod = mod1;
      key = "v";
    };

    # ----------------------------------
    # Control

    # Restart Amethyst (the nearest equivalent to reloading AeroSpace config).
    relaunch-amethyst = {
      mod = mod2;
      key = "r";
    };

    # ----------------------------------
    # Node

    select-fullscreen-layout = {
      mod = mod1;
      key = "f";
    };
    toggle-float = {
      mod = mod1;
      key = "t";
    };

    # ----------------------------------
    # Focus

    # Amethyst cycles through its window order rather than focusing by
    # cardinal direction, so j/k are the closest match for AeroSpace focus.
    focus-main = {
      mod = mod1;
      key = "h";
    };
    focus-cw = {
      mod = mod1;
      key = "j";
    };
    focus-ccw = {
      mod = mod1;
      key = "k";
    };

    # ----------------------------------
    # Move

    # h swaps the focused window with the master. With the master focused,
    # l swaps it with the next stack window, moving the former master out.
    swap-main = {
      mod = mod2;
      key = "h";
    };
    swap-cw = {
      mod = mod2;
      key = "j";
    };
    swap-ccw = {
      mod = mod2;
      key = "k";
    };

    # Throw the focused window to a numbered macOS Space or an adjacent one.
    # Amethyst has no command to focus a Space without moving a window;
    # mod1+number cannot be used for direct Space switching here.
    throw-space-1 = {
      mod = mod2;
      key = "1";
    };
    throw-space-2 = {
      mod = mod2;
      key = "2";
    };
    throw-space-3 = {
      mod = mod2;
      key = "3";
    };
    throw-space-4 = {
      mod = mod2;
      key = "4";
    };
    throw-space-5 = {
      mod = mod2;
      key = "5";
    };
    throw-space-6 = {
      mod = mod2;
      key = "6";
    };
    throw-space-7 = {
      mod = mod2;
      key = "7";
    };
    throw-space-8 = {
      mod = mod2;
      key = "8";
    };
    throw-space-9 = {
      mod = mod2;
      key = "9";
    };
    throw-space-10 = {
      mod = mod2;
      key = "0";
    };
    throw-space-left = {
      mod = mod2;
      key = "left";
    };
    throw-space-right = {
      mod = mod2;
      key = "right";
    };

    # ----------------------------------
    # Resize

    shrink-main = {
      mod = mod3;
      key = "h";
    };
    expand-main = {
      mod = mod3;
      key = "l";
    };
    increase-main = {
      mod = mod1;
      key = ",";
    };
    decrease-main = {
      mod = mod1;
      key = ".";
    };
  };
in
{
  config = lib.mkIf cfg.enable {
    home.file.".amethyst.yml".source = (pkgs.formats.yaml { }).generate "amethyst.yml" settings;
  };
}
