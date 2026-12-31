#pragma once

#ifndef NDEBUG

#	include <print>
#	include <source_location>
#	include <string>
#	include <string_view>
#	include <format>
#	include <utility>
#	include <cstdint>

namespace Core::Utility::Logger {

	enum class Level : uint8_t {
		Trace,
		Info,
		Warning,
		Error
	};

	namespace Detail {

		constexpr std::string_view getLevelName(Level const& lvl) {
			switch (lvl) {
				case Level::Trace:
					return "TRACE";
				case Level::Info:
					return "INFO";
				case Level::Warning:
					return "WARNING";
				case Level::Error:
					return "ERROR";
			}

			return "UNKNOWN";
		}

		constexpr std::string_view getLevelColor(Level const& lvl) {
			switch (lvl) {
				case Level::Trace:
					return "\033[38;2;128;128;128m";
				case Level::Info:
					return "\033[38;2;192;192;192m";
				case Level::Warning:
					return "\033[38;2;192;192;32m";
				case Level::Error:
					return "\033[38;2;192;64;64m";
			}

			return "\033[0m";
		}

		constexpr std::string_view getFileName(std::source_location const& loc) {
			std::string_view path = loc.file_name();

			auto pos = path.find_last_of("/\\");
			return (pos == std::string_view::npos) ? path : path.substr(pos + 1);
		}

	} // namespace Detail

	template <typename... Args>
	void log(Level                       lvl,
	         std::source_location        srcLocation,
	         std::format_string<Args...> fmt,
	         Args&&... args) {
		std::string message = std::format(fmt, std::forward<Args>(args)...);

		std::println("{}[{}] [{}:{}] {}{}",
		             Detail::getLevelColor(lvl),
		             Detail::getLevelName(lvl),
		             Detail::getFileName(srcLocation),
		             srcLocation.line(),
		             message,
		             "\033[0m");
	}

} // namespace Core::Utility::Logger

#	define LOG_TRACE(...)                                                                         \
		Core::Utility::Logger::log(Core::Utility::Logger::Level::Trace,                            \
		                           std::source_location::current(),                                \
		                           __VA_ARGS__)
#	define LOG_INFO(...)                                                                          \
		Core::Utility::Logger::log(Core::Utility::Logger::Level::Info,                             \
		                           std::source_location::current(),                                \
		                           __VA_ARGS__)
#	define LOG_WARNING(...)                                                                       \
		Core::Utility::Logger::log(Core::Utility::Logger::Level::Warning,                          \
		                           std::source_location::current(),                                \
		                           __VA_ARGS__)
#	define LOG_ERROR(...)                                                                         \
		Core::Utility::Logger::log(Core::Utility::Logger::Level::Error,                            \
		                           std::source_location::current(),                                \
		                           __VA_ARGS__)

#else

#	define LOG_TRACE(...)   ((void)0)
#	define LOG_INFO(...)    ((void)0)
#	define LOG_WARNING(...) ((void)0)
#	define LOG_ERROR(...)   ((void)0)

#endif // !NDEBUG
