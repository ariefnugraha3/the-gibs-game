# Audio catalogue

Since 2026-12-31 every sound effect is synthesized by `src/audio/`. The only audio files are the
four music tracks. How the system works: [presentation.md](presentation.md#sfx--music).

## Music files

| File | Symbol | What It Represents | When It Plays | Runtime References |
|---|---|---|---|---|
| `assets/sounds/bg-music-main-menu.mp3` | `bgMusicMenu` | Main-menu music. | Started by `startMenuMusic()` when the main menu initializes. For a fresh Campaign it can continue through loading/prologue until the campaign intro stops it on the first live helicopter-intro frame. | `src/utils/sfx.js`, `src/scenes/menu.js` |
| `assets/sounds/bg-music-in-game.mp3` | `bgMusic` | Battle music option 1. | `startBattleMusic()` randomly chooses this or `bgMusicAlt` when battle music is requested. Normal campaign combat starts it when the player first lands a bullet hit on a robot; Survival intro starts it when the arriving army reaches the horde beat; Stage 11 vehicle hits can also start battle music. | `src/utils/sfx.js`, `src/entities/robots.js`, `src/scenes/survival/cutscenes/monasIntro.js`, `src/scenes/campaign/stages/stage11/weaponVehicles.js` |
| `assets/sounds/bg-music-in-game-2.mp3` | `bgMusicAlt` | Battle music option 2. | Same trigger as `bgMusic`, selected randomly by `startBattleMusic()`. | `src/utils/sfx.js`, same `startBattleMusic()` callers as above |
| `assets/sounds/bg-music-boss-fight.mp3` | `bgMusicBoss` | Boss-fight music. | Started by `startBossMusic()` for boss combat: the Stage 4 tank duel after its intro, the Stage 8 combat gunship fight, and the Stage 12 Mahapatih reveal/fight. | `src/utils/sfx.js`, `src/scenes/campaign/cutscenes/stage4/tankBossIntro.js`, `src/scenes/campaign/stages/stage8/index.js`, `src/scenes/campaign/stages/stage12/index.js` |

## Synthesized effects

Names are exports of `src/utils/sfx.js`; the id in brackets is the recipe in `src/audio/`.

| Group | Sounds |
| --- | --- |
| Player weapons | `sfxPistol` / `sfxPistolHeavy` (gun.pistol, pistol3), `sfxShoot` / `sfxGatling` (rifle, rifle3), `sfxShotgun` / `sfxShotgunHeavy` (shotgun, shotgun3), `sfxLauncherShot` / `sfxRocketShot` (launcher, rocket). The second of each pair is the Charlie form. Draw sounds in `DRAW_SFX`, casings `sfxShell` / `sfxShellBig`, dry trigger `sfxEmpty`, sword `sfxMeleeSwing` / `sfxMeleeHit`. |
| Enemy weapons | `sfxRobotShot` (class B), `sfxRobotShotHeavy` (class A), `sfxTurretShot`, `sfxTankMG`, `sfxChainMG` (gunship), `sfxTankCannon`, `sfxGunshipCannon`, `sfxEnergyCannon`, `sfxTankMortar`, `sfxTankIncoming`, `sfxMissile`, `sfxRail`, `sfxEnergySlash`. |
| Stage 10 aircraft | `sfxJetGun`, `sfxOrb`, `sfxAirPop`, `sfxBomb`, `sfxBombPickup`. |
| Blasts and impacts | `sfxExplode` (grenade, default), `sfxRocketExplode`, `sfxBarrelExplode`, `sfxTankBlast` (shell, mortar), `sfxVehicleExplode`, `sfxTankExplode` (boss), `sfxCollapse` (building), `sfxSlam`, `sfxCrateBreak`, `sfxHitConcrete`, `sfxHitMetal`. |
| Robots | `ROBOT_STEP_SFX` by class, `sfxStomp`, `sfxLanding`, `sfxRobotAlert`, `sfxRobotWindup`, `sfxRobotBite`, `sfxRobotDeath`, `sfxRobotShatter`, `sfxRobotSliced`, `sfxRobotSpawn`, `sfxClamp`, `sfxPowerUp`, `sfxRoar`, `sfxZap`. |
| Player body | `STEP_SFX` by floor (concrete, asphalt, grass, dirt, metal), `sfxRoll`, `sfxLand`, `sfxHit`, `sfxArmorHit`, `sfxArmorBreak`, `sfxDeathHit`, `sfxDeathVoice`, `sfxBodyFall`. |
| Items and UI | `sfxPickup`, `sfxAmmo`, `sfxMedkit`, `sfxHeal`, `sfxPurchase`, `sfxHover`, `sfxClick`, `sfxBack`, `sfxSwitch` (puzzle tile), `sfxLink`, `sfxReject`, `sfxSuccess`, `sfxAlarm`, `sfxRadio`. |
| Machine events | `sfxGenStart`, `sfxTurbineStart`, `sfxAirBrake`, `sfxRamp`, `sfxHorn`, `sfxDoorOpen`, `sfxDoorClose` (doors only through `campaign/utility/doors.js`). |
| Running machines (`hum`) | `engGenerator`, `engTankIdle`, `engTankMove`, `engTurret`, `engGatling`, `engLtv`, `engPickup`, `engTruck`, `engChassis`, `engTrain`, `engLoco`, `engHeli`, `engGunship`, `engFanIdle`, `engFanThrust`, `engJet`, `engBomber`, `engGaruda`, `engDrone`, `engPump`, `engFabricator`, `engLift`, `engHydraulic`, `engWarden`, `engWhirl`, `engReactor`, `engElectric`, `engFire`. |
| Ambience | `AIR.interior`, `server`, `city`, `wind`, `forest`, `port`, `rain`; chosen per place in `src/audio/places.js`. |

## Adding a sound

1. Write a recipe in the matching `src/audio/` file.
2. Add one line to `src/utils/sfx.js`.
3. Call `playSFX(sound, vol, { x, z })` once, or `hum(key, sound, at, vol, rate)` every frame.
4. Run `node tools/sounds.test.mjs`, then listen to it in the game.
