# Before you sleep — 2 small jobs (about 10 minutes)

You only need a PC browser. No phone, no cable.

------------------------------------------------------------
JOB 1 — Switch ON the AI (Gemini) in Firebase
------------------------------------------------------------
1. Open Chrome on the PC.
2. Go to this link:
   https://console.firebase.google.com/project/smart-agro-10ae4/ailogic
   (If it does not open the right page: go to https://console.firebase.google.com ,
   click the project "smart-agro", then in the LEFT menu click "AI Logic".
   If you don't see it, click "Build" or "AI Services" to open the list, or type
   "AI Logic" in the search box at the top.)
3. Click the big button "Get started".
4. It asks which API. Choose "Gemini Developer API" (it says no cost / free).
   Do NOT choose "Vertex AI".
5. Click "Continue" / "Enable API" until it says done.
   If it asks to turn on App Check enforcement, click Continue (that is normal).
JOB 1 DONE.

------------------------------------------------------------
JOB 2 — Give the app permission (a secret code)
------------------------------------------------------------
A) Copy the code
1. Notepad is already open with a file called ".env".
   (If it closed: open File Explorer > WPS Cloud Files > smart-agro >
   right-click ".env" > Open with > Notepad.)
2. Scroll to the LAST line. It starts with:  APP_CHECK_DEBUG_TOKEN=
3. Select only the long code AFTER the "=" sign
   (it looks like  1a2b3c4d-....-....-....-............ ).
4. Press Ctrl + C to copy it. Do NOT change anything else in this file.
   Close Notepad WITHOUT saving changes.

B) Paste the code in Firebase
1. In Chrome, go to:
   https://console.firebase.google.com/project/smart-agro-10ae4/appcheck
   (or LEFT menu > "App Check").
2. Click the tab "Apps".
3. You will see your Android app "com.smartagro.smart_agro" (Smart Agro).
4. On that row, click the three dots  ⋮  at the right side.
5. Click "Manage debug tokens".
6. Click "Add debug token".
7. Name:  exhibition
   Value: press Ctrl + V (paste the code).
8. Click "Save".  Then "Done".
   (If the Apps tab first asks you to "Register" the app with a provider:
   choose "Play Integrity", click Save — you can leave extra fields empty —
   then do steps 4 to 8.)
JOB 2 DONE.

------------------------------------------------------------
Optional — only if the board is connected to the PC by USB
------------------------------------------------------------
Open PowerShell, paste this line, press Enter, wait for "SUCCESS":
  cd "C:\Users\USER\WPS Cloud Files\smart-agro\firmware"; pio run -e nodemcuv2 -t upload --upload-port COM8

------------------------------------------------------------
Stuck?  Don't worry. Stop there and go to sleep.
In the morning tell Claude:  "stuck at JOB __ step __"
------------------------------------------------------------
