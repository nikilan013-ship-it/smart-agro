"""Loading shared files (the only module here that touches the disk)."""
from __future__ import annotations

import json
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
SHARED = REPO_ROOT / "shared"
RULES_PATH = SHARED / "disease_rules.json"
SCHEMA_PATH = SHARED / "disease_rules.schema.json"
VECTORS_PATH = SHARED / "disease_test_vectors.json"


def load_json(path: Path) -> dict:
    with open(path, encoding="utf-8") as fh:
        return json.load(fh)


def load_rules(path: Path = RULES_PATH) -> dict:
    return load_json(path)
