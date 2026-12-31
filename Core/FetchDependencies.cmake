include_guard(GLOBAL)

if(CMAKE_VERSION VERSION_LESS 3.25)
    message(FATAL_ERROR "[FetchDependencies] CMake 3.25 or newer is required (found ${CMAKE_VERSION}).")
endif()

# Configure FetchContent defaults before include(FetchContent) so CLI -D overrides still work
set(FETCHCONTENT_UPDATES_DISCONNECTED ON CACHE BOOL "Disable FetchContent remote updates on reconfigure")
set(FETCHCONTENT_QUIET ON CACHE BOOL "Silence FetchContent download output" FORCE)

include(FetchContent)

# 1. Vulkan Headers (handled by caller via Vulkan SDK or FetchContent; find SDK only as fallback)
set(_FETCH_VULKAN_PREDEFINED FALSE)
if(TARGET Vulkan::Headers)
    set(_FETCH_VULKAN_PREDEFINED TRUE)
else()
    find_package(Vulkan QUIET)
    if(TARGET Vulkan::Headers)
        get_target_property(_vk_is_imported Vulkan::Headers IMPORTED)
        if(_vk_is_imported)
            set_property(TARGET Vulkan::Headers PROPERTY IMPORTED_GLOBAL TRUE)
        endif()
    endif()
    if(TARGET Vulkan::Vulkan)
        get_target_property(_vk_lib_imported Vulkan::Vulkan IMPORTED)
        if(_vk_lib_imported)
            set_property(TARGET Vulkan::Vulkan PROPERTY IMPORTED_GLOBAL TRUE)
        endif()
    endif()
endif()

set_property(GLOBAL PROPERTY _FETCH_DEPS_VULKAN_FOUND "${Vulkan_FOUND}")
set_property(GLOBAL PROPERTY _FETCH_DEPS_VULKAN_VERSION "${Vulkan_VERSION}")

# 2. Native OS Platform Dependencies (Windows Win32 API / Linux Wayland + X11 XCB)
add_library(os_platform INTERFACE)
add_library(OS::Platform ALIAS os_platform)

if(WIN32)
    target_compile_definitions(os_platform INTERFACE
        VK_USE_PLATFORM_WIN32_KHR
        WIN32_LEAN_AND_MEAN
        NOMINMAX
    )

    target_link_libraries(os_platform INTERFACE
        user32
        gdi32
        kernel32
        dwmapi
        shcore
        shell32
        ole32
        advapi32
        imm32
        winmm
    )

    set_property(GLOBAL PROPERTY _FETCH_DEPS_OS_BACKEND "Win32")
elseif(CMAKE_SYSTEM_NAME STREQUAL "Linux")
    option(OS_ENABLE_WAYLAND "Enable Wayland OS backend on Linux" ON)
    option(OS_ENABLE_X11     "Enable X11 (XCB) OS backend on Linux" ON)

    find_package(Threads REQUIRED)
    find_package(PkgConfig REQUIRED)

    pkg_check_modules(XKBCOMMON QUIET IMPORTED_TARGET GLOBAL xkbcommon)
    if(NOT TARGET PkgConfig::XKBCOMMON)
        message(FATAL_ERROR "[FetchDependencies] Missing required Linux OS dependency 'xkbcommon' (e.g. libxkbcommon-dev / libxkbcommon-devel).")
    endif()

    set(_FETCH_WAYLAND_ACTIVE FALSE)
    set(_FETCH_X11_ACTIVE FALSE)

    if(OS_ENABLE_WAYLAND)
        pkg_check_modules(WAYLAND_CLIENT QUIET IMPORTED_TARGET GLOBAL wayland-client)
        if(TARGET PkgConfig::WAYLAND_CLIENT)
            set(_FETCH_WAYLAND_ACTIVE TRUE)

            pkg_check_modules(WAYLAND_CURSOR QUIET IMPORTED_TARGET GLOBAL wayland-cursor)
            pkg_check_modules(WAYLAND_PROTOCOLS QUIET wayland-protocols)
            find_program(WAYLAND_SCANNER_EXECUTABLE NAMES wayland-scanner)
            if(NOT WAYLAND_SCANNER_EXECUTABLE)
                pkg_check_modules(WAYLAND_SCANNER_PKG QUIET wayland-scanner)
                if(WAYLAND_SCANNER_PKG_FOUND)
                    pkg_get_variable(WAYLAND_SCANNER_EXECUTABLE wayland-scanner wayland_scanner)
                endif()
            endif()

            if(WAYLAND_PROTOCOLS_FOUND)
                pkg_get_variable(_FETCH_WL_PROTOCOLS_DIR wayland-protocols pkgdatadir)
                set(OS_WAYLAND_PROTOCOLS_DIR "${_FETCH_WL_PROTOCOLS_DIR}" CACHE PATH "Path to wayland-protocols XML directory")
            endif()
            if(WAYLAND_SCANNER_EXECUTABLE)
                set(OS_WAYLAND_SCANNER "${WAYLAND_SCANNER_EXECUTABLE}" CACHE FILEPATH "Path to wayland-scanner executable")
            endif()

            target_compile_definitions(os_platform INTERFACE VK_USE_PLATFORM_WAYLAND_KHR)
            target_link_libraries(os_platform INTERFACE PkgConfig::WAYLAND_CLIENT)
            if(TARGET PkgConfig::WAYLAND_CURSOR)
                target_link_libraries(os_platform INTERFACE PkgConfig::WAYLAND_CURSOR)
                set_property(GLOBAL PROPERTY _FETCH_DEPS_WAYLAND_CURSOR TRUE)
            else()
                set_property(GLOBAL PROPERTY _FETCH_DEPS_WAYLAND_CURSOR FALSE)
            endif()
        else()
            message(WARNING "[FetchDependencies] Wayland backend requested (OS_ENABLE_WAYLAND=ON), but 'wayland-client' was not found.")
        endif()
    endif()

    if(OS_ENABLE_X11)
        pkg_check_modules(XCB QUIET IMPORTED_TARGET GLOBAL xcb)
        pkg_check_modules(XKBCOMMON_X11 QUIET IMPORTED_TARGET GLOBAL xkbcommon-x11)
        if(TARGET PkgConfig::XCB AND TARGET PkgConfig::XKBCOMMON_X11)
            set(_FETCH_X11_ACTIVE TRUE)
            target_compile_definitions(os_platform INTERFACE VK_USE_PLATFORM_XCB_KHR)
            target_link_libraries(os_platform INTERFACE
                PkgConfig::XCB
                PkgConfig::XKBCOMMON_X11
            )
        else()
            set(_FETCH_X11_MISSING "")
            if(NOT TARGET PkgConfig::XCB)
                list(APPEND _FETCH_X11_MISSING "xcb")
            endif()
            if(NOT TARGET PkgConfig::XKBCOMMON_X11)
                list(APPEND _FETCH_X11_MISSING "xkbcommon-x11")
            endif()
            list(JOIN _FETCH_X11_MISSING ", " _FETCH_X11_MISSING_STR)
            message(WARNING "[FetchDependencies] X11 (XCB) backend requested (OS_ENABLE_X11=ON), but '${_FETCH_X11_MISSING_STR}' was not found.")
        endif()
    endif()

    if(NOT _FETCH_WAYLAND_ACTIVE AND NOT _FETCH_X11_ACTIVE)
        message(FATAL_ERROR "[FetchDependencies] No Linux display backend available. Enable/install Wayland ('wayland-client') and/or X11 ('xcb', 'xkbcommon-x11') along with 'xkbcommon'.")
    endif()

    target_link_libraries(os_platform INTERFACE
        PkgConfig::XKBCOMMON
        Threads::Threads
    )

    if(CMAKE_DL_LIBS)
        target_link_libraries(os_platform INTERFACE ${CMAKE_DL_LIBS})
    endif()

    set_property(GLOBAL PROPERTY _FETCH_DEPS_OS_BACKEND "Linux")
    set_property(GLOBAL PROPERTY _FETCH_DEPS_WAYLAND_ACTIVE "${_FETCH_WAYLAND_ACTIVE}")
    set_property(GLOBAL PROPERTY _FETCH_DEPS_X11_ACTIVE "${_FETCH_X11_ACTIVE}")
    set_property(GLOBAL PROPERTY _FETCH_DEPS_WAYLAND_VERSION "${WAYLAND_CLIENT_VERSION}")
    set_property(GLOBAL PROPERTY _FETCH_DEPS_XCB_VERSION "${XCB_VERSION}")
    set_property(GLOBAL PROPERTY _FETCH_DEPS_XKBCOMMON_VERSION "${XKBCOMMON_VERSION}")
else()
    message(FATAL_ERROR "[FetchDependencies] Unsupported OS '${CMAKE_SYSTEM_NAME}'. Only Windows and Linux (Wayland / X11 XCB) are supported.")
endif()

# Save and suppress noisy configure-time logs and deprecation warnings from third-party libraries
set(_FETCH_HAD_LOG_LEVEL FALSE)
if(DEFINED CMAKE_MESSAGE_LOG_LEVEL)
    set(_FETCH_HAD_LOG_LEVEL TRUE)
    set(_FETCH_PREV_LOG_LEVEL "${CMAKE_MESSAGE_LOG_LEVEL}")
endif()
set(CMAKE_MESSAGE_LOG_LEVEL ERROR)

set(_FETCH_HAD_WARN_DEPRECATED FALSE)
if(DEFINED CMAKE_WARN_DEPRECATED)
    set(_FETCH_HAD_WARN_DEPRECATED TRUE)
    set(_FETCH_PREV_WARN_DEPRECATED "${CMAKE_WARN_DEPRECATED}")
endif()
set(CMAKE_WARN_DEPRECATED OFF)

set(_FETCH_HAD_SUPPRESS_DEV FALSE)
if(DEFINED CMAKE_SUPPRESS_DEVELOPER_WARNINGS)
    set(_FETCH_HAD_SUPPRESS_DEV TRUE)
    set(_FETCH_PREV_SUPPRESS_DEV "${CMAKE_SUPPRESS_DEVELOPER_WARNINGS}")
endif()
set(CMAKE_SUPPRESS_DEVELOPER_WARNINGS ON)

set(_FETCH_DECLARE_OPTIONS SYSTEM)
if(CMAKE_VERSION VERSION_GREATER_EQUAL 3.28)
    list(APPEND _FETCH_DECLARE_OPTIONS EXCLUDE_FROM_ALL)
endif()

# 3. Vulkan Memory Allocator (header-only)
set(VMA_RECORDING_ENABLED OFF CACHE BOOL "" FORCE)
set(VMA_BUILD_SAMPLES     OFF CACHE BOOL "" FORCE)
set(VMA_ENABLE_INSTALL    OFF CACHE BOOL "" FORCE)

FetchContent_Declare(
    VulkanMemoryAllocator
    GIT_REPOSITORY  https://github.com/GPUOpen-LibrariesAndSDKs/VulkanMemoryAllocator.git
    GIT_TAG         v3.5.0
    GIT_SHALLOW     TRUE
    ${_FETCH_DECLARE_OPTIONS}
)

# 4. GLM (header-only math)
set(GLM_BUILD_LIBRARY OFF CACHE BOOL "" FORCE)
set(GLM_BUILD_TESTS   OFF CACHE BOOL "" FORCE)
set(GLM_BUILD_INSTALL OFF CACHE BOOL "" FORCE)

FetchContent_Declare(
    glm
    GIT_REPOSITORY  https://github.com/g-truc/glm.git
    GIT_TAG         1.0.3
    GIT_SHALLOW     TRUE
    ${_FETCH_DECLARE_OPTIONS}
)

# 5. Dear ImGui (docking branch, prototype-free Vulkan backend only; custom Core platform integration)
FetchContent_Declare(
    imgui
    GIT_REPOSITORY  https://github.com/ocornut/imgui.git
    GIT_TAG         v1.93.0-docking
    GIT_SHALLOW     TRUE
    ${_FETCH_DECLARE_OPTIONS}
)

# Populate all fetched dependencies
FetchContent_MakeAvailable(VulkanMemoryAllocator glm imgui)

# Build Dear ImGui as a static library ready to link
add_library(imgui STATIC
    ${imgui_SOURCE_DIR}/imgui.cpp
    ${imgui_SOURCE_DIR}/imgui_demo.cpp
    ${imgui_SOURCE_DIR}/imgui_draw.cpp
    ${imgui_SOURCE_DIR}/imgui_tables.cpp
    ${imgui_SOURCE_DIR}/imgui_widgets.cpp
    ${imgui_SOURCE_DIR}/backends/imgui_impl_vulkan.cpp
)

target_compile_definitions(imgui PUBLIC
    IMGUI_IMPL_VULKAN_NO_PROTOTYPES
)

target_include_directories(imgui SYSTEM PUBLIC
    $<BUILD_INTERFACE:${imgui_SOURCE_DIR}>
    $<BUILD_INTERFACE:${imgui_SOURCE_DIR}/backends>
)

target_link_libraries(imgui PUBLIC
    Vulkan::Headers
)

add_library(imgui::imgui ALIAS imgui)

# Target aliases for flexible linking (both with and without namespace)
if(TARGET VulkanMemoryAllocator AND NOT TARGET GPUOpen::VulkanMemoryAllocator)
    add_library(GPUOpen::VulkanMemoryAllocator ALIAS VulkanMemoryAllocator)
elseif(TARGET GPUOpen::VulkanMemoryAllocator AND NOT TARGET VulkanMemoryAllocator)
    add_library(VulkanMemoryAllocator ALIAS GPUOpen::VulkanMemoryAllocator)
endif()

if(TARGET glm AND NOT TARGET glm::glm)
    add_library(glm::glm ALIAS glm)
endif()

# Suppress compiler warnings and warning-as-error on compiled third-party targets
function(_fetch_deps_silence_target target)
    if(NOT TARGET "${target}")
        return()
    endif()

    get_target_property(_is_alias "${target}" ALIAS_TARGET)
    if(_is_alias)
        return()
    endif()

    get_target_property(_type "${target}" TYPE)
    if(_type STREQUAL "INTERFACE_LIBRARY" OR _type STREQUAL "UTILITY")
        return()
    endif()

    set_target_properties("${target}" PROPERTIES
        COMPILE_WARNING_AS_ERROR OFF
    )

    get_target_property(_opts "${target}" COMPILE_OPTIONS)
    if(_opts)
        list(FILTER _opts EXCLUDE REGEX "(/|-)W[0-4](>|$)")
        set_target_properties("${target}" PROPERTIES COMPILE_OPTIONS "${_opts}")
    endif()

    if(MSVC)
        target_compile_options("${target}" PRIVATE /W0)
    else()
        target_compile_options("${target}" PRIVATE -w)
    endif()
endfunction()

foreach(_third_party_target IN ITEMS glm imgui)
    _fetch_deps_silence_target("${_third_party_target}")
endforeach()

# Restore previous log/warning settings
if(_FETCH_HAD_LOG_LEVEL)
    set(CMAKE_MESSAGE_LOG_LEVEL "${_FETCH_PREV_LOG_LEVEL}")
else()
    unset(CMAKE_MESSAGE_LOG_LEVEL)
endif()

if(_FETCH_HAD_WARN_DEPRECATED)
    set(CMAKE_WARN_DEPRECATED "${_FETCH_PREV_WARN_DEPRECATED}")
else()
    unset(CMAKE_WARN_DEPRECATED)
endif()

if(_FETCH_HAD_SUPPRESS_DEV)
    set(CMAKE_SUPPRESS_DEVELOPER_WARNINGS "${_FETCH_PREV_SUPPRESS_DEV}")
else()
    unset(CMAKE_SUPPRESS_DEVELOPER_WARNINGS)
endif()

# Verify all link-ready targets exist
set(_DEPS_ERRORS "")
if(NOT TARGET Vulkan::Headers)
    list(APPEND _DEPS_ERRORS "Vulkan::Headers target missing (find or fetch Vulkan before including FetchDependencies.cmake)")
endif()
if(NOT TARGET OS::Platform)
    list(APPEND _DEPS_ERRORS "OS::Platform target missing")
endif()
if(NOT TARGET GPUOpen::VulkanMemoryAllocator AND NOT TARGET VulkanMemoryAllocator)
    list(APPEND _DEPS_ERRORS "VMA target missing")
endif()
if(NOT TARGET glm::glm)
    list(APPEND _DEPS_ERRORS "glm::glm target missing")
endif()
if(NOT TARGET imgui::imgui)
    list(APPEND _DEPS_ERRORS "imgui::imgui target missing")
endif()

if(_DEPS_ERRORS)
    list(JOIN _DEPS_ERRORS ", " _ERR_MSG)
    message(FATAL_ERROR "[FetchDependencies] Verification failed: ${_ERR_MSG}")
endif()

if(CMAKE_CXX_STANDARD AND CMAKE_CXX_STANDARD LESS 17)
    message(WARNING "[FetchDependencies] CMAKE_CXX_STANDARD is ${CMAKE_CXX_STANDARD}; GLM, VMA, and Dear ImGui recommend C++17+.")
endif()

# Display linked dependency summary for a given target
function(print_target_dependencies target)
    if(NOT TARGET "${target}")
        return()
    endif()

    get_target_property(_libs "${target}" LINK_LIBRARIES)
    if(_libs STREQUAL "_libs-NOTFOUND")
        set(_libs "")
    endif()
    get_target_property(_iface_libs "${target}" INTERFACE_LINK_LIBRARIES)
    if(NOT _iface_libs STREQUAL "_iface_libs-NOTFOUND")
        list(APPEND _libs ${_iface_libs})
    endif()

    set(_matched_msgs "")

    if(";${_libs};" MATCHES ";(OS::Platform|os_platform);")
        get_property(_os_backend GLOBAL PROPERTY _FETCH_DEPS_OS_BACKEND)
        if(_os_backend STREQUAL "Win32")
            list(APPEND _matched_msgs "  [OK] OS Platform (Windows)        -> OS::Platform (Win32 API)")
        elseif(_os_backend STREQUAL "Linux")
            get_property(_wl_active GLOBAL PROPERTY _FETCH_DEPS_WAYLAND_ACTIVE)
            get_property(_x11_active GLOBAL PROPERTY _FETCH_DEPS_X11_ACTIVE)
            get_property(_wl_ver GLOBAL PROPERTY _FETCH_DEPS_WAYLAND_VERSION)
            get_property(_xcb_ver GLOBAL PROPERTY _FETCH_DEPS_XCB_VERSION)
            get_property(_xkb_ver GLOBAL PROPERTY _FETCH_DEPS_XKBCOMMON_VERSION)

            set(_linux_parts "")
            if(_wl_active)
                get_property(_wl_cursor GLOBAL PROPERTY _FETCH_DEPS_WAYLAND_CURSOR)
                if(_wl_cursor)
                    list(APPEND _linux_parts "Wayland (${_wl_ver}, +cursor)")
                else()
                    list(APPEND _linux_parts "Wayland (${_wl_ver})")
                endif()
            endif()
            if(_x11_active)
                list(APPEND _linux_parts "X11/XCB (${_xcb_ver})")
            endif()
            list(JOIN _linux_parts " + " _linux_desc)
            list(APPEND _matched_msgs "  [OK] OS Platform (Linux)          -> OS::Platform (${_linux_desc}, xkbcommon ${_xkb_ver})")
        endif()
    endif()

    if(";${_libs};" MATCHES ";Vulkan::(Vulkan|Headers|Hpp);")
        get_property(_vk_found GLOBAL PROPERTY _FETCH_DEPS_VULKAN_FOUND)
        get_property(_vk_ver GLOBAL PROPERTY _FETCH_DEPS_VULKAN_VERSION)
        if(_vk_found)
            list(APPEND _matched_msgs "  [OK] Vulkan SDK (${_vk_ver})")
        elseif(";${_libs};" MATCHES ";Vulkan::Hpp;")
            list(APPEND _matched_msgs "  [OK] Vulkan-Headers + Vulkan-Hpp  -> Vulkan::Headers / Vulkan::Hpp")
        else()
            list(APPEND _matched_msgs "  [OK] Vulkan-Headers               -> Vulkan::Headers")
        endif()
    endif()

    if(";${_libs};" MATCHES ";(GPUOpen::VulkanMemoryAllocator|VulkanMemoryAllocator);")
        list(APPEND _matched_msgs "  [OK] VMA (v3.5.0)                 -> GPUOpen::VulkanMemoryAllocator")
    endif()

    if(";${_libs};" MATCHES ";(glm::glm|glm);")
        list(APPEND _matched_msgs "  [OK] GLM (1.0.3)                  -> glm::glm")
    endif()

    if(";${_libs};" MATCHES ";(imgui::imgui|imgui);")
        list(APPEND _matched_msgs "  [OK] Dear ImGui (v1.93.0-docking) -> imgui::imgui (Vulkan only)")
    endif()

    if(_matched_msgs)
        message(STATUS "[FetchDependencies] Linked dependencies for '${target}':")
        foreach(_msg IN LISTS _matched_msgs)
            message(STATUS "${_msg}")
        endforeach()
    endif()
endfunction()

function(_fetch_deps_collect_targets dir out_var)
    get_directory_property(_dir_targets DIRECTORY "${dir}" BUILDSYSTEM_TARGETS)
    set(_collected "${${out_var}}")
    foreach(_t IN LISTS _dir_targets)
        list(APPEND _collected "${_t}")
    endforeach()

    get_directory_property(_subdirs DIRECTORY "${dir}" SUBDIRECTORIES)
    foreach(_sub IN LISTS _subdirs)
        _fetch_deps_collect_targets("${_sub}" _collected)
    endforeach()

    set("${out_var}" "${_collected}" PARENT_SCOPE)
endfunction()

function(_fetch_dependencies_deferred_summary)
    set(_all_targets "")
    _fetch_deps_collect_targets("${PROJECT_SOURCE_DIR}" _all_targets)

    set(_internal_targets
        os_platform
        imgui
        glm
        glm-header-only
        VulkanMemoryAllocator
        Vulkan-Headers
        Vulkan-Hpp
    )

    foreach(_t IN LISTS _all_targets)
        if(_t IN_LIST _internal_targets)
            continue()
        endif()

        get_target_property(_src_dir "${_t}" SOURCE_DIR)
        if(_src_dir AND DEFINED FETCHCONTENT_BASE_DIR)
            cmake_path(IS_PREFIX FETCHCONTENT_BASE_DIR "${_src_dir}" NORMALIZE _is_fetched)
            if(_is_fetched)
                continue()
            endif()
        endif()

        get_target_property(_type "${_t}" TYPE)
        if(_type STREQUAL "UTILITY")
            continue()
        endif()

        print_target_dependencies("${_t}")
    endforeach()
endfunction()

cmake_language(DEFER DIRECTORY "${PROJECT_SOURCE_DIR}" CALL _fetch_dependencies_deferred_summary)
