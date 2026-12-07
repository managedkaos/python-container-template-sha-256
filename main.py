#!/usr/bin/env python3
"""
Use this template to create a custom Python function
"""

import argparse
import sys

DEFAULT_INPUT = "default_value"


def custom_function(function_input):
    """
    Update or replace this function as needed.
    """
    return f"Custom function output: {function_input}"


def main(argv=None):
    """
    Parse command-line arguments and run custom_function.
    """
    parser = argparse.ArgumentParser(description=__doc__.strip())
    parser.add_argument(
        "input_value",
        nargs="?",
        default=DEFAULT_INPUT,
        help=f"value to pass to custom_function (default: {DEFAULT_INPUT})",
    )
    args = parser.parse_args(argv)

    print(custom_function(args.input_value))
    return 0


if __name__ == "__main__":
    sys.exit(main())
