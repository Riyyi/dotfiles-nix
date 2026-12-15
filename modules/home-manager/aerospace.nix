{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.features.aerospace;

  aerospace-pkg = pkgs.unstable.aerospace;
  aerospace = "${aerospace-pkg}/bin/aerospace";
  # autoraise = "${pkgs.autoraise}/bin/autoraise";
  sketchybar = "${pkgs.sketchybar}/bin/sketchybar";
  sketchybar-trigger = "exec-and-forget ${sketchybar} --trigger aerospace_workspace_change";

  # Arrange the current workspace into a flipped Master-Stack layout:
  # - Left: Vertical stack of remaining tiling windows (~45% width)
  # - Right: 1 Master window (~55% width)
  master-stack-layout = pkgs.writeShellScript "aerospace-master-stack" ''
    set -euo pipefail

    FOCUSED_ID="$(${aerospace} list-windows --focused --format '%{window-id}' 2>/dev/null || true)"

    ${aerospace} flatten-workspace-tree

    # Collect all tiling window IDs on the focused workspace in tree order
    TILING_IDS=()
    while IFS= read -r id; do
      [ -n "$id" ] && TILING_IDS+=("$id")
    done < <(
      ${aerospace} list-windows --workspace focused --format '%{window-id} %{window-layout}' \
        | awk '$2 != "floating" { print $1 }'
    )

    COUNT="''${#TILING_IDS[@]}"
    if [ "$COUNT" -lt 2 ]; then
      exit 0
    fi

    MASTER_ID="''${TILING_IDS[$((COUNT - 1))]}"

    # Ensure root container is horizontal tiles
    ${aerospace} layout h_tiles --window-id "$MASTER_ID" 2>/dev/null || true

    if [ "$COUNT" -ge 3 ]; then
      # Join the 1st window (index 0) with the 2nd window (index 1) to create the left-hand v_tiles stack
      ${aerospace} join-with --window-id "''${TILING_IDS[0]}" right

      # Move any remaining stack windows (indices 2..COUNT-2) left into that v_tiles stack
      for (( i = 2; i < COUNT - 1; i++ )); do
        ${aerospace} move --window-id "''${TILING_IDS[$i]}" left
      done
    fi

    # Balance sizes first, then widen Master to ~55% of the screen
    ${aerospace} balance-sizes
    ${aerospace} resize --window-id "$MASTER_ID" width +100

    # Restore original focus if it still exists
    if [ -n "$FOCUSED_ID" ]; then
      ${aerospace} focus --window-id "$FOCUSED_ID" 2>/dev/null || true
    fi
  '';

  # Promote focused stack window to Master (right pane), or if already on Master,
  # swap Master with the top window of the stack (index 0).
  master-stack-swap = pkgs.writeShellScript "aerospace-swap-master" ''
    set -euo pipefail

    FOCUSED_ID="$(${aerospace} list-windows --focused --format '%{window-id}' 2>/dev/null || true)"
    if [ -z "$FOCUSED_ID" ]; then
      exit 0
    fi

    # Collect all tiling window IDs on the focused workspace in tree order
    TILING_IDS=()
    while IFS= read -r id; do
      [ -n "$id" ] && TILING_IDS+=("$id")
    done < <(
      ${aerospace} list-windows --workspace focused --format '%{window-id} %{window-layout}' \
        | awk '$2 != "floating" { print $1 }'
    )

    COUNT="''${#TILING_IDS[@]}"
    if [ "$COUNT" -lt 2 ]; then
      exit 0
    fi

    MASTER_IDX=$((COUNT - 1))
    MASTER_ID="''${TILING_IDS[$MASTER_IDX]}"

    if [ "$FOCUSED_ID" = "$MASTER_ID" ]; then
      # Already focused on Master -> swap with the top of the stack (index 0)
      TOP_STACK_ID="''${TILING_IDS[0]}"
      for (( i = 0; i < MASTER_IDX; i++ )); do
        ${aerospace} swap --window-id "$TOP_STACK_ID" dfs-next
      done
      ${aerospace} focus --window-id "$TOP_STACK_ID"
    else
      # Find the index of the focused window in TILING_IDS and bubble it up to MASTER_IDX
      # via swap dfs-next so it swaps cleanly into the right-hand Master slot
      FOCUSED_IDX=-1
      for (( i = 0; i < COUNT; i++ )); do
        if [ "''${TILING_IDS[$i]}" = "$FOCUSED_ID" ]; then
          FOCUSED_IDX=$i
          break
        fi
      done

      if [ "$FOCUSED_IDX" -ge 0 ] && [ "$FOCUSED_IDX" -lt "$MASTER_IDX" ]; then
        for (( i = FOCUSED_IDX; i < MASTER_IDX; i++ )); do
          ${aerospace} swap --window-id "$FOCUSED_ID" dfs-next
        done
        ${aerospace} focus --window-id "$FOCUSED_ID"
      fi
    fi
  '';
in
{

  options.features.aerospace = {
  };

  config = lib.mkIf cfg.enable {

    programs.aerospace = {
      enable = true;
      package = aerospace-pkg;
      launchd.enable = true;

      settings = {

        config-version = 2;

        automatically-unhide-macos-hidden-apps = true; # disable macOS "hide application"

        focus-follows-mouse.enabled = true;

        # ------------------------------------
        # Autostart

        start-at-login = false; # handled by launchd

        after-startup-command = [
          # "exec-and-forget ${autoraise}"
          "exec-and-forget ${sketchybar}"
          "exec-and-forget open -g -a /Applications/Hammerspoon.app"
        ];
        # See: https://nikitabobko.github.io/AeroSpace/commands#exec-and-forget

        # ------------------------------------
        # Events

        on-focus-changed = [ "move-mouse window-lazy-center" ];
        on-focused-monitor-changed = [ "move-mouse monitor-lazy-center" ];

        exec-on-workspace-change = [
          "${pkgs.zsh}/bin/zsh"
          "-c"
          # Notify Sketchybar about workspace change
          "${sketchybar} --trigger aerospace_workspace_change FOCUSED_WORKSPACE=$AEROSPACE_FOCUSED_WORKSPACE"
        ];

        # ------------------------------------
        # Look and feel

        # TODO: Figure out the tiling layouts
        # https://www.youtube.com/watch?v=5nwnJjr5eOo
        enable-normalization-flatten-containers = true;
        enable-normalization-opposite-orientation-for-nested-containers = true;
        default-root-container-layout = "tiles";
        default-root-container-orientation = "auto";

        accordion-padding = 60;

        # Unfortunately no smart-gaps
        # https://github.com/nikitabobko/AeroSpace/issues/54
        gaps = {
          inner.horizontal = 16;
          inner.vertical = 16;
          outer.top = 13;
          outer.right = 13;
          outer.bottom = 13;
          outer.left = 13;
        };

        # ------------------------------------
        # Workspaces

        persistent-workspaces = [
          "一"
          "二"
          "三"
          "四"
          "五"
          "六"
          "七"
          "八"
          "九"
          "十"
        ];

        # ------------------------------------
        # Keybindings

        key-mapping.preset = "qwerty";

        mode.main.binding = {

          # ----------------------------------
          # General

          # Open new Ghostty window
          # alt-enter = "exec-and-forget open -n /Applications/Ghostty.app";
          alt-enter = ''
            exec-and-forget osascript -e '
            tell application "Ghostty"
                if it is running then
                    tell application "System Events"
                        tell process "Ghostty"
                            click menu item "New Window" of menu "File" of menu bar 1
                        end tell
                    end tell
                else
                    activate
                end if
            end tell'
          '';
          # See: https://nikitabobko.github.io/AeroSpace/goodness#open-a-new-window-with-applescript

          # ----------------------------------
          # Control

          alt-shift-r = "reload-config";

          # ----------------------------------
          # Node

          # Close and kill focused node
          alt-q = "close --quit-if-last-window";

          # Toggle fullscreen mode
          alt-f = "fullscreen --no-outer-gaps";

          # Toggle tiled/floating
          alt-space = "layout floating tiling";

          # cmd-h = []; # disable "hide application"
          # cmd-alt-h = []; # disable "hide others"

          # Combine windows into common parent container
          alt-cmd-ctrl-h = "join-with left";
          alt-cmd-ctrl-j = "join-with down";
          alt-cmd-ctrl-k = "join-with up";
          alt-cmd-ctrl-l = "join-with right";

          # ----------------------------------
          # Focus

          # See: https://nikitabobko.github.io/AeroSpace/commands#focus
          alt-h = "focus left";
          alt-j = "focus down";
          alt-k = "focus up";
          alt-l = "focus right";

          # See: https://nikitabobko.github.io/AeroSpace/commands#workspace
          alt-1 = "workspace 一";
          alt-2 = "workspace 二";
          alt-3 = "workspace 三";
          alt-4 = "workspace 四";
          alt-5 = "workspace 五";
          alt-6 = "workspace 六";
          alt-7 = "workspace 七";
          alt-8 = "workspace 八";
          alt-9 = "workspace 九";
          alt-0 = "workspace 十";

          # ----------------------------------
          # Move

          # See: https://nikitabobko.github.io/AeroSpace/commands#move-node-to-workspace
          alt-shift-1 = [
            "move-node-to-workspace 一"
            sketchybar-trigger
          ];
          alt-shift-2 = [
            "move-node-to-workspace 二"
            sketchybar-trigger
          ];
          alt-shift-3 = [
            "move-node-to-workspace 三"
            sketchybar-trigger
          ];
          alt-shift-4 = [
            "move-node-to-workspace 四"
            sketchybar-trigger
          ];
          alt-shift-5 = [
            "move-node-to-workspace 五"
            sketchybar-trigger
          ];
          alt-shift-6 = [
            "move-node-to-workspace 六"
            sketchybar-trigger
          ];
          alt-shift-7 = [
            "move-node-to-workspace 七"
            sketchybar-trigger
          ];
          alt-shift-8 = [
            "move-node-to-workspace 八"
            sketchybar-trigger
          ];
          alt-shift-9 = [
            "move-node-to-workspace 九"
            sketchybar-trigger
          ];
          alt-shift-0 = [
            "move-node-to-workspace 十"
            sketchybar-trigger
          ];

          # Move node to previous/next desktop
          alt-shift-minus = [
            "move-node-to-workspace prev"
            sketchybar-trigger
          ];
          alt-shift-equal = [
            "move-node-to-workspace next"
            sketchybar-trigger
          ];

          # Move nodes around the workspace
          alt-shift-h = "move left";
          alt-shift-j = "move down";
          alt-shift-k = "move up";
          alt-shift-l = "move right";

          # ----------------------------------
          # Resize

          cmd-alt-h = "resize width -50";
          cmd-alt-j = "resize height -50";
          cmd-alt-k = "resize height +50";
          cmd-alt-l = "resize width +50";

          cmd-alt-left = "resize width -50";
          cmd-alt-down = "resize height -50";
          cmd-alt-up = "resize height +50";
          cmd-alt-right = "resize width +50";

          # ----------------------------------
          # Desktop

          # Toggle tiled/accordion layout
          alt-z = "layout h_tiles h_accordion";
          alt-v = "layout v_tiles v_accordion";

          # Master-Stack layout helpers
          alt-s = "exec-and-forget ${master-stack-layout}";
          alt-m = "exec-and-forget ${master-stack-swap}";
          alt-b = "balance-sizes";

          # Focus the previous/next desktop on current monitor
          alt-minus = "workspace prev";
          alt-equal = "workspace next";

          # Focus last desktop
          alt-backtick = "workspace-back-and-forth";
        };

        # ------------------------------------
        # Windows and Workspaces

        # $ aerospace list-apps
        on-window-detected = [
          # Set to floating
          {
            "if".app-id = "com.apple.finder";
            check-further-callbacks = true;
            run = [ "layout floating" ]; # the callback itself
          }
          {
            "if".app-id = "io.mpv";
            check-further-callbacks = true;
            run = [ "layout floating" ];
          }
        ];

        # Put workspaces on specific monitors
        workspace-to-monitor-force-assignment = {
          "一" = "main";
          "二" = "main";
          "三" = "main";
          "四" = "main";
          "五" = "main";
          "六" = "main";
          "七" = "main";
          "八" = "main";
          "九" = "secondary";
          "十" = "secondary";
        };

      };
    };

    home.activation.aerospace = ''
      if /usr/bin/pgrep -x "aerospace" >/dev/null; then
          ${aerospace-pkg}/bin/aerospace reload-config
      fi
    '';

  };

}

# Notes:
# - command = ctrl in Linux, basically everything minus ctrl+left and ctrl+right
# - option  = no equivalent, really only does ctrl+left and ctrl+right text actions
# - control = ctrl in linux, but only in the terminal, example: control+L to clear, also does some macOS window manager stuff (spaces, with control+up and control+down)
# https://chatgpt.com/c/684602aa-2560-8007-816a-9432316208e1
#
# option or control seem the best bet?

# TODO:
# - Touchpad gestures scroll workspaces (from goodies)
# - Keybind for screenshots

# FIXME:
# - When fullscreen-ing floating windows, it gets stuck
