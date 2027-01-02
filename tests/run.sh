#!/bin/sh
# Check the Eternity Edition's Prolog against the Rust it replaces, on two
# independent Prolog systems: Scryer Prolog and ada-prolog. Every case must
# pass on both. The cases come from oracles in the Encephalon workspace
# (crates/<crate>/examples/eternity_cases.rs), which run the Rust itself.
#
#   tests/run.sh                          every component
#   tests/run.sh aeterna_ext cosmos       only these
#   tests/run.sh --no-rust                only the cases kept in tests/, which
#                                         need no Encephalon (as CI runs it)
#   ENCEPHALON=/path/to/Encephalon ADAPROLOG=/path/to/adaprolog SCRYER=scryer-prolog tests/run.sh
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
rust=yes
if [ "${1:-}" = "--no-rust" ]; then
    rust=no
    shift
else
    root=$(cd "${ENCEPHALON:-$here/../../rust/Lexicon-Grammaticae}" && pwd)
fi
only=$*
ran=0
SCRYER=${SCRYER:-scryer-prolog}
ADAPROLOG=${ADAPROLOG:-adaprolog}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
status=0

# component  oracle-crate  prolog-files...
check() {
    name=$1 crate=$2
    shift 2
    if [ -n "$only" ]; then
        case " $only " in *" $name "*) ;; *) return 0 ;; esac
    fi
    if [ $rust = no ] && [ "$crate" != "-" ]; then
        if [ ! -f "$here/tests/${name}_cases.pl" ]; then
            echo "skip $name: all its cases come from the Rust"
            ran=$((ran + 1))
            return 0
        fi
        echo "note $name: only its cases in tests/, not the Rust's"
        crate=-
    fi
    ran=$((ran + 1))
    if [ "${crate%%:*}" = "lexi" ]; then
        # Only the cases: loading the lexicon prints to stdout as well.
        (cd "$root" && cargo run --release -q -p lexi --example eternity_aeterna -- "${crate#lexi:}" 2> /dev/null) | grep '^expect(' > "$work/$name.cases.pl"
    elif [ "$crate" != "-" ]; then
        (cd "$root" && cargo run --release -q -p "$crate" --example eternity_cases) > "$work/$name.cases.pl"
    else
        : > "$work/$name.cases.pl"
    fi
    # One file: a second file's expect/2 would replace the first's.
    if [ -f "$here/tests/${name}_cases.pl" ]; then
        cat "$here/tests/${name}_cases.pl" >> "$work/$name.cases.pl"
    fi
    {
        for f in "$@"; do echo ":- use_module('$here/$f')."; done
        echo ":- use_module('$here/tests/check.pl')."
        echo ":- use_module('$work/$name.cases.pl')."
    } > "$work/$name.main.pl"
    want=$(grep -c '^expect(' "$work/$name.cases.pl" || true)
    if [ "$want" -eq 0 ]; then
        echo "FAIL $name: no cases"
        status=1
        return 0
    fi
    for runtime in "$SCRYER" "$ADAPROLOG"; do
        out=$(echo "check." | "$runtime" "$work/$name.main.pl" 2>&1 | grep -E 'passed|MISMATCH|rror' || true)
        if echo "$out" | grep -q "^passed($want) failed(0)\$"; then
            echo "ok   $name on $(basename "$runtime"): $want cases"
        else
            echo "FAIL $name on $(basename "$runtime") (want $want):"
            echo "$out" | head -20
            status=1
        fi
    done
}

check chronos lexicon_chronos prolog/unicode.pl prolog/chronos.pl prolog/chronos_ext.pl tests/chronos_harness.pl
check arithmetica lexicon_arithmetica prolog/arithmetica.pl tests/arithmetica_harness.pl
check cosmos lexicon_cosmos prolog/unicode.pl prolog/cosmos.pl tests/cosmos_harness.pl
check aeterna_ext - prolog/unicode.pl prolog/aeterna_data.pl prolog/aeterna.pl prolog/aeterna_knowledge.pl prolog/aeterna_definitions.pl prolog/aeterna_concepts.pl prolog/aeterna_reason.pl prolog/aeterna_ext.pl prolog/aeterna_turns.pl
check aeterna_intellectus - prolog/unicode.pl prolog/aeterna_data.pl prolog/aeterna.pl prolog/aeterna_knowledge.pl prolog/aeterna_definitions.pl prolog/aeterna_concepts.pl prolog/aeterna_reason.pl prolog/aeterna_intellectus.pl prolog/aeterna_intellectus_rules.pl prolog/aeterna_ext.pl
check aeterna_readings - prolog/aeterna_reading_tables.pl prolog/aeterna_readings.pl
check aeterna_memory - prolog/unicode.pl prolog/aeterna_data.pl prolog/aeterna.pl prolog/aeterna_knowledge.pl prolog/aeterna_definitions.pl prolog/aeterna_concepts.pl prolog/aeterna_reason.pl prolog/aeterna_ext.pl prolog/aeterna_user.pl prolog/aeterna_memory.pl
check aeterna_depends - prolog/unicode.pl prolog/aeterna_data.pl prolog/aeterna.pl prolog/aeterna_knowledge.pl prolog/aeterna_definitions.pl prolog/aeterna_concepts.pl prolog/aeterna_reason.pl prolog/aeterna_ext.pl prolog/aeterna_user.pl prolog/aeterna_memory.pl prolog/aeterna_depends.pl
check aeterna_intent - prolog/unicode.pl prolog/aeterna_data.pl prolog/aeterna.pl prolog/aeterna_knowledge.pl prolog/aeterna_definitions.pl prolog/aeterna_concepts.pl prolog/aeterna_reason.pl prolog/aeterna_ext.pl prolog/aeterna_user.pl prolog/aeterna_memory.pl prolog/aeterna_intent.pl
check aeterna_math_ext - prolog/unicode.pl prolog/aeterna_data.pl prolog/aeterna.pl prolog/aeterna_math.pl prolog/aeterna_math_ext.pl
check aeterna_planets - prolog/unicode.pl prolog/aeterna_data.pl prolog/aeterna.pl prolog/aeterna_knowledge.pl prolog/aeterna_definitions.pl prolog/aeterna_concepts.pl prolog/aeterna_reason.pl prolog/aeterna_ext.pl prolog/aeterna_planets_facts.pl prolog/aeterna_planets.pl
check aeterna_typos - prolog/unicode.pl prolog/aeterna_data.pl prolog/aeterna.pl prolog/aeterna_knowledge.pl prolog/aeterna_definitions.pl prolog/aeterna_concepts.pl prolog/aeterna_reason.pl prolog/aeterna_ext.pl prolog/aeterna_user.pl prolog/aeterna_memory.pl prolog/aeterna_typos.pl
check aeterna_think - prolog/unicode.pl prolog/aeterna_data.pl prolog/aeterna.pl prolog/aeterna_knowledge.pl prolog/aeterna_definitions.pl prolog/aeterna_concepts.pl prolog/aeterna_reason.pl prolog/aeterna_ext.pl prolog/aeterna_user.pl prolog/aeterna_memory.pl prolog/aeterna_think.pl
check aeterna_grammar - prolog/unicode.pl prolog/aeterna_data.pl prolog/aeterna.pl prolog/aeterna_knowledge.pl prolog/aeterna_definitions.pl prolog/aeterna_concepts.pl prolog/aeterna_reason.pl prolog/aeterna_ext.pl prolog/aeterna_user.pl prolog/aeterna_memory.pl prolog/aeterna_grammar.pl
check aeterna_dates - prolog/unicode.pl prolog/aeterna_data.pl prolog/aeterna.pl prolog/aeterna_knowledge.pl prolog/aeterna_definitions.pl prolog/aeterna_concepts.pl prolog/aeterna_reason.pl prolog/aeterna_ext.pl prolog/chronos.pl prolog/chronos_ext.pl prolog/aeterna_dates.pl
check aeterna_care - prolog/unicode.pl prolog/aeterna_data.pl prolog/aeterna.pl prolog/aeterna_knowledge.pl prolog/aeterna_definitions.pl prolog/aeterna_concepts.pl prolog/aeterna_reason.pl prolog/aeterna_ext.pl prolog/aeterna_care.pl
check aeterna_story -  prolog/unicode.pl prolog/aeterna_data.pl prolog/aeterna.pl prolog/aeterna_knowledge.pl prolog/aeterna_definitions.pl prolog/aeterna_concepts.pl prolog/aeterna_reason.pl prolog/aeterna_intellectus.pl prolog/aeterna_intellectus_rules.pl prolog/aeterna_ext.pl prolog/aeterna_planets_facts.pl prolog/aeterna_planets.pl prolog/aeterna_math.pl prolog/aeterna_math_ext.pl prolog/aeterna_user.pl prolog/aeterna_memory.pl prolog/aeterna_depends.pl prolog/aeterna_intent.pl prolog/aeterna_typos.pl prolog/aeterna_think.pl prolog/aeterna_grammar.pl prolog/aeterna_turns.pl prolog/chronos.pl prolog/chronos_ext.pl prolog/aeterna_dates.pl prolog/aeterna_care.pl prolog/aeterna_reading_tables.pl prolog/aeterna_readings.pl prolog/aeterna_passages.pl prolog/aeterna_verb_forms.pl prolog/aeterna_idioms.pl prolog/aeterna_story.pl  tests/story_harness.pl
check aeterna_user lexi:user-cases prolog/unicode.pl prolog/aeterna_data.pl prolog/aeterna.pl prolog/aeterna_user.pl
check aeterna_turns lexi:turn-cases prolog/unicode.pl prolog/aeterna_data.pl prolog/aeterna.pl prolog/aeterna_user.pl prolog/aeterna_turns.pl
check aeterna_definitions lexi:def-cases prolog/unicode.pl prolog/aeterna_data.pl prolog/aeterna.pl prolog/aeterna_knowledge.pl prolog/aeterna_definitions.pl prolog/aeterna_concepts.pl prolog/aeterna_reason.pl prolog/aeterna_ext.pl tests/aeterna_def_harness.pl
check aeterna_math lexi:math-cases prolog/unicode.pl prolog/aeterna_data.pl prolog/aeterna.pl prolog/aeterna_math.pl
check aeterna_reason lexi:isa-cases prolog/unicode.pl prolog/aeterna_data.pl prolog/aeterna.pl prolog/aeterna_concepts.pl prolog/aeterna_reason.pl
if [ -n "$only" ] && [ $ran -ne $(echo "$only" | wc -w) ]; then
    echo "FAIL: not every component of '$only' exists"
    status=1
fi
exit $status
