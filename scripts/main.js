// Give Empyria the same discrete hex surface rendering path used by vanilla planets.
// NoiseMesh only thresholds a continuous field into two colors, which reads as blobs.
Events.on(ContentInitEvent, () => {
    // HJSON content names include both the mod ID and the planet file name.
    const planet = Vars.content.getByName(ContentType.planet, "empyria-afdrfgd-empyria");
    if (planet == null) {
        Log.err("Empyria planet was not found; its hex surface was not installed.");
        return;
    }

    const snow = Color.valueOf("f9fbff");
    const blueWhite = Color.valueOf("f0f7fb");
    const glacier = Color.valueOf("dceef7");
    const neon = Color.valueOf("b9e9ff");

    planet.generator = extend(SerpuloPlanetGenerator, {
        // Serpulo's emissive layer paints its Crux bases onto the planet and
        // suppresses the regular surface palette. Empyria has no such overlay.
        isEmissive() {
            return false;
        },

        getEmissiveColor(position, out) {
            out.set(Color.clear);
        },

        // Do not auto-seed this campaign planet with Serpulo's enemy bases.
        generateSector(sector) {},

        getColor(position, out) {
            const x = position.x + 8;
            const y = position.y + 8;
            const z = position.z + 8;

            // Broad field makes connected frozen regions. A separate, finer field
            // breaks up only the rare neon deposits without making pixel-sized noise.
            const field = Simplex.noise3d(24, 4, 0.55, 2.6, x, y, z);
            const detail = Simplex.noise3d(91, 3, 0.55, 6.0, x, y, z);

            if (field > 0.64 && detail > 0.18) {
                out.set(neon);
            } else if (field > 0.28) {
                out.set(glacier);
            } else if (field > -0.18) {
                out.set(blueWhite);
            } else {
                out.set(snow);
            }
        }
    });

    planet.meshLoader = () => new HexMesh(planet, 5);
});
