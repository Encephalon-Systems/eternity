"""Keep what Intellectus uses of Wizard of Wikipedia, small enough to store.

    python3 -I intellectus/sources/wow_extract.py UNPACKED OUT

UNPACKED holds the files of ParlAI's wizard_of_wikipedia.tgz (train.json,
valid_random_split.json, test_random_split.json). OUT receives
wow/{train,valid,test}.jsonl.xz: one dialogue a line, {"topic": ...,
"turns": [{"wizard": bool, "text": ..., "sentence": ...}]}, where
"sentence" is the Wikipedia sentence the wizard marked as used ("" when
none). Everything else (the retrieved passages, the personas, the ratings)
is dropped. Deterministic: the same input gives byte-identical output.

Wizard of Wikipedia: CC BY 4.0, Dinan et al. 2019 (see ../DATA.md).
"""
import json
import lzma
import os
import sys

SPLITS = {"train": "train.json", "valid": "valid_random_split.json", "test": "test_random_split.json"}


def turns(dialog):
    out = []
    for t in dialog:
        checked = t.get("checked_sentence") or {}
        sentence = ""
        if checked and not any("no_passages_used" in k for k in checked):
            sentence = " ".join(checked.values())
        out.append({"wizard": t["speaker"].endswith("Wizard"), "text": t["text"], "sentence": sentence})
    return out


def main():
    src, out = sys.argv[1], sys.argv[2]
    os.makedirs(os.path.join(out, "wow"), exist_ok=True)
    for split, name in SPLITS.items():
        with open(os.path.join(src, name), encoding="utf-8") as f:
            data = json.load(f)
        path = os.path.join(out, "wow", f"{split}.jsonl.xz")
        with lzma.open(path, "wt", encoding="utf-8", preset=9) as f:
            for d in data:
                f.write(json.dumps({"topic": d["chosen_topic"], "turns": turns(d["dialog"])},
                                   ensure_ascii=False, sort_keys=True) + "\n")
        print(f"{split}: {len(data)} dialogues -> {path} ({os.path.getsize(path) // 1024} KB)")


if __name__ == "__main__":
    main()
