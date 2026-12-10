# PCManFM-Qt's desktop file: "Files" in the menu and the dock, as the guide and
# the shortcuts call it.
1,/^\[Desktop Action/{
  s/^Name=.*/Name=Files/
  /^Name\[/d
  /^GenericName/d
  s/^Comment=.*/Comment=Open, copy and sort files and folders (PCManFM-Qt)/
  /^Comment\[/d
}
