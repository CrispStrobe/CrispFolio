# The translation of CrispASR alone, without its hundreds of files for speech:
#   cmake -S native/crispasr -DSOURCE=<folder of CrispASR>
cmake_minimum_required(VERSION 3.22)
project(folio_crispasr C CXX)
set(SOURCE "" CACHE PATH "Folder with the source of CrispASR")
set(FOLIO_ENGINE crispasr)
set(CMAKE_CXX_STANDARD 17)
include(../library.cmake)
add_subdirectory(${SOURCE}/ggml ggml EXCLUDE_FROM_ALL)

add_library(folio SHARED translate.cpp ${SOURCE}/src/m2m100.cpp ${SOURCE}/src/t5_translate.cpp
            ${SOURCE}/src/core/gguf_loader.cpp)
target_include_directories(folio PRIVATE ${SOURCE}/src ${SOURCE}/include
                           ${SOURCE}/ggml/include ${SOURCE}/ggml/src)
target_link_libraries(folio PRIVATE ggml ggml-cpu)
folio_library(crispasr_session_open_explicit crispasr_session_set_beam_size
              crispasr_session_translate_text crispasr_session_translate_text_free
              crispasr_session_close)
