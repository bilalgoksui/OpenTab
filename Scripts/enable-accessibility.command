#!/bin/bash
LOG="$HOME/Library/Logs/OpenTab-enable-ax.log"
{
  echo "==> $(date) enabling Accessibility for OpenTab"
  open -g "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility" || true
  sleep 3

  echo "==> clicking OpenTab setup button"
  osascript <<'APPLESCRIPT' || true
tell application "System Events"
  if exists process "OpenTab" then
    tell process "OpenTab"
      set frontmost to true
      delay 0.4
      if exists window 1 then
        try
          click button "Open System Settings" of window 1
        end try
        try
          click button "Sistem Ayarları’nı aç" of window 1
        end try
      end if
    end tell
  else
    log "OpenTab process missing"
  end if
end tell
APPLESCRIPT

  sleep 2
  echo "==> scanning System Settings"
  osascript <<'APPLESCRIPT'
tell application "System Settings" to activate
delay 1
tell application "System Events"
  tell process "System Settings"
    set frontmost to true
    delay 1
    set notes to {}
    set clicked to false
    set elems to entire contents of window 1
    set end of notes to ("count=" & (count of elems))
    repeat with e in elems
      try
        set n to ""
        try
          set n to name of e as text
        end try
        set d to ""
        try
          set d to description of e as text
        end try
        set blob to n & " | " & d
        if blob contains "OpenTab" or blob contains "Erişilebilirlik" or n contains "checkbox" then
          set r to role of e as text
          set valtext to ""
          try
            set valtext to (value of e as text)
          end try
          set end of notes to (r & " name=" & n & " desc=" & d & " val=" & valtext)
        end if
        if n contains "OpenTab" or d contains "OpenTab" then
          try
            set val to value of e
            if val is false or val is 0 then
              click e
              set clicked to true
            else if val is true or val is 1 then
              set clicked to true
            else
              click e
              set clicked to true
            end if
          on error
            try
              click e
              set clicked to true
            end try
          end try
        end if
      end try
    end repeat
    set AppleScript's text item delimiters to " || "
    if clicked then
      return "CLICKED " & (notes as text)
    else
      return "MISS " & (notes as text)
    end if
  end tell
end tell
APPLESCRIPT
} > "$LOG" 2>&1
