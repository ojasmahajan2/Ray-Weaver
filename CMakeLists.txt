cmake_minimum_required(VERSION 3.28...4.4)

project(
	Ray-Weaver	
	VERSION 1.0.0
	LANGUAGES C CXX
)

set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

message("------------------ STATS ------------------")
message("Compiler:	${CMAKE_CXX_COMPILER_ID} ${CMAKE_CXX_COMPILER_VERSION}")
message("Language:	C++${CMAKE_CXX_STANDARD}")
message("Platform:	${CMAKE_CXX_PLATFORM_ID} ${CMAKE_CXX_COMPILER_ARCHITECTURE_ID}")
message("-------------------------------------------")

add_subdirectory(Core)
add_subdirectory(App)
