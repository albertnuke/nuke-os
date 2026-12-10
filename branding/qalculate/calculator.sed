# Qalculate!'s desktop file: named for what it does, as the other Nuke OS apps.
1,/^\[Desktop Action/{
  s/^Name=.*/Name=Calculator/
  /^Name\[/d
  /^GenericName/d
  s/^Icon=.*/Icon=accessories-calculator/
  s/^Comment=.*/Comment=Calculate, convert units and currencies (Qalculate!)/
  /^Comment\[/d
  s/^Categories=.*/Categories=Qt;Utility;Calculator;/
}
