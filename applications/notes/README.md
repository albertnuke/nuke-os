# Nuke Notes

A list of notes and a page to write on. Notes are saved as you type and stay on
this computer; nothing is online.

- **New note** (Ctrl+N). The first line is the title.
- Ctrl+F searches all notes; a note has to contain every word.
- Ctrl+D or the trash button moves a note to the Trash, with **Undo** for a
  moment; later it can be restored from Trash in Files.

Each note is a plain text file (UTF-8) in `~/.local/share/nukeos/notes`, named
after the time it was started, that only the user can read. Copy the folder to
back it up. `.txt` files put there show up as notes. If another program
changes a file while there is unsaved text, the app keeps both as two notes.
Links, files over 1 MB and files that are not UTF-8 text are not shown and not
touched. An
empty note is removed when you leave it.

Limits: no formatting, pictures, folders, or sync.

Qt 6 Quick on the design kit (`applications/nuke-ui`). Built by
`build/scripts/blfs/98-apps.sh`. MIT.

## Development

Build as `applications/weather/README.md` shows; `-D NUKE_NOTES_TESTS=ON` adds
`tst_notes`. `--new` starts with a new note, `--window-size <W>x<H>` sets the
size. Set `XDG_DATA_HOME` to try it without touching your own notes.
