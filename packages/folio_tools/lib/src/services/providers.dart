part of '../services.dart';

/// Kinds of services on the internet, or in the user's own network, that
/// translate. None is used unless the user chooses it.
enum ServiceKind {
  chat(
    'Language model with an interface like that of OpenAI',
    'OpenAI, Mistral, Groq and others with your own key, or Ollama on your own computer',
    'https://api.openai.com/v1',
    parallel: 4,
  ),
  claude('Claude', 'With your own key from Anthropic', 'https://api.anthropic.com/v1', parallel: 4),
  deepl(
    'DeepL',
    'With your own key. Few old languages. Web pages cannot reach it, so not in the browser',
    'https://api-free.deepl.com/v2',
    parallel: 2,
  ),
  libre(
    'LibreTranslate',
    'Modern languages only. libretranslate.com needs a key, your own server does not',
    'https://libretranslate.com',
  ),
  lingva(
    'Lingva',
    'Passes texts on to Google Translate, without a key. The address can be any server that runs '
        'Lingva, best your own',
    'https://lingva.ml',
  ),
  myMemory(
    'MyMemory',
    'Free without a key, a few thousand characters a day. Little known for old texts',
    'https://api.mymemory.translated.net',
  );

  const ServiceKind(this.title, this.about, this.address, {this.parallel = 1});

  final String title, about, address;

  /// How many requests may run at the same time.
  final int parallel;

  /// Whether it is a language model, which can be told more than the text.
  bool get listens => this == chat || this == claude;
  bool get takesKey => this != lingva && this != myMemory;

  /// How many characters of several passages go together, and how many bytes of
  /// a single one.
  (int, int) get _sizes => switch (this) {
    chat || claude => (3000, 6000),
    deepl => (6000, 6000),
    libre => (0, 4000),
    lingva => (0, 900),
    myMemory => (0, 450),
  };
}

/// A provider of language models or translations whose address is known.
/// [variable] is where its own programs look for the key.
typedef Provider = ({String id, String title, ServiceKind kind, String address, String? variable});

const List<Provider> providers = [
  (
    id: 'openai',
    title: 'OpenAI',
    kind: ServiceKind.chat,
    address: 'https://api.openai.com/v1',
    variable: 'OPENAI_API_KEY',
  ),
  (
    id: 'anthropic',
    title: 'Anthropic (Claude)',
    kind: ServiceKind.claude,
    address: 'https://api.anthropic.com/v1',
    variable: 'ANTHROPIC_API_KEY',
  ),
  (
    id: 'google',
    title: 'Google (Gemini)',
    kind: ServiceKind.chat,
    address: 'https://generativelanguage.googleapis.com/v1beta/openai',
    variable: 'GEMINI_API_KEY',
  ),
  (
    id: 'mistral',
    title: 'Mistral',
    kind: ServiceKind.chat,
    address: 'https://api.mistral.ai/v1',
    variable: 'MISTRAL_API_KEY',
  ),
  (
    id: 'groq',
    title: 'Groq',
    kind: ServiceKind.chat,
    address: 'https://api.groq.com/openai/v1',
    variable: 'GROQ_API_KEY',
  ),
  (
    id: 'cerebras',
    title: 'Cerebras',
    kind: ServiceKind.chat,
    address: 'https://api.cerebras.ai/v1',
    variable: 'CEREBRAS_API_KEY',
  ),
  (
    id: 'openrouter',
    title: 'OpenRouter',
    kind: ServiceKind.chat,
    address: 'https://openrouter.ai/api/v1',
    variable: 'OPENROUTER_API_KEY',
  ),
  (
    id: 'together',
    title: 'Together',
    kind: ServiceKind.chat,
    address: 'https://api.together.xyz/v1',
    variable: 'TOGETHER_API_KEY',
  ),
  (
    id: 'nebius',
    title: 'Nebius',
    kind: ServiceKind.chat,
    address: 'https://api.studio.nebius.ai/v1',
    variable: 'NEBIUS_API_KEY',
  ),
  (
    id: 'scaleway',
    title: 'Scaleway',
    kind: ServiceKind.chat,
    address: 'https://api.scaleway.ai/v1',
    variable: 'SCW_SECRET_KEY',
  ),
  (
    id: 'poe',
    title: 'Poe',
    kind: ServiceKind.chat,
    address: 'https://api.poe.com/v1',
    variable: 'POE_API_KEY',
  ),
  (
    id: 'ollama',
    title: 'Ollama on this computer',
    kind: ServiceKind.chat,
    address: 'http://localhost:11434/v1',
    variable: null,
  ),
  (
    id: 'deepl',
    title: 'DeepL, free key',
    kind: ServiceKind.deepl,
    address: 'https://api-free.deepl.com/v2',
    variable: 'DEEPL_API_KEY',
  ),
  (
    id: 'deepl-pro',
    title: 'DeepL, paid key',
    kind: ServiceKind.deepl,
    address: 'https://api.deepl.com/v2',
    variable: 'DEEPL_API_KEY',
  ),
  (
    id: 'libre',
    title: 'LibreTranslate',
    kind: ServiceKind.libre,
    address: 'https://libretranslate.com',
    variable: 'LIBRETRANSLATE_API_KEY',
  ),
  (
    id: 'lingva',
    title: 'Lingva',
    kind: ServiceKind.lingva,
    address: 'https://lingva.ml',
    variable: null,
  ),
  (
    id: 'mymemory',
    title: 'MyMemory',
    kind: ServiceKind.myMemory,
    address: 'https://api.mymemory.translated.net',
    variable: null,
  ),
];

/// The English names of the languages of texts, by their codes.
const languageNames = {
  'la': 'Latin',
  'grc': 'Ancient Greek',
  'el': 'Greek',
  'hbo': 'Biblical Hebrew',
  'he': 'Hebrew',
  'arc': 'Aramaic',
  'syc': 'Classical Syriac',
  'syr': 'Syriac',
  'cop': 'Coptic',
  'ar': 'Arabic',
  'fa': 'Persian',
  'ota': 'Ottoman Turkish',
  'ur': 'Urdu',
  'tr': 'Turkish',
  'gmh': 'Middle High German',
  'goh': 'Old High German',
  'de': 'German',
  'en': 'English',
  'fr': 'French',
  'es': 'Spanish',
  'it': 'Italian',
  'nl': 'Dutch',
  'sq': 'Albanian',
  'bs': 'Bosnian',
  'zh': 'Chinese',
  'hr': 'Croatian',
  'hi': 'Hindi',
  'id': 'Indonesian',
  'ja': 'Japanese',
  'ru': 'Russian',
  'sr': 'Serbian',
  'sv': 'Swedish',
  'tl': 'Tagalog',
  'scx': 'Sicel',
  'xpu': 'Punic',
  'xly': 'Elymian',
  'pt': 'Portuguese',
  'pl': 'Polish',
  'enm': 'Middle English',
  'ang': 'Old English',
  'got': 'Gothic',
  'cu': 'Old Church Slavonic',
  'egy': 'Ancient Egyptian',
  'peo': 'Old Persian',
  'hit': 'Hittite',
  'sga': 'Old Irish',
  'osx': 'Old Saxon',
  'orv': 'Old East Slavic',
  'pro': 'Old Occitan',
  'mga': 'Middle Irish',
  'wlm': 'Middle Welsh',
  'nci': 'Classical Nahuatl',
  'dum': 'Middle Dutch',
  'pi': 'Pali',
  'fro': 'Old French',
  'frm': 'Middle French',
  'non': 'Old Norse',
  'akk': 'Akkadian',
  'sux': 'Sumerian',
  'uga': 'Ugaritic',
  'sa': 'Sanskrit',
  'mul': 'Several languages',
};

/// The English name of the language of a text.
String languageName(String code) =>
    languageNames[code.split('-').first] ?? 'the language with the code "$code"';
