import os
from pathlib import Path
import subprocess

pids = subprocess.check_output(['pgrep', '-u', str(os.getuid()), '-x', 'cinnamon'], text=True).split()
env = os.environ.copy()
for item in Path(f'/proc/{pids[0]}/environ').read_bytes().split(b'\0'):
    if b'=' in item:
        key, value = item.split(b'=', 1)
        key = key.decode()
        if key in ('DISPLAY', 'XAUTHORITY', 'DBUS_SESSION_BUS_ADDRESS', 'XDG_RUNTIME_DIR', 'LIBGL_ALWAYS_SOFTWARE', 'GALLIUM_DRIVER', 'MESA_D3D12_DEFAULT_ADAPTER_NAME'):
            env[key] = value.decode()
            print(key, '=', value.decode(), flush=True)
for args in [['glxinfo', '-B'], ['/usr/lib/wsl/lib/nvidia-smi'], ['solidcraft-cli', 'gpu']]:
    print('Checking:', ' '.join(args), flush=True)
    result = subprocess.run(args, env=env, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=30)
    print(result.stdout, flush=True)
