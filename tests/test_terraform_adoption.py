"""Ensure the adoption gate refuses infrastructure mutations."""
import json
from pathlib import Path
import subprocess
import sys

import pytest

SCRIPT = Path(__file__).resolve().parents[1] / "scripts/check_terraform_adoption.py"


def run_guard(tmp_path, actions, **flags):
    plan = {
        "complete": True,
        "errored": False,
        "resource_changes": [{
            "address": "google_storage_bucket.raw",
            "change": {"actions": actions, "importing": {"id": "existing-bucket"}},
        }],
        **flags,
    }
    path = tmp_path / "plan.json"
    path.write_text(json.dumps(plan), encoding="utf-8")
    return subprocess.run([sys.executable, str(SCRIPT), str(path)], capture_output=True, text=True)


def test_import_without_mutation_passes(tmp_path):
    result = run_guard(tmp_path, ["no-op"])
    assert result.returncode == 0
    assert "1 imports" in result.stdout


@pytest.mark.parametrize("actions", [["create"], ["update"], ["delete"], ["delete", "create"], ["create", "delete"]])
def test_creates_updates_and_destruction_are_rejected(tmp_path, actions):
    result = run_guard(tmp_path, actions)
    assert result.returncode != 0
    assert "google_storage_bucket.raw" in result.stderr


@pytest.mark.parametrize("flags", [{"complete": False}, {"errored": True}, {"resource_changes": []}])
def test_incomplete_or_empty_plans_are_rejected(tmp_path, flags):
    assert run_guard(tmp_path, ["no-op"], **flags).returncode != 0
