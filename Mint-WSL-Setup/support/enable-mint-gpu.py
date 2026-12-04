from datetime import datetime
from pathlib import Path
import shutil

backup = Path('/var/backups/mint-gpu') / datetime.now().strftime('%Y%m%d-%H%M%S')
backup.mkdir(parents=True)
paths = ['/etc/xrdp/startwm.sh', '/etc/environment', '/etc/profile.d/mint-wsl-gpu.sh']
for name in paths:
    path = Path(name)
    if path.exists():
        shutil.copy2(path, backup / path.name)

startup = Path('/etc/xrdp/startwm.sh')
text = startup.read_text()
replacement = 'unset LIBGL_ALWAYS_SOFTWARE\nexport GALLIUM_DRIVER=d3d12\nexport MESA_D3D12_DEFAULT_ADAPTER_NAME=NVIDIA'
if 'export LIBGL_ALWAYS_SOFTWARE=1' in text:
    text = text.replace('export LIBGL_ALWAYS_SOFTWARE=1', replacement)
elif 'export GALLIUM_DRIVER=d3d12' not in text:
    text = text.replace('exec dbus-run-session', replacement + '\nexec dbus-run-session')
startup.write_text(text)

environment = Path('/etc/environment')
lines = environment.read_text().splitlines()
keys = ('GALLIUM_DRIVER=', 'MESA_D3D12_DEFAULT_ADAPTER_NAME=', 'LIBGL_ALWAYS_SOFTWARE=')
lines = [line for line in lines if not line.startswith(keys)]
lines += ['GALLIUM_DRIVER=d3d12', 'MESA_D3D12_DEFAULT_ADAPTER_NAME=NVIDIA']
environment.write_text('\n'.join(lines) + '\n')
profile = Path('/etc/profile.d/mint-wsl-gpu.sh')
profile.write_text('# WSL OpenGL acceleration through the Windows NVIDIA driver.\n' + replacement + '\n')
profile.chmod(0o644)
print('Configuration saved. Backup:', backup)
print('Log out of Cinnamon and log back in to apply it to the desktop.')
