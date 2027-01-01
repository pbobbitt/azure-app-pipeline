import os
import tempfile
import unittest
from unittest.mock import patch

from app import app


class AppTest(unittest.TestCase):
    def test_home_page_loads(self):
        with tempfile.TemporaryDirectory() as data_dir:
            with patch.dict(os.environ, {"DATA_DIR": data_dir, "SEARCH_THREADS": "4"}):
                response = app.test_client().get("/")
        self.assertEqual(response.status_code, 200)
        self.assertIn("SEARCH_THREADS: 4", response.text)


if __name__ == "__main__":
    unittest.main()
