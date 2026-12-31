"""Exercise the actual publish script against a tiny local Pages remote."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


class PagesPublishTest(unittest.TestCase):
    def test_only_a_successful_push_identifies_an_artifact(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            out = root / 'outputs'
            repo = root / 'repo'
            repo.mkdir()
            env = {k: v for k, v in os.environ.items() if not k.startswith('GIT_')}
            env.update(GITHUB_ACTIONS='true', GITHUB_OUTPUT=str(out),
                       PATH=str(root) + os.pathsep + env['PATH'],
                       GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_NOSYSTEM='1')

            def run(*cmd):
                return subprocess.run(cmd, check=True, cwd=repo, env=env, text=True,
                                      stdout=subprocess.PIPE, stderr=subprocess.PIPE).stdout.strip()

            def git(*args):
                return run('git', *args)

            git('init', '-q', '-b', 'main')
            git('config', 'user.name', 'Local test')
            git('config', 'user.email', 'test@example.invalid')
            git('init', '-q', '--bare', '../remote')
            git('remote', 'add', 'origin', '../remote')
            (repo / '.gitignore').write_text('app/build/\n.dart_tool/\n')
            tool = repo / 'tool'
            tool.mkdir()
            (repo / 'packages/folio_tools').mkdir(parents=True)
            shutil.copy(Path(__file__).with_name('deploy_web.sh'), tool)
            (tool / 'web_release.py').write_text('')
            (root / 'dart').write_text('#!/bin/sh\nexit 0\n')
            (root / 'dart').chmod(0o755)
            shutil.copytree(Path(__file__).parents[1] / 'app/web/readings/update',
                            repo / 'app/web/readings/update')
            build = tool / 'build_web.sh'
            build.write_text("""#!/bin/sh
mkdir -p app/build/web/readings
cp -R app/web/readings/update app/build/web/readings/
printf '{"commit":"%s"}' "$(git rev-parse HEAD)" > app/build/web/version.json
""")
            build.chmod(0o755)
            git('add', '.')
            git('commit', '-qm', 'first')
            first = git('rev-parse', 'HEAD')
            git('commit', '--allow-empty', '-qm', 'second')
            run('sh', 'tool/deploy_web.sh')
            rev = git('rev-parse', 'origin/gh-pages')
            marker = repo / 'app/build/web/pages-revision.txt'
            self.assertEqual(marker.read_text().strip(), rev)
            self.assertEqual(out.read_text(), 'published=true\nprevious=\n')
            self.assertNotIn(marker.name, git('ls-tree', '--name-only', rev))

            # A later content-only commit does not change the app revision.
            tree = git('rev-parse', rev + '^{tree}')
            assets = git('commit-tree', tree, '-p', rev, '-m', 'Update readings')
            git('push', 'origin', assets + ':refs/heads/gh-pages')
            git('checkout', '-q', first)
            out.write_text('')
            self.assertIn('newer', run('sh', 'tool/deploy_web.sh'))
            self.assertFalse(marker.exists())
            self.assertEqual(out.read_text(), '')
            self.assertEqual(git('rev-parse', 'origin/gh-pages'), assets)
            git('checkout', '-q', 'main')
            (repo / 'app/web/readings/update/recover.mjs').write_text('updated')
            git('commit', '-qam', 'Ship the updated recovery page')
            run('sh', 'tool/deploy_web.sh')
            self.assertEqual(git('show', 'origin/gh-pages:readings/update/recover.mjs'), 'updated')
            self.assertEqual(out.read_text(), f'published=true\nprevious={assets}\n')
            self.assertEqual(marker.read_text().strip(), git('rev-parse', 'origin/gh-pages'))
