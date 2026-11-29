# ErnHUDHider

OpenMW mod that dynamically hides the HUD.
The HUD pops up when:
- You are in combat.
- Your weapon or spell is readied.
- Your health changes, or while your health is less than 50%.
- Your magicka changes.
- Your fatigue changes, and is currently under configurable threshold.
- You have a UI window open.

Works with all modded HUDs that respect `isHudVisible()`.

If you have the [(OpenMW) UI Toolkit](https://www.nexusmods.com/morrowind/mods/60303) installed, then you'll see tooltips even when the HUD is down.

You'll continue to get "Your journal has been updated." notifications, as well as some notifications sent by other lua mods, while your HUD is hidden. Displaying notifications from lua mods only works if they are sent via an event, rather than the `ui` package directly.

You can configure whether or not to show the crosshair while the HUD is hidden. If you do, it will only show up when over an interactable object.

## Installing

Extract to your `mods/` folder. In your `openmw.cfg` file, add these lines in the correct spots:

```ini
data="/wherevermymodsare/mods/ErnHUDHider-main"
content=ErnHUDHider.omwscripts
```

Place `ErnHUDHider.omwscripts` early in your load order.
