#!/usr/bin/env python3
"""Stage a headless bulk replay in an expendable local project copy.

Each cohort game uses the fresh state and story-owner initializers that Title
calls. No cohort game loads saved state. Its in-memory autosave acknowledges
the normal transaction, and its full ledger is verified at termination. The
separate title-to-ending replay uses the unmodified project and real saves.
"""
from pathlib import Path
import argparse


def replace(path, old, new):
    source = path.read_text()
    if source.count(old) != 1:
        raise ValueError(f"Unrecognized product version in {path}")
    path.write_text(source.replace(old, new))


def stage(root):
    if (root / ".git").exists():
        raise ValueError("Stage into a disposable, imported export")
    save = root / "autoloads/SaveManager.gd"
    replace(save, "\tvar state = GameState.serialize()\n\t# 로그 크기 캡",
            "\tif slot == AUTOSAVE_SLOT:\n\t\tsave_completed.emit(true, slot)\n\t\treturn true\n\tvar state = GameState.serialize()\n\t# 로그 크기 캡")
    flow = root / "systems/FullStoryFlow.gd"
    replace(flow, "var state := snapshot()\n\treturn owns_session() \\\n\t\tand _environment_allowed(str(state.get(\"profile\", \"\"))) and _valid_state(state)",
            "return owns_session() and is_full_run()")
    # These fresh processes never restore a snapshot. Mutate the private
    # receipt ledger in place while keeping the public snapshot a deep copy.
    # The cohort adapter validates the full ledger once before publishing.
    ledger = flow.read_text()
    if "var state := snapshot()" not in ledger:
        raise ValueError("Internal calendar transactions changed")
    flow.write_text(ledger.replace("var state := snapshot()", "var state := _session_state()"))
    replace(flow, "GameState.flags[STATE_KEY] = state.duplicate(true)", "GameState.flags[STATE_KEY] = state")
    probe = root / "tools/FounderReplay.gd"
    replace(probe, 'row["ending"] = _ending_id', '''if not preload("res://systems/FullStoryFlow.gd")._valid_state(preload("res://systems/FullStoryFlow.gd").snapshot()):
            _errors.append("invalid complete cohort calendar ledger")
        row["ending"] = _ending_id'''.replace("            ", "\t\t\t").replace("        ", "\t\t"))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("staging_copy", type=Path)
    stage(parser.parse_args().staging_copy)
