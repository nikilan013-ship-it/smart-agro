import pytest

from smart_agro.rules_io import load_rules


@pytest.fixture(scope="session")
def rules():
    return load_rules()


@pytest.fixture(scope="session")
def engine_cfg(rules):
    return rules["engine"]
