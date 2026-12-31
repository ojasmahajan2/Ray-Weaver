add_executable(app)

target_sources(
	app
		PRIVATE
			main.cpp

			AppLayer.cpp

		PRIVATE
			FILE_SET HEADERS
			BASE_DIRS ${CMAKE_CURRENT_SOURCE_DIR}
			FILES
				AppLayer.h
)

	set_target_properties(
		app
			PROPERTIES
				WIN32_EXECUTABLE $<NOT:$<CONFIG:Debug>>
	)

	target_link_options(
		app
			PRIVATE
				$<$<AND:$<PLATFORM_ID:Windows>,$<CXX_COMPILER_ID:MSVC>,$<NOT:$<CONFIG:Debug>>>:/ENTRY:mainCRTStartup>
				$<$<AND:$<PLATFORM_ID:Windows>,$<CXX_COMPILER_ID:GNU>,$<NOT:$<CONFIG:Debug>>>:-Wl,-e,mainCRTStartup>
	)

target_link_libraries(
	app
		PRIVATE
			core
)

	get_target_property(linked_libs app LINK_LIBRARIES)

	if(core IN_LIST linked_libs)
		message(STATUS "core is linked to app")
	else()
		message(FATAL_ERROR "Failed to link core to app")
	endif()