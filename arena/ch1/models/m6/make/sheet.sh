#!/bin/bash
# look.py of the house set, for this set:  ./sheet.sh OUT.jpg Name[:yaw[:pitch]] .. [options of look.py]
cd "$(dirname "$0")"; PYTHONPATH="$PWD:$PWD/../../house/make" python3 -c "
import sys, runpy, paths; sys.path.insert(0, '../../house/make'); sys.modules['paths'] = paths; sys.argv = ['look.py'] + sys.argv[1:]; runpy.run_path(paths.HERE + '/look.py', run_name='__main__')" "$@"
