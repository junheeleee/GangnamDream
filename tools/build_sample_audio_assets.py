#!/usr/bin/env python3
"""Build release audio from licensed recordings and real-instrument samples.

This builder never creates a source waveform. It only decodes, edits, layers,
loops, and mixes recorded material. The external source libraries deliberately
stay outside the repository; the generated provenance manifest records every
source file and transform used by each shipping asset.
"""

from __future__ import annotations

import argparse
import array
import hashlib
import json
import math
import os
import random
import re
import shutil
import subprocess
import sys
import tempfile
import wave
from dataclasses import dataclass
from pathlib import Path
from typing import Any

def require_numpy() -> None:
    """Array-based mixes require NumPy; direct ffmpeg-only edits do not."""
    global np
    try:
        import numpy as np
    except ModuleNotFoundError:
        bundled = (
            Path.home()
            / ".cache/codex-runtimes/codex-primary-runtime/dependencies/python"
        )
        if bundled.is_dir():
            sys.path.insert(0, str(bundled))
        import numpy as np


ROOT = Path(__file__).resolve().parents[1]
AUDIO_DIR = ROOT / "assets" / "audio"
DEFAULT_SOURCE_ROOT = Path("/tmp/gangnam-audio-sources")
FFMPEG_CANDIDATES = (
    ROOT / "build/trailer-tools/imageio_ffmpeg/binaries/ffmpeg-macos-aarch64-v7.1",
    Path("/Applications/CapCut.app/Contents/Resources/ffmpeg"),
)
PHONE_KEYBOARD_NAME = "sfx_keyboard_phone.wav"
DRY_KEYBOARD_NAME = "sfx_keyboard_short.wav"
PHONE_KEYBOARD_FILTER = "highpass=f=300,lowpass=f=3200,volume=2dB"
SEOUL_SUBWAY_ONBOARD_NAME = "amb_seoul_subway_onboard.wav"
SEOUL_SUBWAY_ONBOARD_LAYER = "seoul_subway_onboard"
SEOUL_SUBWAY_ONBOARD_CLIP = "727111_5804333-hq.mp3"
SEOUL_SUBWAY_ONBOARD_SHA = "a84c41e1f0adac450274798ea920a6e4c1b54f508922d727b1c886be06d8c6e7"
DOCUMENT_SCAN_NAME = "sfx_document_scan.wav"
DOCUMENT_SCAN_LAYER = "document_scan"
DOCUMENT_SCAN_CLIP = "499182_printer_scan_hq.mp3"
DOCUMENT_SCAN_SOURCE_SHA = "6e9def558a2c86d3a27f9a3cc8f0156836d591ccd9eaa2f9a8d6357ad25b4d0f"
DOCUMENT_SCAN_OUTPUT_SHA = "14b341776333278712349cde9452799172afd12c500836dd15d4f8fda0b23f2f"
DOCUMENT_SCAN_FILTER = (
    "highpass=f=55,afade=t=in:st=0:d=0.025,"
    "afade=t=out:st=1.23:d=0.21,volume=7dB"
)
DOCUMENT_SCAN_TRANSFORM = (
    "public HQ preview 2.310-3.750s; mono PCM16/44.1kHz; "
    f"ffmpeg {DOCUMENT_SCAN_FILTER}; no added layers"
)
BALLPOINT_NAME = "sfx_pen_ballpoint.wav"
BALLPOINT_LAYER = "pen_ballpoint"
BALLPOINT_CLIP = "461806_9681705-hq.mp3"
BALLPOINT_SOURCE_SHA = "3db7418e0f61e629d38adf55e3c6b92e3892c0fd4df864cab2debfcbd43ec465"
BALLPOINT_OUTPUT_SHA = "88459bea210f28e0b5faf0685b5eb91caf0e356492df047b79646320ee188994"
BALLPOINT_FILTER = (
    "atrim=start=1:end=2,asetpts=PTS-STARTPTS,highpass=f=120,"
    "afade=t=in:st=0:d=0.015,afade=t=out:st=0.94:d=0.06,volume=20dB"
)
BALLPOINT_TRANSFORM = (
    "public HQ MP3 preview 1.000-2.000s; mono PCM16/44.1kHz; "
    f"ffmpeg {BALLPOINT_FILTER}; no added layers"
)


def write_phone_keyboard(ffmpeg: Path, dry: Path, destination: Path) -> None:
    """Filter the recorded master offline; no new source or generated sound."""
    with wave.open(str(dry), "rb") as source:
        if (source.getnchannels(), source.getsampwidth(), source.getframerate()) != (1, 2, 44100):
            raise ValueError("telephone keyboard input must be its mono PCM16/44.1kHz master")
        expected_bytes = source.getnframes() * source.getsampwidth()
    pcm = subprocess.run(
        [str(ffmpeg), "-nostdin", "-loglevel", "error", "-i", str(dry),
         "-af", PHONE_KEYBOARD_FILTER, "-f", "s16le", "-"],
        check=True, stdout=subprocess.PIPE,
    ).stdout
    if len(pcm) != expected_bytes:
        raise ValueError("telephone filtering changed the recorded duration")
    with wave.open(str(destination), "wb") as output:
        output.setparams((1, 2, 44100, 0, "NONE", "not compressed"))
        output.writeframes(pcm)


def _freesound_pack(
    provider: str,
    title: str,
    sound_id: int,
    source_type: str,
) -> dict[str, Any]:
    return {
        "root": "freesound/extracted",
        "provider": provider,
        "title": title,
        "source_type": source_type,
        "license": "CC0 1.0",
        "license_url": "https://creativecommons.org/publicdomain/zero/1.0/",
        "source_url": f"https://freesound.org/s/{sound_id}/",
        "attribution_required": False,
    }


PACKS: dict[str, dict[str, Any]] = {
    "sonniss_gdc_2026": {
        "root": "sonniss-2026/extracted",
        "provider": "Sonniss",
        "title": "GDC 2026 Game Audio Bundle",
        "source_type": "field_recording",
        "license": "Sonniss GDC Game Audio Bundle License",
        "license_url": "https://sonniss.com/gdc-bundle-license/",
        "source_url": "https://gdc.sonniss.com/",
        "attribution_required": False,
    },
    "owlish_cc0": {
        "root": "owlish/extracted",
        "provider": "OwlishMedia",
        "title": "Owlish Media Sound Effects",
        "source_type": "field_recording",
        "license": "CC0 1.0",
        "license_url": "https://creativecommons.org/publicdomain/zero/1.0/",
        "source_url": "https://opengameart.org/content/sound-effects-pack",
        "attribution_required": False,
    },
    "kenney_casino_cc0": {
        "root": "kenney/extracted",
        "provider": "Kenney Vleugels",
        "title": "Casino Audio 1.1",
        "source_type": "object_recording",
        "license": "CC0 1.0",
        "license_url": "https://creativecommons.org/publicdomain/zero/1.0/",
        "source_url": "https://lpc.opengameart.org/content/54-casino-sound-effects-cards-dice-chips",
        "attribution_required": False,
    },
    "horse_gallop": {
        "root": "horse/extracted",
        "provider": "congusbongus (pack curator); per-file creators in credits.txt",
        "title": "Horse gallop on different surfaces",
        "source_type": "field_recording",
        "license": "Mixed CC0 1.0 / CC BY 4.0 (per-file credits)",
        "license_url": "https://opengameart.org/content/horse-gallop-on-different-surfaces",
        "source_url": "https://opengameart.org/content/horse-gallop-on-different-surfaces",
        "attribution_required": True,
        "license_scope": "mixed_per_file",
    },
    "salamander_piano": {
        "root": "salamander/SalamanderGrandPianoV3_44.1khz16bit/44.1khz16bit",
        "provider": "Alexander Holm",
        "title": "Salamander Grand Piano V3 (Yamaha C5)",
        "source_type": "real_instrument_sample",
        "license": "CC BY 3.0",
        "license_url": "https://creativecommons.org/licenses/by/3.0/",
        "source_url": "https://sfzlab.github.io/sfz-website/instruments/alexander-holm/salamander-grand-piano/",
        "attribution_required": True,
    },
    "unicae_keyboard_cc0": {
        "root": "keyboard/extracted",
        "provider": "unicaegames",
        "title": "Keyboard Soundpack #1",
        "source_type": "object_recording",
        "license": "CC0 1.0",
        "license_url": "https://creativecommons.org/publicdomain/zero/1.0/",
        "source_url": "https://opengameart.org/content/keyboard-soundpack-1-typing-and-single-keystrokes",
        "attribution_required": False,
    },
    "tinyworlds_siren_cc0": {
        "root": "siren",
        "provider": "TinyWorlds",
        "title": "Storm & Siren",
        "source_type": "field_recording",
        "license": "CC0 1.0",
        "license_url": "https://creativecommons.org/publicdomain/zero/1.0/",
        "source_url": "https://lpc.opengameart.org/content/storm-siren",
        "attribution_required": False,
    },
    "qubodup_crash_cc0": {
        "root": "crash",
        "provider": "qubodup",
        "title": "Crash Collision",
        "source_type": "object_recording",
        "license": "CC0 1.0",
        "license_url": "https://creativecommons.org/publicdomain/zero/1.0/",
        "source_url": "https://opengameart.org/content/crash-collision",
        "attribution_required": False,
    },
    "freesound_cafe_door_bell_cc0": _freesound_pack(
        "3bagbrew", "shop_door_bell.wav", 57743, "field_recording"
    ),
    "freesound_barcode_cc0": _freesound_pack(
        "Eirikr", "barcode-reader.wav", 185888, "object_recording"
    ),
    "freesound_bus_cc0": _freesound_pack(
        "unreadpages", "Bus sound.wav", 338212, "field_recording"
    ),
    "freesound_seoul_subway_cc0": _freesound_pack(
        "dmsb11", "airport line subway journey in Seoul", 727111, "field_recording"
    ),
    "freesound_wedding_applause_cc0": _freesound_pack(
        "giovannapaludetto",
        "Wedding Applause Cheerfully.aif",
        414292,
        "field_recording",
    ),
    "freesound_casino_cc0": _freesound_pack(
        "DylanTheFish", "Casino Ambiance.wav", 443455, "field_recording"
    ),
    "freesound_slot_cc0": _freesound_pack(
        "aghirlandaio", "slot machine reels sound.m4a", 415074, "object_recording"
    ),
    "freesound_roulette_cc0": _freesound_pack(
        "takecoins", "spin_sound.wav", 588351, "object_recording"
    ),
    "freesound_apartment_cc0": _freesound_pack(
        "cMilan", "Apartment Room Tone.wav", 426767, "field_recording"
    ),
    "freesound_wedding_room_cc0": _freesound_pack(
        "ecfike",
        "Crowd at Wedding Reception Ambience.wav",
        133819,
        "field_recording",
    ),
    "freesound_office_cc0": _freesound_pack(
        "mzui",
        "Room Tone Office Quiet Distant Traffic.wav",
        135097,
        "field_recording",
    ),
    "freesound_convenience_cc0": _freesound_pack(
        "JohnsonBrandEditing",
        "Convenience Store Interior Ambiance",
        244309,
        "field_recording",
    ),
    "freesound_gym_cc0": _freesound_pack(
        "Pfannkuchn",
        "Fitness studio / Gym ambience. Weights and equipment.",
        360629,
        "field_recording",
    ),
    "freesound_hospital_cc0": _freesound_pack(
        "Kinoton", "Room Tone, Empty Hospital", 670070, "field_recording"
    ),
    "freesound_queue_chime_cc0": _freesound_pack(
        "LG",
        "20231229 - Duisburg station announcement ding dong",
        718032,
        "field_recording",
    ),
    "freesound_document_scan_cc0": _freesound_pack(
        "16F_Panska_TisonD",
        "22_printer, scan.WAV",
        499182,
        "object_recording",
    ),
    "bigsoundbank_0179": {
        "root": "bigsoundbank",
        "provider": "BigSoundBank / Joseph SARDIN",
        "title": "Steps (slipper on tiling) [0179]",
        "source_type": "object_recording",
        "license": "CC0 1.0",
        "license_url": "https://creativecommons.org/publicdomain/zero/1.0/",
        "source_url": "https://bigsoundbank.com/steps-slipper-on-tiling-s0179.html",
        "attribution_required": False,
    },
    "freesound_ballpoint_cc0": _freesound_pack(
        "15GPanskaZacekSamuel", "10_Writing.wav", 461806, "object_recording"
    ),
}


def _sonniss(folder: str, filename: str) -> tuple[str, str]:
    return "sonniss_gdc_2026", f"{folder}/{filename}"


SOURCES: dict[str, tuple[str, str]] = {
    "slipper_steps": ("bigsoundbank_0179", "0179.wav"),
    BALLPOINT_LAYER: ("freesound_ballpoint_cc0", BALLPOINT_CLIP),
    SEOUL_SUBWAY_ONBOARD_LAYER: ("freesound_seoul_subway_cc0", SEOUL_SUBWAY_ONBOARD_CLIP),
    "clock": ("owlish_cc0", "Ambience/loopable-ticking-clock.wav"),
    "crickets": ("owlish_cc0", "Ambience/night-crickets-ambience-on-rural-property.wav"),
    "blanket_1": ("owlish_cc0", "Cloth, Rustle/320137__owlstorm__blanket-movement-1.wav"),
    "blanket_2": ("owlish_cc0", "Cloth, Rustle/320138__owlstorm__blanket-movement-2.wav"),
    "blanket_3": ("owlish_cc0", "Cloth, Rustle/320141__owlstorm__blanket-movement-3.wav"),
    "blanket_4": ("owlish_cc0", "Cloth, Rustle/320142__owlstorm__blanket-movement-4.wav"),
    "foot_hard_1": ("owlish_cc0", "Footsteps/hard-footstep1.wav"),
    "foot_hard_2": ("owlish_cc0", "Footsteps/hard-footstep2.wav"),
    "foot_hard_3": ("owlish_cc0", "Footsteps/hard-footstep3.wav"),
    "foot_hard_4": ("owlish_cc0", "Footsteps/hard-footstep4.wav"),
    "foot_women_1": ("owlish_cc0", "Footsteps/Womens_shoes_1.wav"),
    "foot_reverb": ("owlish_cc0", "Footsteps/reverb_step_1.wav"),
    "cough_2": ("owlish_cc0", "Human/cough2.wav"),
    "impact_tap": ("owlish_cc0", "Impacts/tap.wav"),
    "impact_clamour": ("owlish_cc0", "Impacts/clamour3.wav"),
    "paper_page": ("owlish_cc0", "Paper/pageturn1.wav"),
    "paper_page_2": ("owlish_cc0", "Paper/pageturn2.wav"),
    "paper_crumple": ("owlish_cc0", "Paper/crumples1.wav"),
    "pencil": ("owlish_cc0", "Paper/pencil-scratch-1.wav"),
    "phone_vibrate": ("owlish_cc0", "Technology/Phone_vibrate.wav"),
    "phone_ring": ("owlish_cc0", "Technology/Phonering-otherend.wav"),
    "mouse_clicks": ("owlish_cc0", "Technology/mouse-clicks-scrolls.wav"),
    "water_pour": ("owlish_cc0", "Water/tap-water-1.wav"),
    "tap_water_2": ("owlish_cc0", "Water/tap-water-2.wav"),
    "kettle": ("owlish_cc0", "Water/kettle-boil.wav"),
    "solo_clap": ("owlish_cc0", "Human/solo-clap.wav"),
    "typing": ("unicae_keyboard_cc0", "Human Typing/human_vel-004.wav"),
    "keypress": ("unicae_keyboard_cc0", "Single Keys/keypress-012.wav"),
    "casino_card_shuffle": ("kenney_casino_cc0", "Audio/card-shuffle.ogg"),
    "casino_card_place": ("kenney_casino_cc0", "Audio/card-place-2.ogg"),
    "casino_card_slide": ("kenney_casino_cc0", "Audio/card-slide-4.ogg"),
    "casino_card_fan": ("kenney_casino_cc0", "Audio/card-fan-1.ogg"),
    "casino_chip_lay": ("kenney_casino_cc0", "Audio/chip-lay-2.ogg"),
    "casino_chips": ("kenney_casino_cc0", "Audio/chips-handle-3.ogg"),
    "casino_chips_collide": ("kenney_casino_cc0", "Audio/chips-collide-2.ogg"),
    "casino_dice_shake": ("kenney_casino_cc0", "Audio/dice-shake-2.ogg"),
    "casino_dice_throw": ("kenney_casino_cc0", "Audio/dice-throw-2.ogg"),
    "horse_ground": ("horse_gallop", "ground.mp3"),
    "horse_grass": ("horse_gallop", "grass.mp3"),
    "civil_siren": ("tinyworlds_siren_cc0", "storm_3_siren.ogg"),
    "bicycle_crash": ("qubodup_crash_cc0", "qubodup-crash.ogg"),
    "paper_a4": _sonniss(
        "Cinematic Sound Design - Paper Foley",
        "A4 Printing Paper Rattle Page Turn Tail.wav",
    ),
    "paper_book": _sonniss(
        "Cinematic Sound Design - Paper Foley",
        "Encyclopedia Glossy Page Turn Muted.wav",
    ),
    "analog_click": _sonniss(
        "Epic Stock Media - Board Game - Sound Set Kit for Tabletop and Digital Games",
        "UIClick_UI Button Analog Vintage Double Click Neutral Dry Press 11_ESM_BG.wav",
    ),
    "board_reset": _sonniss(
        "Epic Stock Media - Board Game - Sound Set Kit for Tabletop and Digital Games",
        "GAMEBoard_Event Board Reset Organic Multiple Pieces Wood Small 02_ESM_BG.wav",
    ),
    "board_piece": _sonniss(
        "Epic Stock Media - Board Game - Sound Set Kit for Tabletop and Digital Games",
        "GAMEBoard_Game Play Piece Action Organic Connect Dots Fall Bounce 04_ESM_BG.wav",
    ),
    "coin_flip": _sonniss(
        "Cinematic Sound Design - Hybrid Game & UI Elements",
        "Foley Coin Flip Single Fast.wav",
    ),
    "latch": _sonniss(
        "Epic Stock Media - HD Lock And Mechanism Sound Design Kit",
        "MECHLtch_Click Deep Mechanism Latch Button Nearfield Thunk 02_ESM_HDLM.wav",
    ),
    "counting_machine": _sonniss(
        "Epic Stock Media - HD Lock And Mechanism Sound Design Kit",
        "MACHMech_Mechanism Counting Machine Interact Loose Container Short 01_ESM_HDLM.wav",
    ),
    "tape_measure": _sonniss(
        "Epic Stock Media - HD Lock And Mechanism Sound Design Kit",
        "MECHMisc_Tool Tape Measure Pull Retract Spring Slide Spin Long 07_ESM_HDLM.wav",
    ),
    "light_switch": _sonniss(
        "InMotionAudio - USA Hotel",
        "MECHClik_USALightSwitch_On05_InMotionAudio_USAHotel.wav",
    ),
    "door": _sonniss(
        "InMotionAudio - USA Hotel",
        "DOORMetl_StairWellDoor01_InMotionAudio_USAHotel.wav",
    ),
    "radio_wheel": _sonniss(
        "Sonic Bat - Vintage Radio",
        "SBvr_Mode Select Wheel 006.wav",
    ),
    "thermometer_beep": _sonniss(
        "InMotionAudio - Medical Thermometer",
        "BEEPMed_Thermometer_Beep11_InMotionAudio_MedicalThermometer.wav",
    ),
    "car_door": _sonniss(
        "SoundBits - Cars - Mad Mustang Mercury",
        "VEHDoor_Car Foley Car Door Open and Close Exterior 04 Perspective A_SNDBTS_CRS-MMM.wav",
    ),
    "traffic": _sonniss(
        "SoundBits - Pass-By - Trains, Trucks & Cars 2",
        "AMBTraf_Traffic Multiple Cars Passing By 25_SNDBTS_PB-TTC2.wav",
    ),
    "truck_pass": _sonniss(
        "SoundBits - Pass-By - Trains, Trucks & Cars 2",
        "VEHFrght_Freight Truck Pass By 22_SNDBTS_PB-TTC2.wav",
    ),
    "train_pass": _sonniss(
        "Epic Stock Media - Public Spaces - Basic Transportation Sounds",
        "TRNElec_Electric Train Passby 02 Long Subway Slow_ESM_CPS.wav",
    ),
    "car_interior_1": _sonniss(
        "InMotionAudio - Car Interior Driving Ambience",
        "VEHCar_TownDrivingAmbience06_InMotionAudio_CarInteriorDrivingAmbience.wav",
    ),
    "car_interior_2": _sonniss(
        "InMotionAudio - Car Interior Driving Ambience",
        "VEHCar_TownDrivingAmbience13_InMotionAudio_CarInteriorDrivingAmbience.wav",
    ),
    "electric_hum": _sonniss(
        "344 Audio - East Coast America Vol. 1",
        "AMBSubn_Electricity Hum, Lightbulb,  Coil Pickup 01_344 Audio_East Coast America.wav",
    ),
    "fridge_hum": _sonniss(
        "Jake Fielding - Fridge Hums Vol.2",
        "MACHAppl_Deep Fridge Hum, Buzz, Electric Tone, Deep_Jake Fielding_Fridge Hums Pt2.wav",
    ),
    "fridge_rhythm": _sonniss(
        "Jake Fielding - Fridge Hums Vol.2",
        "MACHAppl_Rhythmic Electric Fridge Hum, Buzz, Static,_Jake Fielding_Fridge Hums Pt2.wav",
    ),
    "rain_city": _sonniss(
        "The Noisery - City Rain",
        "RAINConc_Rain Medium Exterior Splatter City Traffic 6_The Noisery_City Rain.wav",
    ),
    "rain_window": _sonniss(
        "The Noisery - City Rain",
        "RAINInt_Rain Light Interior Hail Storm_The Noisery_City Rain.wav",
    ),
    "storm_city": _sonniss(
        "Sonic Bat - Stormy Night Ambience",
        "SBsna_City Block Square Storm 003.wav",
    ),
    "city_day": _sonniss(
        "Epic Stock Media - Public Spaces - Urban Life Exteriors",
        "AMBTown_City Courtyard Calm Street Distant Traffic Children Playing 03_ESM_CPS.wav",
    ),
    "city_night": _sonniss(
        "Epic Stock Media - Public Spaces - Urban Life Exteriors",
        "AMBUrbn_City Nightlife Ext Street In Reutersplatz German Walla Traffic 01_ESM_CPS.wav",
    ),
    "city_park": _sonniss(
        "Epic Stock Media - Public Spaces - Storms Lakes Parks and Rural Nature Exteriors",
        "AMBPark_Berlin City Humboldthain Park Strong Wind On Trees Foliage Traffic Wash 03_ESM_CPS.wav",
    ),
    "metro_hall": _sonniss(
        "Epic Stock Media - Public Spaces - Crowds Walla and Everyday Ambiences",
        "AMBPubl_Metro Station Entrance Hall Dings Walla Footsteps 01 Women Shopping_ESM_CPS.wav",
    ),
    "train_interior_1": _sonniss(
        "InMotionAudio - The Commute",
        "AMBTran_TrainInterior09_InMotionAudio_UKTrainInteriorAmbience.wav",
    ),
    "train_interior_2": _sonniss(
        "InMotionAudio - The Commute",
        "AMBTran_TrainInterior12_InMotionAudio_UKTrainInteriorAmbience.wav",
    ),
    "bar_walla": _sonniss(
        "Sonic Bat - Bars & Restaurants Ambience",
        "SBbra_Bar E 001.wav",
    ),
    "food_court": _sonniss(
        "Sonic Bat - Bars & Restaurants Ambience",
        "SBbra_Shopping Mall Food Court B 001.wav",
    ),
    "restaurant_walla": _sonniss(
        "Jake Fielding - British Walla and Crowd",
        "CRWDWalla_Pub Walla Atmos, Restaurant, Liverpool, Scouse,_Jake Fielding_11.wav",
    ),
    "public_crowd": _sonniss(
        "Epic Stock Media - Public Spaces - Crowds Walla and Everyday Ambiences",
        "AMBPubl_Cruise Ship Walla Distant Adults Children Laughing Screaming 4_ESM_CPS.wav",
    ),
    "sports_crowd": _sonniss(
        "Sonic Bat - Volleyball Match Ambience",
        "SBvma_Feminine League Match 017.wav",
    ),
    "sports_crowd_2": _sonniss(
        "Sonic Bat - Volleyball Match Ambience",
        "SBvma_Masculine Regional Match 005.wav",
    ),
    "pool_crowd": _sonniss(
        "Sonic Bat - Swimming Pool Ambience",
        "SBspa_Water Polo Feminine League Match Presentation 001.wav",
    ),
    "meadow": _sonniss(
        "Just Sound Effects - Highlands of Norway",
        "AMBSwmp_Meadow Pipits calling many Insects humming Wind blowing through Grass_JSE_HoN_Stereo.wav",
    ),
    "waves_soft": _sonniss(
        "Just Sound Effects - Rocky Coast of Norway",
        "WATRWave_Soft Waves Cliffs_JSE_RCoN_Stereo.wav",
    ),
    "waves_medium": _sonniss(
        "Just Sound Effects - Rocky Coast of Norway",
        "WATRWave_Medium Waves at Pebble Beach_JSE_RCoN_Stereo.wav",
    ),
    "chimney_wind": _sonniss(
        "InMotionAudio - Chimney Wind",
        "WINDInt_ChimneyWind05_InMotionAudio_ChimneyWind.wav",
    ),
    "fireworks_distant": _sonniss(
        "Sonic Bat - Fireworks Ambience",
        "SBfa_Distant Fireworks 005.wav",
    ),
    "fireworks_near": _sonniss(
        "Sonic Bat - Fireworks Ambience",
        "SBfa_Fireworks 001.wav",
    ),
    "casino_shuffler": _sonniss(
        "344 Audio - Casino Cards Vol. 1",
        "GAMECas_Automatic Shuffler, Shuffling 1_344 Audio_Casino Cards Vol 1.wav",
    ),
    "casino_deal": _sonniss(
        "344 Audio - Casino Cards Vol. 1",
        "GAMECas_Dealing 3_344 Audio_Casino Cards Vol 1.wav",
    ),
    "casino_pickup": _sonniss(
        "344 Audio - Casino Cards Vol. 1",
        "GAMECas_Pick Up Multiple Cards At Once 5_344 Audio_Casino Cards Vol 1.wav",
    ),
    "cafe_door_bell": ("freesound_cafe_door_bell_cc0", "57743_571436-hq.mp3"),
    "barcode_reader": (
        "freesound_barcode_cc0",
        "185888_barcode_reader_hq.mp3",
    ),
    "bus_arrival": (
        "freesound_bus_cc0",
        "338212_bus_arrival_hq.mp3",
    ),
    "wedding_applause": (
        "freesound_wedding_applause_cc0",
        "414292_wedding_applause_hq.mp3",
    ),
    "casino_room": (
        "freesound_casino_cc0",
        "443455_casino_ambience_hq.mp3",
    ),
    "slot_reels": (
        "freesound_slot_cc0",
        "415074_slot_reels_hq.mp3",
    ),
    "roulette_spin": (
        "freesound_roulette_cc0",
        "588351_roulette_spin_hq.mp3",
    ),
    "apartment_room": (
        "freesound_apartment_cc0",
        "426767_apartment_room_tone_hq.mp3",
    ),
    "wedding_room": (
        "freesound_wedding_room_cc0",
        "133819_wedding_reception_hq.mp3",
    ),
    "office_room": (
        "freesound_office_cc0",
        "135097_office_room_tone_hq.mp3",
    ),
    "queue_ding_dong": (
        "freesound_queue_chime_cc0",
        "718032_announcement_ding_dong_hq.mp3",
    ),
    DOCUMENT_SCAN_LAYER: (
        "freesound_document_scan_cc0",
        DOCUMENT_SCAN_CLIP,
    ),
    "convenience_room": (
        "freesound_convenience_cc0",
        "244309_convenience_store_hq.mp3",
    ),
    "gym_room": (
        "freesound_gym_cc0",
        "360629_gym_ambience_hq.mp3",
    ),
    "hospital_room": (
        "freesound_hospital_cc0",
        "670070_hospital_room_hq.mp3",
    ),
}

SOURCE_LICENSE_RECORDS: dict[tuple[str, str], dict[str, Any]] = {
    ("bigsoundbank_0179", "0179.wav"): {
        k: v for k, v in PACKS["bigsoundbank_0179"].items() if k != "root"
    },
    ("horse_gallop", "ground.mp3"): {
        "provider": "D4XX",
        "title": "Single Horse Galopp",
        "license": "CC0 1.0",
        "license_url": "https://creativecommons.org/publicdomain/zero/1.0/",
        "source_url": "https://freesound.org/people/D4XX/sounds/564628/",
        "attribution_required": False,
    },
}


@dataclass(frozen=True)
class Layer:
    source: str
    gain_db: float = 0.0
    start: float = 0.0
    highpass: int = 35
    lowpass: int = 10500


@dataclass(frozen=True)
class TimedLayer:
    source: str
    at: float
    duration: float
    gain_db: float = 0.0
    start: float = 0.0
    highpass: int = 35
    lowpass: int = 10500


def L(source: str, gain: float = 0.0, start: float = 0.0,
      highpass: int = 35, lowpass: int = 10500) -> Layer:
    return Layer(source, gain, start, highpass, lowpass)


def T(source: str, at: float, duration: float, gain: float = 0.0,
      start: float = 0.0, highpass: int = 35,
      lowpass: int = 10500) -> TimedLayer:
    return TimedLayer(source, at, duration, gain, start, highpass, lowpass)


AMBIENCE_RECIPES: dict[str, list[Layer]] = {
    "amb_goshiwon_room.wav": [
        L("apartment_room", -9, 1, 45, 5200),
        L("fridge_hum", -8, 8, 35, 5200),
        L("clock", -22, 2, 90, 6000),
    ],
    "amb_goshiwon_hallway.wav": [
        L("apartment_room", -8, 3, 55, 4800),
        L("electric_hum", -12, 8, 40, 4300),
        L("fridge_hum", -15, 10, 50, 3800),
    ],
    "amb_family_home.wav": [
        L("apartment_room", -4, 0, 40, 7000),
        L("clock", -20, 7, 90, 6500),
    ],
    "amb_rain_room.wav": [L("rain_window", -2, 12, 60, 10000), L("fridge_hum", -15, 22, 35, 5000)],
    "amb_seoul_rain.wav": [L("rain_city", 0, 26, 45, 11000), L("traffic", -12, 4, 70, 6500)],
    "amb_hangang_riverside.wav": [L("waves_soft", -2, 20, 45, 9500), L("city_park", -12, 41, 80, 6500)],
    "amb_office_room.wav": [L("office_room", -2, 7, 45, 7600), L("typing", -21, 0, 150, 7000)],
    "amb_casino_floor.wav": [L("casino_room", -2, 84, 80, 7200), L("casino_shuffler", -19, 0, 120, 7500)],
    "amb_seoul_street.wav": [L("city_night", -2, 68, 55, 6500), L("traffic", -10, 16, 80, 7000)],
    "amb_subway_platform.wav": [L("metro_hall", -1, 24, 60, 7500), L("train_pass", -10, 8, 45, 7500)],
    "amb_racetrack_crowd.wav": [L("sports_crowd", -2, 112, 70, 7000), L("horse_ground", -18, 0, 90, 6500)],
    "amb_cafe_room.wav": [L("bar_walla", -3, 94, 100, 5200)],
    "amb_pc_bang.wav": [L("electric_hum", -7, 13, 45, 6500), L("typing", -14, 0, 150, 7800)],
    "amb_gym_room.wav": [L("gym_room", -2, 41, 65, 7600)],
    "amb_convenience_store.wav": [L("fridge_rhythm", -2, 15, 40, 6500)],
    "amb_hagwon_street.wav": [L("city_day", -3, 73, 60, 7000), L("traffic", -13, 30, 90, 6500)],
    "amb_school_hall.wav": [L("office_room", -7, 21, 80, 5200), L("foot_women_1", -20, 0, 110, 6500)],
    "amb_public_office.wav": [L("office_room", -3, 33, 55, 6200), L("electric_hum", -18, 17, 40, 4800)],
    "amb_jjimjilbang.wav": [L("pool_crowd", -9, 123, 120, 5000), L("water_pour", -20, 0, 180, 6500)],
    "amb_cherry_blossom.wav": [L("city_park", -2, 23, 65, 8500), L("city_day", -14, 91, 100, 6000)],
    "amb_saju_cafe.wav": [L("restaurant_walla", -8, 24, 140, 4200), L("clock", -19, 3, 100, 6500)],
    "amb_military_gate.wav": [L("city_park", -7, 88, 65, 7500), L("chimney_wind", -8, 10, 70, 7000)],
    "amb_company_dinner.wav": [L("bar_walla", -2, 238, 100, 5200)],
    "amb_heatwave_city.wav": [L("city_day", -2, 119, 60, 7500), L("crickets", -17, 10, 140, 7500)],
    "amb_fine_dust_city.wav": [L("city_night", -6, 116, 70, 4800), L("traffic", -11, 39, 90, 5200)],
    "amb_highway_traffic.wav": [L("traffic", -2, 5, 55, 9000), L("car_interior_2", -10, 7, 40, 6500)],
    "amb_open_chat_room.wav": [L("electric_hum", -4, 3, 35, 5600), L("keypress", -24, 0, 150, 7500)],
    "amb_library_room.wav": [L("electric_hum", -10, 16, 35, 4800), L("paper_book", -22, 0, 140, 7000)],
    "amb_oneroom_room.wav": [L("apartment_room", -5, 2, 45, 6200), L("fridge_rhythm", -11, 33, 35, 5000)],
    "amb_apartment_room.wav": [L("apartment_room", -2, 0, 40, 7200)],
    "amb_summer_night.wav": [L("crickets", -1, 12, 100, 9000), L("city_night", -17, 81, 100, 5000)],
    "amb_winter_wind.wav": [L("chimney_wind", -1, 6, 55, 8500), L("city_night", -20, 31, 120, 4200)],
    "amb_wedding_hall.wav": [L("wedding_room", -2, 8, 90, 6400)],
    "amb_hospital_room.wav": [L("hospital_room", -2, 34, 40, 6500)],
    "amb_seaside.wav": [L("waves_medium", -1, 16, 40, 10000), L("meadow", -18, 64, 130, 6500)],
    "amb_amusement_park.wav": [L("public_crowd", -4, 72, 100, 6200), L("city_park", -13, 39, 100, 6500)],
    "amb_car_interior.wav": [L("car_interior_1", -1, 9, 35, 8500)],
    "amb_night_bus.wav": [L("car_interior_2", -2, 19, 35, 7200), L("city_night", -20, 126, 160, 4000)],
    "amb_train_interior.wav": [L("train_interior_1", -1, 8, 35, 8500), L("train_interior_2", -11, 18, 80, 5500)],
    "amb_human_street.wav": [L("city_day", -3, 127, 160, 3600)],
    "amb_human_cafe.wav": [L("restaurant_walla", -2, 46, 180, 3200)],
    "amb_human_casino.wav": [L("casino_room", -2, 154, 150, 4200)],
    "amb_human_racetrack.wav": [L("sports_crowd_2", -2, 148, 120, 4200)],
    "amb_human_wedding.wav": [L("wedding_room", -2, 22, 140, 4200)],
    "amb_human_transit.wav": [L("train_interior_2", -2, 22, 110, 3800)],
    "amb_human_leisure.wav": [L("public_crowd", -3, 98, 140, 3900)],
    "amb_human_convenience.wav": [L("convenience_room", -2, 8, 130, 4300)],
}


SPARSE_AMBIENCE_RECIPES: dict[str, list[TimedLayer]] = {
    # A goshiwon is not a public concourse. This bed is mostly silence, with
    # short, low-passed traces that can plausibly cross a thin wall.
    "amb_human_thin_wall.wav": [
        T("blanket_3", 2.6, 1.35, -10, 0.15, 90, 1450),
        T("cough_2", 7.8, 1.10, -16, 0.00, 120, 1050),
        T("tap_water_2", 11.2, 2.40, -13, 0.20, 100, 1250),
        T("foot_reverb", 15.0, 1.10, -14, 0.00, 110, 1300),
    ],
    "amb_human_public_interior.wav": [
        T("paper_page_2", 2.2, 1.10, -13, 0.00, 120, 3600),
        T("foot_reverb", 6.9, 1.20, -10, 0.00, 100, 3300),
        T("blanket_4", 11.3, 1.15, -15, 0.10, 130, 3000),
        T("cough_2", 14.7, 1.00, -16, 0.00, 140, 2600),
    ],
}


SFX_RECIPES: dict[str, dict[str, Any]] = {
    "sfx_click.wav": {"layers": [L("casino_card_place")], "max": 0.18, "db": -23},
    "sfx_close.wav": {"layers": [L("latch")], "max": 0.28, "db": -21},
    "sfx_open_modal.wav": {"layers": [L("paper_book")], "max": 0.34, "db": -24},
    "sfx_tab_open.wav": {"layers": [L("casino_card_slide")], "max": 0.22, "db": -24},
    "sfx_month.wav": {"layers": [L("paper_page")], "max": 0.75, "db": -22},
    "sfx_money_gain.wav": {"layers": [L("coin_flip")], "max": 0.52, "db": -21},
    "sfx_money_loss.wav": {"layers": [L("board_piece")], "max": 0.52, "db": -21},
    "sfx_money_big.wav": {"layers": [L("casino_chips_collide")], "max": 0.85, "db": -20},
    "sfx_buy.wav": {"layers": [L("casino_chip_lay")], "max": 0.30, "db": -22},
    "sfx_sell.wav": {"layers": [L("casino_card_slide")], "max": 0.32, "db": -22},
    "sfx_stat_up.wav": {"layers": [L("paper_page")], "max": 0.30, "db": -25},
    "sfx_stat_down.wav": {"layers": [L("paper_crumple")], "max": 0.38, "db": -24},
    "sfx_event_new.wav": {"layers": [L("pencil")], "max": 0.46, "db": -24},
    "sfx_choice_made.wav": {"layers": [L("analog_click")], "max": 0.22, "db": -23},
    "sfx_result_ledger.wav": {"layers": [L("counting_machine")], "max": 0.35, "db": -22},
    "sfx_result_human.wav": {"layers": [L("blanket_1")], "max": 0.48, "db": -26},
    "sfx_housing_up.wav": {"layers": [L("door")], "max": 1.15, "db": -21},
    "sfx_game_over.wav": {"layers": [L("car_door")], "max": 1.35, "db": -19},
    "sfx_success.wav": {"layers": [L("casino_chips")], "max": 0.72, "db": -21},
    "sfx_casino_win.wav": {"layers": [L("casino_chips_collide")], "max": 0.78, "db": -20},
    "sfx_casino_lose.wav": {"layers": [L("board_piece")], "max": 0.62, "db": -21},
    "sfx_casino_bet.wav": {"layers": [L("casino_chip_lay")], "max": 0.32, "db": -21},
    "sfx_casino_coin.wav": {"layers": [L("coin_flip")], "max": 0.36, "db": -22},
    "sfx_casino_spin.wav": {"layers": [L("roulette_spin")], "max": 0.75, "db": -21},
    "sfx_casino_card.wav": {"layers": [L("casino_card_place")], "max": 0.27, "db": -22},
    "sfx_casino_jackpot.wav": {"layers": [L("casino_chips_collide"), L("casino_chips", -5)], "max": 1.10, "db": -18},
    "sfx_casino_reel.wav": {"layers": [L("slot_reels")], "max": 0.38, "db": -22},
    "sfx_civil_defense_siren.wav": {"layers": [L("civil_siren", 0, 22)], "max": 3.0, "db": -20},
    "sfx_monsoon_rain.wav": {"layers": [L("rain_city", 0, 44)], "max": 3.0, "db": -25},
    "sfx_wedding_applause.wav": {"layers": [L("wedding_applause", 0, 0)], "max": 3.0, "min": 2.4, "db": -22},
    "sfx_wedding_cheer.wav": {"layers": [L("wedding_applause", -2, 6)], "max": 3.0, "min": 2.4, "db": -23},
    "sfx_distant_fireworks.wav": {"layers": [L("fireworks_distant", 0, 14)], "max": 4.0, "db": -24},
    "sfx_card_shuffle.wav": {"layers": [L("casino_card_shuffle")], "max": 1.25, "db": -20},
    "sfx_card_deal.wav": {"layers": [L("casino_deal")], "max": 0.46, "db": -21},
    "sfx_card_flip.wav": {"layers": [L("casino_card_fan")], "max": 0.42, "db": -22},
    "sfx_chip_place.wav": {"layers": [L("casino_chip_lay")], "max": 0.34, "db": -21},
    "sfx_chip_collect.wav": {"layers": [L("casino_chips")], "max": 0.85, "db": -20},
    "sfx_dice_cup_shake.wav": {"layers": [L("casino_dice_shake")], "max": 1.15, "db": -20},
    "sfx_dice_roll.wav": {"layers": [L("casino_dice_throw")], "max": 0.72, "db": -20},
    "sfx_roulette_wheel.wav": {"layers": [L("roulette_spin")], "max": 1.15, "db": -23},
    "sfx_roulette_ball.wav": {"layers": [L("casino_dice_throw")], "max": 0.30, "db": -23},
    "sfx_roulette_land.wav": {"layers": [L("casino_chip_lay")], "max": 0.30, "db": -21},
    "sfx_slot_start.wav": {"layers": [L("slot_reels")], "max": 0.75, "db": -22},
    "sfx_slot_reel_stop.wav": {"layers": [L("latch")], "max": 0.28, "db": -21},
    "sfx_big_wheel_tick.wav": {"layers": [L("light_switch")], "max": 0.22, "db": -22},
    "sfx_race_gate.wav": {"layers": [L("board_reset")], "max": 0.72, "db": -21},
    "sfx_horse_gallop.wav": {"layers": [L("horse_ground")], "max": 2.4, "min": 2.2, "loop": True, "db": -20},
    "sfx_race_crowd_rise.wav": {"layers": [L("sports_crowd", 0, 132)], "max": 2.8, "db": -23},
    "sfx_race_finish.wav": {"layers": [L("sports_crowd_2", 0, 184)], "max": 3.0, "db": -21},
    "sfx_phone_vibrate.wav": {"layers": [L("phone_vibrate")], "max": 1.25, "db": -22},
    "sfx_phone_notification.wav": {"layers": [L("phone_ring")], "max": 0.75, "db": -25},
    "sfx_paper_handle.wav": {"layers": [L("paper_a4")], "max": 0.82, "db": -23},
    "sfx_document_stamp.wav": {"layers": [L("impact_tap")], "max": 0.42, "db": -21},
    "sfx_door_latch.wav": {"layers": [L("door")], "max": 1.10, "db": -22},
    "sfx_footsteps_hall.wav": {"layers": [L("foot_hard_1"), L("foot_hard_3", -3)], "max": 1.45, "db": -23},
    "sfx_register_scan.wav": {"layers": [L("barcode_reader")], "max": 0.44, "db": -25},
    "sfx_keyboard_short.wav": {"layers": [L("typing")], "max": 1.15, "db": -24},
    "sfx_cafe_door_bell.wav": {"layers": [L("cafe_door_bell")], "max": 1.2, "db": -24},
    "sfx_cup_set.wav": {"layers": [L("impact_tap")], "max": 0.36, "db": -24},
    "sfx_pen_write.wav": {"layers": [L("pencil")], "max": 0.82, "db": -25},
    "sfx_cloth_shift.wav": {"layers": [L("blanket_3")], "max": 0.78, "db": -27},
    "sfx_page_turn.wav": {"layers": [L("paper_page_2")], "max": 0.86, "db": -25},
    "sfx_bicycle_impact.wav": {"layers": [L("bicycle_crash"), L("blanket_2", -8)], "max": 1.45, "db": -19},
    "sfx_traffic_pass.wav": {"layers": [L("traffic", 0, 7)], "max": 2.6, "db": -24},
    "sfx_kettle_pour.wav": {"layers": [L("water_pour")], "max": 2.5, "db": -24},
    "sfx_bus_arrival.wav": {"layers": [L("bus_arrival", 0, 2.5)], "max": 2.8, "db": -23},
    "sfx_queue_chime.wav": {
        "layers": [L("queue_ding_dong", 0, 0.12)],
        "min": 1.35,
        "max": 2.35,
        "db": -22,
    },
}


TRACK_SPECS: dict[str, dict[str, Any]] = {
    "bgm_menu.ogg": {"bpm": 66, "pattern": "open", "progression": [["D3","A3","D4","F4"],["Bb2","F3","Bb3","D4"],["F3","C4","F4","A4"],["C3","G3","C4","E4"]], "motif": ["A4","F4","D4","E4"], "db": -24},
    "bgm_gosiwon.ogg": {"bpm": 62, "pattern": "sparse", "progression": [["A2","E3","A3","C4"],["F2","C3","F3","A3"],["C3","G3","C4","E4"],["G2","D3","G3","B3"]], "motif": ["E4","C4","B3","A3"], "db": -25},
    "bgm_main.ogg": {"bpm": 76, "pattern": "walk", "progression": [["F2","C3","F3","Ab3"],["Db2","Ab2","Db3","F3"],["Eb2","Bb2","Eb3","G3"],["C2","G2","C3","Eb3"]], "motif": ["C4","Ab3","G3","F3"], "db": -24},
    "bgm_apartment.ogg": {"bpm": 72, "pattern": "open", "progression": [["C2","G2","C3","Eb3"],["Ab2","Eb3","Ab3","C4"],["Bb2","F3","Bb3","D4"],["G2","D3","G3","B3"]], "motif": ["Eb4","D4","C4","B3"], "db": -25},
    "bgm_crisis.ogg": {"bpm": 58, "pattern": "sparse", "progression": [["D2","A2","D3","F3"],["C#2","A2","C#3","E3"],["Bb1","F2","Bb2","D3"],["A1","E2","A2","C#3"]], "motif": ["F4","E4","D4","C#4"], "db": -25},
    "bgm_ending.ogg": {"bpm": 60, "pattern": "sparse", "progression": [["A2","E3","A3","C4"],["F2","C3","F3","A3"],["D2","A2","D3","F3"],["E2","B2","E3","G#3"]], "motif": ["C5","B4","A4","G#4"], "db": -25},
    "bgm_victory.ogg": {"bpm": 68, "pattern": "open", "progression": [["C3","G3","C4","E4"],["G2","D3","G3","B3"],["A2","E3","A3","C4"],["F2","C3","F3","A3"]], "motif": ["E4","G4","A4","C5"], "loop": False, "db": -24},
    "bgm_wedding_processional.ogg": {"bpm": 64, "pattern": "procession", "progression": [["C3","G3","C4","E4"],["F2","C3","F3","A3"],["A2","E3","A3","C4"],["G2","D3","G3","B3"]], "motif": ["G4","C5","B4","E5"], "db": -23},
    "bgm_intimate.ogg": {"bpm": 56, "pattern": "sparse", "progression": [["F2","C3","F3","A3"],["C3","G3","C4","E4"],["D3","A3","D4","F4"],["Bb2","F3","Bb3","D4"]], "motif": ["A4","G4","F4","D4"], "db": -26},
    "bgm_reckoning.ogg": {"bpm": 60, "pattern": "open", "progression": [["C2","G2","C3","Eb3"],["B1","F#2","B2","D3"],["Ab1","Eb2","Ab2","C3"],["G1","D2","G2","B2"]], "motif": ["G4","F#4","Eb4","D4"], "db": -25},
    "bgm_grief.ogg": {"bpm": 52, "pattern": "sparse", "progression": [["A2","E3","A3","C4"],["C3","G3","C4","E4"],["F2","C3","F3","A3"],["E2","B2","E3","G#3"]], "motif": ["E4","C4","A3","G#3"], "db": -27},
    "bgm_wonder.ogg": {"bpm": 62, "pattern": "open", "progression": [["C3","G3","C4","E4"],["D3","A3","D4","F#4"],["F3","C4","F4","A4"],["G2","D3","G3","B3"]], "motif": ["E5","F#5","G5","D5"], "db": -25},
    "bgm_family.ogg": {"bpm": 58, "pattern": "sparse", "progression": [["C3","G3","C4","E4"],["A2","E3","A3","C4"],["F2","C3","F3","A3"],["G2","D3","G3","B3"]], "motif": ["E4","D4","C4","G3"], "loop": False, "db": -26},
    "bgm_survival.ogg": {"bpm": 70, "pattern": "walk", "progression": [["A2","E3","A3","C4"],["G2","D3","G3","B3"],["F2","C3","F3","A3"],["E2","B2","E3","G#3"]], "motif": ["A3","C4","B3","E4"], "loop": False, "db": -25},
    "bgm_hyunsu.ogg": {"bpm": 64, "pattern": "open", "progression": [["G2","D3","G3","B3"],["C3","G3","C4","E4"],["E2","B2","E3","G3"],["D3","A3","D4","F#4"]], "motif": ["B4","A4","G4","D4"], "loop": False, "db": -25},
    "bgm_ambition.ogg": {"bpm": 74, "pattern": "walk", "progression": [["E2","B2","E3","G3"],["C3","G3","C4","E4"],["G2","D3","G3","B3"],["D3","A3","D4","F#4"]], "motif": ["B3","E4","F#4","G4"], "loop": False, "db": -24},
    "bgm_daeun.ogg": {"bpm": 60, "pattern": "open", "progression": [["D3","A3","D4","F#4"],["G2","D3","G3","B3"],["B2","F#3","B3","D4"],["A2","E3","A3","C#4"]], "motif": ["F#4","A4","B4","D5"], "loop": False, "db": -26},
    "bgm_jiyeon.ogg": {"bpm": 63, "pattern": "open", "progression": [["F2","C3","F3","Ab3"],["E2","B2","E3","G#3"],["Db3","Ab3","Db4","F4"],["C3","G3","C4","E4"]], "motif": ["C5","Ab4","G#4","E4"], "loop": False, "db": -25},
    "bgm_casino_floor.ogg": {"bpm": 92, "pattern": "sparse", "progression": [["Eb2","Bb2","Eb3","G3"],["Ab2","Eb3","Ab3","C4"],["F2","C3","F3","A3"],["Bb2","F3","Bb3","D4"]], "motif": ["G4","Bb4","C5","F4"], "db": -26},
    "bgm_casino_table.ogg": {"bpm": 92, "pattern": "walk", "progression": [["Eb2","Bb2","Eb3","G3"],["Ab2","Eb3","Ab3","C4"],["F2","C3","F3","A3"],["Bb2","F3","Bb3","D4"]], "motif": ["G4","Bb4","C5","F4"], "db": -24},
}


PIANO_STINGERS: dict[str, dict[str, Any]] = {
    "sfx_ending_stinger_good.wav": {
        "events": [(0.00,"C4",8,0.33),(0.08,"G4",7,0.26),(0.18,"E5",8,0.28)],
        "duration": 2.4,
        "target_db": -20.5,
    },
    "sfx_ending_stinger_bad.wav": {
        "events": [(0.00,"A1",8,0.38),(0.14,"E2",7,0.26),(0.34,"C3",7,0.22)],
        "duration": 2.7,
        "target_db": -20.5,
    },
    "sfx_ending_stinger_legend.wav": {
        "events": [(0.00,"C3",9,0.34),(0.06,"G3",8,0.28),(0.14,"E4",8,0.27),(0.52,"C5",9,0.25)],
        "duration": 3.0,
        "target_db": -19.5,
    },
    "sfx_publisher_sting.wav": {
        "events": [(0.00,"C4",7,0.28),(0.22,"G4",7,0.24),(0.68,"C5",8,0.27)],
        "duration": 1.55,
        "target_db": -21.5,
        "stereo": True,
    },
}


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def stable_ogg_serial(name: str) -> int:
    serial = int.from_bytes(hashlib.sha256(name.encode("utf-8")).digest()[:4], "little")
    return serial or 1


def _ogg_crc_table() -> tuple[int, ...]:
    values: list[int] = []
    for index in range(256):
        value = index << 24
        for _bit in range(8):
            if value & 0x80000000:
                value = ((value << 1) ^ 0x04C11DB7) & 0xFFFFFFFF
            else:
                value = (value << 1) & 0xFFFFFFFF
        values.append(value)
    return tuple(values)


OGG_CRC_TABLE = _ogg_crc_table()


def normalize_ogg_pages(path: Path, serial: int) -> None:
    data = bytearray(path.read_bytes())
    offset = 0
    while offset < len(data):
        if data[offset:offset + 4] != b"OggS" or offset + 27 > len(data):
            raise ValueError(f"invalid Ogg page in {path.name} at byte {offset}")
        segment_count = data[offset + 26]
        header_size = 27 + segment_count
        if offset + header_size > len(data):
            raise ValueError(f"truncated Ogg header in {path.name}")
        body_size = sum(data[offset + 27:offset + header_size])
        page_size = header_size + body_size
        if offset + page_size > len(data):
            raise ValueError(f"truncated Ogg body in {path.name}")
        data[offset + 14:offset + 18] = serial.to_bytes(4, "little")
        data[offset + 22:offset + 26] = b"\x00\x00\x00\x00"
        checksum = 0
        for value in data[offset:offset + page_size]:
            checksum = (
                ((checksum << 8) & 0xFFFFFFFF)
                ^ OGG_CRC_TABLE[((checksum >> 24) & 0xFF) ^ value]
            )
        data[offset + 22:offset + 26] = checksum.to_bytes(4, "little")
        offset += page_size
    path.write_bytes(data)


def find_ffmpeg() -> Path:
    env = os.environ.get("FFMPEG")
    if env and Path(env).is_file():
        return Path(env)
    found = shutil.which("ffmpeg")
    if found:
        return Path(found)
    for candidate in FFMPEG_CANDIDATES:
        if candidate.is_file() and os.access(candidate, os.X_OK):
            return candidate
    raise RuntimeError("ffmpeg is required to decode licensed source recordings")


class Builder:
    def __init__(self, source_root: Path, ffmpeg: Path, output_root: Path) -> None:
        self.source_root = source_root
        self.ffmpeg = ffmpeg
        self.output_root = output_root
        self.temp = tempfile.TemporaryDirectory(prefix="gangnam-sample-audio-")
        self.temp_path = Path(self.temp.name)
        self.decode_cache: dict[tuple[Any, ...], np.ndarray] = {}
        self.note_cache: dict[tuple[str, int], tuple[np.ndarray, Path]] = {}
        self.provenance: dict[str, dict[str, Any]] = {}

    def close(self) -> None:
        self.temp.cleanup()

    def source_path(self, source_id: str) -> Path:
        pack_id, relative = SOURCES[source_id]
        path = self.source_root / str(PACKS[pack_id]["root"]) / relative
        if not path.is_file():
            raise FileNotFoundError(f"missing source {source_id}: {path}")
        return path

    def source_entry(self, source_id: str) -> dict[str, Any]:
        pack_id, relative = SOURCES[source_id]
        path = self.source_path(source_id)
        entry = {
            "pack": pack_id,
            "original_file": relative,
            "sha256": sha256(path),
            "source_type": PACKS[pack_id]["source_type"],
        }
        license_record = SOURCE_LICENSE_RECORDS.get((pack_id, relative))
        if license_record is not None:
            entry["license_record"] = dict(license_record)
        return entry

    def decode(self, layer: Layer, duration: float | None, rate: int,
               channels: int, loop: bool = False) -> np.ndarray:
        key = (layer, duration, rate, channels, loop)
        if key in self.decode_cache:
            return self.decode_cache[key].copy()
        source = self.source_path(layer.source)
        target = self.temp_path / f"decode-{len(self.decode_cache):04d}.wav"
        cmd = [str(self.ffmpeg), "-y", "-loglevel", "error"]
        if loop:
            cmd += ["-stream_loop", "-1"]
        cmd += ["-i", str(source)]
        if layer.start > 0:
            cmd += ["-ss", f"{layer.start:.3f}"]
        if duration is not None:
            cmd += ["-t", f"{duration:.3f}"]
        filters: list[str] = []
        if layer.highpass > 0:
            filters.append(f"highpass=f={layer.highpass}")
        if layer.lowpass > 0:
            filters.append(f"lowpass=f={layer.lowpass}")
        if filters:
            cmd += ["-af", ",".join(filters)]
        cmd += ["-ac", str(channels), "-ar", str(rate), "-c:a", "pcm_s16le", str(target)]
        subprocess.run(cmd, check=True)
        audio = read_wav(target)
        audio *= db_gain(layer.gain_db)
        self.decode_cache[key] = audio
        return audio.copy()

    def write_ambience(self, name: str, layers: list[Layer]) -> None:
        human = name.startswith("amb_human_")
        duration = 18.0 if human else 22.65
        crossfade = 2.0
        rate = 22050
        frames = int((duration + crossfade) * rate)
        mix = np.zeros((frames, 2), dtype=np.float32)
        for layer in layers:
            decoded = self.decode(layer, duration + crossfade, rate, 2, loop=True)
            decoded = fit_length(decoded, frames)
            mix += decoded
        overlap = int(crossfade * rate)
        body_frames = int(duration * rate)
        body = mix[:body_frames].copy()
        ramp = np.linspace(0.0, 1.0, overlap, dtype=np.float32)[:, None]
        body[:overlap] = mix[body_frames:body_frames + overlap] * (1.0 - ramp) + mix[:overlap] * ramp
        body = normalize_rms(body, -35.0 if human else -29.0, -4.0)
        path = self.output_root / name
        write_wav(path, body, rate)
        self.record_asset(name, "sample_derived_mix", layers,
                          f"recording mix; {duration:.2f}s seamless crossfade; 22.05kHz stereo; "
                          f"RMS {'-35' if human else '-29'} dBFS")

    def write_seoul_subway_onboard(self) -> None:
        source = self.source_path(SEOUL_SUBWAY_ONBOARD_LAYER)
        if sha256(source) != SEOUL_SUBWAY_ONBOARD_SHA:
            raise ValueError("Seoul subway recording does not match the reviewed public preview")
        # Keep the rolling texture; cut the frequencies carrying chatter and
        # sharp mechanical whine. Wrap the original stereo material, not a synth.
        layer = L(SEOUL_SUBWAY_ONBOARD_LAYER, 0, 87.1, 58, 740)
        rate = 22050
        length = int(4.5 * rate)
        overlap = int(0.9 * rate)
        raw = self.decode(layer, 5.4, rate, 2)
        if len(raw) != length + overlap:
            raise ValueError("Seoul subway recording ended before the reviewed running interval")
        body = raw[:length].copy()
        ramp = np.linspace(0.0, 1.0, overlap, dtype=np.float32)[:, None]
        body[:overlap] = raw[length:] * (1.0 - ramp) + body[:overlap] * ramp
        body = normalize_rms(body, -32.0, -12.0)
        write_wav(self.output_root / SEOUL_SUBWAY_ONBOARD_NAME, body, rate)
        self.record_asset(SEOUL_SUBWAY_ONBOARD_NAME, "sample_derived_mix", [layer],
                          "public HQ player stream 87.10–92.50s; HP 58Hz/LP 740Hz; "
                          "4.50s stereo PCM16/22.05kHz with 0.90s circular crossfade; "
                          "RMS -32 dBFS, peak cap -12 dBFS; no added layers")

    def write_document_scan(self) -> None:
        source = self.source_path(DOCUMENT_SCAN_LAYER)
        if sha256(source) != DOCUMENT_SCAN_SOURCE_SHA:
            raise ValueError("document scan recording does not match the reviewed public preview")
        destination = self.output_root / DOCUMENT_SCAN_NAME
        destination.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run(
            [
                str(self.ffmpeg),
                "-nostdin",
                "-loglevel",
                "error",
                "-y",
                "-ss",
                "2.310",
                "-i",
                str(source),
                "-t",
                "1.440",
                "-map_metadata",
                "-1",
                "-ac",
                "1",
                "-ar",
                "44100",
                "-af",
                DOCUMENT_SCAN_FILTER,
                "-c:a",
                "pcm_s16le",
                str(destination),
            ],
            check=True,
        )
        if sha256(destination) != DOCUMENT_SCAN_OUTPUT_SHA:
            raise ValueError("document scan output does not match the reviewed release edit")
        self.record_asset(
            DOCUMENT_SCAN_NAME,
            "object_recording",
            [L(DOCUMENT_SCAN_LAYER)],
            DOCUMENT_SCAN_TRANSFORM,
        )

    def write_slipper_steps(self) -> None:
        """Edit nine distinct footfalls from the mono recording."""
        path = self.source_path("slipper_steps")
        if sha256(path) != "35d150c41e2faeca87786039202cf3b3078d8715b5cf2fd41e26e18331583f77":
            raise ValueError("expected BigSoundBank 0179, English BWF WAV")
        with wave.open(str(path), "rb") as src:
            rate = src.getframerate()
            if (rate, src.getnchannels(), src.getsampwidth()) != (44100, 1, 2):
                raise ValueError("unexpected slipper source format")
            original = array.array("h", src.readframes(src.getnframes()))
        if sys.byteorder != "little":
            original.byteswap()

        def frame(seconds: float) -> int:
            return round(seconds * rate)

        # Source in/out, position in seconds, and relative peak per footfall.
        cuts = {
            "walk": [(2.911, 3.379, 0, -4.9), (8.494, 8.967, .515, -4.3)],
            "turn": [(11.295, 11.743, 0, -7.6), (5.717, 6.166, .363, -5.0),
                     (9.89, 10.384, .800, -6.6)],
            "run": [(14.139, 14.593, 0, -12.5), (14.87, 15.316, .321, -9.8),
                    (15.618, 16.04, .610, -6.7), (16.361, 16.891, .875, -4.0)],
        }
        for action, parts in cuts.items():
            name = f"sfx_slides_{action}.wav"
            length = max(frame(at) + frame(end) - frame(begin) for begin, end, at, _ in parts)
            mix = [0.0] * length
            for begin, end, at, peak in parts:
                samples = original[frame(begin):frame(end)]
                gain = 32768 * db_gain(peak) / max(map(abs, samples))
                offset = frame(at)
                for i, sample in enumerate(samples):
                    envelope = min(1.0, i / frame(.006), (len(samples) - 1 - i) / frame(.035))
                    mix[offset + i] += gain * envelope * sample
            pcm = array.array("h", (round(v) for v in mix))
            if sys.byteorder != "little":
                pcm.byteswap()
            with wave.open(str(self.output_root / name), "wb") as dest:
                dest.setparams((1, 2, rate, 0, "NONE", "not compressed"))
                dest.writeframes(pcm.tobytes())
            self.record_asset(
                name, "sample_derived_mix", [L("slipper_steps")],
                "Recorded steps, 6/35 ms edge fades. Mono 44.1 kHz. "
                "Source in/out (seconds), position (seconds), peak (dBFS): " + json.dumps(parts),
            )

    def write_ballpoint(self, *, overwrite: bool = False) -> None:
        source = self.source_path(BALLPOINT_LAYER)
        if sha256(source) != BALLPOINT_SOURCE_SHA:
            raise ValueError("ballpoint recording does not match the reviewed public HQ preview")
        destination = self.output_root / BALLPOINT_NAME
        if not overwrite and (destination.exists() or destination.is_symlink()):
            raise ValueError("ballpoint output must be a new file")
        destination.parent.mkdir(parents=True, exist_ok=True)
        # Trim before resetting timestamps/fading. Output-side seeking would
        # discard the entire faded interval and produce a silent one-second file.
        subprocess.run(
            [str(self.ffmpeg), "-nostdin", "-hide_banner", "-loglevel", "error",
             "-i", str(source), "-af", BALLPOINT_FILTER,
             "-ac", "1", "-ar", "44100", "-c:a", "pcm_s16le",
             "-y" if overwrite else "-n", str(destination)],
            check=True,
        )
        if sha256(destination) != BALLPOINT_OUTPUT_SHA:
            raise ValueError("ballpoint output does not match the reviewed release edit")
        self.record_asset(BALLPOINT_NAME, "object_recording", [L(BALLPOINT_LAYER)], BALLPOINT_TRANSFORM)

    def write_sparse_ambience(self, name: str, layers: list[TimedLayer]) -> None:
        duration = 18.0
        rate = 22050
        frames = int(duration * rate)
        mix = np.zeros((frames, 2), dtype=np.float32)
        provenance_layers: list[Layer] = []
        for timed in layers:
            source_layer = L(
                timed.source,
                timed.gain_db,
                timed.start,
                timed.highpass,
                timed.lowpass,
            )
            decoded = self.decode(
                source_layer,
                timed.duration,
                rate,
                2,
                loop=False,
            )
            decoded = apply_fades(
                decoded,
                rate,
                min(0.08, timed.duration * 0.12),
                min(0.18, timed.duration * 0.20),
            )
            start_frame = int(timed.at * rate)
            end_frame = min(frames, start_frame + len(decoded))
            if start_frame < frames:
                mix[start_frame:end_frame] += decoded[:end_frame - start_frame]
            provenance_layers.append(source_layer)
        if float(np.max(np.abs(mix))) < 1.0e-5:
            raise ValueError(f"{name}: sparse ambience is silent")
        body = normalize_rms(mix, -36.5, -6.0)
        path = self.output_root / name
        write_wav(path, body, rate)
        self.record_asset(
            name,
            "sample_derived_mix",
            provenance_layers,
            "sparse recorded-presence bed; authored silent intervals; "
            "wall/room filtering; 18.00s seamless silent boundary; "
            "22.05kHz stereo; RMS -36.5 dBFS",
        )

    def write_sfx(self, name: str, recipe: dict[str, Any]) -> None:
        layers: list[Layer] = recipe["layers"]
        max_duration = float(recipe.get("max", 1.0))
        rate = 44100
        loop_sources = bool(recipe.get("loop", False))
        decoded_layers = [
            self.decode(layer, max_duration, rate, 1, loop=loop_sources)
            for layer in layers
        ]
        frames = max(max(len(layer) for layer in decoded_layers), int(0.18 * rate))
        mix = np.zeros((frames, 1), dtype=np.float32)
        for decoded in decoded_layers:
            mix[:len(decoded)] += decoded
        if not mix.size or float(np.max(np.abs(mix))) < 1.0e-5:
            raise ValueError(f"{name}: source edit is silent")
        mix = trim_silence(mix, rate, -48.0, 0.012, 0.045)
        if len(mix) > int(max_duration * rate):
            mix = mix[:int(max_duration * rate)]
        minimum = float(recipe.get("min", 0.0))
        if len(mix) < int(minimum * rate):
            raise ValueError(
                f"{name}: edited duration {len(mix) / rate:.2f}s < {minimum:.2f}s"
            )
        mix = apply_fades(mix, rate, 0.004, min(0.05, max_duration * 0.18))
        mix = normalize_rms(mix, float(recipe.get("db", -22.0)), -3.0)
        path = self.output_root / name
        write_wav(path, mix, rate)
        self.record_asset(name, "sample_derived_mix" if len(layers) > 1 else PACKS[SOURCES[layers[0].source][0]]["source_type"], layers,
                          f"recorded one-shot edit; mono 44.1kHz; max {max_duration:.2f}s; "
                          f"RMS {float(recipe.get('db', -22.0)):.1f} dBFS")

    def write_handset_tv(self) -> None:
        crowd = "amb_human_racetrack.wav"
        sting = "sfx_publisher_sting.wav"
        output = self.output_root / "sfx_handset_tv.wav"
        filters = (
            "[0:a]atrim=start=2.0:duration=2.25,asetpts=PTS-STARTPTS,volume=13dB[hall];"
            "[1:a]volume=-12dB[music];[hall][music]amix=inputs=2:duration=longest:normalize=0,"
            "aformat=channel_layouts=mono,highpass=f=540,lowpass=f=2350,afade=t=in:d=0.05,"
            "volume=6dB,volume='if(lt(t,1.10),1,max(0.13,1-(t-1.10)*2.9))':eval=frame,"
            "afade=t=out:st=1.91:d=0.34"
        )
        subprocess.run([
            str(self.ffmpeg), "-loglevel", "error", "-y", "-i", str(self.output_root / crowd),
            "-i", str(self.output_root / sting), "-filter_complex", filters, "-ar", "44100",
            "-c:a", "pcm_s16le", "-map_metadata", "-1", "-fflags", "+bitexact", str(output),
        ], check=True)
        inputs = ", ".join(f"{name} SHA-256 {sha256(self.output_root / name)}" for name in (crowd, sting))
        self.provenance[output.name] = {
            "provenance": "sample_derived_mix",
            "sources": self.provenance[crowd]["sources"] + self.provenance[sting]["sources"],
            "transform": f"Fictional instrumental TV bumper through a telephone. Inputs {inputs}. ffmpeg: {filters}; mono PCM16/44.1kHz",
            "output_sha256": sha256(output),
        }

    def write_phone_keyboard(self) -> None:
        dry = self.output_root / DRY_KEYBOARD_NAME
        destination = self.output_root / PHONE_KEYBOARD_NAME
        write_phone_keyboard(self.ffmpeg, dry, destination)
        self.provenance[PHONE_KEYBOARD_NAME] = {
            "provenance": self.provenance[DRY_KEYBOARD_NAME]["provenance"],
            "sources": self.provenance[DRY_KEYBOARD_NAME]["sources"],
            "transform": f"recorded mono PCM16/44.1kHz master; ffmpeg {PHONE_KEYBOARD_FILTER}",
            "derived_from": {"file": DRY_KEYBOARD_NAME, "sha256": sha256(dry)},
            "output_sha256": sha256(destination),
        }

    def piano_sample(self, note: str, velocity: int) -> tuple[np.ndarray, Path]:
        key = (note, velocity)
        if key in self.note_cache:
            audio, source = self.note_cache[key]
            return audio.copy(), source
        midi = note_to_midi(note)
        sampled_midis = list(range(21, 109, 3))
        base_midi = min(sampled_midis, key=lambda value: abs(value - midi))
        base_name = midi_to_sample_name(base_midi)
        layer = max(1, min(16, velocity))
        source = self.source_root / str(PACKS["salamander_piano"]["root"]) / f"{base_name}v{layer}.wav"
        if not source.is_file():
            raise FileNotFoundError(f"missing piano source: {source}")
        target = self.temp_path / f"piano-{note.replace('#', 's')}-v{layer}.wav"
        semitones = midi - base_midi
        ratio = 2.0 ** (semitones / 12.0)
        filters = f"asetrate=44100*{ratio:.10f},aresample=44100,highpass=f=32,lowpass=f=11000"
        subprocess.run([
            str(self.ffmpeg), "-y", "-loglevel", "error", "-i", str(source),
            "-af", filters, "-ac", "2", "-ar", "44100", "-c:a", "pcm_s16le", str(target),
        ], check=True)
        audio = read_wav(target)
        self.note_cache[key] = (audio, source)
        return audio.copy(), source

    def add_piano_note(self, mix: np.ndarray, used: set[Path], note: str,
                       start: float, velocity: int, gain: float = 1.0,
                       max_seconds: float = 7.0) -> None:
        audio, source = self.piano_sample(note, velocity)
        used.add(source)
        audio = audio[:int(max_seconds * 44100)].copy()
        if len(audio) > 4410:
            fade = min(44100, len(audio) // 3)
            audio[-fade:] *= np.linspace(1.0, 0.0, fade, dtype=np.float32)[:, None]
        index = max(0, int(start * 44100))
        if index >= len(mix):
            return
        end = min(len(mix), index + len(audio))
        mix[index:end] += audio[:end - index] * gain

    def write_track(self, name: str, spec: dict[str, Any]) -> None:
        bpm = float(spec["bpm"])
        beat = 60.0 / bpm
        bar = beat * 4.0
        bars = 16
        looped = bool(spec.get("loop", True))
        core_duration = bars * bar
        duration = core_duration + 5.5
        mix = np.zeros((int(duration * 44100), 2), dtype=np.float32)
        rng = random.Random(f"gangnam-dream:{name}:sample-score-v1")
        used: set[Path] = set()
        progression: list[list[str]] = spec["progression"]
        motif: list[str] = spec["motif"]
        pattern = str(spec["pattern"])
        for bar_index in range(bars):
            chord = progression[bar_index % len(progression)]
            base = 0.08 + bar_index * bar
            soft_bar = bar_index in {0, 7, 15}
            if pattern == "sparse":
                placements = [(0.0, chord[0], 6), (1.35, chord[2], 7), (2.55, chord[1], 6), (3.18, chord[3], 7)]
            elif pattern == "walk":
                placements = [(0.0, chord[0], 7), (0.72, chord[1], 6), (1.48, chord[2], 7), (2.32, chord[1], 6), (3.08, chord[3], 7)]
            elif pattern == "procession":
                placements = [(0.0, chord[0], 8), (0.04, chord[1], 7), (0.08, chord[2], 7), (2.0, chord[1], 6), (2.04, chord[3], 7)]
            else:
                placements = [(0.0, chord[0], 7), (0.14, chord[1], 6), (1.22, chord[2], 7), (2.46, chord[3], 7), (3.18, chord[1], 6)]
            for beat_pos, note, velocity in placements:
                jitter = rng.uniform(-0.025, 0.035)
                gain = (0.22 if soft_bar else 0.29) * rng.uniform(0.90, 1.06)
                self.add_piano_note(mix, used, note, base + beat_pos * beat + jitter, velocity, gain)
            if bar_index % 4 in {1, 3}:
                for index, note in enumerate(motif):
                    self.add_piano_note(
                        mix, used, note,
                        base + (0.46 + index * 0.76) * beat + rng.uniform(-0.025, 0.025),
                        6 if index < 3 else 7,
                        0.20 * rng.uniform(0.91, 1.04),
                        5.2,
                    )
        if looped:
            core_frames = int(core_duration * 44100)
            body = mix[:core_frames].copy()
            tail = mix[core_frames:]
            wrap_frames = min(len(body), len(tail))
            body[:wrap_frames] += tail[:wrap_frames]
            seam_frames = min(int(0.04 * 44100), len(body) // 8)
            if seam_frames > 1:
                ramp = np.linspace(0.0, 1.0, seam_frames, dtype=np.float32)[:, None]
                body[-seam_frames:] = (
                    body[-seam_frames:] * (1.0 - ramp)
                    + body[:seam_frames] * ramp
                )
            mix = body
        else:
            mix = apply_fades(mix, 44100, 0.12, 3.0)
        mix = normalize_rms(mix, float(spec["db"]), -4.0)
        with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as handle:
            wav_path = Path(handle.name)
        try:
            write_wav(wav_path, mix, 44100)
            output = self.output_root / name
            subprocess.run([
                str(self.ffmpeg), "-y", "-loglevel", "error", "-i", str(wav_path),
                "-c:a", "libvorbis", "-q:a", "5", str(output),
            ], check=True)
            normalize_ogg_pages(output, stable_ogg_serial(name))
        finally:
            wav_path.unlink(missing_ok=True)
        sources = [self.piano_source_entry(path) for path in sorted(used)]
        self.provenance[name] = {
            "provenance": "real_instrument_sample",
            "sources": sources,
            "transform": (
                f"original score rendered only from recorded Yamaha C5 samples; {bpm:.0f} BPM; "
                f"{bars} bars; {'seamless loop' if looped else 'one-shot'}; "
                "humanized timing and dynamics; Ogg Vorbis q5; "
                "filename-derived deterministic stream serial and page CRC"
            ),
            "output_sha256": sha256(self.output_root / name),
        }

    def write_piano_stinger(self, name: str, events: list[tuple[float, str, int, float]],
                            duration: float, target_db: float,
                            stereo: bool = False) -> None:
        mix = np.zeros((int(duration * 44100), 2), dtype=np.float32)
        used: set[Path] = set()
        for start, note, velocity, gain in events:
            self.add_piano_note(mix, used, note, start, velocity, gain, duration - start)
        mix = apply_fades(mix, 44100, 0.012, min(0.5, duration * 0.22))
        mix = normalize_rms(mix, target_db, -3.5)
        output = mix if stereo else mix.mean(axis=1, keepdims=True)
        write_wav(self.output_root / name, output, 44100)
        self.provenance[name] = {
            "provenance": "real_instrument_sample",
            "sources": [self.piano_source_entry(path) for path in sorted(used)],
            "transform": (
                "short original cue rendered only from recorded Yamaha C5 samples; "
                f"{duration:.2f}s {'stereo' if stereo else 'mono'}"
            ),
            "output_sha256": sha256(self.output_root / name),
        }

    def piano_source_entry(self, path: Path) -> dict[str, Any]:
        root = self.source_root / str(PACKS["salamander_piano"]["root"])
        return {
            "pack": "salamander_piano",
            "original_file": str(path.relative_to(root)),
            "sha256": sha256(path),
            "source_type": "real_instrument_sample",
        }

    def record_asset(self, name: str, provenance: str, layers: list[Layer], transform: str) -> None:
        self.provenance[name] = {
            "provenance": provenance,
            "sources": [self.source_entry(layer.source) for layer in layers],
            "transform": transform,
            "output_sha256": sha256(self.output_root / name),
        }

    def write_manifest(self) -> None:
        payload = {
            "schema_version": 1,
            "policy": "recorded sources and real-instrument samples only; no generated source waveforms",
            "libraries": {
                pack_id: {key: value for key, value in data.items() if key != "root"}
                for pack_id, data in PACKS.items()
            },
            "assets": dict(sorted(self.provenance.items())),
        }
        manifest_path = self.output_root / "AUDIO_SOURCE_MANIFEST.json"
        manifest_path.write_text(
            json.dumps(payload, ensure_ascii=False, indent=2) + "\n",
            encoding="utf-8",
        )


def db_gain(db: float) -> float:
    return 10.0 ** (db / 20.0)


def read_wav(path: Path) -> np.ndarray:
    with wave.open(str(path), "rb") as handle:
        channels = handle.getnchannels()
        width = handle.getsampwidth()
        frames = handle.getnframes()
        data = handle.readframes(frames)
    if width != 2:
        raise ValueError(f"expected PCM16 WAV, got width={width}: {path}")
    audio = np.frombuffer(data, dtype="<i2").astype(np.float32) / 32768.0
    return audio.reshape(-1, channels)


def write_wav(path: Path, audio: np.ndarray, rate: int) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    pcm = (np.clip(audio, -1.0, 1.0) * 32767.0).astype("<i2")
    with wave.open(str(path), "wb") as handle:
        handle.setnchannels(1 if pcm.ndim == 1 else pcm.shape[1])
        handle.setsampwidth(2)
        handle.setframerate(rate)
        handle.writeframes(pcm.tobytes())


def fit_length(audio: np.ndarray, frames: int) -> np.ndarray:
    if len(audio) >= frames:
        return audio[:frames]
    repeats = math.ceil(frames / max(1, len(audio)))
    return np.tile(audio, (repeats, 1))[:frames]


def normalize_rms(audio: np.ndarray, target_db: float, peak_db: float) -> np.ndarray:
    if not audio.size:
        return audio
    audio = audio - np.mean(audio, axis=0, keepdims=True)
    rms = float(np.sqrt(np.mean(np.square(audio))))
    if rms > 1.0e-9:
        audio *= db_gain(target_db) / rms
    peak = float(np.max(np.abs(audio)))
    peak_limit = db_gain(peak_db)
    if peak > peak_limit:
        audio *= peak_limit / peak
    return audio.astype(np.float32)


def trim_silence(audio: np.ndarray, rate: int, threshold_db: float,
                 pre: float, post: float) -> np.ndarray:
    if not audio.size:
        return audio
    envelope = np.max(np.abs(audio), axis=1)
    threshold = db_gain(threshold_db)
    indices = np.flatnonzero(envelope >= threshold)
    if not len(indices):
        return audio
    start = max(0, int(indices[0]) - int(pre * rate))
    end = min(len(audio), int(indices[-1]) + int(post * rate) + 1)
    return audio[start:end]


def apply_fades(audio: np.ndarray, rate: int, fade_in: float, fade_out: float) -> np.ndarray:
    result = audio.copy()
    in_frames = min(len(result), int(fade_in * rate))
    out_frames = min(len(result), int(fade_out * rate))
    if in_frames > 1:
        result[:in_frames] *= np.linspace(0.0, 1.0, in_frames, dtype=np.float32)[:, None]
    if out_frames > 1:
        result[-out_frames:] *= np.linspace(1.0, 0.0, out_frames, dtype=np.float32)[:, None]
    return result


NOTE_OFFSETS = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3,
                "E": 4, "F": 5, "F#": 6, "Gb": 6, "G": 7, "G#": 8,
                "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}
MIDI_NAMES = ("C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B")


def note_to_midi(note: str) -> int:
    match = re.fullmatch(r"([A-G](?:#|b)?)(-?\d+)", note)
    if not match:
        raise ValueError(f"invalid note: {note}")
    return (int(match.group(2)) + 1) * 12 + NOTE_OFFSETS[match.group(1)]


def midi_to_sample_name(midi: int) -> str:
    name = MIDI_NAMES[midi % 12]
    octave = midi // 12 - 1
    if name not in {"A", "C", "D#", "F#"}:
        raise ValueError(f"midi {midi} is not a native Salamander sampled pitch")
    return f"{name}{octave}"


def validate_sources(source_root: Path) -> None:
    missing: list[str] = []
    for source_id, (pack_id, relative) in SOURCES.items():
        path = source_root / str(PACKS[pack_id]["root"]) / relative
        if not path.is_file():
            missing.append(f"{source_id}: {path}")
    piano_root = source_root / str(PACKS["salamander_piano"]["root"])
    if not piano_root.is_dir():
        missing.append(f"salamander_piano: {piano_root}")
    if missing:
        raise FileNotFoundError("missing licensed audio sources:\n" + "\n".join(missing))


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser()
    parser.add_argument("--source-root", type=Path, default=DEFAULT_SOURCE_ROOT)
    parser.add_argument("--opening-source-root", type=Path,
                        help="pinned piano and cello checkouts, default: SOURCE_ROOT/opening")
    parser.add_argument("--output-root", type=Path, default=AUDIO_DIR)
    parser.add_argument("--validate-only", action="store_true")
    parser.add_argument("--phone-keyboard-only", type=Path, metavar="NEW_WAV",
                        help="reproduce the phone edit from the existing dry master at a new path")
    parser.add_argument("--seoul-subway-onboard-only", action="store_true",
                        help="reproduce the single subway bed from its source under --source-root")
    parser.add_argument("--document-scan-only", action="store_true",
                        help="reproduce the reviewed document scan from its source under --source-root")
    parser.add_argument("--ballpoint-only", action="store_true",
                        help="reproduce the reviewed ballpoint edit from its public preview under --source-root")
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv)
    if args.ballpoint_only:
        if args.phone_keyboard_only or args.document_scan_only or args.seoul_subway_onboard_only or args.validate_only:
            raise ValueError("single ballpoint build cannot be combined with another mode")
        output_root = args.output_root.resolve()
        output = output_root / BALLPOINT_NAME
        if output.exists() or output.is_symlink():
            raise ValueError("ballpoint output must be a new file")
        builder = Builder(args.source_root.expanduser().resolve(), find_ffmpeg(), output_root)
        try:
            builder.write_ballpoint()
        finally:
            builder.close()
        print(json.dumps(builder.provenance[BALLPOINT_NAME], ensure_ascii=False, indent=2))
        return 0
    if args.document_scan_only:
        if args.phone_keyboard_only or args.seoul_subway_onboard_only or args.validate_only:
            raise ValueError("single document scan build cannot be combined with another mode")
        output_root = args.output_root.resolve()
        output = output_root / DOCUMENT_SCAN_NAME
        if output.exists() or output.is_symlink():
            raise ValueError("document scan output must be a new file")
        builder = Builder(args.source_root.expanduser().resolve(), find_ffmpeg(), output_root)
        try:
            builder.write_document_scan()
        finally:
            builder.close()
        print(json.dumps(builder.provenance[DOCUMENT_SCAN_NAME], ensure_ascii=False, indent=2))
        return 0
    if args.seoul_subway_onboard_only:
        if args.phone_keyboard_only or args.document_scan_only or args.validate_only:
            raise ValueError("single subway build cannot be combined with another mode")
        output_root = args.output_root.resolve()
        output = output_root / SEOUL_SUBWAY_ONBOARD_NAME
        if output.exists() or output.is_symlink():
            raise ValueError("subway output must be a new file")
        require_numpy()
        builder = Builder(args.source_root.expanduser().resolve(), find_ffmpeg(), output_root)
        try:
            builder.write_seoul_subway_onboard()
        finally:
            builder.close()
        print(json.dumps(builder.provenance[SEOUL_SUBWAY_ONBOARD_NAME], ensure_ascii=False, indent=2))
        return 0
    if args.phone_keyboard_only:
        if args.phone_keyboard_only.exists() or args.phone_keyboard_only.is_symlink() or args.validate_only:
            raise ValueError("telephone keyboard output must be a new WAV path")
        dry = AUDIO_DIR / DRY_KEYBOARD_NAME
        recorded = json.loads((AUDIO_DIR / "AUDIO_SOURCE_MANIFEST.json").read_text(encoding="utf-8"))
        if sha256(dry) != recorded["assets"][DRY_KEYBOARD_NAME]["output_sha256"]:
            raise ValueError("dry keyboard master does not match the source manifest")
        write_phone_keyboard(find_ffmpeg(), dry, args.phone_keyboard_only)
        print(f"PHONE_KEYBOARD_RECORDING_OK sha256={sha256(args.phone_keyboard_only)}")
        return 0
    source_root = args.source_root.expanduser().resolve()
    validate_sources(source_root)
    opening_root = args.opening_source_root or source_root / "opening"
    opening_sources = {"salamander_piano": "piano", "vsco_cello": "cello"}
    reference = json.loads((AUDIO_DIR / "AUDIO_SOURCE_MANIFEST.json").read_text())
    for name in ("bgm_notebook.ogg", "bgm_casino_floor.ogg", "bgm_casino_table.ogg", "bgm_first_kiss.ogg", "sfx_sting_loss.wav", "sfx_sting_cold.wav", "sfx_sting_reveal.wav"):
        for row in reference["assets"][name]["sources"]:
            source = opening_root / opening_sources[row["pack"]] / row["original_file"]
            if not source.is_file() or sha256(source) != row["sha256"]:
                raise ValueError(f"missing or changed opening instrument take: {source}")
    # Final ensemble arrangements and contact edits are delivered masters. Never
    # overwrite those with the older piano reductions or a different foley take.
    final = {name: row for name, row in reference["assets"].items()
             if row.get("final_mix") in ("gd-20261213", "gd-20261214")}
    if len(final) != 27 or "bgm_fifth.ogg" not in final:
        raise ValueError("expected 22 arrangements, the casino trim and four work sounds")
    masters = {}
    for name, row in final.items():
        source = AUDIO_DIR / name
        if source.parent != AUDIO_DIR or sha256(source) != row["output_sha256"]:
            raise ValueError(f"missing or changed final mix: {name}")
        masters[name] = source.read_bytes()
    expected_count = (
        len(AMBIENCE_RECIPES)
        + len(SPARSE_AMBIENCE_RECIPES)
        + len(SFX_RECIPES)
        + len(TRACK_SPECS)
        + len(PIANO_STINGERS)
        + 1  # television heard through the prologue call
        + 1  # phone-band derivative of the dry keyboard recipe
        + 1  # exact Seoul onboard field-recording edit
        + 1  # exact public document-scan recording edit
        + 1  # exact public ballpoint-on-paper recording edit
        + 3  # different runs of the same pair of slippers
        + 10  # opening score and reprise, three stings, four controls, rail bed
    )
    expected_count += 1  # first-kiss duet; the new casino entrance replaces an existing track
    expected_count += 12  # seven activities, credits, four physical contacts
    expected_count += 1  # the fifth square
    if expected_count != 172:
        raise RuntimeError(f"expected 172 shipping assets, got {expected_count}")
    if args.validate_only:
        print(
            "SAMPLE_AUDIO_SOURCES_OK "
            f"sources={len(SOURCES)} assets={expected_count} root={source_root}"
        )
        return 0
    require_numpy()
    builder = Builder(source_root, find_ffmpeg(), args.output_root.resolve())
    try:
        for name, layers in sorted(AMBIENCE_RECIPES.items()):
            print("AMBIENCE", name)
            builder.write_ambience(name, layers)
        for name, layers in sorted(SPARSE_AMBIENCE_RECIPES.items()):
            print("SPARSE_AMBIENCE", name)
            builder.write_sparse_ambience(name, layers)
        for name, recipe in sorted(SFX_RECIPES.items()):
            print("SFX", name)
            builder.write_sfx(name, recipe)
        builder.write_phone_keyboard()
        builder.write_seoul_subway_onboard()
        builder.write_document_scan()
        builder.write_ballpoint(overwrite=True)
        builder.write_slipper_steps()
        for name, spec in sorted(TRACK_SPECS.items()):
            if name in final:
                continue
            print("MUSIC", name)
            builder.write_track(name, spec)
        for name, spec in sorted(PIANO_STINGERS.items()):
            print("STINGER", name)
            builder.write_piano_stinger(
                name,
                spec["events"],
                float(spec["duration"]),
                float(spec["target_db"]),
                bool(spec.get("stereo", False)),
            )
        builder.write_handset_tv()
        builder.write_manifest()
    finally:
        builder.close()
    from build_opening_audio import Render

    opening = Render(opening_root, args.output_root.resolve())
    opening.foley()
    opening.score()
    opening.branch_scores()
    opening.table_foley()
    # The reviewed table master already contains the phase-aligned performance.
    opening.manifest["libraries"]["vsco_activity"] = reference["libraries"]["vsco_activity"]
    for name, data in masters.items():
        (args.output_root / name).write_bytes(data)
        opening.manifest["assets"][name] = final[name]
    opening.save()
    expected = set(opening.manifest["assets"])
    actual = sorted(path.name for path in args.output_root.iterdir() if path.suffix.lower() in {".wav", ".ogg"})
    if set(actual) != expected or len(actual) != expected_count:
        missing = sorted(set(actual) - expected)
        stale = sorted(expected - set(actual))
        print("SAMPLE_AUDIO_BUILD_FAIL inventory mismatch", "unowned=", missing, "stale=", stale)
        return 1
    print(f"SAMPLE_AUDIO_BUILD_OK assets={len(actual)} recordings_or_samples={len(expected)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
