#!/usr/bin/env sh

# Amethyst uses native macOS Mission Control spaces, which SketchyBar can
# observe directly with its built-in space component.
# These are indicators only: Amethyst has no command to focus a space.

if [ "$1" = "init" ]; then
    for sid in 1 2 3 4 5 6 7 8 9 10; do
        sketchybar \
            --add space "space.$sid" left \
            --set "space.$sid" \
            space="$sid" \
            icon.drawing=off \
            label="$sid" \
            label.padding_left=12 \
            label.padding_right=12 \
            background.color="$BGCOLOR" \
            background.corner_radius=0 \
            background.height=32 \
            background.drawing=off \
            script="$CONFIG_DIR/plugins/space.sh"
    done

    return 0
fi
