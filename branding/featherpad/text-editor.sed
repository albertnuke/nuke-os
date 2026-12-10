# FeatherPad's desktop file: "Text Editor" in the menu and the dock, as the
# other Nuke OS apps are named for what they do; the types it opens.
1,/^\[Desktop Action/{
  s/^Name=.*/Name=Text Editor/
  /^Name\[/d
  /^GenericName/d
  s/^Icon=.*/Icon=accessories-text-editor/
  s/^Comment=.*/Comment=Edit text files and code (FeatherPad)/
  /^Comment\[/d
  s#^MimeType=.*#MimeType=text/plain;application/x-zerosize;text/markdown;text/x-log;application/x-shellscript;text/x-python;text/x-csrc;text/x-chdr;text/x-c++src;application/json;application/xml;text/xml;application/x-yaml;application/toml;text/x-makefile;#
}
