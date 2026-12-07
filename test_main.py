"""
Unit tests
"""

import pytest

from main import DEFAULT_INPUT, custom_function, main


@pytest.mark.parametrize(
    ("input_value", "expected_output"),
    [
        ("test_input", "Custom function output: test_input"),
        (DEFAULT_INPUT, f"Custom function output: {DEFAULT_INPUT}"),
    ],
)
def test_custom_function(input_value, expected_output):
    """
    Test custom_function with a specific input and with the default value
    """
    assert custom_function(input_value) == expected_output


def test_main_with_argument(capsys):
    """
    Test main with an input argument
    """
    assert main(["test_input"]) == 0
    assert capsys.readouterr().out == "Custom function output: test_input\n"


def test_main_without_argument(capsys):
    """
    Test main falls back to the default value when no argument is given
    """
    assert main([]) == 0
    assert capsys.readouterr().out == f"Custom function output: {DEFAULT_INPUT}\n"
