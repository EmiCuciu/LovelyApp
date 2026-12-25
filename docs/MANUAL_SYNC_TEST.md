# Manual two-device sync test

Run before each release with the release build on an Android phone and a Windows laptop.

## Setup

- Partner A signs in on the phone and partner B on the laptop, in the same couple space (TEST project for rehearsals).
- Step 5 also needs A signed in on a second device; sign the laptop in as A for that step, then back in as B.
- "Offline" means airplane mode on the phone and Wi-Fi off and cable unplugged on the laptop.
- After reconnecting, wait until both devices show the synced state.

## Script

| # | Steps | Expected |
|---|-------|----------|
| 1 | Phone offline. Create a memory with a photo, edit an older one, delete a third. Restart the app, then reconnect. | Nothing is lost after the restart. The laptop shows the new memory and photo, the edit and the deletion. |
| 2 | Laptop offline. Repeat step 1 from the laptop. | Same, on the phone. |
| 3 | Both offline. Each partner renames the same shared milestone. Reconnect one, then the other. | One name wins on both devices and the other is kept in the version history. |
| 4 | Both offline. Each writes their perspective for the same day and marks it ready. Reconnect one, then the other. | Neither text is visible to the partner before both have synced; then both are. |
| 5 | A on both devices, both offline. Edit the same memory differently. Reconnect the phone, then the laptop. | The conflict banner appears, both texts can be read, and the choice reaches both devices. |
| 6 | A creates an invite for a new space. B goes offline, waits until it expires (24 hours), reconnects and enters the code. A creates a new one. | The expired code is refused with a clear message and the new one works. |
| 7 | Create a time capsule for tomorrow, sync, take the partner offline and wait for the date. | The capsule opens on the reveal date and not before; after reconnecting both devices agree. |
| 8 | Close the app while a photo is uploading, then reopen it. | The upload finishes once, with no duplicate. |

## Results

| Release | Date | Tester | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | Notes |
|---------|------|--------|---|---|---|---|---|---|---|---|-------|
| 1.0.0 | | | not run | not run | not run | not run | not run | not run | not run | not run | Needs real devices |
