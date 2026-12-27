<img src="arte/icone-512.png" width="140" alt="Rydeme DRIVER">

# Rydeme DRIVER

**English** | [Português](README.md)

Work as a rideshare driver in GTA VI 1.0.2.1 story mode. The mod adds a second app to your character's phone, **Rydeme DRIVER**; the game's own Rydeme app stays as it is. It is written in Luau for [VISE](https://github.com/letilav0/VISE) and is for offline play only.

**Open source, under the [GNU GPL 3.0](LICENSE).**

## What it does

- **Driver app on the in-game phone:** go online, register your vehicle, check earnings, rate riders and read reviews.
- **Cars and motorcycles:** four classes (Economy, Comfort, Luxury, Motorcycle), with fares that depend on the class.
- **Riders with different needs:** some are late, some want a smooth trip, VIPs expect comfort. Your driving sets your rating and tip.
- **Dynamic pricing:** rain, storms, night, rush hour and airport trips raise the fare.
- **Real places:** about two thirds of regular trips end at an actual business on the map.
- **Riders who remember you:** people come back, comment on their last trip and can become loyal customers.
- **Long trips:** now and then someone wants to go to another city and pays 4x the fare.
- **Separate Jason and Lucia:** each has their own vehicle, earnings, rating and reviews.
- **Babydriver mode:** drive masked robbers with a money bag away from a store or a bank while they shoot at the police, lose the cops, then reach the hideout.
- **Four languages:** English, Portuguese, Spanish and French, following the game's language.

## Install

1. Install [VISE](https://github.com/letilav0/VISE/releases/latest) in your port: download `VISE-Runner-Bundle-*-windows-x64.zip`, extract all of it and run `Install-VISE.cmd`.
2. Start the game once and check that `vise.log`, next to the port's `.exe`, contains `matched target image: build='1.0.2.1'`.
3. Download `rydeme-driver-*.zip` from [Releases](../../releases/latest) and extract it into the port's folder, the one with the `.exe` and the `scripts` folder. Let Windows merge the folders.
4. Load story mode and open the phone. **Rydeme DRIVER** is there as a new app.

You should end up with:

```text
<port folder>/
  scripts/
    rydecar.luau
    lib/rydeme_*.luau
    rydecar/atlas_*.png, icone.png
```

Do not use the "Download ZIP" option under the Code button: those files are not laid out for the game.

To uninstall, delete those files. Your progress is stored in `scripts/.data/rydecar.json`.

## Update

1. Close the game.
2. Download the newest `rydeme-driver-*.zip` from [Releases](../../releases/latest).
3. Extract it into the same port folder and let it replace the files.

Your progress is kept: it lives in `scripts/.data/rydecar.json`, which is not in the ZIP. If you changed settings inside the `.luau` files, write them down first, because updating replaces them.

The mod does not tell you when a new version is out. To get a notification from GitHub, use **Watch → Custom → Releases** at the top of this page.

## Which ports it works on

The mod depends on VISE, not on a specific port.

| Port | Status |
|---|---|
| Vodka Continued | tested in game with VISE 1.0.1 |
| LARP, CNF-Larp, LarpCity, LARPSLOP, ReVIctory, Vesper, VIctory, Vodka | VISE reports itself verified on these; this mod is not tested there yet |
| LARP More Better, Clancy, Darner and others the VISE installer recognizes | should work, not tested yet |
| Coroq and Kelvaroq | VISE loads differently there (`VISE-Kelvaroq` package); not tested |
| Linux (PengVIn, xmem) | not tested |

If you try it on another port, please open an issue with your `vise.log`. Remove anything that shows your user name first.

## Controls

| Where | Controller | Keyboard |
|---|---|---|
| App: move | D-pad up / down | Up / Down |
| App: select | A | Enter |
| App: back | B | Backspace |
| Offer: accept | honk the horn | horn or F6 |
| Offer: decline | let it expire, or decline in the app | F5 |

## First ride

1. Get in a car or on a motorcycle, open the phone and choose **Rydeme DRIVER**.
2. Register the vehicle, then go online.
3. Honk to accept an offer, stop at the marker and wait for your rider to get in.
4. Drive to the destination. Robberies pay more, but you must lose the police before going to the hideout.

## Babydriver mode

- Store robberies stay at three stars or fewer. Bank robberies always stay at four, and only show up from the Silver level.
- Stores pay 8x the regular fare. Banks pay 40x, never less than $4,000.
- One police car from the mod waits near the spot; the rest of the chase is the game's own police.
- Lose the cops in under 2 minutes and they find you once more, 10 seconds after a warning. After 12 minutes the chase ends by itself.
- The bag gains money when you drive fast and for every minute of the chase, and loses some when you crash.
- If there is no bank nearby, the search grows to 5, 10 and 20 km.

## Riders who remember you

The mod keeps the last 20 people who rode with you, except robbers. Up to one in four rides is with someone you know, and the last trip changes the next one:

| Last trip | When they come back |
|---|---|
| good (4.5 or higher) | bigger tip |
| you crashed | crashes cost 50% more rating |
| you were late | 15% less time |
| police got involved | police costs 50% more rating |

After 3 good trips the person becomes a **loyal customer**: they pay 10% more and call more often. After two bad trips they stop calling. The list is in the app, under **Reviews → Regulars**. Their face may change between trips.

## Jason and Lucia

Each character has their own profile in the app: registered vehicle, rides, earnings, rating, reviews, level, loyal customers and preferences. The profile changes by itself when you switch characters, and the app goes offline. A ride already in progress counts for whoever started it.

The reviews, earnings and customers lists scroll with the arrows; hold one to move faster. The last 50 reviews and the last 50 rides of each character are kept.

Riders greet the driver when they get in and say goodbye when they get out, using the game's own voices.

## Known limits

- Confirmed in game: the money bag, shooting at police cars, spoken goodbyes, separate profiles, the app on Jason's and Lucia's phones, scrolling lists, returning riders, long trips and rides with Lucia.
- Listing nearby people can cause a hitch of about 50 ms. It happens once on a regular trip and a few times during a long getaway.
- The police coming back after a quick escape, and the bag reappearing at the hideout, have not been confirmed in game yet.
- Motorcycle support is new. Falling off and getting back on has not been confirmed in game yet.
- Some features use game functions that few mods have tried. If the game crashes twice in a row while one of them is in use, the mod turns that feature off.

Settings, prices and how to rebuild the artwork are described in [README.md](README.md) (Portuguese).

## License and credits

Rydeme DRIVER is open source under the [GNU GPL 3.0](LICENSE) (`GPL-3.0-only`). You may use, study, modify and redistribute it. If you distribute a version, modified or not, keep the same license and the copyright notices, and make the source code available.

Fixes and ideas are welcome in Issues and Pull requests.

Icons are from [Lucide](https://lucide.dev), lettering uses DM Sans, and place coordinates come from [shyncf-source/gta6-runtime-hashes](https://github.com/shyncf-source/gta6-runtime-hashes) through VISE. Details are in [TERCEIROS.txt](TERCEIROS.txt).

This is an unofficial fan project, not affiliated with Rockstar Games or Take-Two Interactive. It contains no game files; you need your own copy of the game.
