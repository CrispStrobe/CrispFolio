"""Build private reader packs from the audited archive. No network or catalogue writes."""
import argparse
import json
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
from urllib.parse import quote

from audit_chabadtext_zim import HERE, REPORT, report


def paragraphs(raw):
    from lxml import html
    doc = html.fromstring(raw.decode("utf8"))
    root, = doc.xpath('//div[@class="mw-parser-output"]')
    for el in root.xpath('.//table|.//style|.//script|.//sup|.//nav|.//span[@class="mw-editsection"]'):
        el.drop_tree()
    out = []
    for el in root.xpath('.//p|.//pre|.//li[not(.//li)]|.//dd|.//dt|.//h2|.//h3'):
        if any(a.tag in ('p','pre','dd','dt') for a in el.iterancestors()):
            continue
        for br in el.xpath('.//br'):
            br.tail = ' ' + (br.tail or '')
        line = ' '.join(el.text_content().split())
        if line:
            out.append(line)
    if not out:
        raise ValueError("empty article")
    return out


def build(path, dest):
    reviewed = report(path)
    if reviewed != json.loads(REPORT.read_bytes()):
        raise ValueError("changed archive inventory")
    from libzim.reader import Archive
    archive = Archive(str(path))
    groups = json.loads((HERE / 'chabadtext_request.json').read_bytes())['groups']
    with TemporaryDirectory() as tmp:
        stage = Path(tmp)
        for group in groups:
            pages = []
            for item in reviewed['pages']:
                if item['work'] != group['id']:
                    continue
                title = item['title'].replace(' ', '_')
                raw = bytes(archive.get_entry_by_path(title).get_item().content)
                url = 'https://text.chabadpedia.com/index.php?title=' + quote(title)
                pages.append(dict(title=item['title'], revision=item['archive_oldid'],
                                  source=url + '&oldid=' + str(item['archive_oldid']),
                                  history=url + '&action=history', paragraphs=paragraphs(raw)))
            if len(pages) != len(group['pages']):
                raise ValueError("incomplete group")
            data = dict(id=group['id'], title=group['work'], author=group['author'],
                        source=reviewed['source_page'], pages=pages)
            (stage / (group['id']+'.json')).write_text(json.dumps(data), encoding='utf8')
        subprocess.run(['dart', str(HERE / 'chabadtext_local.dart'), tmp], check=True)
        dest.mkdir(mode=0o700, exist_ok=False)
        for pack in stage.glob('*.folio'):
            with (dest / pack.name).open('xb') as f:
                f.write(pack.read_bytes())


if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('archive', type=Path)
    p.add_argument('destination', type=Path)
    args = p.parse_args()
    build(args.archive, args.destination)
