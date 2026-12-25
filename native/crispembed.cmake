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
  set(functions crispembed_init crispembed_encode_batch crispembed_free)
  # To link words, in versions newer than 0.17.21.
  file(STRINGS ${CMAKE_SOURCE_DIR}/src/crispembed.h found REGEX "crispembed_encode_words\\(")
  if(found)
    list(APPEND functions crispembed_encode_words crispembed_word_align_error)
  endif()
  folio_library(${functions})
endfunction()
# When the engine has described all its parts.
cmake_language(DEFER CALL add_folio)
