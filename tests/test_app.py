import unittest
from example.app import hostname


class UrlTest(unittest.TestCase):
    def test_http(self):
        self.assertEqual(hostname("https://example.org/path"), "example.org")

    def test_rejects_non_http(self):
        with self.assertRaises(ValueError):
            hostname("file:///tmp/test")

    def test_rejects_credentials(self):
        with self.assertRaises(ValueError):
            hostname("https://user:pass@example.org")


if __name__ == "__main__":
    unittest.main()
