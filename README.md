# Empyria

A campaign-focused Mindustry v8 mod.

## Project layout

- `mod.hjson` - mod metadata; targets Mindustry v8 (build 160+).
- `content/planets/empyria.hjson` - the Empyria campaign planet.
- `content/sectors/` - campaign sector presets.
- `maps/` - maps referenced by sector presets.
- `content/blocks/`, `content/items/`, `content/liquids/`, `content/units/`, and `content/weather/` - future game content.
- `bundles/` - translations and localized content names/descriptions.
- `sprites/` and `sprites-override/` - mod assets and vanilla sprite overrides.
- `sounds/` and `schematics/` - optional mod assets.
- `scripts/` - optional JavaScript mod scripts.

Put each future content file under the directory matching its content type. Content filenames should be lowercase and kebab-case.

## Install for local development

Copy or link this project directory into Mindustry's `mods` directory, then enable it in the in-game mod manager. On Windows, the official wiki lists `%appdata%/Mindustry/mods/`.

## Official references

- [Mindustry modding introduction](https://mindustrygame.github.io/wiki/modding/1-modding/)
- [Mindustry v8 migration guide](https://mindustrygame.github.io/wiki/modding/8-migrationv8/)
- [Planet API reference](https://mindustrygame.github.io/docs/mindustry/type/Planet.html)
