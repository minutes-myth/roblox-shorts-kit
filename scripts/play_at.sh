#!/bin/bash
# Play a wav on the PC's speakers at an exact moment, to hear the voice with the film in Studio (WatchShow).
# play_at.sh <wav> <epoch ms>
W=$(wslpath -w "$1")
powershell.exe -NoProfile -Command "\$p = New-Object Media.SoundPlayer '$W'; \$p.Load(); \$w = $2 - [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds(); if (\$w -gt 0) { Start-Sleep -Milliseconds \$w }; \$s=[DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()-$2; 'sound started at +' + \$s + ' ms'; \$p.PlaySync(); 'done'"
