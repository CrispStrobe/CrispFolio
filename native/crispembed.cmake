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
    src/eynollah_seg.cpp
    src/eynollah_ocr.cpp
    src/greek_compact.cpp
    src/math_ocr.cpp
    src/qwen35_ocr.cpp
    src/qwen2vl_ocr.cpp
    src/minicpm_ocr.cpp
    src/tesseract_lstm.cpp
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
  # To link words, in versions newer than 0.17.21.
  file(STRINGS ${CMAKE_SOURCE_DIR}/src/crispembed.h found REGEX "crispembed_encode_words\\(")
  if(found)
    list(APPEND functions crispembed_encode_words crispembed_word_align_error)
  endif()
  # Diacritics restoration (FD-3 / FD-6).
  file(STRINGS ${CMAKE_SOURCE_DIR}/src/crispembed.h found_diac REGEX "crispembed_diacritizer_open\\(")
  if(found_diac OR EXISTS ${CMAKE_SOURCE_DIR}/src/diacritizer.h)
    list(APPEND functions
      crispembed_diacritizer_open crispembed_diacritizer_restore
      crispembed_diacritizer_result_free crispembed_diacritizer_close
    )
  endif()
  # Reading manuscripts needs a CrispEmbed with the segmenter (FH-2).
  if(EXISTS ${CMAKE_SOURCE_DIR}/src/kraken_blla.cpp)
    list(APPEND functions
      crispembed_blla_init crispembed_blla_segment crispembed_blla_heatmap
      crispembed_blla_last_error crispembed_blla_free
    )
  endif()
  # Straightens a line along its baseline, as Kraken does.
  file(STRINGS ${CMAKE_SOURCE_DIR}/src/crispembed.h found_line REGEX "crispembed_line_image\\(")
  if(found_line)
    list(APPEND functions crispembed_line_image crispembed_line_image_free)
  endif()
  # Historical print with Eynollah, once it reports baselines that fit the outlines.
  if(EXISTS ${CMAKE_SOURCE_DIR}/src/eynollah_ocr.h)
    file(STRINGS ${CMAKE_SOURCE_DIR}/src/eynollah_ocr.h found_eynollah
      REGEX "eynollah_ocr_baseline_path\\(")
    if(found_eynollah)
      list(APPEND functions
        eynollah_seg_init eynollah_seg_lines eynollah_seg_last_error eynollah_seg_free
        eynollah_ocr_init eynollah_ocr_set_page eynollah_ocr_line eynollah_ocr_baseline_path
        eynollah_ocr_last_error eynollah_ocr_free
      )
    endif()
  endif()
  if(EXISTS ${CMAKE_SOURCE_DIR}/src/ppocrv6_ocr.cpp)
    list(APPEND functions
      ppocrv6_ocr_init ppocrv6_ocr_recognize_raw
      ppocrv6_ocr_recognize_raw_with_confidence ppocrv6_ocr_free
      stbi_load_from_memory stbi_image_free
    )
  endif()
  # Lines of polytonic Greek print.
  if(EXISTS ${CMAKE_SOURCE_DIR}/src/greek_compact.h)
    list(APPEND functions
      greek_compact_ocr_init greek_compact_ocr_recognize_raw_with_confidence greek_compact_ocr_free
    )
  endif()
  # Medieval TrOCR (HTR-02) and Qwen3.5 OCR (HTR-04) recognizers (FH-3).
  if(EXISTS ${CMAKE_SOURCE_DIR}/src/math_ocr.cpp)
    list(APPEND functions
      math_ocr_init math_ocr_recognize_raw math_ocr_mean_confidence math_ocr_free
    )
  endif()
  if(EXISTS ${CMAKE_SOURCE_DIR}/src/qwen35_ocr.cpp)
    list(APPEND functions
      qwen35_ocr_init qwen35_ocr_recognize_raw qwen35_ocr_mean_confidence
      qwen35_ocr_set_max_tokens qwen35_ocr_last_error qwen35_ocr_free
    )
    file(STRINGS ${CMAKE_SOURCE_DIR}/src/qwen35_ocr.h found_medusa REGEX "qwen35_ocr_is_medusa02\\(")
    file(STRINGS ${CMAKE_SOURCE_DIR}/src/qwen35_ocr.h found_lector REGEX "qwen35_ocr_lector_size\\(")
    if(found_lector)
      list(APPEND functions qwen35_ocr_lector_size qwen35_ocr_last_stop crispembed_resolve_model_accepting)
    endif()
    if(found_medusa)
      list(APPEND functions qwen35_ocr_is_medusa02)
    endif()
  endif()
  # Qari-OCR (Arabic with diacritics) / Qwen2-VL & Qwen2.5-VL OCR.
  if(EXISTS ${CMAKE_SOURCE_DIR}/src/qwen2vl_ocr.cpp)
    list(APPEND functions
      qwen2vl_ocr_init qwen2vl_ocr_set_prompt qwen2vl_ocr_recognize_raw
      qwen2vl_ocr_mean_confidence qwen2vl_ocr_set_max_tokens qwen2vl_ocr_free
    )
  endif()
  # Tesseract 5 LSTM GGUF (Fraktur frk/GT4HistOCR, Arabic ara, Greek grc, Hebrew heb).
  if(EXISTS ${CMAKE_SOURCE_DIR}/src/minicpm_ocr.cpp)
    list(APPEND functions
      minicpm_ocr_init minicpm_ocr_free minicpm_ocr_set_prompt
      minicpm_ocr_recognize_raw minicpm_ocr_confidences minicpm_ocr_last_error
    )
  endif()
  if(EXISTS ${CMAKE_SOURCE_DIR}/src/layout_detect.cpp)
    list(APPEND functions crispembed_layout_init crispembed_layout_free crispembed_layout_detect)
  endif()
  if(EXISTS ${CMAKE_SOURCE_DIR}/src/tesseract_lstm.cpp)
    list(APPEND functions
      tesseract_lstm_init tesseract_lstm_recognize tesseract_lstm_mean_confidence
      tesseract_lstm_free
    )
  endif()
  folio_library(${functions})
endfunction()
# When the engine has described all its parts.
cmake_language(DEFER CALL add_folio)
