# FactionChatFilter (WoW 3.3.5a)

Created by **Nerfmeharder**.

## Features (v2.0)
- **Neutral-city faction filter:** Hides opposite-faction `/s`, `/y`, and emotes in Dalaran and Shattrath City (with a 1.5s zone-change announcement debounce).
- **Anti-spam filter:** Blocks duplicate messages from the same player within 2 seconds and allows them again after 5 seconds, keyed per channel and independent of city status.
- **Combat & instance pause:** Automatically pauses anti-spam during combat, Battlegrounds, Arenas, Dungeons, and Raids when enabled.
- **Options panel & minimap button:** Draggable minimap button, session/total counters, **Reset counter** (also clears the spam cache), **English / Lithuanian** toggle button, and **Discord: vytautas1992** copy popup (`https://discord.com/users/238617407386681344`).
- **SavedVariables migration:** `SCHEMA_VERSION = 2` validation and legacy key cleanup.

## Installation
1. Copy `FactionChatFilter` into `World of Warcraft 3.3.5a\Interface\AddOns\`.
2. Keep your Latin-extended font files in `Fonts\` (for example `arial.ttf`) and save `FactionChatFilter.lua` as UTF-8.
3. Log in or run `/reload`.

## Slash Commands
- `/fcf` — open settings
- `/fcf stats` — show session and total blocked message counts
- `/fcf debug` — toggle chat filter debug output


# FactionChatFilter (WoW 3.3.5a)

Sukūrė **Nerfmeharder**.

## Funkcijos (v2.0)
- **Priešingos frakcijos filtras neutraliuose miestuose:** slepia kitos frakcijos `/s`, `/y` ir *emote* žinutes Dalaran bei Shattrath City (su 1,5 s zonos keitimo pranešimo apsauga).
- **Anti-spam filtras:** blokuoja pasikartojančias to paties žaidėjo žinutes per 2 s ir vėl leidžia jas po 5 s; raktai sudaromi pagal kanalą, o pats filtras veikia nepriklausomai nuo to, ar esi mieste.
- **Pauzė kovoje ir instansuose:** įjungus pristabdo *anti-spam* kovoje, Battleground, Arenoje, Dungeon ir Raid metu.
- **Nustatymų langas ir minimap mygtukas:** tempiamas minimap mygtukas, sesijos ir bendras skaitliukas, **Nunulinti skaitliuką** (taip pat išvalo *spam* kešą), kalbos perjungimo mygtukas (**English / Lithuanian**) bei **Discord: vytautas1992** kopijavimo langelis (`https://discord.com/users/238617407386681344`).
- **SavedVariables migracija:** `SCHEMA_VERSION = 2` tipų patikra ir senų raktų išvalymas.

## Įdiegimas
1. Įkelk `FactionChatFilter` aplanką į `World of Warcraft 3.3.5a\Interface\AddOns\`.
2. Palik *Latin Extended* palaikančius šriftus `Fonts\` aplanke (pvz., `arial.ttf`) ir išsaugok `FactionChatFilter.lua` **UTF-8** koduote.
3. Prisijunk prie žaidimo arba įvykdyk `/reload`.

## Komandos
- `/fcf` — atidaryti nustatymus
- `/fcf stats` — parodyti sesijos ir bendrą užblokuotų žinučių skaičių
- `/fcf debug` — įjungti arba išjungti filtro *debug* žurnalą