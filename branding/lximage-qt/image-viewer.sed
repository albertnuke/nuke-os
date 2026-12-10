# LXImage-Qt's desktop file: named for what it does, as the other Nuke OS apps.
1,/^\[Desktop Action/{
  s/^Name=.*/Name=Image Viewer/
  /^Name\[/d
  /^GenericName/d
  s/^Comment=.*/Comment=Look at pictures, turn, resize and annotate them (LXImage-Qt)/
  /^Comment\[/d
}
