# TuSkEer iOS

iPhone keyboard extension that types a script sentence by sentence into any app, plus a small app that holds the script and settings.

- Script box in the app, one sentence per line.
- Keyboard styled like the iPhone Arabic keyboard.
- Trigger word typed on this keyboard starts the run and is removed from the field; typing it again pauses after the current sentence.
- Speed 0-1000 ms per character, changeable while running.
- A run of identical characters (default 6+) is inserted at once.
- After each sentence the keyboard presses Return. If the host app treats Return as a new line, it undoes it and waits for you to tap Send, then continues.

Install: download `TuSkEer-unsigned.ipa` from the Actions artifacts or Releases and sideload with AltStore or SideStore (free Apple ID, re-sign every 7 days, uses 2 App IDs).
iOS limits: the keyboard only works while it is shown; it cannot type into password fields.
