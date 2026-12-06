import os
import sys
import pytest

# Enforce isolated test environment BEFORE application modules import or read config
os.environ["TESTING"] = "true"
os.environ.setdefault("ENVIRONMENT", "test")

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import database
import storage_service
from main import app


@pytest.fixture(autouse=True)
def isolate_test_environment():
    """
    Fail-safe pytest isolation fixture:
    1. Immediately aborts test execution if a live production Supabase client
       was ever initialized without explicit RUN_LIVE_DB_TESTS=true opt-in.
    2. Clears in-memory test stores, profile cache, mock storage objects, and
       FastAPI dependency overrides before and after every test.
    """
    if database._supabase_client is not None and not database.is_live_db_tests_enabled():
        pytest.fail(
            "SECURITY FAIL-SAFE TRIGGERED: Live Supabase client initialized during automated tests "
            "without RUN_LIVE_DB_TESTS=true. Aborting to protect production records."
        )

    database.reset_test_stores()
    storage_service._mock_storage_objects.clear()
    app.dependency_overrides.clear()

    yield

    database.reset_test_stores()
    storage_service._mock_storage_objects.clear()
    app.dependency_overrides.clear()
