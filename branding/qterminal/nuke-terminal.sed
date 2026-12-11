# QTerminal's own desktop files (qterminal.desktop, qterminal-drop.desktop) as
# Nuke Terminal. File names, Exec and the program stay upstream's, so panel,
# file manager and MIME defaults keep working. Only the main group changes; the
# "Drop-down terminal" action keeps its name. Translations of the old name go.
1,/^\[Desktop Action/ {
  /^Name\[/d
  s/^Name=QTerminal$/Name=Nuke Terminal/
  s/^Name=QTerminal \(drop down\|Drop-down\)$/Name=Nuke Terminal (drop-down)/
  s/^Icon=.*/Icon=nuke-terminal/
}
