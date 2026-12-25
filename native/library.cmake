# folio_library(functions...) makes the target `folio` one library that contains all it
# needs and shows only these functions. Both engines bring a ggml of their own, so each
# keeps its symbols to itself.
function(folio_library)
  set_target_properties(folio PROPERTIES OUTPUT_NAME folio_${FOLIO_ENGINE})
  if(APPLE)
    set_target_properties(folio PROPERTIES MACOSX_RPATH ON)
    foreach(name ${ARGN})
      target_link_options(folio PRIVATE -Wl,-u,_${name} -Wl,-exported_symbol,_${name})
    endforeach()
    target_link_options(folio PRIVATE -Wl,-dead_strip
                        -Wl,-install_name,@rpath/libfolio_${FOLIO_ENGINE}.dylib)
    return()
  endif()
  if(WIN32)
    set_target_properties(folio PROPERTIES
      PREFIX ""
      RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}
      RUNTIME_OUTPUT_DIRECTORY_RELEASE ${CMAKE_BINARY_DIR})
    set(_def "EXPORTS\n")
    foreach(name ${ARGN})
      string(APPEND _def "  ${name}\n")
    endforeach()
    file(WRITE ${CMAKE_BINARY_DIR}/exports.def "${_def}")
    if(MSVC)
      target_link_options(folio PRIVATE "/DEF:${CMAKE_BINARY_DIR}/exports.def" /OPT:REF /OPT:ICF)
    else()
      target_sources(folio PRIVATE ${CMAKE_BINARY_DIR}/exports.def)
      target_link_options(folio PRIVATE -Wl,--gc-sections -s -static-libstdc++ -static-libgcc)
    endif()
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
if(MSVC)
  add_compile_options(/Gy)
else()
  set(CMAKE_C_VISIBILITY_PRESET hidden)
  set(CMAKE_CXX_VISIBILITY_PRESET hidden)
  set(CMAKE_VISIBILITY_INLINES_HIDDEN ON)
  add_compile_options(-ffunction-sections -fdata-sections)
endif()

set(BUILD_SHARED_LIBS OFF CACHE BOOL "" FORCE)
# The library must run on other computers than this one.
set(GGML_NATIVE OFF CACHE BOOL "" FORCE)
set(GGML_OPENMP OFF CACHE BOOL "" FORCE)
set(GGML_BLAS OFF CACHE BOOL "" FORCE)
