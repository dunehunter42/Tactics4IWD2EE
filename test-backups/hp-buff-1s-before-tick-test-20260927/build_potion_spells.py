"""Build script-castable, self-targeted SPL mirrors of selected potion abilities.

Run after IWD2EE is installed. No iwd2ee_patch component is required.
The generated SPL files are bundled in Tactics4IWD2EE.
"""

from pathlib import Path
import argparse
import struct


OUTPUT = Path(__file__).resolve().parent / "potion_spells"
POTIONS = ("02", "19", "21", "22", "33", "70", "81", "84")
HEADER_SIZE = 0x82
ABILITY_SIZE = 0x28
EFFECT_SIZE = 0x30


def u16(data, offset):
    return struct.unpack_from("<H", data, offset)[0]


def u32(data, offset):
    return struct.unpack_from("<I", data, offset)[0]


def build(number, override):
    item = (override / f"00POTN{number}.ITM").read_bytes()
    if item[:8] != b"ITM V2.0" or u16(item, 0x68) != 1:
        raise ValueError(f"Unexpected 00POTN{number} item layout")
    ability_offset = u32(item, 0x64)
    effect_offset = u32(item, 0x6A)
    count = u16(item, ability_offset + 0x1E)
    index = u16(item, ability_offset + 0x20)
    if item[ability_offset + 0x0C] != 5:
        raise ValueError(f"00POTN{number} is not self-targeted")
    effects = []
    keep_hp_effect = None
    if number in ("22", "33"):
        # Reuse a known-good opcode-500 effect layout from IWD2EE.
        armor = (override / "00LEAT91.ITM").read_bytes()
        armor_effect_offset = u32(armor, 0x6A)
        for k in range((len(armor) - armor_effect_offset) // EFFECT_SIZE):
            candidate = armor[armor_effect_offset + k * EFFECT_SIZE:armor_effect_offset + (k + 1) * EFFECT_SIZE]
            if u16(candidate, 0) == 500 and candidate[0x14:0x1C] == b"MEKEEPHP":
                keep_hp_effect = candidate
                break
        if keep_hp_effect is None:
            raise ValueError("IWD2EE MEKEEPHP effect not found in 00LEAT91.ITM")
    for i in range(count):
        start = effect_offset + (index + i) * EFFECT_SIZE
        effect = item[start:start + EFFECT_SIZE]
        if len(effect) != EFFECT_SIZE:
            raise ValueError(f"Truncated 00POTN{number} effect")
        if u16(effect, 0) == 139:  # DisplayString('Gulp!') lives in the BCS.
            continue
        if number in ("22", "33") and u16(effect, 0) == 18:
            effect = bytearray(effect)
            struct.pack_into("<I", effect, 8, 3)  # Maximum HP; Lua adds current HP.
        if number == "22" and u16(effect, 0) == 17:
            continue  # Replaced by I2PHEAL to avoid a double heal.
        if number == "81" and u16(effect, 0) == 402:
            reference = effect[0x14:0x1C].rstrip(b"\0")
            if reference not in (b"SPWI305", b"I2P081HS", b"I2P81HST"):
                raise ValueError(f"Unexpected 00POTN81 Haste reference: {reference!r}")
            effect = bytearray(effect)
            effect[0x14:0x1C] = b"I2P81HST"
        effects.append(effect)
    if keep_hp_effect is not None:
        heal = bytearray(keep_hp_effect)
        heal[0x14:0x1C] = b"I2PHEAL\0"
        struct.pack_into("<I", heal, 4, 25 if number == "22" else 20)
        heal[2] = 1  # Self, as in the tested one-second version.
        heal[0x0C] = 4  # Delay/Permanent, measured in seconds.
        struct.pack_into("<I", heal, 0x0E, 1)
        effects.append(heal)

    template = (override / "SPWI305.SPL").read_bytes()
    if template[:8] != b"SPL V2.0":
        raise ValueError("Unexpected spell template")
    header = bytearray(template[:HEADER_SIZE])
    ability = bytearray(template[u32(template, 0x64):u32(template, 0x64) + ABILITY_SIZE])
    if len(ability) != ABILITY_SIZE:
        raise ValueError("Truncated spell template ability")
    # Reuse the potion's existing TLK name so Near Infinity displays its name.
    potion_name = u32(item, 0x0C)
    struct.pack_into("<I", header, 0x08, potion_name)
    struct.pack_into("<I", header, 0x0C, potion_name)
    header[0x10:0x18] = b"\0" * 8  # No spell casting sound.
    struct.pack_into("<I", header, 0x18, 0)  # Non-hostile.
    struct.pack_into("<H", header, 0x1C, 0)  # Special, not mage-only.
    struct.pack_into("<H", header, 0x22, 0)  # No casting graphics.
    struct.pack_into("<I", header, 0x34, 0)  # Level 0.
    struct.pack_into("<I", header, 0x64, HEADER_SIZE)
    struct.pack_into("<H", header, 0x68, 1)
    struct.pack_into("<I", header, 0x6A, HEADER_SIZE + ABILITY_SIZE)
    struct.pack_into("<H", header, 0x6E, 0)
    struct.pack_into("<H", header, 0x70, 0)
    header[0x72:0x74] = b"\0\0"  # Every effect retains its item duration.
    ability[0x0C] = 5  # Self.
    ability[0x0D] = 1
    struct.pack_into("<H", ability, 0x0E, 0)
    struct.pack_into("<H", ability, 0x10, 0)
    struct.pack_into("<H", ability, 0x12, 0)
    struct.pack_into("<H", ability, 0x1E, len(effects))
    struct.pack_into("<H", ability, 0x20, 0)
    result = bytes(header + ability) + b"".join(effects)
    output = OUTPUT / f"I2P0{number}FX.SPL"
    output.write_bytes(result)
    print(f"{output.name}: {len(effects)} effects, {len(result)} bytes")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("game", type=Path, help="IWD2 game directory")
    override = parser.parse_args().game / "override"
    OUTPUT.mkdir(parents=True, exist_ok=True)
    haste = bytearray((override / "SPWI305.SPL").read_bytes())
    if haste[:8] != b"SPL V2.0" or haste[0x72:0x74] != bytes((1, 0)):
        raise ValueError("Unexpected SPWI305 duration formula")
    haste[0x72:0x74] = bytes((0, 10))
    haste_name = u32((override / "00POTN81.ITM").read_bytes(), 0x0C)
    struct.pack_into("<I", haste, 0x08, haste_name)
    struct.pack_into("<I", haste, 0x0C, haste_name)
    (OUTPUT / "I2P81HST.SPL").write_bytes(haste)
    print("I2P81HST.SPL: fixed ten-round private Haste from SPWI305")
    for number in POTIONS:
        build(number, override)


if __name__ == "__main__":
    main()
