"""Run from the notebook server's project root using its Python environment."""
import argparse, io, os, re, tempfile, tokenize
from pathlib import Path
from urllib.parse import quote
import nbformat

def tasks(book):
    marker = re.compile(r'^\s*(?:[-*]\s+)?(?:\[ \]\s*)?(?:@?codex\s+)?todo\s*:\s*(.+)', re.I)
    for i, cell in enumerate(book.cells, 1):
        if cell.cell_type == 'code':
            try:
                for t in tokenize.generate_tokens(io.StringIO(cell.source).readline):
                    if t.type == tokenize.COMMENT and (m := marker.match(t.string[1:])):
                        print(i, cell.get('id',''), t.start[0], m[1])
            except (tokenize.TokenError, IndentationError):
                print('Review incomplete source in cell', i)
        elif cell.cell_type == 'markdown':
            for line, s in enumerate(cell.source.splitlines(), 1):
                if m := marker.match(s.lstrip('#')):
                    print(i, cell.get('id',''), line, m[1])

def login(path, port):
    import requests
    from jupyter_server.serverapp import list_running_servers
    root = Path.cwd().resolve()
    home = root / '.lab-home'
    assert home.is_dir() and not home.is_symlink()
    os.environ['HOME'] = str(home)
    # Jupyter may cache its default runtime directory during import.
    servers = list_running_servers(runtime_dir=str(home/'.local/share/jupyter/runtime'))
    server = next((s for s in servers if s['port']==port and Path(s['root_dir']).resolve()==root
                   and s['hostname'] in ('127.0.0.1','localhost') and s.get('token') and s['base_url']=='/'), None)
    if not server:
        raise SystemExit('No matching loopback token server for this project')
    token = server['token']
    session = requests.Session()
    session.trust_env = False
    route = quote(path.relative_to(root).as_posix(), safe='/')
    r = session.get(f'http://127.0.0.1:{port}/api/contents/{route}?content=0',
                    headers={'Authorization':'token '+token}, timeout=10, allow_redirects=False)
    if r.status_code != 200 or r.json().get('type') != 'notebook':
        raise SystemExit('Notebook check failed')
    dest = home/'jupyter-login.txt'
    with tempfile.NamedTemporaryFile(dir=home, mode='w', delete=False) as f:
        f.write(token)
    os.replace(f.name, dest)
    print('/lab/tree/'+route, dest, sep='\n')

if __name__ == '__main__':
    p = argparse.ArgumentParser()
    p.add_argument('action',choices=['todos','login'])
    p.add_argument('notebook',type=Path)
    p.add_argument('--port',type=int,default=8888)
    a = p.parse_args()
    path = a.notebook.resolve(strict=True)
    if a.action=='todos':
        tasks(nbformat.read(path,4))
    else:
        login(path,a.port)
