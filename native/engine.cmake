# Adds to the build of CrispASR or CrispEmbed one library that contains all it needs
# and shows only the functions CrispFolio calls. Both engines bring a ggml of their
# own, so each keeps its symbols to itself. Used by build.sh, as CMAKE_PROJECT_INCLUDE.
if(NOT CMAKE_CURRENT_SOURCE_DIR STREQUAL CMAKE_SOURCE_DIR)
  return()
endif()

set(CMAKE_POSITION_INDEPENDENT_CODE ON)
set(CMAKE_C_VISIBILITY_PRESET hidden)
set(CMAKE_CXX_VISIBILITY_PRESET hidden)
set(CMAKE_VISIBILITY_INLINES_HIDDEN ON)
add_compile_options(-ffunction-sections -fdata-sections)

set(BUILD_SHARED_LIBS OFF CACHE BOOL "" FORCE)
# The library must run on other computers than this one.
set(GGML_NATIVE OFF CACHE BOOL "" FORCE)
set(GGML_OPENMP OFF CACHE BOOL "" FORCE)
set(GGML_BLAS OFF CACHE BOOL "" FORCE)

if(FOLIO_ENGINE STREQUAL "crispasr")
  # Only its translation is used: no reading of sound files.
  foreach(option CRISPASR_BUILD_TESTS CRISPASR_BUILD_EXAMPLES CRISPASR_BUILD_SERVER
                 CRISPASR_OPUS CRISPASR_AMR CRISPASR_MEDIA_NDK)
    set(${option} OFF CACHE BOOL "" FORCE)
  endforeach()
  set(target crispasr-lib)
  set(functions
      crispasr_session_open_explicit crispasr_session_translate_text
      crispasr_session_translate_text_free crispasr_session_close)
elseif(FOLIO_ENGINE STREQUAL "crispembed")
  set(CRISPEMBED_NATIVE OFF CACHE BOOL "" FORCE)
  set(CRISPEMBED_BUILD_SHARED OFF CACHE BOOL "" FORCE)
  set(target crispembed)
  set(functions crispembed_init crispembed_encode_batch crispembed_free)
  # This engine does not mark its public functions.
  set_source_files_properties(src/crispembed.cpp PROPERTIES COMPILE_OPTIONS -fvisibility=default)
else()
  message(FATAL_ERROR "FOLIO_ENGINE must be crispasr or crispembed")
endif()

function(add_folio_library target functions)
  file(WRITE ${CMAKE_BINARY_DIR}/empty.cpp "")
  add_library(folio SHARED ${CMAKE_BINARY_DIR}/empty.cpp)
  set_target_properties(folio PROPERTIES
                        OUTPUT_NAME folio_${FOLIO_ENGINE}
                        LIBRARY_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR})
  target_link_libraries(folio PRIVATE ${target})

  if(APPLE)
    foreach(name ${functions})
      target_link_options(folio PRIVATE -Wl,-u,_${name} -Wl,-exported_symbol,_${name})
    endforeach()
    target_link_options(folio PRIVATE -Wl,-dead_strip)
  else()
    list(JOIN functions ";" list)
    file(WRITE ${CMAKE_BINARY_DIR}/exports.map "{ global: ${list}; local: *; };\n")
    foreach(name ${functions})
      target_link_options(folio PRIVATE -Wl,-u,${name})
    endforeach()
    target_link_options(folio PRIVATE -Wl,--gc-sections -s
                        -Wl,--version-script=${CMAKE_BINARY_DIR}/exports.map)
    if(ANDROID)
      # Since Android 15, memory pages may have 16 KB.
      target_link_options(folio PRIVATE -Wl,-z,max-page-size=16384)
    else()
      target_link_options(folio PRIVATE -static-libstdc++ -static-libgcc)
    endif()
  endif()
endfunction()

# When the engine has described all its parts.
cmake_language(EVAL CODE "cmake_language(DEFER CALL add_folio_library ${target} [[${functions}]])")
