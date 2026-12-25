# Adds the target `folio` to the build of CrispEmbed, as CMAKE_PROJECT_INCLUDE.
if(NOT CMAKE_CURRENT_SOURCE_DIR STREQUAL CMAKE_SOURCE_DIR)
  return()
endif()
set(FOLIO_ENGINE crispembed)
include(${CMAKE_CURRENT_LIST_DIR}/library.cmake)
set(CRISPEMBED_NATIVE OFF CACHE BOOL "" FORCE)
set(CRISPEMBED_BUILD_SHARED OFF CACHE BOOL "" FORCE)
# This engine does not mark its public functions.
if(NOT MSVC)
  set_source_files_properties(src/crispembed.cpp PROPERTIES COMPILE_OPTIONS -fvisibility=default)
endif()

function(add_folio)
  file(WRITE ${CMAKE_BINARY_DIR}/empty.cpp "")
  add_library(folio SHARED ${CMAKE_BINARY_DIR}/empty.cpp)
  target_link_libraries(folio PRIVATE crispembed)
  set_target_properties(folio PROPERTIES
    LIBRARY_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}
    RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR})
  folio_library(
    crispembed_init crispembed_encode_batch crispembed_free crispembed_diacritizer_open
    crispembed_diacritizer_restore crispembed_diacritizer_result_free crispembed_diacritizer_close)
endfunction()
# When the engine has described all its parts.
cmake_language(DEFER CALL add_folio)
