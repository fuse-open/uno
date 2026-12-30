cmake_minimum_required(VERSION 3.13)
project(@(project.name:quoteSpace) LANGUAGES C CXX)

if (NOT EMSCRIPTEN)
    message(FATAL_ERROR "Configure this project with emcmake")
endif()

add_executable(@(project.name:quoteSpace)
    @(sourceFile:joinSorted('\n    ', '"@(sourceDirectory)/', '"'))
)

target_include_directories(@(project.name:quoteSpace) PRIVATE @(headerDirectory) @(includeDirectory:quoteSpace:join(' ')))
set(UNO_LINK_DIRECTORIES @(linkDirectory:quoteSpace:join(' ')))
if (UNO_LINK_DIRECTORIES)
    target_link_directories(@(project.name:quoteSpace) PRIVATE ${UNO_LINK_DIRECTORIES})
endif()
set(UNO_LINK_LIBRARIES @(linkLibrary:join(' ')))
if (UNO_LINK_LIBRARIES)
    target_link_libraries(@(project.name:quoteSpace) PRIVATE ${UNO_LINK_LIBRARIES})
endif()
target_compile_features(@(project.name:quoteSpace) PRIVATE cxx_std_17)
target_compile_options(@(project.name:quoteSpace) PRIVATE
    @(port:joinSorted(' ', '--use-port='))
    -fexceptions -Wno-invalid-offsetof -Wno-nontrivial-memcall -Wno-unused-value
    @(preprocessorDefinition:join(' ', '-D')))
target_link_options(@(project.name:quoteSpace) PRIVATE
    @(port:joinSorted(' ', '--use-port='))
    -fexceptions @(GLES3:defined:test('-sMIN_WEBGL_VERSION=2 -sMAX_WEBGL_VERSION=2', '-sMAX_WEBGL_VERSION=1')) --emrun
    "SHELL:--shell-file ${CMAKE_CURRENT_LIST_DIR}/shell.html")
set_target_properties(@(project.name:quoteSpace) PROPERTIES
    SUFFIX ".html"
    RUNTIME_OUTPUT_DIRECTORY "${PROJECT_SOURCE_DIR}"
)

if (EXISTS "${PROJECT_SOURCE_DIR}/@(bundleDirectory)")
    target_link_options(@(project.name:quoteSpace) PRIVATE
        "--preload-file" "${PROJECT_SOURCE_DIR}/@(bundleDirectory)@/@(bundleDirectory)")
endif()
