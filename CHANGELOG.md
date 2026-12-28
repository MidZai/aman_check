# Changelog

All notable changes to Aman Check are documented here.

## Unreleased

### Security
- New check, "Apple enrollment servers": the app reads `/etc/hosts`, without a password, and says when Apple's enrollment servers are redirected there. It is a common way to hide company management (MDM). Finding nothing is never shown as a good point, because other ways exist.

### Sensors
- Processor temperature on M3 and later (and A18 Pro): shown as "Not available". The app averaged sensors that are not all processor cores on these chips, so the figure could be wrong. M1, M2 and Intel are unchanged.
- The diagnostic export now lists the temperature sensors of Apple silicon Macs, to identify those of the newer chips.

### Guided tests
- Ports: headphones or a display alone no longer give "Good" when no USB port was seen. The result is "Needs attention".
- Ports, on Macs with USB-A ports (iMac, Mac mini…): a device plugged straight into the Mac now counts, instead of being taken for one behind a hub.
- Ports: when a display appears, the app asks whether it is connected with a cable. A Sidecar or AirPlay display no longer validates the video output.
- Speakers and microphone: wired headphones no longer validate the Mac's own speakers or microphone.
- Microphone: the test follows the input chosen in Sound settings, without closing and reopening it.
- Lid sensor: when macOS reports the lid position, only a real closing and opening counts. A display that sleeps on its own no longer does.

### Interface
- A Mac set to a language the app does not have now opens in English, not French.
- Hard disk drives: the report no longer calls them "SSD".
- "Publish the Report…" is hidden from the menu while online publication is not available.

### Online publication (not open yet)
- Two Macs of the same configuration are no longer taken for the same Mac.
- A credit can no longer be lost or charged twice when publishing fails or is sent twice at once. Going back to an earlier version of a report publishes a valid page.
- Refunds: a late payment event cannot reactivate a refunded order, a partial refund keeps the license, and every key of an order works.

### Privacy
- The diagnostic log no longer contains the names of audio devices, cameras, displays, keyboards and mice, or the serial number of the power adapter.

## 1.1.4 — 2026-12-24

### Guided tests
- "Run Again and Discard the Tests" now really discards them: the previous results stayed in the new report.
- "Reset" asks for confirmation before erasing the results.
- Touch Bar: the zones now fill the whole bar. The sound, brightness and Siri buttons covered the last ones; they are hidden during the test and come back after it.
- Touch Bar: "Start Over" also turns the zones on the bar back to blue.

### Model year
- No more uncertain years such as "2018 or 2019". When a model was sold under two years, the year comes from the original processor and the manufacturing date in the serial number, both read on the Mac. If they do not prove it, no year is shown.
- 15-inch MacBook Pro with Radeon Pro Vega: 2018 models were shown as 2019.
- 21.5-inch iMac sold to schools in 2013: it was shown as 2012.

### Security
- Company management (MDM): only a clear "No" from macOS counts as a no. Any other answer starting with the same letters, such as "Not available", now asks for a manual check instead of "No signal detected".

### Export
- PDF export: if the JSON copy next to the PDF cannot be saved, the app says so and offers to save it elsewhere. It said nothing before.
- PDF export: on a full disk, an incomplete PDF was saved without a warning. The app now shows the error.

## 1.1.3 — 2026-12-06

### Veridis Go
- The Ko-fi button is gone. The bottom of the window now reads "Made by" with the Veridis Go logo, which opens veridisgo.com. The Help menu links to the studio's website instead of Ko-fi.
- README and website: Ko-fi links and the GitHub Sponsor button removed; "Made by Veridis Go" added.
- Builds with Swift 6.2.

## 1.1.2 — 2026-10-19

### Battery
- Apple Silicon: the battery health is now the same "Maximum Capacity" figure macOS shows in System Settings > Battery (Reddit feedback: the app read a few points lower). The raw reading from the battery (mAh / original capacity) is still given in the note. A gap between the two no longer asks for a manual check.
- Intel: macOS shows no percentage, so the app still computes it from the battery's capacities in mAh.

## 1.1.1 — 2026-10-18

### Battery
- macOS 27: the battery percentage was missing (reported on Reddit for MacBook Air M2 and MacBook Pro M1 Pro). macOS 27 moved the battery capacities to another place in the system registry; the app reads them there now. Nothing changes on macOS 26 and earlier.
- If no capacity in mAh can be read at all, the "Maximum Capacity" shown by macOS is used, and the report says it comes from macOS.

### Compatibility
- macOS 27 Golden Gate: every Apple Silicon Mac now shows "runs up to macOS 27 Golden Gate" (it said macOS 26 Tahoe). Intel Macs stop at macOS 26 and say they will not receive macOS 27. When the Mac runs a macOS newer than the app knows, that version is shown.
- New Macs: MacBook Pro M5, M5 Pro and M5 Max, MacBook Air M5, MacBook Neo, Mac mini M5 Pro and M6, Mac Studio M5 Max and M5 Ultra. On the MacBook Neo the keyboard backlight, ambient light and Force Touch tests are left out (it has none of them), and Touch ID is tested only when the Mac has it.

### Guided tests
- Speakers: left, right and both were hard to tell apart (Reddit feedback). Each beep lasts 0.35 s instead of 0.12 s, with 0.3 s between beeps and 1.2 s of silence before each round, and the sound is richer in high frequencies, which the ear places more easily.
- Speakers: the screen no longer seems frozen between two sounds. The end of a sound is also taken from the playback position (the end signal from macOS was missed once in a real run), the screen says "Listen" with the buttons disabled during the pause, and no beep can play after the test is closed.

## 1.1.0 — 2026-10-18

### Guided tests
- Desktop Macs (iMac, Mac mini, Mac Studio, Mac Pro): optional keyboard and trackpad tests for the accessories that come with the Mac. Not in the step-by-step tests and never counted as "not tested"; a test done goes into the report with the accessory's name.
- Camera: the built-in camera of Intel Macs with a T2 chip (connected through the chip's internal USB) is no longer mistaken for an external one.
- Speakers, redone after a real try: one audible rising sound (250 Hz to 8 kHz, 3 s, with a progress bar) instead of a low tone that laptop speakers barely play, then three rounds of short beeps that start on their own; the picture stays neutral during the quiz, and the end of a sound is the sound actually played (never stuck on "playing").
- Touch ID without a saved fingerprint: a button opens Touch ID settings, and the test resumes on its own once a fingerprint is added.
- Touch Bar: the zones fit beside the Control Strip, and the right end is tested with the volume button (the app sees the volume change).

### Report
- "Share…" button on the report screen: AirDrop, Messages, Mail and the other macOS share services, with the PDF.
- Offline QR code on the first page of the PDF: a short plain-text summary (model, last 4 characters of the serial number, battery, SSD hours, locks, counters), no link, no server. Its caption says it does not prove the report is authentic. Can be turned off in Settings.
- "Export Report as JSON…" also in the Check menu.
- Guided test names are no longer cut off on the first page of the PDF.

### Sensors
- Processor temperature and fan speeds shown live on the first screen, before the check (the results keep the values measured during the check).
- New "Sensors" section: number of fans, current fan speed and processor temperature, read from the SMC (read only, no password). Fanless Macs show "No fan on this model". A fan the model should have but the Mac does not report is "to watch"; a high temperature at rest is never more than "to watch".
- New guided tests: lid sensor (sleep and wake detected automatically, or the person answers; adapted when an external display is connected), ambient light sensor (screen brightness measured on Intel Macs, otherwise the person answers; "automatic brightness off" is "not tested", not a failure), keyboard backlight.
- Ambient light sensor: the app now reads the sensor itself (in lux, through the public HID interface) when the Mac allows it. Shine a phone flashlight on the top of the screen, or cover it, and the test passes on its own, whatever the automatic brightness setting. Covering alone barely changes anything in a dim room, which is why the flashlight comes first. The Sensors section shows the light measured.
- The sensor tests show where to act: a drawing of the top of the screen with the area to cover (no need to find the light sensor: the whole hand covers it), numbered steps, buttons that open the right System Settings page, live screen brightness on Intel Macs, and a reminder that the Mac may ask for the password when the lid is opened again.
- Not yet verified on Apple silicon (see `docs/VERIFICATION.md`).

### Documentation
- `docs/LEGACY-MACOS-AUDIT.md`: what supporting macOS 12 Monterey would take (decision pending).
- README and website: macOS 13, sensors, sharing, offline QR code, release process, and a Ko-fi call to fund the Apple Developer Program.

### Trust and first launch
- First launch: a short notice says what Aman Check does and doesn't do (reads only, no connection, no password, no Apple Account needed). "Got It" hides it for good.
- The "Apple Account signed in" line now says that the app itself needs no account: it checks whether the seller's account is still linked to the Mac.
- Website: a trust line under the download button, an "Is it safe?" section with the Gatekeeper steps, a FAQ, and a French version.
- Notarization ready but not active (no Apple Developer ID yet): `scripts/notarize.sh`, `scripts/make-dmg.sh --notarize`, release process in `docs/RELEASE.md`. Releases stay signed ad hoc by default.

### Compatibility
- Runs on macOS 13 Ventura (was macOS 14). New Macs covered: MacBook Pro 2017, MacBook 2017 and iMac 2017, whose last macOS is Ventura.
- On macOS 14 and later nothing changes. On macOS 13 the Touch ID and speaker symbols do not animate.
- Not yet verified on a real Mac running macOS 13.

## 1.0.1 — 2026-10-12

Corrections from a full review. The report says less when it knows less: nothing turns green without proof.

### Verdicts
- A component the model should have (battery, built-in camera, Touch ID) but the Mac does not report is a problem, not "absent".
- Apple Account: "no account signed in" is never green without proof.
- MDM: "no signal" is neutral information, not a strength.
- Battery: the macOS cross-check never downgrades a problem; unknown rated cycles are information.
- Storage: describes the drive that holds the boot volume; an unknown engine status leaves no storage line green.
- Serial number: the text says the last 4 characters rule out an obvious mix-up, nothing more.
- Latest macOS: compared with the running version; counted as a strength only while the app is less than 18 months old.

### Privacy
- MDM and SIP results store a normalized value, never the command output.
- Audio tests record the device category, never its name; an external device means "not tested".

### Online report (level 2)
- Publishing is hidden in this version until the real domain is set.
- The published report promises only what the server checks; the pre-send check has no more false positives.

### Guided tests
- Ports: no green with a partial test; hubs do not count.
- Keyboard: JIS layout, reset when an external keyboard is used, no Escape key on Macs without one, missing keys are a problem.
- Camera: the negative answer is always available, a notice after 8 seconds without image, built-in cameras only.
- Screen and Touch ID tests only on Macs with a built-in display.
- Guided tests done before the first analysis are kept and attached to it.

### Small fixes
- Timestamps carry the time zone; a saved JSON is never overwritten; English permission texts translated into the 17 other languages; real build number and date; menu item "Aman Check on GitHub (source code)…" translated.
- Shared engine updated with the Aman Disk 1.0.1 fixes.

## 1.0.0 — 2026-10-12

First public release.

### Condition report (level 1, local)
- Automatic analysis: Activation Lock, Apple Account signed in (count and Find My only, never the e-mail), MDM enrollment, firmware password, SIP, FileVault, virtual machine detection, configuration profiles, security chip.
- Battery: charge cycles, current full-charge capacity vs. original capacity, condition reported by macOS, power source, temperature.
- Storage: S.M.A.R.T. health, SSD power-on hours, data written, wear, spare capacity, data errors, temperature, model and interface, using the Aman Disk engine.
- Configuration: model, model identifier and release year, processor and cores, graphics, memory, storage, display, installed and latest supported macOS, Wi‑Fi and Bluetooth.
- Guided tests: display, keyboard (ANSI/ISO auto-detection), Touch Bar, trackpad, speakers, microphone, camera, Touch ID, ports (USB ports, charging, video output, headphone jack, SD card reader).
- Report: PDF (A4) and JSON export, diagnostic log export. Counters only, no global score; provenance shown on every line; serial number limited to its last 4 characters.
- Interface in 18 languages (English and French in code, 16 others from `scripts/translations/`), right-to-left layout for Arabic.
- Design tokens and components shared with Aman Disk.

### Verifiable online report (level 2)
- Optional publication of a report to a server, with a public page, a QR code in the PDF and an A5 shop sheet.
- Nothing is sent without an explicit click; the full serial number never leaves the Mac.
- `server/`: Cloudflare Workers + Hono + D1, Ed25519 signatures, licence keys, payment webhook. Not deployed yet (domain not chosen).
