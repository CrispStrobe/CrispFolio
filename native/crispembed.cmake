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
  set_source_files_properties(
    src/crispembed.cpp
    src/ppocrv6_ocr.cpp
    src/kraken_blla.cpp
    src/image_preprocess.cpp
    PROPERTIES COMPILE_OPTIONS -fvisibility=default
  )
endif()

function(add_folio)
  file(WRITE ${CMAKE_BINARY_DIR}/empty.cpp "")
  add_library(folio SHARED ${CMAKE_BINARY_DIR}/empty.cpp)
  target_link_libraries(folio PRIVATE crispembed)
  set_target_properties(folio PROPERTIES
    LIBRARY_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}
    RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR})
  set(functions crispembed_init crispembed_encode_batch crispembed_free)
  # Reading manuscripts needs a CrispEmbed with the segmenter, which no release has yet.
  if(EXISTS ${CMAKE_SOURCE_DIR}/src/kraken_blla.cpp)
    list(APPEND functions
      crispembed_blla_init crispembed_blla_segment crispembed_blla_heatmap
      crispembed_blla_last_error crispembed_blla_free
      ppocrv6_ocr_init ppocrv6_ocr_recognize_raw
      ppocrv6_ocr_recognize_raw_with_confidence ppocrv6_ocr_free
      stbi_load_from_memory stbi_image_free)
  endif()
  folio_library(${functions})
endfunction()
# When the engine has described all its parts.
cmake_language(DEFER CALL add_folio)
