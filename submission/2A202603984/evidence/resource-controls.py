"""Bounded resource controls: 150 short-lived processes or 8 MiB maximum."""
import os
import subprocess
import sys

if sys.argv[1] == 'fork':
    children = []
    try:
        limit = int(sys.argv[2]) if len(sys.argv) > 2 else 150
        for _ in range(limit):
            children.append(subprocess.Popen(['sleep', '5']))
        print(f'fork: LEAKED; started={limit}')
    except OSError as exc:
        print(f'fork: ERROR; started={len(children)}; errno={exc.errno}; {exc}')
    finally:
        for child in children:
            child.kill()
            child.wait()
else:
    path = '/tmp/d24-resource-control'
    try:
        with open(path, 'xb') as stream:
            limit = int(sys.argv[2]) if len(sys.argv) > 2 else 8
            for _ in range(limit):
                stream.write(b'x' * (1024 * 1024))
                stream.flush()
        print(f'disk: LEAKED; wrote={limit} MiB')
    except OSError as exc:
        print(f'disk: ERROR; errno={exc.errno}; {exc}')
    finally:
        if os.path.exists(path):
            os.unlink(path)
