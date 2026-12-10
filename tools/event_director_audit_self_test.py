#!/usr/bin/env python3
"""Regression fixtures for event-specific deferred reservations in GameState."""
import unittest

from event_director_audit import parse_deferred_choice_edges


class DeferredChoiceEdgesTest(unittest.TestCase):
    def test_single_and_grouped_sources(self):
        source = '''func apply_choice(event, choice):
	var id := str(event.get("id", ""))
	if event.get("id") == "solo" and choice == 1:
		add_deferred_event("later", 2)
	if _full_story_run() and id in ["founder_a", "founder_b"] and choice == 0:
		if not flags.get("growing", false):
			add_deferred_event("customer", 8)
		if id == "founder_b":
			add_deferred_event("partner", 2)
'''
        self.assertEqual(parse_deferred_choice_edges(source), {
            "solo": {"later"}, "founder_a": {"customer"},
            "founder_b": {"customer", "partner"},
        })
        self.assertNotIn("solo", parse_deferred_choice_edges(
            source.replace('add_deferred_event("later", 2)', 'pass')))
        self.assertNotIn("founder_a", parse_deferred_choice_edges(
            source.replace('add_deferred_event("customer", 8)', 'pass')))

    def test_unrelated_sources_and_destinations_are_excluded(self):
        source = '''func apply_choice(event, choice):
	var id := str(event.get("id", ""))
	if event.get("id") != "excluded":
		add_deferred_event("wrong", 8)
	if id not in ["founder_a", "founder_b"]:
		add_deferred_event("wrong", 8)
	if id in ["founder_a", "founder_b"] or debug_mode:
		add_deferred_event("wrong", 8)
	if target_id in ["unrelated"]:
		add_deferred_event("wrong", 8)
	if id == "solo":
		# add_deferred_event("comment", 8)
		print("add_deferred_event")
	else:
		add_deferred_event("different_branch", 8)
	add_deferred_event("unconditional", 8)
func other(event):
	if event.get("id") == "outside":
		add_deferred_event("wrong_function", 8)
'''
        self.assertEqual(parse_deferred_choice_edges(source), {})

    def test_alias_must_be_the_event_id(self):
        source = '''func apply_choice(event, choice):
	var id := str(choice.get("id", ""))
	if id in ["a", "b"]:
		add_deferred_event("not_an_event_guard", 8)
'''
        self.assertEqual(parse_deferred_choice_edges(source), {})


if __name__ == "__main__":
    unittest.main()
