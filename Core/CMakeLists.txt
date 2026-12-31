add_library(core STATIC)

target_sources(
	core
		PRIVATE
			src/Threading/ThreadSystem.cpp

			src/Windowing/WindowSystem.cpp
			src/Windowing/Components/Window.cpp

			src/Rendering/RenderSystem.cpp

			src/Networking/NetworkSystem.cpp

		PUBLIC
			FILE_SET CXX_MODULES
			BASE_DIRS include
			FILES
				include/Core.cppm

		PRIVATE
			FILE_SET private_headers TYPE HEADERS
			BASE_DIRS src
			FILES
				src/Application.hpp

				src/Layering/LayerSystem.hpp
				src/Layering/Layer.hpp

				src/Threading/ThreadSystem.h

				src/Windowing/WindowSystem.h
				src/Windowing/Components/Window.h

				src/Rendering/RenderSystem.h

				src/Networking/NetworkSystem.h
)


target_compile_features(
	core
		PUBLIC
			cxx_std_23
)

target_precompile_headers(
	core
		PUBLIC
			${CMAKE_CURRENT_SOURCE_DIR}/pch/Logger.hpp
)

set_source_files_properties(
	include/Core.cppm
		PROPERTIES
			SKIP_PRECOMPILE_HEADERS ON
)

# =============================================================================

find_package(Vulkan QUIET)

if(Vulkan_FOUND)
	message("Vulkan ${Vulkan_VERSION} SDK found: (${Vulkan_INCLUDE_DIRS})")
else()
	include(FetchContent)

	FetchContent_Declare(
    Vulkan-Headers
    GIT_REPOSITORY https://github.com/KhronosGroup/Vulkan-Headers.git
    GIT_TAG        v1.4.368
    GIT_SHALLOW    TRUE
)

set(VULKAN_HPP_BUILD_WITH_LOCAL_VULKAN_HPP ON CACHE BOOL "" FORCE)
set(VULKAN_HPP_DISPATCH_LOADER_DYNAMIC ON CACHE BOOL "" FORCE)

FetchContent_Declare(
    Vulkan-Hpp
    GIT_REPOSITORY https://github.com/KhronosGroup/Vulkan-Hpp.git
    GIT_TAG        v1.4.368
    GIT_SHALLOW    TRUE
)

FetchContent_MakeAvailable(Vulkan-Headers Vulkan-Hpp)

target_link_libraries(
	core
		PRIVATE
			Vulkan::Hpp
)
endif()

target_link_libraries(
	core 
		PRIVATE
			Vulkan::Headers
)

target_compile_definitions(
		core
			PRIVATE
				VK_NO_PROTOTYPES
				VULKAN_HPP_NO_CONSTRUCTORS
				VULKAN_HPP_DISPATCH_LOADER_DYNAMIC=1
)

# =============================================================================
	
include(FetchDependencies.cmake)

target_link_libraries(
	core
		PRIVATE
			OS::Platform
			GPUOpen::VulkanMemoryAllocator
			glm::glm
			imgui::imgui
)

# =============================================================================

if(MSVC)
    target_compile_options(core PUBLIC /utf-8)
elseif(CMAKE_CXX_COMPILER_ID STREQUAL "GNU")
    target_compile_options(core PUBLIC -finput-charset=UTF-8 -fexec-charset=UTF-8)
endif()