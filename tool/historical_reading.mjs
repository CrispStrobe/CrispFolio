// Offline research helpers. Run with Node 18+ from the repository root.
import { readFileSync } from 'node:fs';
import { createHash } from 'node:crypto';
import { pathToFileURL } from 'node:url';
import assert from 'node:assert/strict';

const base = {
  א:'ا', ב:'ب', ג:'ج', ד:'د', ה:'ه', ו:'و', ז:'ز', ח:'ح', ט:'ط',
  י:'ي', כ:'ك', ך:'ك', ל:'ل', מ:'م', ם:'م', נ:'ن', ן:'ن', ס:'س',
  ע:'ع', פ:'ف', ף:'ف', צ:'ص', ץ:'ص', ק:'ق', ר:'ر', ש:'ش', ת:'ت',
};
const dotted = {ד:'ذ', כ:'خ', ך:'خ', ת:'ث', צ:'ض', ץ:'ض', ט:'ظ'};
const profiles = {tafsir:'\u0307', kuzari:'\u05c4'};

// A search aid. Only explicitly selected Judaeo-Arabic spans should be converted.
// Source and view offsets are UTF-16 indices, as in the Dart reader.
export function project(text, edition) {
  if (!Object.hasOwn(profiles, edition)) throw Error('Choose tafsir or kuzari');
  const spans = [];
  let view = '';
  for (const match of text.matchAll(/[א-ת]\p{M}*|./gsu)) {
    const source = match[0], letter = source[0], marks = source.slice(1);
    let value = source, uncertain = false;
    if (base[letter]) {
      const dot = profiles[edition];
      const marked = letter === 'ג' ? (edition === 'tafsir' ? 'ج' : 'غ') : dotted[letter];
      if (marks.includes(dot) && marked) {
        value = marked + marks.replace(dot, '');
        uncertain = marks.length > 1;
      } else {
        value = base[letter] + marks;
        uncertain = !!marks || 'אגהויש'.includes(letter);
      }
    }
    spans.push({source, value, uncertain, start:match.index, viewStart:view.length});
    view += value;
  }
  return {edition, view, spans};
}

export function restore(record) {
  if (record.spans.map(s => s.value).join('') !== record.view) throw Error('Edited projection');
  return record.spans.map(s => s.source).join('');
}

// Produces a candidate manifest, never training data or certified gold.
export function holdouts(hebrew, arabic) {
  const sources = [
    ...hebrew.map(r => [r.author_id, 'he', r.file, r.sha256, r.licence, r.edition_title]),
    ...arabic.map(r => [r.id.split('/')[0], 'ar', r.path, r.sha256, r.licence, r.source]),
  ];
  const genres = new Map([
    ['bahya-ibn-paquda','ethics'], ['solomon-ibn-gabirol','poetry'],
    ['nahmanides','commentary'], ['al-mawardi','ethics'], ['al-juwayni','legal theory'],
    ['al-hariri','maqama'], ['al-sharif-al-radi','sermons and letters'],
  ]);
  const reserved = sources.filter(([author]) => genres.has(author));
  const hashes = new Set(reserved.map(r => r[3]));
  if (new Set(reserved.map(r => r[0])).size !== genres.size) throw Error('Missing author');
  if (hashes.size !== reserved.length || sources.some(r => !genres.has(r[0]) && hashes.has(r[3]))) {
    throw Error('Duplicate across inventory');
  }
  return reserved.map(([author,language,path,sha256,licence,edition]) => ({
    author, language, path, sha256, licence, edition, genre:genres.get(author),
    role:path.endsWith('/ar-train.csv') ? 'quarantine' : 'review',
  }));
}

function check() {
  for (const [edition,text,expected] of [
    ['kuzari','גׄיר','غير'], ['tafsir','וג̇ודא','وجودا'], ['kuzari','אלאחתגאג','الاحتجاج'],
    ['tafsir','ד̇כ̇ת̇צ̇ט̇','ذخثضظ'], ['kuzari','שלום 👁 123 عربي','شلوم 👁 123 عربي'],
  ]) {
    const record = project(text,edition);
    assert.equal(record.view,expected);
    assert.equal(restore(record),text);
  }
  assert.equal(project('ג̇','kuzari').spans[0].uncertain,true);
  assert.throws(() => project('ג','other'));
  assert.throws(() => restore({...project('ש','tafsir'),view:'x'}));
}

// Use the original OCR bytes so Unicode normalization cannot shift the anchors.
function stein(file) {
  const pilot = JSON.parse(readFileSync('tool/steinschneider_entries.json','utf8'));
  const bytes = readFileSync(file);
  assert.equal(createHash('sha256').update(bytes).digest('hex'),pilot.sha256);
  return pilot.entries.map(e => {
    const excerpt = bytes.subarray(e.byte_offset,e.byte_offset+700).toString('utf8');
    assert.ok(excerpt.startsWith(e.anchor));
    return {...e,excerpt:excerpt.replace(/\uFFFD$/u,'')};
  });
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const [cmd,arg] = process.argv.slice(2);
  if (cmd === 'test') check();
  else if (cmd === 'holdouts') {
    const read = name => JSON.parse(readFileSync('tool/' + name + '.json','utf8'));
    const rows = holdouts(read('sefaria_vocalized_works').works,read('arabic_vocalized_index'));
    console.log(JSON.stringify(rows,null,2));
  }
  else if (cmd === 'stein') console.log(JSON.stringify(stein(arg),null,2));
  else if (cmd === 'restore') process.stdout.write(restore(JSON.parse(readFileSync(0,'utf8'))));
  else if (cmd === 'project') console.log(JSON.stringify(project(readFileSync(0,'utf8'),arg)));
  else throw Error('Use test, holdouts, stein OCR_FILE, project tafsir|kuzari or restore');
}
