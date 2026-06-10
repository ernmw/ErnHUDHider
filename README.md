# ErnHUDHider

OpenMW mod that dynamically hides the HUD.
The HUD pops up when:
- You are in combat.
- Your weapon or spell is readied.
- Your health changes, or while your health is less than 50%.
- Your magicka changes.
- Your fatigue changes, and is currently under configurable threshold.

Works with all modded HUDs that respect `isHudVisible()`.

## Installing

Extract to your `mods/` folder. In your `openmw.cfg` file, add these lines in the correct spots:

```ini
data="/wherevermymodsare/mods/ErnHUDHider-main"
content=ErnHUDHider.omwscripts
```

Place `ErnHUDHider.omwscripts` early in your load order.
