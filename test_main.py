"""
Unit tests
"""

import io
import unittest
from contextlib import redirect_stdout

from main import DEFAULT_INPUT, custom_function, main


class TestCustomFunction(unittest.TestCase):
    def test_custom_function_with_input(self):
        """
        Test custom_function with a specific input
        """
        input_value = "test_input"
        expected_output = "Custom function output: test_input"
        self.assertEqual(custom_function(input_value), expected_output)

    def test_custom_function_with_default_value(self):
        """
        Test custom_function with the default value
        """
        input_value = DEFAULT_INPUT
        expected_output = f"Custom function output: {DEFAULT_INPUT}"
        self.assertEqual(custom_function(input_value), expected_output)


class TestMain(unittest.TestCase):
    def run_main(self, argv):
        """
        Run main() with argv and return its exit code and stdout
        """
        stdout = io.StringIO()
        with redirect_stdout(stdout):
            exit_code = main(argv)
        return exit_code, stdout.getvalue()

    def test_main_with_argument(self):
        """
        Test main with an input argument
        """
        exit_code, output = self.run_main(["test_input"])
        self.assertEqual(exit_code, 0)
        self.assertEqual(output, "Custom function output: test_input\n")

    def test_main_without_argument(self):
        """
        Test main falls back to the default value when no argument is given
        """
        exit_code, output = self.run_main([])
        self.assertEqual(exit_code, 0)
        self.assertEqual(output, f"Custom function output: {DEFAULT_INPUT}\n")


if __name__ == "__main__":
    unittest.main()
