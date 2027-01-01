# Ancient Greek models for the reader

Review of the [Hugging Face Ancient Greek catalogue](https://huggingface.co/models?language=grc&sort=downloads), 1 January 2027. The metadata survey covered 409 repositories. Downloads include conversions of the same model. Sizes below describe weights, and runtime memory will be higher. We checked cards and file metadata only.

## First trials

| Use | Candidate | Licence reported by publisher | What to test |
| --- | --- | --- | --- |
| Printed pages | [PP-OCR Historical](https://huggingface.co/cruziii/ppocr-historical-ocr-onnx) | Apache-2.0 | Start here. Separate ONNX recognizers for polytonic Greek with Latin, German Fraktur, and Antiqua, around 6 MB FP16 or 12 MB FP32 each. Check the actual typeface before choosing. The Fraktur detector is a separate model. |
| Greek lines | [PG-OCR Greek](https://huggingface.co/loay/pg-ocr-greek-v1) and [Greek OCR x1](https://huggingface.co/fffoivos/greek-ocr) | Apache-2.0 | Compare INT8 ONNX around 22 MB with 15 MB safetensors on the same line crops. Both need a layout step. |
| Alignment | [Dragoman](https://huggingface.co/open-greek/dragoman) | CC BY 4.0 | Ancient Greek to English or Modern Greek word links. About 1.1 GB. Score on reviewed links, including split and merged tokens. German support is unverified. |
| Translation | [Pyaegean](https://huggingface.co/ryanpavlicek/pyaegean-grc-gemma4-12b-gguf) | Apache-2.0 tag | First remote LLM trial for Ancient Greek to English. Q4_K_M about 7.4 GB. Supply the documented parse context. Compare negation, speakers, proper names and omissions against two human translations. |
| Translation baseline | [MiniCPM5 Greco-Roman](https://huggingface.co/bclownin/ancient-translator-minicpm5-2b-greco-roman) | Apache-2.0 | 2.52B parameters, about 5 GB BF16. Greek, Latin and English. The publisher reports poor blind Latin results. Use as a research baseline only. |
| Read aloud | [sanoTTS grc nano](https://huggingface.co/ampixa/sanoTTS/blob/main/web/voices/mms-grc-nano/README.md) and [OpenVoiceOS VITS](https://huggingface.co/OpenVoiceOS-Model-Exports/vits-grc-mms-graphemes) | CC BY-NC 4.0 | Both derive from Meta MMS. Compare 207 KB plus a shared vocoder with the larger ONNX export. Keep out of permissive distributions. Test vowel quantity, breathings, pitch or stress and names with a reader of Greek before claiming a pronunciation tradition. |

## Euthyphro 3e–4a

1. Check Schleiermacher against the scan. Count errors in labels and line endings separately from errors in words. Keep source transcriptions available and save reviewed corrections with page references. The sentence aligner cannot restore corrupt OCR.
2. Prefer imported treebank tags for grammar. Use the existing GLAUx transfer in Word analysis and measure coverage and incorrect head transfers after tokenization changes. Keep inferred forms visibly marked.
3. For direct German translation [MADLAD](https://huggingface.co/google/madlad400-3b-mt) lists both languages. Compare native inference against the Bible-trained OPUS option on non-biblical passages. Record hallucinated verses explicitly. Neither specialist LLM above documents a direct German route.
4. Use remote Kaggle or Colab compute for inference trials. Verify licences and redistribution rights for each artifact before packaging. The translation size gate does not imply the browser already supports these OCR or speech runtimes.
