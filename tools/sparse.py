"""Conversor Android sparse <-> raw sin dependencias externas.

Uso:
    python3 sparse.py to-raw   in.img out.img
    python3 sparse.py to-sparse in.img out.img
"""
import struct
import sys

MAGIC = 0xED26FF3A
CHUNK_RAW = 0xCAC1
CHUNK_FILL = 0xCAC2
CHUNK_DONT_CARE = 0xCAC3
CHUNK_CRC32 = 0xCAC4


def is_sparse(path):
    with open(path, "rb") as f:
        return struct.unpack("<I", f.read(4))[0] == MAGIC


def to_raw(src, dst):
    with open(src, "rb") as f, open(dst, "wb") as o:
        magic, major, _minor, fhsz, chsz, blk, total_blk, total_chunks, _crc = struct.unpack(
            "<IHHHHIIII", f.read(28)
        )
        assert magic == MAGIC, "no es una imagen sparse"
        assert (major, fhsz, chsz) == (1, 28, 12), "cabecera sparse no soportada"
        f.seek(fhsz)
        for _ in range(total_chunks):
            ctype, _res, chunk_sz, total_sz = struct.unpack("<HHII", f.read(chsz))
            data_sz = total_sz - chsz
            if ctype == CHUNK_RAW:
                o.write(f.read(data_sz))
            elif ctype == CHUNK_FILL:
                o.write(f.read(4) * chunk_sz)
            elif ctype == CHUNK_DONT_CARE:
                o.seek(chunk_sz * blk, 1)
            elif ctype == CHUNK_CRC32:
                f.read(data_sz)
            else:
                raise ValueError(f"tipo de chunk desconocido 0x{ctype:04x}")
        o.truncate(total_blk * blk)


def to_sparse(src, dst, blk=4096, max_raw=1 << 20):
    """Empaqueta en sparse usando solo chunks RAW y DONT_CARE (compatible con fastboot/TWRP)."""
    import os

    size = os.path.getsize(src)
    assert size % blk == 0, "el tamano debe ser multiplo del bloque"
    total_blk = size // blk
    chunks = []
    with open(src, "rb") as f:
        while True:
            off = f.tell()
            data = f.read(max_raw)
            if not data:
                break
            nblk = (len(data) + blk - 1) // blk
            data += b"\x00" * (nblk * blk - len(data))
            if data.count(b"\x00") == len(data):
                chunks.append((CHUNK_DONT_CARE, nblk, b""))
            elif len(data) == nblk * blk:
                # bloque de relleno homogeneo -> FILL (mas compacto)
                if data[:blk] * nblk == data:
                    chunks.append((CHUNK_FILL, nblk, data[:blk]))
                else:
                    chunks.append((CHUNK_RAW, nblk, data))
            del off
    # fusiona DONT_CARE consecutivos
    merged = []
    for c in chunks:
        if merged and c[0] == CHUNK_DONT_CARE and merged[-1][0] == CHUNK_DONT_CARE:
            merged[-1] = (CHUNK_DONT_CARE, merged[-1][1] + c[1], b"")
        else:
            merged.append(c)
    with open(dst, "wb") as o:
        o.write(struct.pack("<IHHHHIIII", MAGIC, 1, 0, 28, 12, blk, total_blk, len(merged), 0))
        for ctype, nblk, data in merged:
            payload = data if ctype != CHUNK_DONT_CARE else b""
            o.write(struct.pack("<HHII", ctype, 0, nblk, 12 + len(payload)) + payload)


if __name__ == "__main__":
    if len(sys.argv) != 4 or sys.argv[1] not in ("to-raw", "to-sparse"):
        print(__doc__)
        sys.exit(1)
    (to_raw if sys.argv[1] == "to-raw" else to_sparse)(sys.argv[2], sys.argv[3])
    print("listo:", sys.argv[3])
