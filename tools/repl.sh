#!/bin/sh
# An interactive Prolog session with every Eternity module loaded.
#
#   tools/repl.sh                 # Scryer Prolog
#   PROLOG=adaprolog tools/repl.sh
here=$(cd "$(dirname "$0")/.." && pwd)
PROLOG=${PROLOG:-scryer-prolog}
load=$(mktemp --suffix=.pl)
for f in unicode chronos chronos_ext arithmetica cosmos; do
    echo ":- use_module('$here/prolog/$f.pl')." >> "$load"
done
cat <<'EOF'
Encephalon: Eternity Edition. Modules loaded: Chronos, Arithmetica, Cosmos.
Try (end each query with a full stop; halt. to leave):

  chronos_understand(date(2024,2,28), 'last friday', D).
  chronos_understand(date(2024,2,28), 'the 5th of march, 2025', D).
  chronos_understand(date(2024,1,31), 'in a month', D), chronos_date_words(D, W).
  chronos_clock_range('9am to 10:30am', R).
  chronos_iso_week(date(2026,12,22), Year, Week).
  arithmetica_scale(80, 25, 100, R).
  arithmetica_sale([12, 8], 3, 15, S).
  cosmos_place([], coin, in, case, 0, W1), cosmos_place(W1, case, inside, bag, 1, W2),
      cosmos_apply(W2, bag, held_by('Eli'), 2, W3), cosmos_holder(W3, coin, Who).

EOF
"$PROLOG" "$load"
rm -f "$load"
