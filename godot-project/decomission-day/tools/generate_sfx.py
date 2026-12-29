#!/usr/bin/env python3
"""
Procedural DSP Sound Effects Synthesizer for Decommission Day (Godot 4.7).
Generates 93 original 44.1kHz 16-bit mono PCM WAV sound effects covering:
- Tiered player weapons across upgrade levels (pistol 9mm/.45/.50 AE Deagle,
  rifle 5.56/7.62/6-barrel rotary minigun, shotgun pump/magnum/semi-auto,
  grenade launcher/rotary GL/RPG/heavy twin-stage rocket, melee, grenades)
- Distinct enemy / vehicle / aerial / boss weapons & special attacks (Class B & Class A robots,
  sentry turrets, loco siege grenade, tank .50-cal MG/120mm cannon/mortar/incoming whistle,
  gunship vulcan/30mm autocannon/missile, aircraft twin cannons, fighter/bomber flak cannons,
  Warden railgun/burst/sector, Mahapatih rail-cannon/wave/Tesla arc)
- Multi-scale explosions & structural destruction
- Footsteps, landings, dodge, robot steps
- Every single machine & engine with its own unmistakable acoustic signature
- Player damage (impact, electric, armor break), heal, pickups, shop, minigames, UI, achievements, epilogue
"""

import math
import os
import random
import struct
import time
import wave

SR = 44100
TAU = math.tau
OUT_DIR = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", "assets", "sounds", "sfx"))

# Loops that must be seamlessly crossfaded and tagged for Godot LOOP_FORWARD
LOOP_KEYS = {
    "mach_helicopter",
    "mach_gunship_rotor",
    "mach_tank_engine",
    "mach_tank_turret",
    "mach_tactical_vehicle",
    "mach_train",
    "mach_locomotive",
    "mach_aircraft_flight",
    "mach_fuel_pump",
    "mach_generator_hum",
    "mach_fabricator_hum",
    "mach_server_hum",
    "boss_warden_whirlwind",
    "env_wind",
}


# ---------------------------------------------------------------------------
# Core DSP Primitives
# ---------------------------------------------------------------------------

def zeros(n):
    return [0.0] * n


def make_rng(seed):
    return random.Random(seed)


def white_noise(n, seed=1):
    rng = make_rng(seed)
    return [rng.uniform(-1.0, 1.0) for _ in range(n)]


def pink_noise(n, seed=2):
    """Paul Kellet 3-pole economy pink noise filter."""
    rng = make_rng(seed)
    out = [0.0] * n
    b0 = b1 = b2 = 0.0
    for i in range(n):
        w = rng.uniform(-1.0, 1.0)
        b0 = 0.99765 * b0 + w * 0.0990460
        b1 = 0.96300 * b1 + w * 0.2965164
        b2 = 0.57000 * b2 + w * 1.0526913
        out[i] = (b0 + b1 + b2 + w * 0.1848) * 0.22
    return out


def brown_noise(n, seed=3, leak=0.985):
    rng = make_rng(seed)
    out = [0.0] * n
    y = 0.0
    for i in range(n):
        y = y * leak + rng.uniform(-1.0, 1.0) * (1.0 - leak) * 4.5
        out[i] = y
    return out


def biquad(buf, mode, fc, q=0.707, gain_db=0.0):
    """RBJ Audio EQ Cookbook biquad filter."""
    fc = max(18.0, min(SR * 0.47, fc))
    w0 = TAU * fc / SR
    cw = math.cos(w0)
    sw = math.sin(w0)
    alpha = sw / (2.0 * max(0.05, q))
    if mode == "lp":
        b0 = (1.0 - cw) * 0.5
        b1 = 1.0 - cw
        b2 = b0
        a0 = 1.0 + alpha
        a1 = -2.0 * cw
        a2 = 1.0 - alpha
    elif mode == "hp":
        b0 = (1.0 + cw) * 0.5
        b1 = -(1.0 + cw)
        b2 = b0
        a0 = 1.0 + alpha
        a1 = -2.0 * cw
        a2 = 1.0 - alpha
    elif mode == "bp":
        b0 = alpha
        b1 = 0.0
        b2 = -alpha
        a0 = 1.0 + alpha
        a1 = -2.0 * cw
        a2 = 1.0 - alpha
    elif mode == "notch":
        b0 = 1.0
        b1 = -2.0 * cw
        b2 = 1.0
        a0 = 1.0 + alpha
        a1 = -2.0 * cw
        a2 = 1.0 - alpha
    elif mode == "peak":
        A = 10.0 ** (gain_db / 40.0)
        b0 = 1.0 + alpha * A
        b1 = -2.0 * cw
        b2 = 1.0 - alpha * A
        a0 = 1.0 + alpha / A
        a1 = -2.0 * cw
        a2 = 1.0 - alpha / A
    else:
        return list(buf)

    inv_a0 = 1.0 / a0
    b0 *= inv_a0
    b1 *= inv_a0
    b2 *= inv_a0
    a1 *= inv_a0
    a2 *= inv_a0

    out = [0.0] * len(buf)
    x1 = x2 = y1 = y2 = 0.0
    for i, x in enumerate(buf):
        y = b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        x2 = x1
        x1 = x
        y2 = y1
        y1 = y
        out[i] = y
    return out


def svf_sweep(buf, mode, f_fn, q=1.2):
    """Chamberlin / Cytomic-style oversampled state-variable filter with per-sample cutoff."""
    out = [0.0] * len(buf)
    low = band = 0.0
    inv_q = 1.0 / max(0.35, q)
    n = len(buf)
    inv_n = 1.0 / max(1, n)
    for i, x in enumerate(buf):
        fc = max(25.0, min(SR * 0.24, f_fn(i * inv_n, i / SR)))
        f = 2.0 * math.sin(math.pi * fc / SR)
        # 2x oversample step for stability at high cutoff
        for _ in range(2):
            low += f * band
            high = x - low - inv_q * band
            band += f * high
            low = max(-8.0, min(8.0, low))
            band = max(-8.0, min(8.0, band))
        if mode == "lp":
            out[i] = low
        elif mode == "bp":
            out[i] = band
        elif mode == "hp":
            out[i] = high
        else:
            out[i] = low + high
    return out


def mix_into(dst, src, offset_sec=0.0, gain=1.0):
    off = int(offset_sec * SR)
    n_dst = len(dst)
    for i, v in enumerate(src):
        idx = off + i
        if 0 <= idx < n_dst:
            dst[idx] += v * gain


def env_exp(t, atk, dec):
    if t < 0.0:
        return 0.0
    if atk > 0.0 and t < atk:
        return t / atk
    return math.exp(-(t - atk) / max(1e-5, dec))


def env_ad(t, atk, hold, dec):
    if t < 0.0:
        return 0.0
    if atk > 0.0 and t < atk:
        return t / atk
    if t < atk + hold:
        return 1.0
    return math.exp(-(t - atk - hold) / max(1e-5, dec))


def saturate(buf, drive=1.5):
    if drive <= 0.001:
        return buf
    inv = 1.0 / math.tanh(drive)
    return [math.tanh(x * drive) * inv for x in buf]


def add_room(buf, wet=0.18, decay=0.55):
    """Compact early-reflections + damped tail for spatial realism."""
    n = len(buf)
    out = list(buf)
    taps = [
        (int(0.0073 * SR), 0.42),
        (int(0.0137 * SR), 0.34),
        (int(0.0229 * SR), 0.27),
        (int(0.0361 * SR), 0.20),
        (int(0.0547 * SR), 0.14),
        (int(0.0813 * SR), 0.09),
    ]
    ref = [0.0] * n
    for d, g in taps:
        gg = g * decay
        for i in range(d, n):
            ref[i] += buf[i - d] * gg
    ref = biquad(ref, "lp", 3400.0, 0.7)
    for i in range(n):
        out[i] += ref[i] * wet
    return out


def dc_block(buf):
    out = [0.0] * len(buf)
    x1 = y1 = 0.0
    r = 0.9965
    for i, x in enumerate(buf):
        y = x - x1 + r * y1
        x1 = x
        y1 = y
        out[i] = y
    return out


def fade_edges(buf, fade_in_ms=2.0, fade_out_ms=12.0):
    n = len(buf)
    fi = min(n // 2, int(SR * fade_in_ms / 1000.0))
    fo = min(n // 2, int(SR * fade_out_ms / 1000.0))
    for i in range(fi):
        buf[i] *= 0.5 * (1.0 - math.cos(math.pi * i / max(1, fi)))
    for i in range(fo):
        buf[n - 1 - i] *= 0.5 * (1.0 - math.cos(math.pi * i / max(1, fo)))
    return buf


def make_seamless_loop(buf, loop_samples):
    """Equal-power overlap-add wrap of tail into head + circular DC removal for 0-click looping."""
    buf = dc_block(buf)
    extra = len(buf) - loop_samples
    if extra <= 64:
        out = buf[:loop_samples]
    else:
        out = buf[:loop_samples]
        for i in range(extra):
            t = i / float(extra)
            w_head = math.sin(t * math.pi * 0.5)
            w_tail = math.cos(t * math.pi * 0.5)
            out[i] = out[i] * w_head + buf[loop_samples + i] * w_tail
    mean = sum(out) / max(1, len(out))
    return [x - mean for x in out]


def normalize(buf, peak=0.90):
    mx = 0.0
    for x in buf:
        ax = abs(x)
        if ax > mx:
            mx = ax
    if mx < 1e-9:
        return buf
    g = peak / mx
    return [x * g for x in buf]


def modal_ring(n, modes, atk=0.0008):
    """Sum of damped sinusoids: modes = [(freq, amp, decay_sec, phase), ...]."""
    out = [0.0] * n
    for freq, amp, dec, ph in modes:
        w = TAU * freq / SR
        d = math.exp(-1.0 / max(1.0, dec * SR))
        env = 1.0
        atk_n = max(1, int(atk * SR))
        for i in range(n):
            a = (i / atk_n) if i < atk_n else env
            out[i] += math.sin(w * i + ph) * amp * a
            if i >= atk_n:
                env *= d
                if env < 1e-5:
                    break
    return out


def chirp_sine(n, f0, f1, curve=1.0, amp=1.0, dec=0.1, atk=0.001):
    out = [0.0] * n
    ph = 0.0
    inv_n = 1.0 / max(1, n)
    for i in range(n):
        u = i * inv_n
        t = i / SR
        f = f1 + (f0 - f1) * ((1.0 - u) ** curve)
        ph += TAU * f / SR
        out[i] = math.sin(ph) * amp * env_exp(t, atk, dec)
    return out


# ---------------------------------------------------------------------------
# Realistic Firearm & Ordnance DSP Building Blocks
# ---------------------------------------------------------------------------

def asym_saturate(buf, drive=2.2, bias=0.16):
    """Asymmetric warm waveshaper: produces realistic even+odd blast harmonics."""
    if drive <= 0.001:
        return buf
    off = math.tanh(bias * drive)
    pos_norm = max(1e-5, math.tanh((1.0 + bias) * drive) - off)
    neg_norm = max(1e-5, off - math.tanh((-1.0 + bias) * drive))
    scale = 1.0 / max(pos_norm, neg_norm)
    return [(math.tanh((x + bias) * drive) - off) * scale for x in buf]


def friedlander_blast(n, t_pos=0.0020, amp=1.0):
    """Physical Friedlander muzzle/explosion shockwave (overpressure + rarefaction)."""
    out = [0.0] * n
    rise_n = max(2, int(0.00014 * SR))
    inv_tp = 1.0 / max(1e-5, t_pos)
    for i in range(n):
        if i < rise_n:
            out[i] = (i / rise_n) * amp
        else:
            t = (i - rise_n) / SR
            u = t * inv_tp
            if u > 8.0:
                break
            out[i] = (1.0 - u) * math.exp(-2.05 * u) * amp
    return out


def supersonic_crack(n, seed, dec=0.015, hp_fc=1700.0, lp_fc=9200.0, peak_fc=3600.0, peak_db=4.5):
    """Crisp ballistic shock-front crack without ear-piercing high-end fizz."""
    wn = white_noise(n, seed)
    seg = [wn[i] * env_exp(i / SR, 0.00015, dec) for i in range(n)]
    seg = biquad(seg, "hp", hp_fc, 0.72)
    seg = biquad(seg, "lp", lp_fc, 0.72)
    if abs(peak_db) > 0.1:
        seg = biquad(seg, "peak", peak_fc, 1.1, peak_db)
    return seg


def gun_combustion(n, seed, atk, dec, lp_fc, hp_fc=65.0, peak_fc=0.0, peak_db=0.0, white_mix=0.22):
    """Layered gunpowder combustion roar: dense pink+white noise shaped cleanly."""
    pn = pink_noise(n, seed)
    wn = white_noise(n, seed + 17)
    pm = 1.0 - white_mix
    seg = [(pn[i] * pm + wn[i] * white_mix) * env_exp(i / SR, atk, dec) for i in range(n)]
    seg = biquad(seg, "hp", hp_fc, 0.707)
    seg = biquad(seg, "lp", lp_fc, 0.75)
    if peak_fc > 0.0 and abs(peak_db) > 0.1:
        seg = biquad(seg, "peak", peak_fc, 1.0, peak_db)
    return seg


def low_thump(n, f0, f1, curve=3.2, dec=0.036, atk=0.0003, h2=0.30):
    """Tight physical chest-punch fundamental + subtle 2nd harmonic warmth (non-cartoony)."""
    out = [0.0] * n
    ph = 0.0
    inv_n = 1.0 / max(1, n)
    for i in range(n):
        u = i * inv_n
        t = i / SR
        f = f1 + (f0 - f1) * ((1.0 - u) ** curve)
        ph += TAU * f / SR
        env = env_exp(t, atk, dec)
        env2 = env_exp(t, atk, dec * 0.52)
        out[i] = math.sin(ph) * env + math.sin(ph * 2.0) * h2 * env2
    return biquad(out, "hp", 32.0, 0.707)


def mech_click(n, modes, seed=None, grit=0.25):
    """Oiled gunmetal mechanical action (bolt, slide, breech, rack) with metallic friction."""
    out = modal_ring(n, modes, atk=0.0003)
    if seed is not None and grit > 0.0:
        wn = white_noise(min(n, int(0.025 * SR)), seed)
        fr = [wn[i] * env_exp(i / SR, 0.0003, 0.0055) for i in range(len(wn))]
        fr = biquad(fr, "bp", 3400.0, 1.3)
        mix_into(out, fr, 0.0, grit)
    return out


def shotgun_pump_stroke(seed, bright=1.0):
    """Photorealistic Remington/Mossberg steel pump-action stroke (sliding rail + damped bolt lock)."""
    m = int(0.085 * SR)
    out = zeros(m)
    # 1. Steel action-bar rail slide scrape (24ms gritty high-band metallic slide)
    wn = white_noise(int(0.045 * SR), seed)
    scrape = [wn[i] * math.sin(math.pi * i / len(wn)) ** 1.3 for i in range(len(wn))]
    scrape = biquad(scrape, "bp", 2650.0 * bright, 1.4)
    mix_into(out, scrape, 0.0, 0.72)
    # 2. Short, heavily-damped gunmetal bolt-stop clack (no ringing chime!)
    clack = modal_ring(int(0.032 * SR), [
        (880 * bright, 0.45, 0.0045, 0.0),
        (1950 * bright, 0.50, 0.0038, 0.5),
        (3650 * bright, 0.35, 0.0028, 1.2),
    ], atk=0.0002)
    mix_into(out, clack, 0.016, 0.85)
    # 3. Solid wooden/polymer forend impact knock
    mix_into(out, low_thump(int(0.028 * SR), 230.0 * bright, 95.0, 3.0, 0.008, h2=0.25), 0.015, 0.52)
    return out


def rotary_mech_buzz(n, seed, rate_hz=72.0, decay_at=0.11):
    """Mechanical rotary barrel-cluster & ammo-feed chatter (gritty, zero synth tail)."""
    pn = pink_noise(n, seed)
    wn = white_noise(n, seed + 5)
    raw = zeros(n)
    for i in range(n):
        t = i / SR
        chop = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(TAU * rate_hz * t)) ** 1.8
        env = env_ad(t, 0.004, decay_at, 0.028)
        raw[i] = (pn[i] * 0.55 + wn[i] * 0.45) * chop * env
    return biquad(biquad(raw, "hp", 380.0, 0.8), "lp", 3600.0, 0.8)


def add_battlefield_tail(buf, taps, early_lp=2600.0, late_lp=950.0, wet=0.32):
    """Two-stage outdoor battlefield echo: crisp early urban slap + dark rolling distant tail."""
    n = len(buf)
    early = [0.0] * n
    late = [0.0] * n
    split = max(1, len(taps) // 2)
    for idx, (delay_sec, gain) in enumerate(taps):
        d = int(delay_sec * SR)
        if d <= 0 or d >= n:
            continue
        dst = early if idx < split else late
        for i in range(d, n):
            dst[i] += buf[i - d] * gain
    early = biquad(early, "lp", early_lp, 0.707)
    late = biquad(late, "lp", late_lp, 0.707)
    out = list(buf)
    for i in range(n):
        out[i] += (early[i] + late[i]) * wet
    return out


# ---------------------------------------------------------------------------
# CATEGORY 1: PLAYER WEAPONS (Distinct weapons AND distinct upgrade tiers!)
# ---------------------------------------------------------------------------

def sfx_wpn_pistol():
    """Lv0-1 Pistol (9mm Tactical Sidearm): crisp supersonic snap, tight chest bark, snappy slide."""
    n = int(0.36 * SR)
    out = zeros(n)
    mix_into(out, friedlander_blast(int(0.025 * SR), 0.0014, 0.95), 0.0, 1.0)
    mix_into(out, supersonic_crack(int(0.09 * SR), 101, dec=0.014, hp_fc=1900.0, lp_fc=9400.0, peak_fc=3400.0, peak_db=5.0), 0.0, 1.25)
    mix_into(out, gun_combustion(int(0.18 * SR), 102, 0.00025, 0.038, lp_fc=2600.0, hp_fc=130.0, peak_fc=920.0, peak_db=4.0, white_mix=0.28), 0.0, 1.15)
    mix_into(out, low_thump(int(0.11 * SR), 230.0, 78.0, 3.8, 0.024, h2=0.35), 0.0, 1.0)
    # Crisp 9mm steel slide cycle back + forward lock
    mix_into(out, mech_click(int(0.045 * SR), [(2850, 0.45, 0.008, 0), (4950, 0.35, 0.006, 0.9), (1680, 0.25, 0.011, 0.4)], 103, 0.22), 0.022, 0.34)
    mix_into(out, mech_click(int(0.045 * SR), [(3300, 0.35, 0.007, 0.2), (5600, 0.25, 0.005, 1.1)], 104, 0.16), 0.052, 0.22)
    out = asym_saturate(out, 2.3, 0.16)
    out = add_battlefield_tail(out, [(0.016, 0.42), (0.036, 0.28), (0.068, 0.18), (0.112, 0.11)], early_lp=2400.0, late_lp=950.0, wet=0.28)
    return normalize(fade_edges(dc_block(out), 0.15, 28.0), 0.91)


def sfx_wpn_pistol_t2():
    """Lv1-2 Pistol (.45 ACP Heavy Tactical Sidearm): deeper authoritative bark, meatier kick, heavier slide."""
    n = int(0.42 * SR)
    out = zeros(n)
    mix_into(out, friedlander_blast(int(0.032 * SR), 0.0019, 1.1), 0.0, 1.05)
    mix_into(out, supersonic_crack(int(0.11 * SR), 105, dec=0.018, hp_fc=1550.0, lp_fc=8800.0, peak_fc=2800.0, peak_db=4.5), 0.0, 1.25)
    mix_into(out, gun_combustion(int(0.22 * SR), 106, 0.00025, 0.052, lp_fc=2300.0, hp_fc=95.0, peak_fc=680.0, peak_db=5.5, white_mix=0.24), 0.0, 1.30)
    mix_into(out, low_thump(int(0.15 * SR), 195.0, 58.0, 3.3, 0.038, h2=0.38), 0.0, 1.25)
    # Heavier steel slide cycle
    mix_into(out, mech_click(int(0.055 * SR), [(2250, 0.5, 0.010, 0), (4100, 0.38, 0.007, 0.7), (1240, 0.35, 0.014, 1.2)], 107, 0.28), 0.025, 0.38)
    mix_into(out, mech_click(int(0.05 * SR), [(2700, 0.4, 0.008, 0.4), (4700, 0.28, 0.006, 1.4)], 108, 0.18), 0.060, 0.24)
    out = asym_saturate(out, 2.55, 0.18)
    out = add_battlefield_tail(out, [(0.019, 0.46), (0.044, 0.32), (0.084, 0.21), (0.138, 0.13)], early_lp=2200.0, late_lp=850.0, wet=0.33)
    return normalize(fade_edges(dc_block(out), 0.15, 32.0), 0.93)


def sfx_wpn_pistol_t3():
    """Lv3-4 Pistol (.50 AE Chrome Desert Eagle Hand Cannon): thunderous ported muzzle blast + huge echo."""
    n = int(0.56 * SR)
    out = zeros(n)
    # Massive hand-cannon shock front + twin compensator port blast
    mix_into(out, friedlander_blast(int(0.045 * SR), 0.0026, 1.3), 0.0, 1.15)
    mix_into(out, supersonic_crack(int(0.15 * SR), 109, dec=0.024, hp_fc=1400.0, lp_fc=9600.0, peak_fc=3200.0, peak_db=6.0), 0.0, 1.35)
    # Compensator port whip (5ms secondary metallic pressure crack)
    mix_into(out, supersonic_crack(int(0.09 * SR), 110, dec=0.016, hp_fc=2400.0, lp_fc=9000.0, peak_fc=4500.0, peak_db=4.0), 0.004, 0.75)
    # Thunderous heavy-bore magnum blast roar
    mix_into(out, gun_combustion(int(0.30 * SR), 113, 0.0003, 0.082, lp_fc=2450.0, hp_fc=72.0, peak_fc=540.0, peak_db=6.5, white_mix=0.22), 0.0, 1.45)
    # Deep chest-kicking magnum thump
    mix_into(out, low_thump(int(0.22 * SR), 170.0, 44.0, 2.8, 0.062, h2=0.42), 0.0, 1.45)
    # Heavy chrome Deagle slide slam + gas-piston snap
    mix_into(out, mech_click(int(0.075 * SR), [(1820, 0.55, 0.013, 0), (3550, 0.45, 0.010, 0.8), (940, 0.40, 0.018, 1.5)], 114, 0.32), 0.028, 0.44)
    mix_into(out, mech_click(int(0.065 * SR), [(2350, 0.45, 0.011, 0.3), (4400, 0.32, 0.008, 1.1)], 115, 0.22), 0.074, 0.28)
    out = asym_saturate(out, 2.85, 0.20)
    out = add_battlefield_tail(out, [(0.024, 0.52), (0.056, 0.38), (0.105, 0.26), (0.172, 0.17), (0.255, 0.10)], early_lp=2100.0, late_lp=780.0, wet=0.42)
    return normalize(fade_edges(dc_block(out), 0.15, 45.0), 0.95)


def sfx_wpn_rifle():
    """Lv0 Assault Rifle (5.56mm NATO Carbine): razor supersonic whip-crack, tight punchy bark, crisp bolt."""
    n = int(0.40 * SR)
    out = zeros(n)
    mix_into(out, friedlander_blast(int(0.028 * SR), 0.0017, 1.05), 0.0, 1.05)
    # Signature 5.56 high-velocity supersonic whip crack
    mix_into(out, supersonic_crack(int(0.11 * SR), 111, dec=0.020, hp_fc=1650.0, lp_fc=9600.0, peak_fc=3850.0, peak_db=5.5), 0.0, 1.35)
    # Crisp aggressive mid-range rifle bark
    mix_into(out, gun_combustion(int(0.20 * SR), 112, 0.0002, 0.048, lp_fc=3100.0, hp_fc=105.0, peak_fc=1180.0, peak_db=5.0, white_mix=0.28), 0.0, 1.25)
    # Tight punchy shoulder kick
    mix_into(out, low_thump(int(0.14 * SR), 205.0, 62.0, 3.4, 0.034, h2=0.32), 0.0, 1.15)
    # Fast AR gas-block & bolt-carrier snap
    mix_into(out, mech_click(int(0.055 * SR), [(2480, 0.48, 0.009, 0), (4350, 0.38, 0.007, 0.8), (1120, 0.32, 0.014, 1.3)], 116, 0.26), 0.026, 0.36)
    out = asym_saturate(out, 2.55, 0.17)
    out = add_battlefield_tail(out, [(0.018, 0.44), (0.042, 0.30), (0.078, 0.19), (0.128, 0.11)], early_lp=2400.0, late_lp=900.0, wet=0.32)
    return normalize(fade_edges(dc_block(out), 0.15, 30.0), 0.92)


def sfx_wpn_rifle_t2():
    """Lv1-2 Assault Rifle (7.62mm Heavy Battle Rifle): deep ferocious bark, heavier recoil thump, loud bolt."""
    n = int(0.45 * SR)
    out = zeros(n)
    mix_into(out, friedlander_blast(int(0.036 * SR), 0.0022, 1.2), 0.0, 1.12)
    mix_into(out, supersonic_crack(int(0.13 * SR), 117, dec=0.024, hp_fc=1450.0, lp_fc=9400.0, peak_fc=3100.0, peak_db=5.5), 0.0, 1.35)
    # Deep ferocious 7.62 battle-rifle chest bark
    mix_into(out, gun_combustion(int(0.24 * SR), 118, 0.00025, 0.064, lp_fc=2650.0, hp_fc=80.0, peak_fc=740.0, peak_db=6.0, white_mix=0.25), 0.0, 1.40)
    mix_into(out, low_thump(int(0.17 * SR), 178.0, 48.0, 3.0, 0.048, h2=0.38), 0.0, 1.35)
    # Heavy gas-piston bolt carrier slam
    mix_into(out, mech_click(int(0.065 * SR), [(1960, 0.52, 0.011, 0), (3680, 0.42, 0.008, 0.6), (890, 0.38, 0.016, 1.4)], 119, 0.30), 0.030, 0.40)
    out = asym_saturate(out, 2.75, 0.19)
    out = add_battlefield_tail(out, [(0.021, 0.48), (0.049, 0.34), (0.092, 0.22), (0.152, 0.14)], early_lp=2200.0, late_lp=820.0, wet=0.36)
    return normalize(fade_edges(dc_block(out), 0.15, 36.0), 0.94)


def sfx_wpn_rifle_t3():
    """Lv3-4 Assault Rifle (6-Barrel Rotary Minigun): ferocious staggered 3-round rotary rip + feeder buzz."""
    # Fits 130ms fireDelayMs so continuous firing seamlessly stitches into a 23-rps rotary BRRRT!
    n = int(0.28 * SR)
    out = zeros(n)
    # 3 micro-staggered rotary barrel discharges spaced 40ms apart inside one trigger tick
    for k, (off, sc, sd) in enumerate([(0.0, 1.0, 120), (0.040, 1.05, 123), (0.080, 0.96, 126)]):
        m = int(0.13 * SR)
        mix_into(out, friedlander_blast(int(0.022 * SR), 0.0017, 0.95), off, 0.95)
        mix_into(out, supersonic_crack(int(0.075 * SR), sd, dec=0.014, hp_fc=1600.0, lp_fc=9400.0, peak_fc=3300.0 * sc, peak_db=5.0), off, 1.15)
        mix_into(out, gun_combustion(m, sd + 1, 0.0002, 0.034, lp_fc=2600.0, hp_fc=82.0, peak_fc=780.0 * sc, peak_db=5.5, white_mix=0.25), off, 1.22)
        mix_into(out, low_thump(int(0.085 * SR), 185.0 * sc, 52.0, 3.2, 0.028, h2=0.40), off, 1.14)
        mix_into(out, mech_click(int(0.030 * SR), [(2200 * sc, 0.42, 0.005, 0), (4100, 0.30, 0.004, 0.8)], sd + 2, 0.25), off + 0.011, 0.36)
    # Gritty mechanical 6-barrel cluster & belt-feeder whir (stops cleanly with 3rd round!)
    mix_into(out, rotary_mech_buzz(int(0.19 * SR), 129, rate_hz=74.0, decay_at=0.095), 0.0, 0.44)
    out = asym_saturate(out, 2.75, 0.19)
    out = add_battlefield_tail(out, [(0.020, 0.38), (0.048, 0.24), (0.088, 0.14)], early_lp=2100.0, late_lp=850.0, wet=0.28)
    return normalize(fade_edges(dc_block(out), 0.15, 28.0), 0.94)


def sfx_wpn_shotgun():
    """Lv0-1 Shotgun (12-Gauge Pump-Action): thunderous wide-bore boom + authentic steel pump-rack (fits 900ms)."""
    n = int(0.76 * SR)
    out = zeros(n)
    # Colossal wide-bore muzzle shockwave
    mix_into(out, friedlander_blast(int(0.055 * SR), 0.0032, 1.35), 0.0, 1.20)
    mix_into(out, low_thump(int(0.30 * SR), 165.0, 34.0, 2.3, 0.095, h2=0.42), 0.0, 1.50)
    mix_into(out, gun_combustion(int(0.46 * SR), 121, 0.0004, 0.118, lp_fc=2600.0, hp_fc=52.0, peak_fc=420.0, peak_db=6.0, white_mix=0.24), 0.0, 1.45)
    # Sharp buckshot wad & muzzle blast front
    mix_into(out, supersonic_crack(int(0.14 * SR), 122, dec=0.026, hp_fc=1300.0, lp_fc=8600.0, peak_fc=2400.0, peak_db=4.5), 0.0, 1.15)
    # Authentic steel pump-action forend slide & bolt lock (chk-CHAK at 0.25s and 0.375s)
    mix_into(out, shotgun_pump_stroke(124, bright=0.95), 0.25, 0.46)
    mix_into(out, shotgun_pump_stroke(125, bright=1.14), 0.375, 0.56)
    out = asym_saturate(out, 2.85, 0.20)
    out = add_battlefield_tail(out, [(0.025, 0.52), (0.062, 0.38), (0.118, 0.26), (0.195, 0.16), (0.295, 0.09)], early_lp=2000.0, late_lp=720.0, wet=0.40)
    return normalize(fade_edges(dc_block(out), 0.18, 52.0), 0.95)


def sfx_wpn_shotgun_t2():
    """Lv2 Shotgun (Magnum Heavy Pump, 600ms ROF): deeper magnum blast + brisk tactical pump rack."""
    n = int(0.56 * SR)
    out = zeros(n)
    mix_into(out, friedlander_blast(int(0.060 * SR), 0.0036, 1.45), 0.0, 1.25)
    mix_into(out, low_thump(int(0.32 * SR), 152.0, 31.0, 2.2, 0.108, h2=0.45), 0.0, 1.55)
    mix_into(out, gun_combustion(int(0.42 * SR), 127, 0.00035, 0.125, lp_fc=2450.0, hp_fc=46.0, peak_fc=380.0, peak_db=6.5, white_mix=0.22), 0.0, 1.50)
    mix_into(out, supersonic_crack(int(0.14 * SR), 128, dec=0.028, hp_fc=1250.0, lp_fc=8800.0, peak_fc=2300.0, peak_db=5.0), 0.0, 1.20)
    # Fast tactical pump rack timed cleanly inside 600ms fire delay (0.185s + 0.28s)
    mix_into(out, shotgun_pump_stroke(129, bright=0.90), 0.185, 0.46)
    mix_into(out, shotgun_pump_stroke(130, bright=1.08), 0.280, 0.56)
    out = asym_saturate(out, 2.95, 0.21)
    out = add_battlefield_tail(out, [(0.024, 0.52), (0.058, 0.36), (0.112, 0.24), (0.185, 0.15)], early_lp=1950.0, late_lp=700.0, wet=0.40)
    return normalize(fade_edges(dc_block(out), 0.18, 45.0), 0.96)


def sfx_wpn_shotgun_t3():
    """Lv3-4 Shotgun (Heavy Semi-Auto Combat Shotgun, 450ms ROF): monstrous blast + crisp auto-bolt slam."""
    n = int(0.46 * SR)
    out = zeros(n)
    # Massive high-pressure combat shotgun cannon blast
    mix_into(out, friedlander_blast(int(0.065 * SR), 0.0038, 1.50), 0.0, 1.30)
    mix_into(out, low_thump(int(0.32 * SR), 145.0, 29.0, 2.1, 0.115, h2=0.46), 0.0, 1.60)
    mix_into(out, gun_combustion(int(0.38 * SR), 132, 0.0003, 0.128, lp_fc=2700.0, hp_fc=42.0, peak_fc=350.0, peak_db=7.0, white_mix=0.25), 0.0, 1.55)
    mix_into(out, supersonic_crack(int(0.14 * SR), 133, dec=0.030, hp_fc=1300.0, lp_fc=9200.0, peak_fc=2650.0, peak_db=5.5), 0.0, 1.30)
    # Instant heavy reciprocating semi-auto steel bolt slam (no slow pump tail so 450ms fire slams cleanly!)
    bolt = mech_click(int(0.085 * SR), [(920, 0.62, 0.016, 0), (2180, 0.52, 0.012, 0.5), (3950, 0.38, 0.008, 1.3)], 134, 0.38)
    mix_into(out, bolt, 0.058, 0.48)
    out = asym_saturate(out, 3.05, 0.22)
    out = add_battlefield_tail(out, [(0.022, 0.54), (0.054, 0.38), (0.104, 0.24), (0.170, 0.14)], early_lp=2050.0, late_lp=720.0, wet=0.42)
    return normalize(fade_edges(dc_block(out), 0.18, 42.0), 0.96)


def sfx_wpn_grenade_launcher():
    """Lv0-1 Grenade Launcher (40mm M79/M320): iconic hollow aluminum-tube THOOMP + gas pop + latch."""
    n = int(0.50 * SR)
    out = zeros(n)
    # 1. Pressurized 40mm barrel-mouth shock pop
    mix_into(out, friedlander_blast(int(0.045 * SR), 0.0038, 1.05), 0.0, 1.00)
    mix_into(out, low_thump(int(0.24 * SR), 168.0, 56.0, 2.2, 0.072, atk=0.0010, h2=0.44), 0.0, 1.30)
    # 2. Tightly-damped hollow aluminum tube cavity resonance (authentic THOOMP, not a tom drum!)
    tube = modal_ring(int(0.20 * SR), [
        (182, 0.55, 0.038, 0.0),
        (372, 0.42, 0.028, 0.7),
        (765, 0.24, 0.018, 1.4),
        (1560, 0.14, 0.010, 2.1),
    ], atk=0.0010)
    mix_into(out, tube, 0.0, 0.50)
    # 3. Crisp 40mm propellant gas-column burst through rifled barrel
    mix_into(out, gun_combustion(int(0.30 * SR), 131, 0.0018, 0.088, lp_fc=2100.0, hp_fc=75.0, peak_fc=580.0, peak_db=6.0, white_mix=0.22), 0.001, 1.35)
    mix_into(out, supersonic_crack(int(0.065 * SR), 135, dec=0.014, hp_fc=1100.0, lp_fc=5800.0, peak_fc=1950.0, peak_db=3.5), 0.0, 0.65)
    # 4. Crisp breech striker click
    mix_into(out, mech_click(int(0.04 * SR), [(2450, 0.42, 0.005, 0), (4500, 0.28, 0.004, 1.0)], 139, 0.20), 0.0, 0.34)
    out = asym_saturate(out, 2.15, 0.16)
    out = add_battlefield_tail(out, [(0.022, 0.42), (0.054, 0.28), (0.105, 0.17), (0.175, 0.10)], early_lp=1750.0, late_lp=680.0, wet=0.34)
    return normalize(fade_edges(dc_block(out), 0.3, 42.0), 0.93)


def sfx_wpn_grenade_launcher_t2():
    """Lv2 Grenade Launcher (Heavy Rotary 40mm Grenade Cannon): deep pressurized THOOMP-BOOM + drum index."""
    n = int(0.58 * SR)
    out = zeros(n)
    mix_into(out, friedlander_blast(int(0.055 * SR), 0.0042, 1.25), 0.0, 1.15)
    mix_into(out, low_thump(int(0.30 * SR), 146.0, 42.0, 2.1, 0.095, atk=0.0008, h2=0.46), 0.0, 1.45)
    # Tightly-damped heavy steel drum/barrel cavity resonance
    tube = modal_ring(int(0.24 * SR), [
        (148, 0.58, 0.046, 0.0),
        (310, 0.44, 0.034, 0.6),
        (650, 0.28, 0.022, 1.3),
        (1340, 0.16, 0.012, 2.0),
    ], atk=0.0010)
    mix_into(out, tube, 0.0, 0.54)
    # Higher-pressure blast puff + muzzle snap
    mix_into(out, gun_combustion(int(0.36 * SR), 136, 0.0012, 0.108, lp_fc=2150.0, hp_fc=58.0, peak_fc=460.0, peak_db=6.5, white_mix=0.22), 0.001, 1.40)
    mix_into(out, supersonic_crack(int(0.09 * SR), 137, dec=0.018, hp_fc=1300.0, lp_fc=7200.0, peak_fc=2400.0, peak_db=4.0), 0.0, 0.85)
    # Mechanical rotary drum ratchet advance clack (short damped steel click)
    drum = mech_click(int(0.055 * SR), [(820, 0.50, 0.008, 0), (1950, 0.42, 0.006, 0.8), (3650, 0.28, 0.004, 1.6)], 138, 0.34)
    mix_into(out, drum, 0.14, 0.42)
    out = asym_saturate(out, 2.40, 0.18)
    out = add_battlefield_tail(out, [(0.026, 0.48), (0.064, 0.34), (0.125, 0.22), (0.210, 0.13)], early_lp=1800.0, late_lp=650.0, wet=0.38)
    return normalize(fade_edges(dc_block(out), 0.3, 50.0), 0.95)


def sfx_wpn_rocket_launcher():
    """Lv3 Launcher (Shoulder-Fired RPG / AT4 Rocket): sharp igniter POP + roaring solid-fuel rocket FWOOSH."""
    n = int(0.96 * SR)
    out = zeros(n)
    # 1. Tube igniter crack + pressurized backblast pop
    mix_into(out, friedlander_blast(int(0.055 * SR), 0.0036, 1.2), 0.0, 1.05)
    mix_into(out, low_thump(int(0.24 * SR), 190.0, 46.0, 2.2, 0.078, atk=0.0008, h2=0.40), 0.0, 1.25)
    mix_into(out, supersonic_crack(int(0.12 * SR), 140, dec=0.022, hp_fc=1500.0, lp_fc=8500.0, peak_fc=2900.0, peak_db=4.5), 0.0, 1.05)
    # Hollow fiberglass/steel launch tube resonant thump
    mix_into(out, modal_ring(int(0.22 * SR), [(135, 0.55, 0.065, 0), (282, 0.42, 0.048, 0.7), (580, 0.24, 0.030, 1.5)], 0.001), 0.0, 0.45)
    # 2. Roaring turbulent solid-fuel rocket motor jet (swept broadband plume)
    pn = pink_noise(n, 141)
    wn = white_noise(n, 142)
    raw = [(pn[i] * 0.65 + wn[i] * 0.35) * env_ad(i / SR, 0.022, 0.15, 0.29) for i in range(n)]
    jet = svf_sweep(raw, "bp", lambda u, t: 340.0 + 2150.0 * math.sin(min(1.0, u * 1.35) * math.pi) * (1.0 - 0.52 * u), q=0.95)
    mix_into(out, jet, 0.004, 1.45)
    # 3. High-velocity flame crackle / sputtering propellant texture
    rng = make_rng(144)
    crackle = zeros(n)
    for i in range(int(0.70 * SR)):
        t = i / SR
        if rng.random() < 0.045:
            crackle[i] = rng.uniform(-1.0, 1.0) * env_ad(t, 0.015, 0.14, 0.24)
    crackle = biquad(crackle, "bp", 2600.0, 1.1)
    mix_into(out, crackle, 0.008, 0.72)
    # 4. Heavy backblast low sub-rumble
    bn = brown_noise(n, 143)
    rum = [bn[i] * env_ad(i / SR, 0.010, 0.14, 0.28) for i in range(n)]
    rum = biquad(rum, "lp", 240.0, 0.8)
    mix_into(out, rum, 0.0, 1.30)
    out = asym_saturate(out, 2.35, 0.18)
    out = add_battlefield_tail(out, [(0.028, 0.45), (0.072, 0.32), (0.145, 0.20), (0.240, 0.12)], early_lp=1900.0, late_lp=700.0, wet=0.35)
    return normalize(fade_edges(dc_block(out), 0.4, 70.0), 0.95)


def sfx_wpn_rocket_launcher_t2():
    """Lv4 Launcher (Heavy Twin-Stage Anti-Armor Missile/Rocket): colossal backblast + roaring twin-stage jet."""
    n = int(1.12 * SR)
    out = zeros(n)
    # 1. Colossal shoulder backblast shockwave
    mix_into(out, friedlander_blast(int(0.068 * SR), 0.0044, 1.45), 0.0, 1.25)
    mix_into(out, low_thump(int(0.36 * SR), 158.0, 32.0, 2.1, 0.125, atk=0.0008, h2=0.46), 0.0, 1.55)
    mix_into(out, supersonic_crack(int(0.15 * SR), 145, dec=0.028, hp_fc=1400.0, lp_fc=9200.0, peak_fc=3100.0, peak_db=5.5), 0.0, 1.25)
    # 2. Stage-2 booster ignition kick at 0.075s!
    mix_into(out, friedlander_blast(int(0.048 * SR), 0.0030, 1.10), 0.075, 0.95)
    mix_into(out, supersonic_crack(int(0.12 * SR), 146, dec=0.024, hp_fc=1900.0, lp_fc=9400.0, peak_fc=3700.0, peak_db=5.2), 0.075, 1.10)
    # 3. Massive roaring twin-stage thruster plume (pure turbulent rocket combustion, zero synth whistle!)
    pn = pink_noise(n, 147)
    wn = white_noise(n, 148)
    raw = [(pn[i] * 0.62 + wn[i] * 0.38) * env_ad(i / SR, 0.016, 0.22, 0.34) for i in range(n)]
    jet = svf_sweep(raw, "bp", lambda u, t: 300.0 + 2550.0 * math.sin(min(1.0, u * 1.25) * math.pi) * (1.0 - 0.48 * u), q=0.88)
    mix_into(out, jet, 0.005, 1.55)
    # High-velocity combustion crackle during stage-2 burn
    rng = make_rng(150)
    sizz = zeros(n)
    for i in range(int(0.85 * SR)):
        t = i / SR
        if rng.random() < 0.06:
            sizz[i] = rng.uniform(-1.0, 1.0) * env_ad(t, 0.025, 0.20, 0.30)
    sizz = biquad(sizz, "bp", 2900.0, 1.0)
    mix_into(out, sizz, 0.055, 0.85)
    # Deep seismic backblast rumble
    bn = brown_noise(n, 149)
    rum = biquad([bn[i] * env_ad(i / SR, 0.008, 0.18, 0.34) for i in range(n)], "lp", 230.0, 0.85)
    mix_into(out, rum, 0.0, 1.48)
    out = asym_saturate(out, 2.65, 0.20)
    out = add_battlefield_tail(out, [(0.032, 0.50), (0.082, 0.36), (0.165, 0.24), (0.280, 0.15)], early_lp=1950.0, late_lp=680.0, wet=0.40)
    return normalize(fade_edges(dc_block(out), 0.4, 85.0), 0.96)


def sfx_wpn_empty():
    """Dry firing-pin click: crisp double metallic transient."""
    n = int(0.12 * SR)
    out = zeros(n)
    c1 = modal_ring(int(0.04 * SR), [(2800, 0.55, 0.005, 0), (5200, 0.45, 0.004, 0.9), (7400, 0.3, 0.003, 1.7)])
    c2 = modal_ring(int(0.05 * SR), [(2150, 0.45, 0.007, 0.4), (4100, 0.35, 0.005, 1.2)])
    mix_into(out, c1, 0.0, 1.0)
    mix_into(out, c2, 0.022, 0.65)
    return normalize(fade_edges(dc_block(out), 0.3, 12.0), 0.72)


def sfx_wpn_switch():
    """Weapon draw & receiver clack: cloth brush + gunmetal click-clack."""
    n = int(0.24 * SR)
    out = zeros(n)
    # Cloth holster brush
    pn = pink_noise(int(0.12 * SR), 151)
    brush = [pn[i] * math.sin(math.pi * i / len(pn)) for i in range(len(pn))]
    brush = biquad(brush, "bp", 1200.0, 1.1)
    mix_into(out, brush, 0.0, 0.45)
    # Metallic receiver clack
    m1 = modal_ring(int(0.07 * SR), [(1850, 0.5, 0.011, 0), (3650, 0.45, 0.009, 0.8), (6100, 0.3, 0.006, 1.6)])
    m2 = modal_ring(int(0.09 * SR), [(1420, 0.6, 0.015, 0.3), (2950, 0.5, 0.011, 1.1), (4800, 0.35, 0.008, 2.0)])
    mix_into(out, m1, 0.045, 0.75)
    mix_into(out, m2, 0.105, 0.95)
    return normalize(fade_edges(dc_block(out), 1.0, 20.0), 0.75)


def sfx_wpn_melee_swing():
    """Tactical twin-blade air slash: crisp swept wind cut + subtle steel shimmer."""
    n = int(0.26 * SR)
    out = zeros(n)
    pn = pink_noise(n, 161)
    env = [math.sin(math.pi * (i / n) ** 0.72) ** 1.6 for i in range(n)]
    raw = [pn[i] * env[i] for i in range(n)]
    whoosh = svf_sweep(raw, "bp", lambda u, t: 480.0 + 2200.0 * math.sin(u * math.pi) ** 1.3, q=2.2)
    mix_into(out, whoosh, 0.0, 1.1)
    # Faint steel blade glint
    glint = modal_ring(int(0.15 * SR), [(3900, 0.16, 0.045, 0), (6200, 0.11, 0.032, 0.8)])
    mix_into(out, glint, 0.04, 0.4)
    return normalize(fade_edges(dc_block(out), 2.0, 25.0), 0.82)


def sfx_wpn_melee_hit():
    """Heavy blade-on-robot slash impact: steel clang + armor crunch + punch."""
    n = int(0.36 * SR)
    out = zeros(n)
    # Sub impact thud
    mix_into(out, chirp_sine(int(0.14 * SR), 240.0, 52.0, 2.8, 1.0, 0.048, 0.0005), 0.0, 1.05)
    # Metallic steel clash ring
    clang = modal_ring(n, [(680, 0.55, 0.085, 0), (1490, 0.6, 0.070, 0.7), (2630, 0.5, 0.052, 1.3), (4180, 0.38, 0.036, 2.2), (6300, 0.25, 0.022, 0.5)])
    mix_into(out, clang, 0.0, 0.85)
    # Grinding crunch noise
    wn = white_noise(int(0.16 * SR), 165)
    crunch = [wn[i] * env_exp(i / SR, 0.0005, 0.042) for i in range(len(wn))]
    crunch = biquad(crunch, "bp", 2100.0, 0.9)
    mix_into(out, crunch, 0.0, 0.9)
    out = saturate(out, 2.0)
    out = add_room(out, 0.22, 0.5)
    return normalize(fade_edges(dc_block(out), 0.5, 30.0), 0.90)


def sfx_wpn_grenade_throw():
    """Pin pull ting + brisk arm whoosh."""
    n = int(0.30 * SR)
    out = zeros(n)
    pin = modal_ring(int(0.08 * SR), [(3400, 0.5, 0.018, 0), (5850, 0.4, 0.014, 0.9)])
    mix_into(out, pin, 0.0, 0.55)
    m = int(0.22 * SR)
    pn = pink_noise(m, 171)
    raw = [pn[i] * (math.sin(math.pi * i / m) ** 1.5) for i in range(m)]
    wh = svf_sweep(raw, "bp", lambda u, t: 320.0 + 1350.0 * math.sin(u * math.pi), q=1.8)
    mix_into(out, wh, 0.05, 1.0)
    return normalize(fade_edges(dc_block(out), 1.0, 20.0), 0.78)


def sfx_wpn_grenade_roll():
    """3 decaying hollow metallic grenade bounces on concrete."""
    n = int(0.55 * SR)
    out = zeros(n)
    for off, amp, scale in [(0.0, 1.0, 1.0), (0.145, 0.62, 1.06), (0.255, 0.36, 1.12), (0.34, 0.20, 1.18)]:
        clink = modal_ring(int(0.14 * SR), [
            (920 * scale, 0.45, 0.025, 0.0),
            (1840 * scale, 0.55, 0.022, 0.6),
            (3150 * scale, 0.48, 0.017, 1.4),
            (5120 * scale, 0.30, 0.011, 2.2),
        ])
        thud = chirp_sine(int(0.05 * SR), 190.0 * scale, 75.0, 2.5, 0.45, 0.015, 0.0004)
        mix_into(out, clink, off, amp * 0.85)
        mix_into(out, thud, off, amp * 0.55)
    out = add_room(out, 0.20, 0.45)
    return normalize(fade_edges(dc_block(out), 0.5, 35.0), 0.78)


# ---------------------------------------------------------------------------
# CATEGORY 2: ENEMY, VEHICLE & AERIAL WEAPONS
# ---------------------------------------------------------------------------

def sfx_enemy_robot_shot():
    """Class B Combat Robot pulse-carbine: sharp tactical ballistic-plasma crack + tight magnetic snap."""
    n = int(0.30 * SR)
    out = zeros(n)
    # Punchy ballistic-electromagnetic impulse (NOT retro laser pew)
    mix_into(out, friedlander_blast(int(0.025 * SR), 0.0016, 0.95), 0.0, 0.95)
    mix_into(out, supersonic_crack(int(0.095 * SR), 201, dec=0.016, hp_fc=1800.0, lp_fc=9200.0, peak_fc=3600.0, peak_db=4.5), 0.0, 1.15)
    mix_into(out, gun_combustion(int(0.16 * SR), 202, 0.00025, 0.036, lp_fc=2600.0, hp_fc=140.0, peak_fc=1050.0, peak_db=4.5, white_mix=0.30), 0.0, 1.05)
    mix_into(out, low_thump(int(0.10 * SR), 240.0, 82.0, 3.6, 0.024, h2=0.32), 0.0, 0.90)
    # Crisp robotic electromagnetic coil discharge signature (short, gritty, militarized)
    coil_n = int(0.11 * SR)
    coil = zeros(coil_n)
    ph = mph = 0.0
    for i in range(coil_n):
        t = i / SR
        f = 280.0 + 1150.0 * math.exp(-t * 42.0)
        mph += TAU * (f * 1.53) / SR
        ph += TAU * f / SR
        coil[i] = math.sin(ph + 1.5 * math.sin(mph) * math.exp(-t * 35.0)) * env_exp(t, 0.0004, 0.026)
    mix_into(out, coil, 0.0, 0.58)
    mix_into(out, mech_click(int(0.045 * SR), [(2600, 0.40, 0.009, 0), (4800, 0.30, 0.006, 0.9)], 203, 0.22), 0.014, 0.30)
    out = asym_saturate(out, 2.35, 0.16)
    out = add_battlefield_tail(out, [(0.016, 0.36), (0.038, 0.22), (0.072, 0.12)], early_lp=2300.0, late_lp=950.0, wet=0.25)
    return normalize(fade_edges(dc_block(out), 0.15, 24.0), 0.88)


def sfx_enemy_robot_shot_heavy():
    """Class A Heavy Assault Robot twin-bore plasma autocannon: deep menacing thump + heavy coil bark."""
    n = int(0.38 * SR)
    out = zeros(n)
    mix_into(out, friedlander_blast(int(0.038 * SR), 0.0024, 1.2), 0.0, 1.10)
    mix_into(out, supersonic_crack(int(0.12 * SR), 204, dec=0.021, hp_fc=1450.0, lp_fc=8800.0, peak_fc=2750.0, peak_db=5.0), 0.0, 1.25)
    mix_into(out, gun_combustion(int(0.22 * SR), 205, 0.0003, 0.056, lp_fc=2250.0, hp_fc=75.0, peak_fc=620.0, peak_db=6.0, white_mix=0.26), 0.0, 1.32)
    mix_into(out, low_thump(int(0.16 * SR), 178.0, 48.0, 2.9, 0.048, h2=0.40), 0.0, 1.30)
    # Deeper heavy industrial rail-coil snap
    coil_n = int(0.15 * SR)
    coil = zeros(coil_n)
    ph = mph = 0.0
    for i in range(coil_n):
        t = i / SR
        f = 165.0 + 780.0 * math.exp(-t * 32.0)
        mph += TAU * (f * 1.71) / SR
        ph += TAU * f / SR
        coil[i] = math.sin(ph + 1.9 * math.sin(mph) * math.exp(-t * 28.0)) * env_exp(t, 0.0005, 0.038)
    mix_into(out, coil, 0.0, 0.65)
    # Heavy mechanical actuator recoil slam
    mix_into(out, mech_click(int(0.065 * SR), [(1350, 0.50, 0.013, 0), (2850, 0.40, 0.009, 0.7), (720, 0.35, 0.016, 1.4)], 206, 0.30), 0.018, 0.42)
    out = asym_saturate(out, 2.65, 0.19)
    out = add_battlefield_tail(out, [(0.020, 0.44), (0.048, 0.30), (0.092, 0.18)], early_lp=2000.0, late_lp=800.0, wet=0.32)
    return normalize(fade_edges(dc_block(out), 0.15, 30.0), 0.92)


def sfx_enemy_turret_shot():
    """Automated 7.62mm sentry / locomotive / armored car MG: sharp mechanical solenoid clack + crisp bark."""
    n = int(0.28 * SR)
    out = zeros(n)
    mix_into(out, friedlander_blast(int(0.024 * SR), 0.0017, 1.0), 0.0, 1.0)
    mix_into(out, supersonic_crack(int(0.085 * SR), 211, dec=0.015, hp_fc=1750.0, lp_fc=9200.0, peak_fc=3400.0, peak_db=5.0), 0.0, 1.25)
    mix_into(out, gun_combustion(int(0.15 * SR), 212, 0.0002, 0.034, lp_fc=2650.0, hp_fc=115.0, peak_fc=1100.0, peak_db=5.0, white_mix=0.28), 0.0, 1.15)
    mix_into(out, low_thump(int(0.10 * SR), 220.0, 68.0, 3.4, 0.026, h2=0.35), 0.0, 1.05)
    # Unmistakable automated turret solenoid + steel feed-pawl clack
    sol = mech_click(int(0.055 * SR), [(1880, 0.55, 0.010, 0), (3780, 0.45, 0.007, 1.1), (980, 0.35, 0.014, 0.4)], 213, 0.32)
    mix_into(out, sol, 0.010, 0.48)
    out = asym_saturate(out, 2.55, 0.17)
    out = add_battlefield_tail(out, [(0.015, 0.38), (0.036, 0.24), (0.068, 0.14)], early_lp=2200.0, late_lp=900.0, wet=0.26)
    return normalize(fade_edges(dc_block(out), 0.15, 22.0), 0.90)


def sfx_enemy_loco_grenade():
    """Stage 5 Hostile Locomotive rail-mounted 60mm siege grenade cannon: iron-chute pneumatic THUNK-BOOM."""
    n = int(0.60 * SR)
    out = zeros(n)
    mix_into(out, friedlander_blast(int(0.055 * SR), 0.0044, 1.30), 0.0, 1.18)
    mix_into(out, low_thump(int(0.32 * SR), 136.0, 38.0, 2.0, 0.110, atk=0.0012, h2=0.46), 0.0, 1.48)
    # Tightly-damped cast-iron launcher tube resonance (heavy steel THUNK, not gong-like)
    iron = modal_ring(int(0.24 * SR), [
        (132, 0.52, 0.055, 0.0),
        (285, 0.42, 0.040, 0.5),
        (610, 0.28, 0.025, 1.3),
        (1290, 0.18, 0.014, 2.0),
    ], atk=0.0010)
    mix_into(out, iron, 0.0, 0.52)
    # Pressurized pneumatic-propellant blast + crisp mouth pop
    mix_into(out, gun_combustion(int(0.38 * SR), 216, 0.0015, 0.120, lp_fc=2000.0, hp_fc=50.0, peak_fc=420.0, peak_db=6.5, white_mix=0.22), 0.001, 1.40)
    mix_into(out, supersonic_crack(int(0.085 * SR), 218, dec=0.018, hp_fc=1200.0, lp_fc=6800.0, peak_fc=2100.0, peak_db=3.8), 0.0, 0.78)
    # Heavy steel breech-block clank
    mix_into(out, mech_click(int(0.075 * SR), [(640, 0.55, 0.011, 0), (1480, 0.42, 0.008, 0.8), (2950, 0.26, 0.005, 1.7)], 217, 0.36), 0.020, 0.46)
    out = asym_saturate(out, 2.50, 0.18)
    out = add_battlefield_tail(out, [(0.028, 0.48), (0.068, 0.34), (0.135, 0.22), (0.225, 0.13)], early_lp=1700.0, late_lp=620.0, wet=0.38)
    return normalize(fade_edges(dc_block(out), 0.3, 52.0), 0.94)


def sfx_enemy_tank_mg():
    """Heavy .50-cal (12.7mm) coaxial tank MG: deep chest-thumping ballistic bark + heavy steel receiver slam."""
    n = int(0.34 * SR)
    out = zeros(n)
    mix_into(out, friedlander_blast(int(0.038 * SR), 0.0024, 1.25), 0.0, 1.15)
    mix_into(out, low_thump(int(0.18 * SR), 175.0, 44.0, 2.8, 0.052, h2=0.42), 0.0, 1.40)
    mix_into(out, gun_combustion(int(0.22 * SR), 221, 0.00025, 0.062, lp_fc=2400.0, hp_fc=65.0, peak_fc=620.0, peak_db=6.5, white_mix=0.22), 0.0, 1.38)
    mix_into(out, supersonic_crack(int(0.10 * SR), 222, dec=0.018, hp_fc=1600.0, lp_fc=9000.0, peak_fc=3000.0, peak_db=4.8), 0.0, 1.10)
    # Heavy Browning-style steel bolt & feed tray clack
    bolt = mech_click(int(0.075 * SR), [(1150, 0.58, 0.014, 0), (2420, 0.46, 0.010, 0.7), (4300, 0.30, 0.007, 1.5)], 223, 0.34)
    mix_into(out, bolt, 0.016, 0.45)
    out = asym_saturate(out, 2.85, 0.20)
    out = add_battlefield_tail(out, [(0.020, 0.46), (0.048, 0.32), (0.092, 0.20), (0.155, 0.11)], early_lp=1950.0, late_lp=760.0, wet=0.34)
    return normalize(fade_edges(dc_block(out), 0.15, 28.0), 0.93)


def sfx_enemy_tank_cannon():
    """120mm main battle tank cannon: colossal shock-front crack, seismic pressure boom, breech ring, city echo."""
    n = int(1.38 * SR)
    out = zeros(n)
    # 1. Blinding supersonic 120mm muzzle-brake shockwave
    mix_into(out, friedlander_blast(int(0.095 * SR), 0.0055, 1.60), 0.0, 1.35)
    mix_into(out, supersonic_crack(int(0.22 * SR), 230, dec=0.042, hp_fc=1100.0, lp_fc=8800.0, peak_fc=2400.0, peak_db=6.0), 0.0, 1.35)
    # 2. Earth-shaking sub-pressure chest slam
    mix_into(out, low_thump(int(0.68 * SR), 135.0, 24.0, 2.3, 0.22, atk=0.0006, h2=0.48), 0.0, 1.65)
    # 3. Swept dense propellant fireball thunder
    pn = pink_noise(n, 231)
    bn = brown_noise(n, 232)
    raw = [(pn[i] * 0.72 + bn[i] * 0.48) * env_exp(i / SR, 0.0006, 0.28) for i in range(n)]
    blast = svf_sweep(raw, "lp", lambda u, t: 210.0 + 3800.0 * math.exp(-t * 6.8), q=0.85)
    mix_into(out, blast, 0.0, 1.50)
    # 4. Heavy forged-steel barrel & sliding-wedge breech recoil ring
    ring = modal_ring(int(0.55 * SR), [
        (365, 0.42, 0.16, 0.0),
        (790, 0.35, 0.12, 0.7),
        (1480, 0.24, 0.085, 1.5),
        (2620, 0.15, 0.045, 2.2),
    ], atk=0.001)
    mix_into(out, ring, 0.008, 0.38)
    # Breech recoil hydraulic thud at 0.095s
    mix_into(out, mech_click(int(0.14 * SR), [(480, 0.50, 0.032, 0), (1180, 0.38, 0.022, 0.8), (2450, 0.24, 0.014, 1.5)], 233, 0.30), 0.095, 0.34)
    out = asym_saturate(out, 2.95, 0.22)
    # 5. Rolling multi-block open-air battlefield thunder tail
    out = add_battlefield_tail(out, [
        (0.032, 0.56), (0.078, 0.44), (0.145, 0.34),
        (0.238, 0.26), (0.365, 0.19), (0.525, 0.13), (0.710, 0.08),
    ], early_lp=2100.0, late_lp=620.0, wet=0.48)
    return normalize(fade_edges(dc_block(out), 0.22, 110.0), 0.97)


def sfx_enemy_tank_mortar():
    """120mm heavy siege mortar launch: unmistakable cavernous steel-tube THOOOOM + base-charge blast + departure rip."""
    n = int(0.86 * SR)
    out = zeros(n)
    # 1. Massive hollow mortar tube cavity shock
    mix_into(out, friedlander_blast(int(0.075 * SR), 0.0056, 1.40), 0.0, 1.25)
    mix_into(out, low_thump(int(0.42 * SR), 130.0, 34.0, 2.0, 0.145, atk=0.0014, h2=0.48), 0.0, 1.55)
    # Damped resonant mortar steel barrel harmonics (iconic heavy mortar THOOOM!)
    tube = modal_ring(int(0.36 * SR), [
        (118, 0.60, 0.082, 0.0),
        (246, 0.46, 0.058, 0.6),
        (512, 0.28, 0.036, 1.4),
        (1040, 0.15, 0.020, 2.2),
    ], atk=0.0015)
    mix_into(out, tube, 0.0, 0.58)
    # Baseplate steel slam
    mix_into(out, mech_click(int(0.065 * SR), [(520, 0.45, 0.012, 0), (1320, 0.35, 0.008, 0.9)], 243, 0.28), 0.003, 0.38)
    # 2. Violent pressurized base-charge blast puff exiting tube mouth
    mix_into(out, gun_combustion(int(0.46 * SR), 241, 0.0020, 0.155, lp_fc=1850.0, hp_fc=42.0, peak_fc=340.0, peak_db=6.8, white_mix=0.20), 0.002, 1.45)
    # 3. Departing fin-stabilized shell air-tear
    pn2 = pink_noise(int(0.50 * SR), 242)
    raw = [pn2[i] * env_ad(i / SR, 0.030, 0.08, 0.21) for i in range(len(pn2))]
    dep = svf_sweep(raw, "bp", lambda u, t: 540.0 + 920.0 * (1.0 - 0.45 * u), q=2.2)
    mix_into(out, dep, 0.042, 0.54)
    out = asym_saturate(out, 2.45, 0.18)
    out = add_battlefield_tail(out, [(0.030, 0.50), (0.076, 0.38), (0.152, 0.26), (0.260, 0.16), (0.390, 0.09)], early_lp=1650.0, late_lp=580.0, wet=0.42)
    return normalize(fade_edges(dc_block(out), 0.4, 72.0), 0.95)


def sfx_enemy_mortar_incoming():
    """Incoming artillery/mortar shell: chilling cinematic fin-whistle Doppler descent + tearing airflow."""
    n = int(1.38 * SR)
    out = zeros(n)
    pn = pink_noise(n, 251)
    wn = white_noise(n, 252)
    # 1. Breathy rushing turbulent aerodynamic whistle (warm, urgent, zero harsh screech!)
    air_raw = [(pn[i] * 0.72 + wn[i] * 0.28) * (0.16 + 0.84 * ((i / n) ** 1.45)) for i in range(n)]
    whistle_air = svf_sweep(air_raw, "bp", lambda u, t: 1280.0 * ((1.0 - 0.72 * (u ** 1.15)) + 0.010 * math.sin(t * 24.0)), q=3.8)
    rush_air = svf_sweep(air_raw, "bp", lambda u, t: 1650.0 - 1150.0 * u, q=1.15)
    mix_into(out, whistle_air, 0.0, 1.30)
    mix_into(out, rush_air, 0.0, 0.78)
    # 2. Restrained stabilizing-fin Doppler overtone blended softly into the airflow
    ph = 0.0
    tone = zeros(n)
    for i in range(n):
        t = i / SR
        u = i / n
        f = 1140.0 * ((1.0 - 0.72 * (u ** 1.20)) + 0.007 * math.sin(t * 26.0))
        ph += TAU * f / SR
        env = (0.10 + 0.90 * (u ** 1.45)) * math.sin(math.pi * min(1.0, u * 1.04)) ** 0.35
        tone[i] = (math.sin(ph) * 0.80 + math.sin(ph * 1.995) * 0.14) * env
    mix_into(out, tone, 0.0, 0.24)
    out = biquad(out, "lp", 3600.0, 0.707)
    out = asym_saturate(out, 1.45, 0.08)
    return normalize(fade_edges(dc_block(out), 28.0, 22.0), 0.84)


def sfx_enemy_gunship_mg():
    """Combat Gunship 20mm rotary Vulcan burst: ferocious 4-round snarling BRRRT rip + mechanical feeder."""
    n = int(0.24 * SR)
    out = zeros(n)
    # 4 razor-tight 33ms-spaced 20mm rotary pulses fused into an unmistakable gunship BRRRT
    for k, (off, sc, sd) in enumerate([(0.0, 1.0, 261), (0.033, 1.04, 263), (0.066, 0.97, 265), (0.099, 1.02, 267)]):
        m = int(0.085 * SR)
        mix_into(out, friedlander_blast(int(0.018 * SR), 0.0016, 0.95), off, 0.95)
        mix_into(out, supersonic_crack(int(0.055 * SR), sd, dec=0.012, hp_fc=1700.0, lp_fc=9200.0, peak_fc=3200.0 * sc, peak_db=5.0), off, 1.15)
        mix_into(out, gun_combustion(m, sd + 1, 0.0002, 0.024, lp_fc=2450.0, hp_fc=85.0, peak_fc=880.0 * sc, peak_db=5.5, white_mix=0.26), off, 1.22)
        mix_into(out, low_thump(int(0.06 * SR), 195.0 * sc, 56.0, 3.2, 0.020, h2=0.38), off, 1.08)
    # Gritty mechanical vulcan barrel-cluster & drive chatter (stops cleanly with burst!)
    mix_into(out, rotary_mech_buzz(int(0.18 * SR), 269, rate_hz=88.0, decay_at=0.105), 0.0, 0.44)
    out = asym_saturate(out, 2.75, 0.19)
    out = add_battlefield_tail(out, [(0.018, 0.36), (0.045, 0.22), (0.085, 0.12)], early_lp=2100.0, late_lp=850.0, wet=0.28)
    return normalize(fade_edges(dc_block(out), 0.15, 22.0), 0.91)


def sfx_enemy_gunship_cannon():
    """Combat Gunship 30mm airborne chain-gun autocannon: heavy CHUG-BOOM + airframe resonance + sky echo."""
    n = int(0.72 * SR)
    out = zeros(n)
    mix_into(out, friedlander_blast(int(0.062 * SR), 0.0038, 1.35), 0.0, 1.20)
    mix_into(out, low_thump(int(0.38 * SR), 162.0, 36.0, 2.2, 0.125, atk=0.0006, h2=0.45), 0.0, 1.50)
    mix_into(out, gun_combustion(int(0.46 * SR), 271, 0.0004, 0.145, lp_fc=2400.0, hp_fc=48.0, peak_fc=480.0, peak_db=6.5, white_mix=0.22), 0.0, 1.45)
    mix_into(out, supersonic_crack(int(0.15 * SR), 272, dec=0.028, hp_fc=1300.0, lp_fc=8800.0, peak_fc=2600.0, peak_db=5.0), 0.0, 1.20)
    # Chain-gun steel breech recoil & aluminum fuselage echo
    breech = mech_click(int(0.20 * SR), [(580, 0.48, 0.052, 0), (1320, 0.40, 0.036, 0.8), (2750, 0.25, 0.022, 1.6)], 273, 0.30)
    mix_into(out, breech, 0.014, 0.42)
    out = asym_saturate(out, 2.75, 0.20)
    out = add_battlefield_tail(out, [(0.028, 0.50), (0.068, 0.36), (0.135, 0.24), (0.230, 0.15), (0.350, 0.08)], early_lp=1950.0, late_lp=680.0, wet=0.40)
    return normalize(fade_edges(dc_block(out), 0.20, 62.0), 0.95)


def sfx_enemy_missile_launch():
    """Homing missile launch: rail-detent release clack + solid-fuel igniter crack + screaming rocket plume."""
    n = int(0.84 * SR)
    out = zeros(n)
    # 1. Pylon release detent clack + violent booster ignition crack
    mix_into(out, mech_click(int(0.05 * SR), [(1850, 0.55, 0.010, 0), (3800, 0.45, 0.007, 0.8)], 280, 0.25), 0.0, 0.45)
    mix_into(out, friedlander_blast(int(0.042 * SR), 0.0024, 1.15), 0.006, 1.05)
    mix_into(out, supersonic_crack(int(0.11 * SR), 281, dec=0.022, hp_fc=1900.0, lp_fc=9500.0, peak_fc=3600.0, peak_db=5.0), 0.006, 1.15)
    mix_into(out, low_thump(int(0.20 * SR), 210.0, 58.0, 2.3, 0.065, h2=0.35), 0.006, 1.00)
    # 2. Fierce high-pressure solid-fuel jet exhaust FSHHHWWOOOSH
    wn = white_noise(n, 282)
    pn = pink_noise(n, 283)
    raw = [(wn[i] * 0.48 + pn[i] * 0.52) * env_ad(i / SR, 0.018, 0.14, 0.26) for i in range(n)]
    plume = svf_sweep(raw, "bp", lambda u, t: 920.0 + 2850.0 * math.exp(-u * 2.4), q=1.25)
    mix_into(out, plume, 0.008, 1.45)
    # 3. High-velocity propellant roar body + Doppler departure tone
    bn = brown_noise(n, 284)
    mix_into(out, biquad([bn[i] * env_ad(i / SR, 0.015, 0.12, 0.24) for i in range(n)], "lp", 320.0, 0.8), 0.008, 1.05)
    mix_into(out, chirp_sine(int(0.42 * SR), 860.0, 220.0, 1.8, 0.36, 0.16, 0.012), 0.012, 0.48)
    out = asym_saturate(out, 2.25, 0.16)
    out = add_battlefield_tail(out, [(0.024, 0.38), (0.062, 0.24), (0.128, 0.14)], early_lp=2200.0, late_lp=850.0, wet=0.28)
    return normalize(fade_edges(dc_block(out), 0.35, 58.0), 0.92)


def sfx_enemy_aircraft_mg():
    """Stage 10 player wing-mounted twin/quad heavy autocannons: punchy staggered aerial barrage."""
    n = int(0.22 * SR)
    out = zeros(n)
    # Staggered left/right wing guns (10ms micro-offset) for thick twin-autocannon feel
    for off, sc, sd in [(0.0, 1.0, 291), (0.010, 1.07, 293)]:
        m = int(0.14 * SR)
        mix_into(out, friedlander_blast(int(0.024 * SR), 0.0018, 1.0), off, 0.95)
        mix_into(out, low_thump(int(0.10 * SR), 210.0 * sc, 56.0, 3.0, 0.032, h2=0.38), off, 1.15)
        mix_into(out, gun_combustion(m, sd, 0.0002, 0.036, lp_fc=2750.0, hp_fc=88.0, peak_fc=940.0 * sc, peak_db=5.5, white_mix=0.28), off, 1.15)
        mix_into(out, supersonic_crack(int(0.08 * SR), sd + 1, dec=0.015, hp_fc=1750.0, lp_fc=9200.0, peak_fc=3400.0 * sc, peak_db=4.8), off, 1.05)
        mix_into(out, mech_click(int(0.04 * SR), [(2100 * sc, 0.42, 0.008, 0), (3900, 0.32, 0.006, 0.9)], sd + 2, 0.24), off + 0.012, 0.32)
    out = asym_saturate(out, 2.55, 0.18)
    out = add_battlefield_tail(out, [(0.016, 0.32), (0.038, 0.18)], early_lp=2200.0, late_lp=900.0, wet=0.22)
    return normalize(fade_edges(dc_block(out), 0.15, 20.0), 0.91)


def sfx_enemy_fighter_shot():
    """Stage 10 enemy interceptor fighter twin nose-cannon: sharp crisp aerial double-snap burst."""
    n = int(0.24 * SR)
    out = zeros(n)
    # Tight 2-round enemy aerial autocannon zip-snap (distinct from player lower twin guns!)
    for off, sc, sd in [(0.0, 1.0, 296), (0.036, 1.06, 298)]:
        m = int(0.11 * SR)
        mix_into(out, friedlander_blast(int(0.020 * SR), 0.0014, 0.9), off, 0.90)
        mix_into(out, supersonic_crack(int(0.065 * SR), sd, dec=0.014, hp_fc=2100.0, lp_fc=9500.0, peak_fc=4100.0 * sc, peak_db=5.0), off, 1.15)
        mix_into(out, gun_combustion(m, sd + 1, 0.0002, 0.028, lp_fc=3100.0, hp_fc=165.0, peak_fc=1420.0 * sc, peak_db=4.8, white_mix=0.32), off, 1.05)
        mix_into(out, low_thump(int(0.075 * SR), 270.0 * sc, 92.0, 3.5, 0.022, h2=0.30), off, 0.88)
        # Subtle high-velocity energy tracer zip
        mix_into(out, chirp_sine(int(0.07 * SR), 1350.0 * sc, 360.0, 2.8, 0.35, 0.022, 0.0004), off, 0.45)
    out = asym_saturate(out, 2.30, 0.15)
    return normalize(fade_edges(dc_block(out), 0.15, 20.0), 0.87)


def sfx_enemy_bomber_cannon():
    """Stage 10 Heavy Bomber Boss broadside & naval/AA flak deck cannon: booming heavy flak punch."""
    n = int(0.64 * SR)
    out = zeros(n)
    mix_into(out, friedlander_blast(int(0.058 * SR), 0.0038, 1.35), 0.0, 1.20)
    mix_into(out, low_thump(int(0.36 * SR), 150.0, 34.0, 2.2, 0.125, atk=0.0006, h2=0.45), 0.0, 1.50)
    mix_into(out, gun_combustion(int(0.42 * SR), 299, 0.0003, 0.132, lp_fc=2250.0, hp_fc=50.0, peak_fc=440.0, peak_db=6.5, white_mix=0.22), 0.0, 1.45)
    mix_into(out, supersonic_crack(int(0.14 * SR), 300, dec=0.026, hp_fc=1350.0, lp_fc=8600.0, peak_fc=2550.0, peak_db=5.0), 0.0, 1.18)
    # Heavy armored deck turret / flying-fortress breech ring
    turret = modal_ring(int(0.24 * SR), [(390, 0.42, 0.068, 0), (880, 0.35, 0.048, 0.7), (1860, 0.24, 0.028, 1.5)], atk=0.001)
    mix_into(out, turret, 0.010, 0.40)
    out = asym_saturate(out, 2.75, 0.20)
    out = add_battlefield_tail(out, [(0.026, 0.48), (0.065, 0.34), (0.130, 0.22), (0.220, 0.13)], early_lp=1900.0, late_lp=660.0, wet=0.38)
    return normalize(fade_edges(dc_block(out), 0.20, 56.0), 0.94)


def sfx_enemy_robot_bite():
    """Class-C robot hydraulic claw snap & servo lunge."""
    n = int(0.28 * SR)
    out = zeros(n)
    # Pneumatic actuator lunge hiss
    pn = pink_noise(int(0.14 * SR), 295)
    hiss = svf_sweep([pn[i] * env_exp(i / SR, 0.004, 0.05) for i in range(len(pn))], "bp", lambda u, t: 1200 + 2200 * u, q=2.0)
    mix_into(out, hiss, 0.0, 0.65)
    # Metallic scissor-jaw crunch
    snap = modal_ring(int(0.16 * SR), [(480, 0.6, 0.026, 0), (1120, 0.65, 0.022, 0.5), (2540, 0.5, 0.016, 1.2), (4300, 0.35, 0.010, 2.1)])
    mix_into(out, snap, 0.035, 1.0)
    mix_into(out, chirp_sine(int(0.09 * SR), 260.0, 62.0, 3.0, 0.85, 0.028, 0.0005), 0.035, 0.9)
    out = saturate(out, 2.1)
    return normalize(fade_edges(dc_block(out), 0.6, 20.0), 0.86)


# ---------------------------------------------------------------------------
# CATEGORY 3: BOSS SPECIAL ATTACKS (Warden & Mahapatih)
# ---------------------------------------------------------------------------

def sfx_boss_warden_rail():
    """Nusantara Warden hyper-velocity railgun lance: Mach-7 sonic boom crack + electromagnetic slam + rail ring."""
    n = int(0.95 * SR)
    out = zeros(n)
    # 1. Blinding Mach-7 sonic-boom shockwave & capacitor breakdown crack
    mix_into(out, friedlander_blast(int(0.065 * SR), 0.0028, 1.45), 0.0, 1.30)
    mix_into(out, supersonic_crack(int(0.20 * SR), 301, dec=0.036, hp_fc=1650.0, lp_fc=9600.0, peak_fc=3800.0, peak_db=6.0), 0.0, 1.40)
    mix_into(out, low_thump(int(0.45 * SR), 185.0, 32.0, 2.6, 0.16, atk=0.0004, h2=0.42), 0.0, 1.45)
    # 2. Electromagnetic plasma-sheath whip
    em_n = int(0.45 * SR)
    em = zeros(em_n)
    ph = mph = 0.0
    for i in range(em_n):
        t = i / SR
        f = 88.0 + 2600.0 * math.exp(-t * 18.0)
        mph += TAU * (f * 2.13) / SR
        ph += TAU * f / SR
        em[i] = math.sin(ph + 2.3 * math.sin(mph) * math.exp(-t * 12.0)) * env_exp(t, 0.0005, 0.13)
    mix_into(out, em, 0.0, 0.88)
    # 3. Singing tungsten electromagnetic rail resonance
    ring = modal_ring(n, [(310, 0.45, 0.25, 0), (860, 0.42, 0.19, 0.8), (1890, 0.30, 0.13, 1.6), (3420, 0.18, 0.075, 2.4)], atk=0.0008)
    mix_into(out, ring, 0.0, 0.50)
    out = asym_saturate(out, 2.75, 0.20)
    out = add_battlefield_tail(out, [(0.028, 0.50), (0.070, 0.36), (0.140, 0.24), (0.245, 0.15), (0.380, 0.08)], early_lp=2300.0, late_lp=780.0, wet=0.40)
    return normalize(fade_edges(dc_block(out), 0.18, 72.0), 0.96)


def sfx_boss_warden_stomp():
    """Giant 6-legged hydraulic shockwave stomp."""
    n = int(0.85 * SR)
    out = zeros(n)
    # Massive seismic sub-slam
    mix_into(out, chirp_sine(int(0.55 * SR), 135.0, 26.0, 2.5, 1.4, 0.20, 0.001), 0.0, 1.4)
    # Heavy metallic foot crash
    metal = modal_ring(int(0.35 * SR), [(190, 0.6, 0.11, 0), (430, 0.5, 0.08, 0.5), (970, 0.35, 0.05, 1.2), (1850, 0.22, 0.03, 2.0)])
    mix_into(out, metal, 0.0, 0.7)
    # Concrete crumble & shock dust
    pn = pink_noise(n, 311)
    crumble = biquad([pn[i] * env_exp(i / SR, 0.003, 0.22) for i in range(n)], "lp", 1100.0, 0.7)
    mix_into(out, crumble, 0.004, 1.1)
    out = saturate(out, 2.4)
    out = add_room(out, 0.32, 0.7)
    return normalize(fade_edges(dc_block(out), 0.6, 65.0), 0.95)


def sfx_boss_warden_burst():
    """Warden crystalline plasma-shard cannon pulse: punchy ballistic snap + resonant energy core."""
    n = int(0.36 * SR)
    out = zeros(n)
    mix_into(out, friedlander_blast(int(0.028 * SR), 0.0018, 1.0), 0.0, 1.0)
    mix_into(out, supersonic_crack(int(0.10 * SR), 315, dec=0.018, hp_fc=1800.0, lp_fc=9200.0, peak_fc=3500.0, peak_db=4.8), 0.0, 1.15)
    mix_into(out, low_thump(int(0.14 * SR), 220.0, 64.0, 3.0, 0.036, h2=0.35), 0.0, 1.05)
    ph = 0.0
    core = zeros(int(0.24 * SR))
    for i in range(len(core)):
        t = i / SR
        f = 420.0 + 1250.0 * math.exp(-t * 22.0)
        ph += TAU * f / SR
        core[i] = (math.sin(ph) * 0.65 + math.sin(ph * 2.52) * 0.35) * env_exp(t, 0.0006, 0.055)
    mix_into(out, core, 0.0, 0.75)
    crystal = modal_ring(n, [(1580, 0.42, 0.085, 0), (2840, 0.36, 0.062, 0.7), (4350, 0.24, 0.040, 1.4)], atk=0.0006)
    mix_into(out, crystal, 0.0, 0.50)
    out = asym_saturate(out, 2.25, 0.16)
    out = add_battlefield_tail(out, [(0.018, 0.36), (0.044, 0.22), (0.085, 0.12)], early_lp=2400.0, late_lp=950.0, wet=0.28)
    return normalize(fade_edges(dc_block(out), 0.18, 28.0), 0.90)


def sfx_boss_warden_sector():
    """Warden wide thermal-plasma energy sector discharge: pressurized plasma cannon blast + furnace roar."""
    n = int(1.05 * SR)
    out = zeros(n)
    mix_into(out, friedlander_blast(int(0.075 * SR), 0.0046, 1.40), 0.0, 1.25)
    mix_into(out, low_thump(int(0.55 * SR), 195.0, 34.0, 2.0, 0.24, atk=0.001, h2=0.45), 0.0, 1.45)
    pn = pink_noise(n, 321)
    raw = [pn[i] * env_ad(i / SR, 0.010, 0.16, 0.30) for i in range(n)]
    wave_roar = svf_sweep(raw, "bp", lambda u, t: 210.0 + 2100.0 * math.exp(-u * 2.8), q=1.05)
    mix_into(out, wave_roar, 0.0, 1.45)
    wn = white_noise(n, 322)
    sizz = biquad([wn[i] * env_exp(i / SR, 0.003, 0.24) * (0.45 + 0.55 * math.sin(i * 0.042)) for i in range(n)], "hp", 2800.0, 0.85)
    mix_into(out, sizz, 0.006, 0.68)
    out = asym_saturate(out, 2.65, 0.19)
    out = add_battlefield_tail(out, [(0.028, 0.48), (0.072, 0.34), (0.148, 0.22), (0.260, 0.14)], early_lp=2100.0, late_lp=720.0, wet=0.38)
    return normalize(fade_edges(dc_block(out), 0.35, 75.0), 0.96)


def sfx_boss_warden_whirlwind():
    """Warden spinning turbine-blade vortex (SEAMLESS LOOP)."""
    loop_sec = 2.0
    xfade_sec = 0.25
    n = int((loop_sec + xfade_sec) * SR)
    pn = pink_noise(n, 331)
    wn = white_noise(n, 332)
    out = zeros(n)
    # 7 Hz blade-vortex chopping modulation
    blade_hz = 7.0
    ph1 = ph2 = 0.0
    for i in range(n):
        t = i / SR
        chop = 0.45 + 0.55 * (0.5 + 0.5 * math.sin(TAU * blade_hz * t)) ** 1.4
        ph1 += TAU * 168.0 / SR
        ph2 += TAU * 336.0 / SR
        drone = (math.sin(ph1) * 0.5 + math.sin(ph2) * 0.28) * chop
        out[i] = drone * 0.55 + (pn[i] * 0.7 + wn[i] * 0.3) * chop * 0.9
    out = biquad(out, "bp", 560.0, 0.75)
    out = saturate(out, 1.9)
    out = make_seamless_loop(out, int(loop_sec * SR))
    return normalize(out, 0.84)


def sfx_boss_warden_weakpoint():
    """Hitting exposed Warden capacitor/coupling: electric-metallic shatter ping."""
    n = int(0.38 * SR)
    out = zeros(n)
    ping = modal_ring(n, [(940, 0.55, 0.11, 0), (1890, 0.65, 0.09, 0.4), (3420, 0.55, 0.07, 1.1), (5750, 0.35, 0.045, 2.0)])
    mix_into(out, ping, 0.0, 0.95)
    wn = white_noise(int(0.18 * SR), 341)
    arc = biquad([wn[i] * env_exp(i / SR, 0.0005, 0.05) * (1.0 if (i // 180) % 2 == 0 else 0.25) for i in range(len(wn))], "hp", 2800.0, 0.9)
    mix_into(out, arc, 0.0, 0.65)
    out = saturate(out, 1.7)
    return normalize(fade_edges(dc_block(out), 0.4, 25.0), 0.88)


def sfx_boss_mahapatih_blade():
    """Mahapatih colossal twin-energy-blade cleaving slash."""
    n = int(0.46 * SR)
    out = zeros(n)
    pn = pink_noise(n, 351)
    env = [math.sin(math.pi * (i / n) ** 0.68) ** 1.3 for i in range(n)]
    raw = [pn[i] * env[i] for i in range(n)]
    cleave = svf_sweep(raw, "bp", lambda u, t: 220.0 + 1850.0 * (math.sin(u * math.pi) ** 1.1), q=1.8)
    mix_into(out, cleave, 0.0, 1.2)
    # Heavy resonant plasma-steel singing hum
    ph = 0.0
    for i in range(n):
        t = i / SR
        u = i / n
        f = 180.0 + 460.0 * math.sin(u * math.pi)
        ph += TAU * f / SR
        out[i] += (math.sin(ph) * 0.6 + math.sin(ph * 2.98) * 0.25) * env[i] * 0.55
    out = saturate(out, 2.1)
    out = add_room(out, 0.26, 0.55)
    return normalize(fade_edges(dc_block(out), 1.5, 35.0), 0.92)


def sfx_boss_mahapatih_wave():
    """Mahapatih ground shock-wave blade launch: tearing air-wall compression boom + blade ring."""
    n = int(0.72 * SR)
    out = zeros(n)
    mix_into(out, friedlander_blast(int(0.055 * SR), 0.0036, 1.25), 0.0, 1.15)
    mix_into(out, low_thump(int(0.45 * SR), 240.0, 42.0, 2.0, 0.19, atk=0.0008, h2=0.42), 0.0, 1.35)
    pn = pink_noise(n, 361)
    tear = svf_sweep([pn[i] * env_exp(i / SR, 0.002, 0.21) for i in range(n)], "bp", lambda u, t: 240.0 + 2350.0 * ((1.0 - u) ** 1.7), q=1.35)
    mix_into(out, tear, 0.0, 1.30)
    # Resonant energy-blade chord shimmer
    mix_into(out, modal_ring(int(0.42 * SR), [(310, 0.42, 0.13, 0), (740, 0.35, 0.09, 0.8), (1680, 0.22, 0.06, 1.6)], 0.001), 0.004, 0.42)
    out = asym_saturate(out, 2.55, 0.19)
    out = add_battlefield_tail(out, [(0.025, 0.44), (0.062, 0.30), (0.125, 0.18)], early_lp=2000.0, late_lp=740.0, wet=0.35)
    return normalize(fade_edges(dc_block(out), 0.25, 55.0), 0.94)


def sfx_boss_mahapatih_cannon():
    """Mahapatih heavy shoulder rail-cannon: titanic ballistic-electromagnetic artillery boom + recoil slam."""
    n = int(1.05 * SR)
    out = zeros(n)
    # 1. Blinding shockwave + supersonic blast crack
    mix_into(out, friedlander_blast(int(0.082 * SR), 0.0048, 1.50), 0.0, 1.30)
    mix_into(out, supersonic_crack(int(0.20 * SR), 370, dec=0.036, hp_fc=1300.0, lp_fc=9200.0, peak_fc=2900.0, peak_db=5.8), 0.0, 1.35)
    # 2. Titanic heavy-caliber sub-slam
    mix_into(out, low_thump(int(0.56 * SR), 155.0, 28.0, 2.2, 0.19, atk=0.0005, h2=0.46), 0.0, 1.55)
    # 3. Electromagnetic rail-cannon discharge snap
    em_n = int(0.36 * SR)
    em = zeros(em_n)
    ph = mph = 0.0
    for i in range(em_n):
        t = i / SR
        f = 120.0 + 1350.0 * math.exp(-t * 15.0)
        mph += TAU * (f * 1.68) / SR
        ph += TAU * f / SR
        em[i] = math.sin(ph + 2.1 * math.sin(mph) * math.exp(-t * 12.0)) * env_exp(t, 0.0006, 0.105)
    mix_into(out, em, 0.0, 0.85)
    # 4. Broadband artillery blast roar
    pn = pink_noise(n, 371)
    blast = svf_sweep([pn[i] * env_exp(i / SR, 0.0006, 0.22) for i in range(n)], "lp", lambda u, t: 240.0 + 3400.0 * math.exp(-t * 6.5), q=0.88)
    mix_into(out, blast, 0.0, 1.30)
    # 5. Heavy mech shoulder-mount hydraulic recoil & tungsten rail ring
    mix_into(out, mech_click(int(0.18 * SR), [(440, 0.48, 0.055, 0), (1080, 0.40, 0.038, 0.7), (2250, 0.26, 0.022, 1.5)], 372, 0.30), 0.018, 0.42)
    out = asym_saturate(out, 2.85, 0.21)
    out = add_battlefield_tail(out, [(0.030, 0.52), (0.074, 0.38), (0.142, 0.28), (0.240, 0.18), (0.370, 0.11)], early_lp=2100.0, late_lp=660.0, wet=0.44)
    return normalize(fade_edges(dc_block(out), 0.20, 82.0), 0.96)


def sfx_boss_mahapatih_electric():
    """Mahapatih Hardline high-voltage blue Tesla arc sweep: violent dielectric snap + roaring arc buzz."""
    n = int(0.68 * SR)
    out = zeros(n)
    # 1. Violent dielectric air-breakdown whip crack (lightning snap!)
    mix_into(out, friedlander_blast(int(0.030 * SR), 0.0014, 1.15), 0.0, 1.05)
    mix_into(out, supersonic_crack(int(0.12 * SR), 380, dec=0.022, hp_fc=2000.0, lp_fc=9800.0, peak_fc=4400.0, peak_db=5.5), 0.0, 1.25)
    # 2. Industrial substation 100Hz/300Hz jagged plasma arc hum + erratic spark impulses
    rng = make_rng(381)
    arc = zeros(n)
    ph = 0.0
    for i in range(n):
        t = i / SR
        ph += TAU * (100.0 + 18.0 * math.sin(t * 42.0)) / SR
        buzz = math.sin(ph) * 0.48 + math.sin(ph * 3.0) * 0.38 + math.sin(ph * 5.0) * 0.26 + math.sin(ph * 7.0) * 0.18
        gate = 1.0 if math.sin(t * 115.0 + math.sin(t * 23.0)) > -0.35 else 0.22
        spark = rng.uniform(-1.0, 1.0) * 1.35 if rng.random() < 0.14 else 0.0
        env = env_ad(t, 0.002, 0.18, 0.20)
        arc[i] = (buzz * 0.72 * gate + spark) * env
    mix_into(out, arc, 0.0, 1.0)
    wn = white_noise(n, 382)
    sizz = biquad([wn[i] * env_exp(i / SR, 0.002, 0.22) for i in range(n)], "bp", 4800.0, 0.9)
    mix_into(out, sizz, 0.0, 0.75)
    out = asym_saturate(out, 2.65, 0.18)
    out = add_battlefield_tail(out, [(0.020, 0.38), (0.052, 0.24), (0.105, 0.14)], early_lp=2800.0, late_lp=1100.0, wet=0.28)
    return normalize(fade_edges(dc_block(out), 0.25, 48.0), 0.93)


def sfx_boss_mahapatih_shutter():
    """Heavy armored tungsten chest shutters sliding & locking."""
    n = int(0.56 * SR)
    out = zeros(n)
    # Pneumatic hiss + metallic slide
    pn = pink_noise(int(0.38 * SR), 391)
    slide = svf_sweep([pn[i] * math.sin(math.pi * i / len(pn)) for i in range(len(pn))], "bp", lambda u, t: 380.0 + 750.0 * u, q=2.5)
    mix_into(out, slide, 0.0, 0.85)
    # Heavy metallic lock clunk at end
    clunk = modal_ring(int(0.24 * SR), [(185, 0.7, 0.06, 0), (420, 0.55, 0.045, 0.8), (1180, 0.4, 0.032, 1.5), (2600, 0.25, 0.018, 2.1)])
    mix_into(out, clunk, 0.28, 1.05)
    mix_into(out, chirp_sine(int(0.10 * SR), 140.0, 42.0, 2.5, 0.9, 0.035, 0.0005), 0.28, 0.85)
    out = saturate(out, 1.8)
    return normalize(fade_edges(dc_block(out), 1.5, 35.0), 0.86)


def sfx_boss_charge_dash():
    """Heavy mech / thruster boost charge surge."""
    n = int(0.60 * SR)
    out = zeros(n)
    pn = pink_noise(n, 395)
    raw = [pn[i] * env_ad(i / SR, 0.04, 0.14, 0.18) for i in range(n)]
    jet = svf_sweep(raw, "bp", lambda u, t: 240.0 + 1650.0 * (u ** 0.7) * (1.0 - 0.5 * u), q=1.3)
    mix_into(out, jet, 0.0, 1.2)
    mix_into(out, chirp_sine(n, 75.0, 220.0, 1.3, 0.85, 0.22, 0.03), 0.0, 0.85)
    out = saturate(out, 2.0)
    return normalize(fade_edges(dc_block(out), 2.0, 45.0), 0.90)


# ---------------------------------------------------------------------------
# CATEGORY 4: EXPLOSIONS & DESTRUCTION
# ---------------------------------------------------------------------------

def sfx_exp_grenade():
    """Frag grenade / standard explosion: sharp crack + punchy boom + gravel scatter."""
    n = int(1.05 * SR)
    out = zeros(n)
    # 1. Sharp shock crack
    wn = white_noise(int(0.12 * SR), 401)
    mix_into(out, biquad([wn[i] * env_exp(i / SR, 0.0003, 0.025) for i in range(len(wn))], "hp", 1100.0), 0.0, 1.1)
    # 2. Sub-bass punch
    mix_into(out, chirp_sine(int(0.45 * SR), 140.0, 29.0, 2.5, 1.35, 0.16, 0.0008), 0.0, 1.35)
    # 3. Swept fireball roar
    pn = pink_noise(n, 402)
    roar = svf_sweep([pn[i] * env_exp(i / SR, 0.002, 0.24) for i in range(n)], "lp", lambda u, t: 220.0 + 3400.0 * math.exp(-t * 6.5), q=0.85)
    mix_into(out, roar, 0.0, 1.3)
    # 4. Shrapnel / gravel debris scatter
    rng = make_rng(403)
    for _ in range(18):
        off = rng.uniform(0.05, 0.58)
        f = rng.uniform(900.0, 4600.0)
        tick = modal_ring(int(0.035 * SR), [(f, 0.4, 0.008, 0), (f * 1.7, 0.25, 0.005, 0.8)])
        mix_into(out, tick, off, rng.uniform(0.12, 0.35))
    out = saturate(out, 2.6)
    out = add_room(out, 0.32, 0.7)
    return normalize(fade_edges(dc_block(out), 0.5, 85.0), 0.95)


def sfx_exp_rocket():
    """Rocket / missile warhead blast: sharper HE shock-front + wide fireball."""
    n = int(1.22 * SR)
    out = zeros(n)
    wn = white_noise(int(0.18 * SR), 411)
    mix_into(out, biquad([wn[i] * env_exp(i / SR, 0.0003, 0.038) for i in range(len(wn))], "bp", 2000.0, 0.7), 0.0, 1.25)
    mix_into(out, chirp_sine(int(0.55 * SR), 175.0, 26.0, 2.6, 1.45, 0.21, 0.0008), 0.0, 1.45)
    pn = pink_noise(n, 412)
    roar = svf_sweep([pn[i] * env_exp(i / SR, 0.001, 0.30) for i in range(n)], "lp", lambda u, t: 190.0 + 4200.0 * math.exp(-t * 5.2), q=0.95)
    mix_into(out, roar, 0.0, 1.35)
    out = saturate(out, 2.9)
    out = add_room(out, 0.35, 0.75)
    return normalize(fade_edges(dc_block(out), 0.5, 95.0), 0.96)


def sfx_exp_tank_blast():
    """Heavy artillery/mortar/seismic impact: earth-shaking low sub-thud + debris."""
    n = int(1.35 * SR)
    out = zeros(n)
    # Deep seismic earth impact
    mix_into(out, chirp_sine(int(0.68 * SR), 118.0, 22.0, 2.2, 1.5, 0.26, 0.001), 0.0, 1.5)
    bn = brown_noise(n, 421)
    rumble = biquad([bn[i] * env_exp(i / SR, 0.004, 0.36) for i in range(n)], "lp", 260.0, 0.9)
    mix_into(out, rumble, 0.0, 1.35)
    pn = pink_noise(n, 422)
    blast = svf_sweep([pn[i] * env_exp(i / SR, 0.001, 0.30) for i in range(n)], "lp", lambda u, t: 180.0 + 3000.0 * math.exp(-t * 5.0), q=0.85)
    mix_into(out, blast, 0.0, 1.2)
    out = saturate(out, 2.8)
    out = add_room(out, 0.38, 0.8)
    return normalize(fade_edges(dc_block(out), 0.5, 110.0), 0.96)


def sfx_exp_tank_explode():
    """Catastrophic boss/vehicle/machine destruction: multi-stage massive detonation."""
    n = int(1.85 * SR)
    out = zeros(n)
    # Primary massive fireball
    mix_into(out, chirp_sine(int(0.75 * SR), 145.0, 22.0, 2.3, 1.5, 0.28, 0.001), 0.0, 1.4)
    pn = pink_noise(n, 431)
    p1 = svf_sweep([pn[i] * env_exp(i / SR, 0.002, 0.42) for i in range(n)], "lp", lambda u, t: 180.0 + 3800.0 * math.exp(-t * 3.8), q=0.9)
    mix_into(out, p1, 0.0, 1.35)
    # Secondary internal ammo/reactor pop at 0.24s & 0.52s
    mix_into(out, chirp_sine(int(0.40 * SR), 185.0, 32.0, 2.4, 1.1, 0.15, 0.001), 0.24, 0.95)
    pn2 = pink_noise(int(0.85 * SR), 432)
    p2 = biquad([pn2[i] * env_exp(i / SR, 0.002, 0.24) for i in range(len(pn2))], "lp", 1800.0)
    mix_into(out, p2, 0.24, 0.85)
    mix_into(out, chirp_sine(int(0.32 * SR), 150.0, 34.0, 2.2, 0.85, 0.14, 0.001), 0.52, 0.72)
    # Heavy metal hull tearing & debris clatter
    rng = make_rng(433)
    for _ in range(14):
        off = rng.uniform(0.12, 1.15)
        f = rng.uniform(280.0, 1800.0)
        cl = modal_ring(int(0.18 * SR), [(f, 0.45, 0.055, 0), (f * 1.93, 0.35, 0.038, 0.9)])
        mix_into(out, cl, off, rng.uniform(0.18, 0.42))
    out = saturate(out, 3.0)
    out = add_room(out, 0.38, 0.82)
    return normalize(fade_edges(dc_block(out), 0.8, 150.0), 0.97)


def sfx_exp_air_bomb():
    """Stage 10 aerial smart-bomb shockwave: sky-splitting bass drop + thermal sweep."""
    n = int(1.60 * SR)
    out = zeros(n)
    # Dramatic sub-drop
    mix_into(out, chirp_sine(int(0.95 * SR), 220.0, 24.0, 2.8, 1.5, 0.36, 0.002), 0.0, 1.5)
    # Wide sweeping thermal wave
    pn = pink_noise(n, 441)
    wave_ = svf_sweep([pn[i] * env_ad(i / SR, 0.01, 0.22, 0.42) for i in range(n)], "bp", lambda u, t: 160.0 + 3600.0 * math.exp(-u * 3.4), q=0.9)
    mix_into(out, wave_, 0.0, 1.35)
    wn = white_noise(int(0.25 * SR), 442)
    mix_into(out, biquad([wn[i] * env_exp(i / SR, 0.0005, 0.06) for i in range(len(wn))], "hp", 1800.0), 0.0, 0.95)
    out = saturate(out, 2.8)
    out = add_room(out, 0.32, 0.75)
    return normalize(fade_edges(dc_block(out), 0.8, 130.0), 0.96)


def sfx_exp_crate_break():
    """Shattering supply crate: crisp composite/wood splinter crunch."""
    n = int(0.42 * SR)
    out = zeros(n)
    mix_into(out, chirp_sine(int(0.12 * SR), 210.0, 65.0, 2.6, 0.95, 0.036, 0.0005), 0.0, 0.95)
    rng = make_rng(451)
    for k in range(9):
        off = k * 0.018 + rng.uniform(0.0, 0.025)
        f = rng.uniform(420.0, 2800.0)
        spl = modal_ring(int(0.07 * SR), [(f, 0.5, 0.014, 0), (f * 1.58, 0.4, 0.010, 0.7), (f * 2.41, 0.25, 0.007, 1.5)])
        mix_into(out, spl, off, rng.uniform(0.35, 0.85))
    wn = white_noise(int(0.20 * SR), 452)
    cr = biquad([wn[i] * env_exp(i / SR, 0.001, 0.055) for i in range(len(wn))], "bp", 1500.0, 0.8)
    mix_into(out, cr, 0.0, 0.95)
    out = saturate(out, 1.9)
    return normalize(fade_edges(dc_block(out), 0.5, 35.0), 0.88)


def sfx_exp_building_smash():
    """Tank crashing through concrete building/wall: masonry collapse + falling rubble."""
    n = int(1.30 * SR)
    out = zeros(n)
    mix_into(out, chirp_sine(int(0.48 * SR), 125.0, 26.0, 2.3, 1.35, 0.18, 0.002), 0.0, 1.35)
    bn = brown_noise(n, 461)
    rum = biquad([bn[i] * env_ad(i / SR, 0.01, 0.18, 0.34) for i in range(n)], "lp", 420.0, 0.8)
    mix_into(out, rum, 0.0, 1.25)
    # Cascading concrete chunks
    rng = make_rng(462)
    for _ in range(24):
        off = rng.uniform(0.02, 0.92)
        m = int(0.08 * SR)
        pn = pink_noise(m, rng.randint(1, 9999))
        chunk = biquad([pn[i] * env_exp(i / SR, 0.001, 0.022) for i in range(m)], "bp", rng.uniform(350.0, 2400.0), 1.4)
        mix_into(out, chunk, off, rng.uniform(0.25, 0.75))
    out = saturate(out, 2.4)
    out = add_room(out, 0.34, 0.72)
    return normalize(fade_edges(dc_block(out), 0.8, 95.0), 0.94)


# ---------------------------------------------------------------------------
# CATEGORY 5: FOOTSTEPS & MOVEMENT
# ---------------------------------------------------------------------------

def sfx_move_footstep():
    """Tactical combat boot step on concrete/metal floor: damped heel-toe + light grit."""
    n = int(0.16 * SR)
    out = zeros(n)
    # Damped heel impact thud
    mix_into(out, chirp_sine(int(0.08 * SR), 155.0, 52.0, 2.8, 0.95, 0.024, 0.001), 0.0, 0.95)
    # Boot sole grit crunch
    pn = pink_noise(int(0.09 * SR), 501)
    grit = biquad([pn[i] * env_exp(i / SR, 0.002, 0.024) for i in range(len(pn))], "bp", 1350.0, 0.95)
    mix_into(out, grit, 0.004, 0.65)
    # Slight toe scuff
    pn2 = pink_noise(int(0.06 * SR), 502)
    toe = biquad([pn2[i] * env_exp(i / SR, 0.003, 0.018) for i in range(len(pn2))], "bp", 920.0, 1.1)
    mix_into(out, toe, 0.036, 0.38)
    out = add_room(out, 0.14, 0.4)
    return normalize(fade_edges(dc_block(out), 1.0, 18.0), 0.72)


def sfx_move_footstep_land():
    """Heavier two-boot landing thud + tactical gear rattle."""
    n = int(0.26 * SR)
    out = zeros(n)
    mix_into(out, chirp_sine(int(0.14 * SR), 140.0, 40.0, 2.4, 1.2, 0.048, 0.001), 0.0, 1.2)
    pn = pink_noise(int(0.16 * SR), 511)
    scuff = biquad([pn[i] * env_exp(i / SR, 0.002, 0.045) for i in range(len(pn))], "bp", 880.0, 0.85)
    mix_into(out, scuff, 0.002, 0.85)
    # Tactical buckle/gear clink
    gear = modal_ring(int(0.08 * SR), [(2400, 0.25, 0.014, 0), (4300, 0.2, 0.010, 0.9)])
    mix_into(out, gear, 0.025, 0.32)
    out = add_room(out, 0.18, 0.45)
    return normalize(fade_edges(dc_block(out), 0.8, 25.0), 0.82)


def sfx_move_dodge():
    """Agile tactical dash / dodge roll cloth-and-air swish."""
    n = int(0.28 * SR)
    out = zeros(n)
    pn = pink_noise(n, 521)
    env = [math.sin(math.pi * (i / n) ** 0.75) ** 1.3 for i in range(n)]
    swish = svf_sweep([pn[i] * env[i] for i in range(n)], "bp", lambda u, t: 320.0 + 1050.0 * math.sin(u * math.pi), q=1.5)
    mix_into(out, swish, 0.0, 1.05)
    mix_into(out, chirp_sine(int(0.12 * SR), 160.0, 62.0, 2.0, 0.45, 0.045, 0.005), 0.0, 0.45)
    return normalize(fade_edges(dc_block(out), 3.0, 25.0), 0.78)


def sfx_move_robot_step():
    """Metallic bipedal robot clank-servo footstep."""
    n = int(0.22 * SR)
    out = zeros(n)
    # Brief hydraulic servo before foot hits
    mix_into(out, chirp_sine(int(0.06 * SR), 360.0, 580.0, 1.2, 0.25, 0.025, 0.004), 0.0, 0.42)
    # Hollow steel footfall clang
    clank = modal_ring(int(0.16 * SR), [(260, 0.65, 0.036, 0), (590, 0.55, 0.028, 0.7), (1340, 0.40, 0.019, 1.4), (2420, 0.22, 0.012, 2.2)])
    mix_into(out, clank, 0.032, 0.95)
    mix_into(out, chirp_sine(int(0.08 * SR), 165.0, 48.0, 2.6, 0.75, 0.028, 0.0006), 0.032, 0.75)
    return normalize(fade_edges(dc_block(out), 1.0, 20.0), 0.76)


# ---------------------------------------------------------------------------
# CATEGORY 6: MACHINES & ENGINES (EVERY MACHINE HAS A COMPLETELY DISTINCT SOUND!)
# ---------------------------------------------------------------------------

def sfx_mach_helicopter():
    """
    Transport Helicopter (Intro & Stage 4):
    Iconic 11.5 Hz twin-blade main rotor WHOP-WHOP + 57 Hz tail rotor + 410 Hz turboshaft whine.
    """
    # Choose loop length exact multiple of blade pass period: 23 cycles / 11.5 Hz = 2.000s!
    loop_sec = 2.0
    xfade_sec = 0.25
    n = int((loop_sec + xfade_sec) * SR)
    pn = pink_noise(n, 601)
    bn = brown_noise(n, 602)
    out = zeros(n)
    blade_hz = 11.5
    tail_hz = 57.5
    for i in range(n):
        t = i / SR
        # Sharp aerodynamic blade-slap pulse (asymmetric whop)
        bp = (0.5 + 0.5 * math.sin(TAU * blade_hz * t)) ** 3.2
        sub_whop = math.sin(TAU * blade_hz * t) * 0.45 + math.sin(TAU * blade_hz * 2.0 * t + 0.4) * 0.25
        air_slap = (pn[i] * 0.65 + bn[i] * 0.75) * (0.22 + 0.95 * bp)
        # High tail rotor buzz
        tail = (math.sin(TAU * tail_hz * t) * 0.5 + math.sin(TAU * tail_hz * 2.0 * t) * 0.3) * 0.14
        # Clean turboshaft whine
        turb = (math.sin(TAU * 412.0 * t) * 0.6 + math.sin(TAU * 824.0 * t) * 0.25) * 0.09
        out[i] = air_slap * 0.95 + sub_whop * 0.45 + tail + turb
    out = biquad(out, "lp", 2100.0, 0.75)
    out = saturate(out, 1.5)
    out = make_seamless_loop(out, int(loop_sec * SR))
    return normalize(out, 0.84)


def sfx_mach_gunship_rotor():
    """
    Combat Gunship Boss (Stage 8):
    Menacing coaxial multi-blade military attack gunship:
    Faster heavy 16.5 Hz double-rotor thrum + aggressive twin-jet turbine scream (690 Hz & 1380 Hz) + armored hull bass.
    """
    loop_sec = 2.0  # 33 cycles of 16.5 Hz = exact 2.0s
    xfade_sec = 0.25
    n = int((loop_sec + xfade_sec) * SR)
    pn = pink_noise(n, 611)
    wn = white_noise(n, 612)
    out = zeros(n)
    r1_hz = 16.5
    r2_hz = 17.0  # Coaxial counter-rotating beat at 0.5 Hz!
    for i in range(n):
        t = i / SR
        chop1 = (0.5 + 0.5 * math.sin(TAU * r1_hz * t)) ** 2.4
        chop2 = (0.5 + 0.5 * math.sin(TAU * r2_hz * t + 1.1)) ** 2.4
        chop = 0.55 * chop1 + 0.45 * chop2
        # Heavy jet turbine exhaust + scream
        jet = (pn[i] * 0.7 + wn[i] * 0.3) * (0.45 + 0.65 * chop)
        scream = (math.sin(TAU * 690.0 * t + 0.2 * math.sin(TAU * 2.0 * t)) * 0.55
                  + math.sin(TAU * 1380.0 * t) * 0.30
                  + math.sin(TAU * 2070.0 * t) * 0.12) * 0.20
        hull = (math.sin(TAU * 48.0 * t) * 0.6 + math.sin(TAU * 96.0 * t) * 0.35) * (0.65 + 0.35 * chop) * 0.42
        out[i] = jet * 0.85 + scream + hull
    out = biquad(out, "lp", 3400.0, 0.8)
    out = saturate(out, 1.9)
    out = make_seamless_loop(out, int(loop_sec * SR))
    return normalize(out, 0.86)


def sfx_mach_tank_engine():
    """
    Boss Tank Engine & Steel Treads (Stage 4):
    Thunderous low-RPM V12 armored diesel growl (36/72/108 Hz) + rhythmic clanking steel caterpillar track links!
    """
    loop_sec = 2.0
    xfade_sec = 0.25
    n = int((loop_sec + xfade_sec) * SR)
    pn = pink_noise(n, 621)
    out = zeros(n)
    diesel_hz = 36.0
    tread_hz = 9.0  # 18 steel links over 2.0s
    for i in range(n):
        t = i / SR
        # V12 diesel firing harmonics with rough compression throb
        chug = 0.72 + 0.28 * math.sin(TAU * 6.0 * t)
        eng = (math.sin(TAU * diesel_hz * t) * 0.65
               + math.sin(TAU * diesel_hz * 2.0 * t + 0.3) * 0.50
               + math.sin(TAU * diesel_hz * 3.0 * t + 0.8) * 0.32
               + math.sin(TAU * diesel_hz * 4.0 * t) * 0.18) * chug
        # Rough exhaust rumble
        exh = pn[i] * 0.42 * chug
        out[i] = eng * 0.75 + exh
    out = biquad(out, "lp", 520.0, 0.9)
    # Add rhythmic clanking steel track links (offset half-step from seam)
    rng = make_rng(622)
    step_s = 1.0 / tread_hz
    t_pos = step_s * 0.5
    while t_pos < loop_sec + xfade_sec - 0.08:
        f = rng.uniform(540.0, 740.0)
        clank = modal_ring(int(0.065 * SR), [(f, 0.42, 0.018, 0), (f * 2.18, 0.32, 0.013, 0.7), (f * 3.65, 0.20, 0.008, 1.4)])
        mix_into(out, clank, t_pos, rng.uniform(0.32, 0.50))
        t_pos += step_s
    out = saturate(out, 2.2)
    out = make_seamless_loop(out, int(loop_sec * SR))
    return normalize(out, 0.85)


def sfx_mach_tank_turret():
    """
    Boss Tank Hydraulic Turret Rotation Drive (Stage 4):
    Distinct electric-hydraulic motor whine (265 Hz & 530 Hz) + heavy steel ring-gear friction grind.
    """
    loop_sec = 1.6
    xfade_sec = 0.20
    n = int((loop_sec + xfade_sec) * SR)
    pn = pink_noise(n, 631)
    out = zeros(n)
    for i in range(n):
        t = i / SR
        wob = 1.0 + 0.012 * math.sin(TAU * 2.5 * t)
        whine = (math.sin(TAU * 265.0 * wob * t) * 0.55
                 + math.sin(TAU * 530.0 * wob * t + 0.5) * 0.38
                 + math.sin(TAU * 795.0 * wob * t + 1.2) * 0.18)
        gear_tooth = 0.6 + 0.4 * math.sin(TAU * 32.5 * t)
        grind = pn[i] * 0.55 * gear_tooth
        out[i] = whine * 0.52 + grind * 0.65
    out = biquad(out, "bp", 680.0, 0.95)
    out = saturate(out, 1.6)
    out = make_seamless_loop(out, int(loop_sec * SR))
    return normalize(out, 0.76)


def sfx_mach_tactical_vehicle():
    """
    Armored Tactical 4x4 Vehicle Engine (Stage 7 & Stage 8):
    High-torque turbocharged V8 armored truck (64/128/192 Hz) + turbocharger spool whistle (~1.12 kHz) + tire-on-asphalt hum!
    Completely distinct from tank diesel/treads.
    """
    loop_sec = 2.0
    xfade_sec = 0.25
    n = int((loop_sec + xfade_sec) * SR)
    pn = pink_noise(n, 641)
    out = zeros(n)
    v8_hz = 64.0
    for i in range(n):
        t = i / SR
        # V8 burble modulation
        rpm_var = 1.0 + 0.025 * math.sin(TAU * 1.0 * t)
        eng = (math.sin(TAU * v8_hz * rpm_var * t) * 0.60
               + math.sin(TAU * v8_hz * 1.5 * rpm_var * t + 0.4) * 0.42
               + math.sin(TAU * v8_hz * 2.0 * rpm_var * t + 0.9) * 0.35
               + math.sin(TAU * v8_hz * 3.0 * rpm_var * t) * 0.22)
        # Turbocharger spool whistle
        turbo = math.sin(TAU * 1120.0 * rpm_var * t) * 0.11 + math.sin(TAU * 2240.0 * rpm_var * t) * 0.04
        # Smooth rubber tire road hum
        road = pn[i] * 0.55
        out[i] = eng * 0.62 + turbo + road * 0.50
    road_part = biquad(out, "lp", 1800.0, 0.7)
    road_part = biquad(road_part, "peak", 190.0, 1.4, 4.0)
    out = saturate(road_part, 1.7)
    out = make_seamless_loop(out, int(loop_sec * SR))
    return normalize(out, 0.82)


def sfx_mach_train():
    """
    MRT Electric Passenger Train (Stage 5):
    Smooth electric traction inverter hum (128/256/384 Hz) + aerodynamic slipstream + rhythmic steel rail joint CLACK-CLACK!
    """
    loop_sec = 2.4
    xfade_sec = 0.25
    n = int((loop_sec + xfade_sec) * SR)
    pn = pink_noise(n, 651)
    out = zeros(n)
    for i in range(n):
        t = i / SR
        # Clean electric VVVF traction motor whine
        motor = (math.sin(TAU * 128.0 * t) * 0.45
                 + math.sin(TAU * 256.0 * t + 0.3) * 0.32
                 + math.sin(TAU * 384.0 * t + 0.8) * 0.16
                 + math.sin(TAU * 640.0 * t) * 0.08)
        wind = pn[i] * 0.62
        out[i] = motor * 0.42 + wind * 0.65
    out = biquad(out, "lp", 2400.0, 0.75)
    # Iconic rhythmic rail-joint "da-dum ... da-dum" pairs (2 pairs per 2.4s = 1.2s spacing)
    for pair_t in [0.18, 1.38]:
        for dt_j, amp in [(0.0, 0.90), (0.145, 0.78), (0.48, 0.75), (0.625, 0.65)]:
            clack = modal_ring(int(0.08 * SR), [(220, 0.55, 0.024, 0), (540, 0.50, 0.018, 0.6), (1280, 0.35, 0.012, 1.3), (2600, 0.20, 0.008, 2.0)])
            th = chirp_sine(int(0.05 * SR), 140.0, 52.0, 2.4, 0.55, 0.018, 0.0005)
            mix_into(out, clack, pair_t + dt_j, amp * 0.68)
            mix_into(out, th, pair_t + dt_j, amp * 0.48)
    out = saturate(out, 1.4)
    out = make_seamless_loop(out, int(loop_sec * SR))
    return normalize(out, 0.82)


def sfx_mach_locomotive():
    """
    Hostile Armored Locomotive Miniboss (Stage 5):
    Heavy industrial diesel-electric freight beast! Deep chugging 24 Hz pistons + booming steel rumble + periodic air-brake hiss.
    Unmistakably heavier & more aggressive than the electric MRT train!
    """
    loop_sec = 2.0
    xfade_sec = 0.25
    n = int((loop_sec + xfade_sec) * SR)
    pn = pink_noise(n, 661)
    bn = brown_noise(n, 662)
    out = zeros(n)
    piston_hz = 24.0
    chug_hz = 4.0  # Heavy 4 Hz freight chug
    for i in range(n):
        t = i / SR
        chug = 0.55 + 0.45 * (0.5 + 0.5 * math.sin(TAU * chug_hz * t)) ** 2.0
        heavy = (math.sin(TAU * piston_hz * t) * 0.75
                 + math.sin(TAU * piston_hz * 2.0 * t + 0.5) * 0.55
                 + math.sin(TAU * piston_hz * 3.0 * t + 1.0) * 0.35
                 + math.sin(TAU * 185.0 * t) * 0.14) * chug
        rumble = (bn[i] * 0.8 + pn[i] * 0.45) * chug
        out[i] = heavy * 0.75 + rumble * 0.65
    out = biquad(out, "lp", 900.0, 0.85)
    # Periodic industrial pneumatic air-brake hiss burst
    h_len = int(0.35 * SR)
    wn = white_noise(h_len, 663)
    hiss = biquad([wn[i] * math.sin(math.pi * i / h_len) ** 1.4 for i in range(h_len)], "hp", 2200.0, 0.9)
    mix_into(out, hiss, 0.85, 0.32)
    out = saturate(out, 2.3)
    out = make_seamless_loop(out, int(loop_sec * SR))
    return normalize(out, 0.86)


def sfx_mach_aircraft_flight():
    """
    Stage 10 Combat Aircraft Engine (Twin-Turbofan Flight Cruise):
    Roaring high-altitude jet thrust + clean fan blade whine (~940 Hz) + high-speed cockpit slipstream wind.
    """
    loop_sec = 2.4
    xfade_sec = 0.30
    n = int((loop_sec + xfade_sec) * SR)
    pn = pink_noise(n, 671)
    wn = white_noise(n, 672)
    out = zeros(n)
    for i in range(n):
        t = i / SR
        sway = 1.0 + 0.015 * math.sin(TAU * (1.0 / loop_sec) * t)
        # Jet core thrust roar
        roar = pn[i] * 0.85 + wn[i] * 0.22
        # Twin slightly detuned turbofan whine
        fan = (math.sin(TAU * 935.0 * sway * t) * 0.45
               + math.sin(TAU * 948.0 * sway * t + 0.8) * 0.40
               + math.sin(TAU * 1875.0 * sway * t) * 0.14) * 0.13
        # Low-mid jet combustion body
        core = (math.sin(TAU * 112.0 * sway * t) * 0.4 + math.sin(TAU * 168.0 * sway * t) * 0.25) * 0.24
        out[i] = roar * 0.80 + fan + core
    out = biquad(out, "bp", 640.0, 0.55)
    out = biquad(out, "peak", 180.0, 0.9, 4.5)
    out = saturate(out, 1.5)
    out = make_seamless_loop(out, int(loop_sec * SR))
    return normalize(out, 0.78)


def sfx_mach_aircraft_takeoff():
    """
    Stage 9 Runway Transport Aircraft Turbofan Spool-Up & Takeoff:
    Dramatic 3.6s jet turbine spool-up (210 Hz -> 1480 Hz) swelling into thundering takeoff roar!
    """
    n = int(3.6 * SR)
    pn = pink_noise(n, 681)
    wn = white_noise(n, 682)
    out = zeros(n)
    ph1 = ph2 = 0.0
    for i in range(n):
        t = i / SR
        u = i / n
        spool = u ** 1.35
        f_turb = 210.0 + 1270.0 * spool
        ph1 += TAU * f_turb / SR
        ph2 += TAU * (f_turb * 1.015) / SR
        # Turbine whine builds then gets overtaken by thunderous thrust
        whine_env = min(1.0, u * 3.0) * (1.0 - 0.35 * max(0.0, (u - 0.65) / 0.35))
        whine = (math.sin(ph1) * 0.55 + math.sin(ph2) * 0.45 + math.sin(ph1 * 2.0) * 0.18) * whine_env * 0.28
        # Afterburner / takeoff roar swells strongly after 35%
        roar_env = 0.15 + 0.85 * (u ** 1.6)
        roar = (pn[i] * 0.78 + wn[i] * 0.22) * roar_env
        out[i] = whine + roar * 0.95
    out = svf_sweep(out, "lp", lambda u, t: 650.0 + 3400.0 * (u ** 1.1), q=0.8)
    out = saturate(out, 1.9)
    return normalize(fade_edges(dc_block(out), 45.0, 260.0), 0.92)


def sfx_mach_fuel_pump():
    """
    Stage 9 Aviation Fuel Pump:
    Rhythmic 3.2 Hz mechanical diaphragm/impeller pumping CHUG-WHIR + pressurized fluid rush through hose!
    """
    loop_sec = 2.5  # Exactly 8 cycles at 3.2 Hz
    xfade_sec = 0.25
    n = int((loop_sec + xfade_sec) * SR)
    pn = pink_noise(n, 691)
    wn = white_noise(n, 692)
    out = zeros(n)
    pump_hz = 3.2
    for i in range(n):
        t = i / SR
        # Sharp mechanical diaphragm stroke pulse
        cyc = (t * pump_hz) % 1.0
        stroke = math.exp(-cyc * 7.5) * 0.85 + math.exp(-abs(cyc - 0.5) * 14.0) * 0.35
        # Pump motor hum (95 Hz)
        motor = (math.sin(TAU * 95.0 * t) * 0.55 + math.sin(TAU * 190.0 * t) * 0.30) * (0.6 + 0.4 * stroke)
        # Pressurized liquid surge in hose
        fluid = (pn[i] * 0.5 + wn[i] * 0.5) * (0.28 + 0.72 * stroke)
        out[i] = motor * 0.48 + fluid * 0.70
    # Filter fluid flow to watery resonant mid-high hiss
    fluid_layer = biquad(out, "bp", 1350.0, 1.2)
    low_layer = biquad(out, "lp", 340.0, 0.9)
    out = [low_layer[i] * 0.9 + fluid_layer[i] * 0.75 for i in range(n)]
    # Soft check-valve click each stroke
    for k in range(int((loop_sec + xfade_sec) * pump_hz)):
        ck = modal_ring(int(0.035 * SR), [(1150, 0.35, 0.008, 0), (2450, 0.25, 0.006, 0.9)])
        mix_into(out, ck, k / pump_hz, 0.38)
    out = make_seamless_loop(out, int(loop_sec * SR))
    return normalize(out, 0.78)


def sfx_mach_generator_hum():
    """
    Stage 2 / Stage 5 Auxiliary Power Generator:
    Steady 50/100/150 Hz industrial AC alternator hum + cooling fan air purr + flywheel mechanical tick.
    """
    loop_sec = 2.0  # Exact multiple of 50 Hz
    xfade_sec = 0.25
    n = int((loop_sec + xfade_sec) * SR)
    pn = pink_noise(n, 701)
    out = zeros(n)
    for i in range(n):
        t = i / SR
        # Classic 50 Hz Indonesian AC mains alternator harmonics
        ac = (math.sin(TAU * 50.0 * t) * 0.65
              + math.sin(TAU * 100.0 * t + 0.4) * 0.50
              + math.sin(TAU * 150.0 * t + 1.1) * 0.28
              + math.sin(TAU * 250.0 * t) * 0.12)
        # Mechanical cooling fan purr
        fan = pn[i] * 0.35 * (0.85 + 0.15 * math.sin(TAU * 12.5 * t))
        out[i] = ac * 0.68 + fan
    out = biquad(out, "lp", 1200.0, 0.75)
    out = saturate(out, 1.4)
    out = make_seamless_loop(out, int(loop_sec * SR))
    return normalize(out, 0.74)


def sfx_mach_generator_start():
    """
    Generator Kickstart / Power-Up Sequence (Repair Minigame & Stage 2/5):
    Starter solenoid clunk -> alternator spin-up (40 -> 200 Hz) -> main electrical breaker KA-CHUNK -> power surge!
    """
    n = int(1.65 * SR)
    out = zeros(n)
    # 1. Starter solenoid clunk
    clunk = modal_ring(int(0.10 * SR), [(310, 0.6, 0.025, 0), (920, 0.5, 0.018, 0.7), (2100, 0.3, 0.012, 1.3)])
    mix_into(out, clunk, 0.0, 0.85)
    # 2. Rising alternator spin-up (0.08s -> 1.15s)
    ph = 0.0
    pn = pink_noise(n, 711)
    for i in range(n):
        t = i / SR
        if t < 0.06:
            continue
        u = min(1.0, (t - 0.06) / 0.95)
        f = 38.0 + 162.0 * (1.0 - (1.0 - u) ** 2.2)
        ph += TAU * f / SR
        env = min(1.0, (t - 0.06) / 0.12) * math.exp(-max(0.0, t - 1.10) * 3.8)
        alt = math.sin(ph) * 0.55 + math.sin(ph * 2.0) * 0.35 + math.sin(ph * 3.0) * 0.18
        out[i] += (alt * 0.65 + pn[i] * 0.25 * u) * env
    # 3. Main breaker heavy KA-CHUNK + clean electrical surge chime at 0.98s
    brk = modal_ring(int(0.22 * SR), [(160, 0.75, 0.055, 0), (480, 0.55, 0.038, 0.6), (1420, 0.40, 0.024, 1.4)])
    mix_into(out, brk, 0.96, 1.05)
    surge = modal_ring(int(0.60 * SR), [(200, 0.45, 0.26, 0), (400, 0.35, 0.22, 0.5), (600, 0.22, 0.18, 1.0)])
    mix_into(out, surge, 0.98, 0.65)
    out = saturate(out, 1.8)
    out = add_room(out, 0.24, 0.55)
    return normalize(fade_edges(dc_block(out), 1.5, 95.0), 0.90)


def sfx_mach_fabricator_hum():
    """
    Robot Fabricator / Assembly Rig (Stage 3, 5, 6, 11):
    Eerie sci-fi plasma-forge pulsing hum (68 Hz resonant drone + 1.5 Hz energy throb + ionized hiss + subtle servo ticks).
    Completely distinct from AC generator & servers!
    """
    loop_sec = 2.0  # Exact 3 cycles at 1.5 Hz
    xfade_sec = 0.25
    n = int((loop_sec + xfade_sec) * SR)
    pn = pink_noise(n, 721)
    out = zeros(n)
    for i in range(n):
        t = i / SR
        throb = 0.55 + 0.45 * math.sin(TAU * 1.5 * t)
        # Sci-fi FM plasma core drone
        fm = math.sin(TAU * 136.0 * t) * (1.2 + 0.8 * throb)
        core = math.sin(TAU * 68.0 * t + fm * 0.55) * 0.60 + math.sin(TAU * 204.0 * t) * 0.22 * throb
        # Ionized chamber hiss
        hiss = pn[i] * 0.28 * (0.6 + 0.4 * throb)
        out[i] = core * 0.68 + hiss
    out = biquad(out, "lp", 2600.0, 0.8)
    # Periodic robotic gantry servo micro-clicks inside chamber
    for off, f in [(0.35, 1650), (0.52, 2180), (1.35, 1820)]:
        tk = modal_ring(int(0.04 * SR), [(f, 0.35, 0.010, 0), (f * 1.5, 0.2, 0.008, 0.8)])
        mix_into(out, tk, off, 0.35)
    out = make_seamless_loop(out, int(loop_sec * SR))
    return normalize(out, 0.78)


def sfx_mach_fabricator_deploy():
    """
    Stage 3 Subterranean Floor Hatch Unsealing & Heavy Hydraulic Lift:
    Grinding hydraulic pistons + heavy steel deck plates sliding & clanking!
    """
    n = int(1.15 * SR)
    out = zeros(n)
    pn = pink_noise(n, 731)
    bn = brown_noise(n, 732)
    # Deep hydraulic floor rumble
    rum = biquad([(bn[i] * 0.75 + pn[i] * 0.35) * env_ad(i / SR, 0.06, 0.45, 0.25) for i in range(n)], "lp", 420.0, 0.9)
    mix_into(out, rum, 0.0, 1.15)
    # Rising hydraulic piston whine
    ph = 0.0
    for i in range(n):
        t = i / SR
        u = i / n
        f = 135.0 + 185.0 * (u ** 0.8)
        ph += TAU * f / SR
        env = math.sin(math.pi * u) ** 0.7
        out[i] += (math.sin(ph) * 0.45 + math.sin(ph * 2.02) * 0.25) * env * 0.45
    # Heavy steel hatch bolts releasing
    for off, amp in [(0.04, 0.85), (0.36, 0.65), (0.78, 0.95)]:
        cl = modal_ring(int(0.18 * SR), [(195, 0.65, 0.055, 0), (470, 0.50, 0.04, 0.7), (1180, 0.35, 0.025, 1.5)])
        mix_into(out, cl, off, amp * 0.65)
    out = saturate(out, 1.9)
    out = add_room(out, 0.28, 0.65)
    return normalize(fade_edges(dc_block(out), 3.0, 80.0), 0.90)


def sfx_mach_fabricator_spawn():
    """
    Fabricator Printing & Ejecting a Robot:
    Electromagnetic discharge + iris shutter snap + pneumatic ejection hiss!
    """
    n = int(0.62 * SR)
    out = zeros(n)
    # Rising-then-snapping EM field charge
    ph = mph = 0.0
    for i in range(n):
        t = i / SR
        u = i / n
        f = 180.0 + 780.0 * math.sin(min(1.0, u * 1.6) * math.pi * 0.5) * math.exp(-max(0.0, t - 0.18) * 6.0)
        mph += TAU * (f * 2.0) / SR
        ph += TAU * f / SR
        env = env_ad(t, 0.015, 0.10, 0.14)
        out[i] = math.sin(ph + 1.4 * math.sin(mph) * math.exp(-t * 5.0)) * env * 0.75
    # Mechanical iris shutter snap
    iris = modal_ring(int(0.14 * SR), [(720, 0.5, 0.028, 0), (1680, 0.45, 0.020, 0.7), (3100, 0.3, 0.014, 1.4)])
    mix_into(out, iris, 0.14, 0.75)
    # Pneumatic ejection hiss
    wn = white_noise(int(0.28 * SR), 741)
    hiss = svf_sweep([wn[i] * env_exp(i / SR, 0.008, 0.095) for i in range(len(wn))], "bp", lambda u, t: 2800.0 - 1600.0 * u, q=1.5)
    mix_into(out, hiss, 0.15, 0.70)
    out = saturate(out, 1.7)
    out = add_room(out, 0.22, 0.55)
    return normalize(fade_edges(dc_block(out), 1.5, 45.0), 0.88)


def sfx_mach_server_hum():
    """
    Stage 6 Server Room & Stage 11 Root Central Computer:
    High-tech mainframe cooling array + crystalline quantum-core harmonic hum + subtle digital telemetry chatter.
    """
    loop_sec = 2.4
    xfade_sec = 0.25
    n = int((loop_sec + xfade_sec) * SR)
    pn = pink_noise(n, 751)
    out = zeros(n)
    for i in range(n):
        t = i / SR
        # Steady airflow of high-RPM server fans
        fan = pn[i] * 0.50
        # Clean high-tech harmonic hum (110 Hz + 220 Hz + 330 Hz + subtle 550 Hz shimmer)
        shimmer = 0.75 + 0.25 * math.sin(TAU * (1.0 / loop_sec) * t)
        hum = (math.sin(TAU * 110.0 * t) * 0.40
               + math.sin(TAU * 220.0 * t + 0.5) * 0.28
               + math.sin(TAU * 330.0 * t + 1.1) * 0.16
               + math.sin(TAU * 550.0 * t) * 0.09 * shimmer)
        out[i] = fan * 0.55 + hum * 0.52
    out = biquad(out, "bp", 680.0, 0.55)
    # Subtle soft telemetry data chirps
    rng = make_rng(752)
    for off in [0.22, 0.34, 0.95, 1.54, 1.66, 2.08]:
        f = rng.choice([1760.0, 2200.0, 2640.0, 3080.0])
        m = int(0.035 * SR)
        bleep = [math.sin(TAU * f * (i / SR)) * math.sin(math.pi * i / m) * 0.14 for i in range(m)]
        mix_into(out, bleep, off, 0.55)
    out = make_seamless_loop(out, int(loop_sec * SR))
    return normalize(out, 0.68)


def sfx_mach_door_open():
    """Automated facility blast door opening: pneumatic air-seal hiss + smooth servo glide."""
    n = int(0.68 * SR)
    out = zeros(n)
    # Pneumatic air-seal release hiss
    wn = white_noise(int(0.24 * SR), 761)
    hiss = svf_sweep([wn[i] * env_exp(i / SR, 0.004, 0.075) for i in range(len(wn))], "hp", lambda u, t: 2400.0 + 1800.0 * (1.0 - u), q=1.2)
    mix_into(out, hiss, 0.0, 0.72)
    # Smooth motorized sliding rail hum
    ph = 0.0
    pn = pink_noise(n, 762)
    for i in range(n):
        t = i / SR
        u = i / n
        f = 140.0 + 115.0 * math.sin(u * math.pi)
        ph += TAU * f / SR
        env = math.sin(math.pi * u) ** 0.75
        out[i] += (math.sin(ph) * 0.45 + math.sin(ph * 2.0) * 0.20 + pn[i] * 0.30) * env * 0.55
    # Soft end-stop dampened thud
    stop = modal_ring(int(0.10 * SR), [(180, 0.5, 0.025, 0), (490, 0.3, 0.016, 0.8)])
    mix_into(out, stop, 0.52, 0.55)
    out = add_room(out, 0.18, 0.45)
    return normalize(fade_edges(dc_block(out), 2.0, 40.0), 0.82)


def sfx_mach_door_close():
    """Automated facility blast door closing: motorized glide + heavy hydraulic seal CLUNK-LOCK."""
    n = int(0.66 * SR)
    out = zeros(n)
    ph = 0.0
    pn = pink_noise(int(0.46 * SR), 771)
    for i in range(len(pn)):
        t = i / SR
        u = i / len(pn)
        f = 220.0 - 95.0 * u
        ph += TAU * f / SR
        env = math.sin(math.pi * u) ** 0.7
        out[i] += (math.sin(ph) * 0.45 + math.sin(ph * 2.0) * 0.22 + pn[i] * 0.35) * env * 0.55
    # Heavy metallic seal CLUNK + latch bolt
    mix_into(out, chirp_sine(int(0.14 * SR), 150.0, 42.0, 2.5, 1.0, 0.045, 0.0005), 0.40, 0.95)
    clunk = modal_ring(int(0.20 * SR), [(220, 0.65, 0.045, 0), (580, 0.50, 0.032, 0.6), (1450, 0.35, 0.020, 1.3), (2900, 0.22, 0.012, 2.0)])
    mix_into(out, clunk, 0.40, 0.90)
    out = add_room(out, 0.20, 0.50)
    return normalize(fade_edges(dc_block(out), 2.0, 40.0), 0.86)


def sfx_mach_lift_power():
    """Stage 2 elevator / lift relay engage chime + mechanical lock release."""
    n = int(0.58 * SR)
    out = zeros(n)
    chime = modal_ring(n, [(523.25, 0.45, 0.28, 0), (783.99, 0.40, 0.24, 0.2), (1046.5, 0.25, 0.20, 0.6)])
    mix_into(out, chime, 0.04, 0.85)
    relay = modal_ring(int(0.06 * SR), [(1800, 0.45, 0.010, 0), (3600, 0.30, 0.007, 0.9)])
    mix_into(out, relay, 0.0, 0.55)
    return normalize(fade_edges(dc_block(out), 1.0, 45.0), 0.78)


# ---------------------------------------------------------------------------
# CATEGORY 7: PLAYER DAMAGE, HEALTH, PICKUPS, SHOP, MINIGAMES, UI & EPILOGUE
# ---------------------------------------------------------------------------

def sfx_plr_hit():
    """Clean visceral tactical hit impact (replaces old meme clip)."""
    n = int(0.24 * SR)
    out = zeros(n)
    # Deep visceral chest thud
    mix_into(out, chirp_sine(int(0.15 * SR), 195.0, 46.0, 2.8, 1.25, 0.052, 0.0006), 0.0, 1.25)
    # Impact smack
    pn = pink_noise(int(0.12 * SR), 801)
    smack = biquad([pn[i] * env_exp(i / SR, 0.0005, 0.032) for i in range(len(pn))], "bp", 920.0, 0.8)
    mix_into(out, smack, 0.0, 0.95)
    out = saturate(out, 2.2)
    return normalize(fade_edges(dc_block(out), 0.5, 22.0), 0.88)


def sfx_plr_hit_electric():
    """Sharp electric shock jolt & skin-sizzle crackle."""
    n = int(0.30 * SR)
    out = zeros(n)
    rng = make_rng(811)
    ph = 0.0
    for i in range(n):
        t = i / SR
        ph += TAU * (115.0 + 40.0 * math.sin(t * 60.0)) / SR
        buzz = math.sin(ph) * 0.5 + math.sin(ph * 3.0) * 0.35 + math.sin(ph * 5.0) * 0.2
        crackle = rng.uniform(-1.0, 1.0) if rng.random() < 0.22 else 0.0
        out[i] = (buzz * 0.7 + crackle * 1.0) * env_exp(t, 0.001, 0.095)
    out = biquad(out, "hp", 180.0, 0.7)
    out = saturate(out, 2.2)
    return normalize(fade_edges(dc_block(out), 0.5, 25.0), 0.88)


def sfx_plr_armor_break():
    """Ballistic armor plates shattering & clattering."""
    n = int(0.48 * SR)
    out = zeros(n)
    mix_into(out, chirp_sine(int(0.16 * SR), 240.0, 58.0, 2.4, 1.0, 0.048, 0.0006), 0.0, 0.95)
    # Composite/ceramic crack + metallic plate scatter
    rng = make_rng(821)
    for k in range(7):
        off = k * 0.032 + rng.uniform(0.0, 0.02)
        f = rng.uniform(1100.0, 3800.0)
        sh = modal_ring(int(0.12 * SR), [(f, 0.5, 0.030, 0), (f * 1.63, 0.4, 0.022, 0.7), (f * 2.55, 0.25, 0.015, 1.4)])
        mix_into(out, sh, off, (1.0 - k * 0.1) * 0.65)
    wn = white_noise(int(0.14 * SR), 822)
    mix_into(out, biquad([wn[i] * env_exp(i / SR, 0.0005, 0.036) for i in range(len(wn))], "hp", 2000.0), 0.0, 0.85)
    out = saturate(out, 1.8)
    return normalize(fade_edges(dc_block(out), 0.5, 35.0), 0.90)


def sfx_plr_heal():
    """Medkit nanite-injector pneumatic hiss + warm ascending restorative triad."""
    n = int(0.68 * SR)
    out = zeros(n)
    # Pneumatic hypo-injector hiss
    wn = white_noise(int(0.22 * SR), 831)
    hiss = svf_sweep([wn[i] * env_exp(i / SR, 0.005, 0.065) for i in range(len(wn))], "bp", lambda u, t: 3200.0 - 1200.0 * u, q=1.5)
    mix_into(out, hiss, 0.0, 0.55)
    # Warm ascending restorative triad (C5 -> E5 -> G5)
    for off, freq in [(0.06, 523.25), (0.14, 659.25), (0.22, 783.99)]:
        m = int(0.38 * SR)
        note = [((math.sin(TAU * freq * (i / SR)) * 0.75 + math.sin(TAU * freq * 2.0 * (i / SR)) * 0.20)
                 * env_exp(i / SR, 0.012, 0.14)) for i in range(m)]
        mix_into(out, note, off, 0.65)
    out = add_room(out, 0.20, 0.5)
    return normalize(fade_edges(dc_block(out), 1.5, 50.0), 0.82)


def sfx_item_pickup():
    """Tactical supply/ammo pickup: crisp mag-snap + clean bright confirmation ping."""
    n = int(0.24 * SR)
    out = zeros(n)
    snap = modal_ring(int(0.05 * SR), [(2200, 0.45, 0.008, 0), (4400, 0.30, 0.006, 0.8)])
    mix_into(out, snap, 0.0, 0.55)
    for off, freq in [(0.02, 784.0), (0.075, 1174.66)]:
        m = int(0.14 * SR)
        tone = [(math.sin(TAU * freq * (i / SR)) * 0.8 + math.sin(TAU * freq * 2.0 * (i / SR)) * 0.16) * env_exp(i / SR, 0.003, 0.048) for i in range(m)]
        mix_into(out, tone, off, 0.72)
    return normalize(fade_edges(dc_block(out), 0.5, 18.0), 0.76)


def sfx_shop_purchase():
    """Field Shop purchase confirmed: mechanical latch + bright two-tone confirm chime."""
    n = int(0.38 * SR)
    out = zeros(n)
    latch = modal_ring(int(0.06 * SR), [(1800, 0.45, 0.010, 0), (3900, 0.35, 0.008, 0.7)])
    mix_into(out, latch, 0.0, 0.55)
    for off, freq in [(0.03, 659.25), (0.11, 987.77)]:
        m = int(0.24 * SR)
        tone = [(math.sin(TAU * freq * (i / SR)) * 0.75 + math.sin(TAU * freq * 2.0 * (i / SR)) * 0.22) * env_exp(i / SR, 0.005, 0.085) for i in range(m)]
        mix_into(out, tone, off, 0.75)
    return normalize(fade_edges(dc_block(out), 0.5, 25.0), 0.80)


def sfx_ui_click():
    """Subtle crisp tactical Gasalt UI button tap."""
    n = int(0.065 * SR)
    out = modal_ring(n, [(1650, 0.55, 0.008, 0), (3450, 0.45, 0.006, 0.9), (5800, 0.22, 0.004, 1.7)])
    return normalize(fade_edges(dc_block(out), 0.3, 8.0), 0.65)


def sfx_ui_alarm():
    """Security breach / ICE Breach / Signal Trace urgent dual-tone cybernetic klaxon."""
    n = int(0.92 * SR)
    out = zeros(n)
    # Two urgent descending-harmonic warning pulses
    for off in [0.0, 0.44]:
        m = int(0.36 * SR)
        ph = 0.0
        for i in range(m):
            t = i / SR
            f = 880.0 if t < 0.16 else 622.25
            ph += TAU * f / SR
            env = env_ad(t, 0.006, 0.28, 0.04)
            sig = math.sin(ph) * 0.60 + math.sin(ph * 2.0) * 0.25 + math.sin(ph * 3.0) * 0.15
            out[int(off * SR) + i] += sig * env
    out = saturate(out, 1.6)
    out = add_room(out, 0.22, 0.5)
    return normalize(fade_edges(dc_block(out), 1.0, 35.0), 0.86)


def sfx_ui_hack_rotate():
    """ICE Breach circuit node rotation: clean crisp mechanical-digital relay tick."""
    n = int(0.085 * SR)
    out = zeros(n)
    mix_into(out, modal_ring(n, [(1450, 0.5, 0.010, 0), (2950, 0.55, 0.008, 0.7), (5200, 0.3, 0.005, 1.5)]), 0.0, 0.85)
    mix_into(out, chirp_sine(int(0.04 * SR), 920.0, 1280.0, 1.0, 0.35, 0.014, 0.001), 0.004, 0.55)
    return normalize(fade_edges(dc_block(out), 0.4, 10.0), 0.72)


def sfx_ui_hack_lock():
    """Signal Trace carrier capture lock: sharp harmonic phase-lock ping."""
    n = int(0.28 * SR)
    out = zeros(n)
    mix_into(out, chirp_sine(int(0.10 * SR), 660.0, 1320.0, 1.4, 0.55, 0.045, 0.002), 0.0, 0.7)
    ring = modal_ring(n, [(880.0, 0.5, 0.10, 0), (1320.0, 0.55, 0.09, 0.5), (1760.0, 0.35, 0.07, 1.1)])
    mix_into(out, ring, 0.025, 0.8)
    return normalize(fade_edges(dc_block(out), 0.5, 22.0), 0.78)


def sfx_ui_hack_error():
    """Minigame error / wrong wire / missed lock: muted low electronic buzz-reject."""
    n = int(0.24 * SR)
    out = zeros(n)
    for off, f in [(0.0, 195.0), (0.095, 155.0)]:
        m = int(0.085 * SR)
        for i in range(m):
            t = i / SR
            env = env_ad(t, 0.003, 0.055, 0.018)
            sig = math.sin(TAU * f * t) * 0.6 + math.sin(TAU * f * 2.0 * t) * 0.3 + math.sin(TAU * f * 3.0 * t) * 0.18
            out[int(off * SR) + i] += sig * env
    out = biquad(out, "lp", 980.0, 0.8)
    return normalize(fade_edges(dc_block(out), 0.6, 18.0), 0.76)


def sfx_ui_repair_wire():
    """Field Repair wire/chip snap-in: tight electrical contact click + micro-spark."""
    n = int(0.16 * SR)
    out = zeros(n)
    snap = modal_ring(int(0.08 * SR), [(1920, 0.55, 0.012, 0), (3840, 0.45, 0.009, 0.6), (6200, 0.3, 0.006, 1.4)])
    mix_into(out, snap, 0.0, 0.85)
    wn = white_noise(int(0.06 * SR), 841)
    spark = biquad([wn[i] * env_exp(i / SR, 0.0005, 0.014) for i in range(len(wn))], "hp", 3400.0)
    mix_into(out, spark, 0.015, 0.55)
    mix_into(out, chirp_sine(int(0.08 * SR), 580.0, 960.0, 1.2, 0.32, 0.032, 0.002), 0.018, 0.50)
    return normalize(fade_edges(dc_block(out), 0.4, 15.0), 0.76)


def sfx_ui_repair_valve():
    """Field Repair mechanical valve turn: metallic ratchet turn + short pressure puff."""
    n = int(0.24 * SR)
    out = zeros(n)
    # 3 crisp ratchet teeth clicks
    for k in range(3):
        tk = modal_ring(int(0.045 * SR), [(1280 + k * 90, 0.55, 0.011, 0), (2650, 0.4, 0.008, 0.7)])
        mix_into(out, tk, k * 0.032, 0.75)
    # Brief pressurized steam puff
    pn = pink_noise(int(0.14 * SR), 851)
    puff = biquad([pn[i] * env_exp(i / SR, 0.008, 0.045) for i in range(len(pn))], "bp", 2200.0, 1.4)
    mix_into(out, puff, 0.055, 0.50)
    return normalize(fade_edges(dc_block(out), 0.5, 20.0), 0.76)


def sfx_ui_repair_crank():
    """Field Repair rotor hand-crank geared flywheel tick."""
    n = int(0.14 * SR)
    out = zeros(n)
    mix_into(out, modal_ring(int(0.07 * SR), [(640, 0.5, 0.018, 0), (1480, 0.45, 0.012, 0.6), (2920, 0.3, 0.008, 1.3)]), 0.0, 0.8)
    mix_into(out, chirp_sine(int(0.11 * SR), 220.0, 380.0, 1.2, 0.4, 0.045, 0.004), 0.01, 0.55)
    return normalize(fade_edges(dc_block(out), 0.5, 14.0), 0.72)


def sfx_ui_achievement():
    """Achievement unlocked: warm dignified amber-gold 3-note fanfare chord."""
    n = int(1.05 * SR)
    out = zeros(n)
    notes = [(0.0, 523.25, 0.42), (0.11, 659.25, 0.40), (0.22, 783.99, 0.46), (0.33, 1046.50, 0.55)]
    for off, freq, dec in notes:
        m = int(0.68 * SR)
        sig = [((math.sin(TAU * freq * (i / SR)) * 0.65
                 + math.sin(TAU * freq * 2.0 * (i / SR)) * 0.22
                 + math.sin(TAU * freq * 3.0 * (i / SR)) * 0.08)
                * env_exp(i / SR, 0.012, dec)) for i in range(m)]
        mix_into(out, sig, off, 0.55)
    out = add_room(out, 0.26, 0.6)
    return normalize(fade_edges(dc_block(out), 2.0, 80.0), 0.82)


def sfx_env_wind():
    """Stage 12 Epilogue quiet post-battle Jakarta wind (SEAMLESS LOOP)."""
    loop_sec = 4.0
    xfade_sec = 0.50
    n = int((loop_sec + xfade_sec) * SR)
    pn = pink_noise(n, 861)
    bn = brown_noise(n, 862)
    raw = [pn[i] * 0.72 + bn[i] * 0.45 for i in range(n)]
    out = svf_sweep(raw, "bp", lambda u, t: 240.0 + 170.0 * math.sin(TAU * (1.0 / loop_sec) * t) + 75.0 * math.sin(TAU * (2.0 / loop_sec) * t + 1.1), q=1.4)
    out = make_seamless_loop(out, int(loop_sec * SR))
    return normalize(out, 0.60)


def sfx_env_carrier_beep():
    """Stage 12 Epilogue outside-Java shortwave receiver carrier tone + subtle squelch tail."""
    n = int(0.42 * SR)
    out = zeros(n)
    # Clean 740 Hz shortwave carrier lock
    for i in range(int(0.32 * SR)):
        t = i / SR
        env = math.sin(math.pi * (t / 0.32)) ** 0.55
        out[i] = (math.sin(TAU * 740.0 * t) * 0.85 + math.sin(TAU * 1480.0 * t) * 0.12) * env
    # Subtle radio static squelch tail
    wn = white_noise(int(0.11 * SR), 871)
    sq = biquad([wn[i] * env_exp(i / SR, 0.004, 0.032) for i in range(len(wn))], "bp", 2200.0, 1.4)
    mix_into(out, sq, 0.28, 0.35)
    return normalize(fade_edges(dc_block(out), 2.0, 20.0), 0.76)


# ---------------------------------------------------------------------------
# Manifest & WAV Writer
# ---------------------------------------------------------------------------

GENERATORS = [
    # 1. Player weapons (base + upgraded tiers matching Lv0..4 and Lv3+ visual models)
    ("wpn_pistol", sfx_wpn_pistol),
    ("wpn_pistol_t2", sfx_wpn_pistol_t2),
    ("wpn_pistol_t3", sfx_wpn_pistol_t3),
    ("wpn_rifle", sfx_wpn_rifle),
    ("wpn_rifle_t2", sfx_wpn_rifle_t2),
    ("wpn_rifle_t3", sfx_wpn_rifle_t3),
    ("wpn_shotgun", sfx_wpn_shotgun),
    ("wpn_shotgun_t2", sfx_wpn_shotgun_t2),
    ("wpn_shotgun_t3", sfx_wpn_shotgun_t3),
    ("wpn_grenade_launcher", sfx_wpn_grenade_launcher),
    ("wpn_grenade_launcher_t2", sfx_wpn_grenade_launcher_t2),
    ("wpn_rocket_launcher", sfx_wpn_rocket_launcher),
    ("wpn_rocket_launcher_t2", sfx_wpn_rocket_launcher_t2),
    ("wpn_empty", sfx_wpn_empty),
    ("wpn_switch", sfx_wpn_switch),
    ("wpn_melee_swing", sfx_wpn_melee_swing),
    ("wpn_melee_hit", sfx_wpn_melee_hit),
    ("wpn_grenade_throw", sfx_wpn_grenade_throw),
    ("wpn_grenade_roll", sfx_wpn_grenade_roll),
    # 2. Enemy / vehicle / aerial weapons
    ("enemy_robot_shot", sfx_enemy_robot_shot),
    ("enemy_robot_shot_heavy", sfx_enemy_robot_shot_heavy),
    ("enemy_turret_shot", sfx_enemy_turret_shot),
    ("enemy_loco_grenade", sfx_enemy_loco_grenade),
    ("enemy_tank_mg", sfx_enemy_tank_mg),
    ("enemy_tank_cannon", sfx_enemy_tank_cannon),
    ("enemy_tank_mortar", sfx_enemy_tank_mortar),
    ("enemy_mortar_incoming", sfx_enemy_mortar_incoming),
    ("enemy_gunship_mg", sfx_enemy_gunship_mg),
    ("enemy_gunship_cannon", sfx_enemy_gunship_cannon),
    ("enemy_missile_launch", sfx_enemy_missile_launch),
    ("enemy_aircraft_mg", sfx_enemy_aircraft_mg),
    ("enemy_fighter_shot", sfx_enemy_fighter_shot),
    ("enemy_bomber_cannon", sfx_enemy_bomber_cannon),
    ("enemy_robot_bite", sfx_enemy_robot_bite),
    # 3. Boss special attacks
    ("boss_warden_rail", sfx_boss_warden_rail),
    ("boss_warden_stomp", sfx_boss_warden_stomp),
    ("boss_warden_burst", sfx_boss_warden_burst),
    ("boss_warden_sector", sfx_boss_warden_sector),
    ("boss_warden_whirlwind", sfx_boss_warden_whirlwind),
    ("boss_warden_weakpoint", sfx_boss_warden_weakpoint),
    ("boss_mahapatih_blade", sfx_boss_mahapatih_blade),
    ("boss_mahapatih_wave", sfx_boss_mahapatih_wave),
    ("boss_mahapatih_cannon", sfx_boss_mahapatih_cannon),
    ("boss_mahapatih_electric", sfx_boss_mahapatih_electric),
    ("boss_mahapatih_shutter", sfx_boss_mahapatih_shutter),
    ("boss_charge_dash", sfx_boss_charge_dash),
    # 4. Explosions & destruction
    ("exp_grenade", sfx_exp_grenade),
    ("exp_rocket", sfx_exp_rocket),
    ("exp_tank_blast", sfx_exp_tank_blast),
    ("exp_tank_explode", sfx_exp_tank_explode),
    ("exp_air_bomb", sfx_exp_air_bomb),
    ("exp_crate_break", sfx_exp_crate_break),
    ("exp_building_smash", sfx_exp_building_smash),
    # 5. Movement & footsteps
    ("move_footstep", sfx_move_footstep),
    ("move_footstep_land", sfx_move_footstep_land),
    ("move_dodge", sfx_move_dodge),
    ("move_robot_step", sfx_move_robot_step),
    # 6. Machines & engines (each distinct!)
    ("mach_helicopter", sfx_mach_helicopter),
    ("mach_gunship_rotor", sfx_mach_gunship_rotor),
    ("mach_tank_engine", sfx_mach_tank_engine),
    ("mach_tank_turret", sfx_mach_tank_turret),
    ("mach_tactical_vehicle", sfx_mach_tactical_vehicle),
    ("mach_train", sfx_mach_train),
    ("mach_locomotive", sfx_mach_locomotive),
    ("mach_aircraft_flight", sfx_mach_aircraft_flight),
    ("mach_aircraft_takeoff", sfx_mach_aircraft_takeoff),
    ("mach_fuel_pump", sfx_mach_fuel_pump),
    ("mach_generator_hum", sfx_mach_generator_hum),
    ("mach_generator_start", sfx_mach_generator_start),
    ("mach_fabricator_hum", sfx_mach_fabricator_hum),
    ("mach_fabricator_deploy", sfx_mach_fabricator_deploy),
    ("mach_fabricator_spawn", sfx_mach_fabricator_spawn),
    ("mach_server_hum", sfx_mach_server_hum),
    ("mach_door_open", sfx_mach_door_open),
    ("mach_door_close", sfx_mach_door_close),
    ("mach_lift_power", sfx_mach_lift_power),
    # 7. Player damage, health, pickups, shop, minigames, UI, epilogue
    ("plr_hit", sfx_plr_hit),
    ("plr_hit_electric", sfx_plr_hit_electric),
    ("plr_armor_break", sfx_plr_armor_break),
    ("plr_heal", sfx_plr_heal),
    ("item_pickup", sfx_item_pickup),
    ("shop_purchase", sfx_shop_purchase),
    ("ui_click", sfx_ui_click),
    ("ui_alarm", sfx_ui_alarm),
    ("ui_hack_rotate", sfx_ui_hack_rotate),
    ("ui_hack_lock", sfx_ui_hack_lock),
    ("ui_hack_error", sfx_ui_hack_error),
    ("ui_repair_wire", sfx_ui_repair_wire),
    ("ui_repair_valve", sfx_ui_repair_valve),
    ("ui_repair_crank", sfx_ui_repair_crank),
    ("ui_achievement", sfx_ui_achievement),
    ("env_wind", sfx_env_wind),
    ("env_carrier_beep", sfx_env_carrier_beep),
]


def write_wav(path, samples):
    pcm = bytearray(len(samples) * 2)
    pack_into = struct.pack_into
    for i, x in enumerate(samples):
        v = int(max(-1.0, min(1.0, x)) * 32767.0)
        pack_into("<h", pcm, i * 2, v)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm)


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    t0 = time.time()
    total_bytes = 0
    for name, fn in GENERATORS:
        samples = fn()
        path = os.path.join(OUT_DIR, f"{name}.wav")
        write_wav(path, samples)
        sz = os.path.getsize(path)
        total_bytes += sz
        rms = math.sqrt(sum(x * x for x in samples) / max(1, len(samples)))
        tag = "LOOP" if name in LOOP_KEYS else "1-SH"
        print(f"[{tag}] {name:26s} {len(samples)/SR:5.2f}s  rms={rms:.3f}  {sz/1024:6.1f} KB")
    elapsed = time.time() - t0
    print(f"\nGenerated {len(GENERATORS)} WAV files ({total_bytes / (1024*1024):.2f} MB) in {elapsed:.1f}s -> {OUT_DIR}")


if __name__ == "__main__":
    main()
