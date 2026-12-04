"""Locate the live root filesystem in Mint's ISO9660 image."""
import struct
import sys

with open(sys.argv[1], 'rb') as iso:
    iso.seek(16 * 2048)
    pvd = iso.read(2048)
    if pvd[1:6] != b'CD001':
        raise SystemExit('Not an ISO9660 image')
    record = pvd[156:190]
    for component in ('casper', 'filesystem.squashfs'):
        extent = struct.unpack_from('<I', record, 2)[0]
        size = struct.unpack_from('<I', record, 10)[0]
        iso.seek(extent * 2048)
        contents = iso.read(size)
        pos = 0
        found = None
        while pos < len(contents):
            length = contents[pos]
            if not length:
                pos = (pos // 2048 + 1) * 2048
                continue
            entry = contents[pos:pos + length]
            name = entry[33:33 + entry[32]].decode('ascii').split(';')[0].lower()
            if name == component:
                found = entry
                break
            pos += length
        if found is None:
            raise SystemExit('Missing ISO entry: ' + component)
        record = found
    extent = struct.unpack_from('<I', record, 2)[0]
    print(extent * 2048)
