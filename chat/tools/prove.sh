#!/bin/sh
# Proves the chat's SPARK units with gnatprove (from Alire: `alr get
# gnatprove`, or a release of https://github.com/alire-project/GNAT-FSF-builds).
# Every check must be proved; gnatprove exits non-zero otherwise.
cd "$(dirname "$0")/.." || exit 1
exec gnatprove -P prove.gpr -j0 --level=2 --timeout=40 --checks-as-errors=on \
  -u day_clock.adb -u save_text.adb -u terminal_text.adb \
  -u entry_layout.adb -u weight_format.adb -u turn_taking.adb -u markdown_text.adb -u prose_text.adb "$@"
