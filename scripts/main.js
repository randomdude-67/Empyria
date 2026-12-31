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

// Rebind the DuctBridge span after block loading, matching the working
Events.on(Packages.mindustry.game.EventType.ClientLoadEvent, function() {
    const bridge = Vars.content.block("empyria-afdrfgd-pressurized-bridge");
    if (bridge == null) return;

    const spanName = "empyria-afdrfgd-pressurized-bridge-bridge";
    if (!Core.atlas.has(spanName)) {
        Log.err("Empyria bridge span sprite was not packed: " + spanName);
        bridge.bridgeRegion = bridge.region;
    } else {
        bridge.bridgeRegion = Core.atlas.find(spanName, bridge.region);
    }

    // This block has no separate bridge-bottom texture. Reuse the span there,
    // and use the existing direction sprite for the moving bridge arrows so
    // the base block isn't repeated across the connection.
    bridge.bridgeBotRegion = bridge.bridgeRegion;

    const directionName = "empyria-afdrfgd-pressurized-bridge-dir";
    if (Core.atlas.has(directionName)) {
        bridge.dirRegion = Core.atlas.find(directionName, bridge.region);
        bridge.arrowRegion = bridge.dirRegion;
    } else {
        Log.err("Empyria bridge direction sprite was not packed: " + directionName);
        bridge.dirRegion = bridge.region;
        bridge.arrowRegion = bridge.region;
    }
});
