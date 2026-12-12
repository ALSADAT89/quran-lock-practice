# Third-party notices

## quran-asr-small speech model

The app offers the `quran-asr-small` int8 ONNX model for optional local Qur'an-recitation transcription. The 36,081,762-byte model is downloaded only after the user starts setup, from Hugging Face repository `Abdou/quran-asr-small`, revision `89fa27a5f643fe6c565725f7869a7312337d9e3c`. The app verifies the downloaded file's size and SHA-256 `88f9df290d57b8890275d79187b77515aeeb12626a42bc76cbd0f8bfcaff00f0` before accepting it. The matching token vocabulary is bundled from this revision. The model's MIT license is reproduced in `assets/asr/quran-asr-small/LICENSE`.

Model card and weights: <https://huggingface.co/Abdou/quran-asr-small>

Preprint: Abdeladim Fadheli, “Small Conformer-CTC Models for On-Device Quranic Recitation Recognition,” Zenodo, 2026, DOI: <https://doi.org/10.5281/zenodo.23761691>.

The model card reports 4.49% WER and 2.17% CER on the Quran-Lab 600-clip benchmark; these are publisher-reported metrics and are marked self-reported/unverified by Hugging Face. Model performance is not guaranteed for an individual reciter/device and is not a Tajweed or authentication system.

## sherpa-onnx Flutter package

The app uses the `sherpa_onnx` Flutter package for native on-device inference. The package is licensed under Apache License 2.0; see <https://pub.dev/packages/sherpa_onnx/license> and <https://github.com/k2-fsa/sherpa-onnx>.

## Qur'an and translation text

`assets/quran/verses.json` and `assets/quran/surah_names.json` were present in the uploaded project archive. That archive did not include reliable source or licensing metadata for the bundled Arabic text, transliteration, translations, or surah names. They are preserved as supplied, but their provenance and publication terms must be verified before public distribution. At least three entries are known to contain only a partial ayah; the app labels those entries as excerpts rather than complete ayahs. A reference spot check used the Quran Foundation Content API (for example, <https://api.quran.com/api/v4/verses/by_key/2%3A255?fields=text_uthmani>); this does not constitute a complete text or license audit.
