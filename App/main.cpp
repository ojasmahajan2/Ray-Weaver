#include <exception>
#include <print>
#include <string_view>
#include <cstdlib>

import core;

auto main(int argc, char** argv) -> int {
	try {
		
	}
	catch (std::exception const& error) {
		constexpr std::string_view boldRed = "\033[38;2;255;64;64m\033[1m";
		constexpr std::string_view clear   = "\033[0m";

		std::println(stderr, "\n{}[ERROR]: {}{}", 
					 boldRed,
					 error.what(),
					 clear);

		return EXIT_FAILURE;
	}

	return EXIT_SUCCESS;
}
