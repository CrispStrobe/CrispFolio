# folio_library(functions...) makes the target `folio` one library that contains all it
# needs and shows only these functions. Both engines bring a ggml of their own, so each
# keeps its symbols to itself.
function(folio_library)
  set_target_properties(folio PROPERTIES OUTPUT_NAME folio_${FOLIO_ENGINE})
  if(APPLE)
    foreach(name ${ARGN})
      target_link_options(folio PRIVATE -Wl,-u,_${name} -Wl,-exported_symbol,_${name})
    endforeach()
    target_link_options(folio PRIVATE -Wl,-dead_strip)
    return()
  endif()
  file(WRITE ${CMAKE_BINARY_DIR}/exports.map "{ global: ${ARGN}; local: *; };\n")
  foreach(name ${ARGN})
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
endfunction()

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
